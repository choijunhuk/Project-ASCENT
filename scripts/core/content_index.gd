class_name ContentIndex
extends RefCounted
## 콘텐츠 Resource 인덱스 — 카테고리별로 id → Resource 를 보관한다.
## Database autoload의 실제 구현체. 순수 클래스라 씬 트리 없이 테스트 가능.
## 등록되는 Resource는 `id`(StringName 또는 String) 프로퍼티를 가져야 한다.

var _index: Dictionary = {}  # StringName -> Dictionary[StringName, Resource]


## 디렉터리의 .tres/.res 파일을 전부 로드해 카테고리에 등록. 로드한 개수를 반환.
## overwrite=true 면 기존 id 를 덮어쓴다(모드용).
func load_dir(category: StringName, dir_path: String, overwrite: bool = false) -> int:
	var count: int = 0
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		push_warning("ContentIndex: 디렉터리를 열 수 없음: %s" % dir_path)
		return 0
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and _is_resource_file(file_name):
			# 내보내기 빌드에서는 파일명이 .tres.remap 이므로 실제 로드 경로는 .remap 제거.
			var load_name: String = file_name.trim_suffix(".remap")
			var res: Resource = load(dir_path.path_join(load_name))
			if res != null and register(category, res, overwrite):
				count += 1
		file_name = dir.get_next()
	dir.list_dir_end()
	return count


## Resource 1개를 카테고리에 등록. id가 없으면 false.
## 중복 id 는 기본적으로 무시(false)하지만 overwrite=true 면 교체한다(모드용).
func register(category: StringName, res: Resource, overwrite: bool = false) -> bool:
	var raw_id: Variant = res.get("id")
	if raw_id == null or String(raw_id).is_empty():
		push_warning("ContentIndex: id 없는 리소스 무시: %s" % res.resource_path)
		return false
	var id: StringName = StringName(raw_id)
	if not _index.has(category):
		_index[category] = {}
	var bucket: Dictionary = _index[category]
	if bucket.has(id) and not overwrite:
		push_warning("ContentIndex: 중복 id 무시: %s/%s" % [category, id])
		return false
	bucket[id] = res
	return true


func get_entry(category: StringName, id: StringName) -> Resource:
	var bucket: Dictionary = _index.get(category, {})
	return bucket.get(id, null)


func has_entry(category: StringName, id: StringName) -> bool:
	var bucket: Dictionary = _index.get(category, {})
	return bucket.has(id)


func get_all(category: StringName) -> Array[Resource]:
	var result: Array[Resource] = []
	var bucket: Dictionary = _index.get(category, {})
	for id: StringName in bucket:
		result.append(bucket[id])
	return result


func get_ids(category: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	var bucket: Dictionary = _index.get(category, {})
	for id: StringName in bucket:
		result.append(id)
	return result


func count(category: StringName) -> int:
	var bucket: Dictionary = _index.get(category, {})
	return bucket.size()


func clear() -> void:
	_index.clear()


func _is_resource_file(file_name: String) -> bool:
	# 내보내기 빌드에서는 .tres가 .tres.remap으로 바뀔 수 있어 함께 처리한다.
	if file_name.ends_with(".remap"):
		file_name = file_name.trim_suffix(".remap")
	return file_name.ends_with(".tres") or file_name.ends_with(".res")
