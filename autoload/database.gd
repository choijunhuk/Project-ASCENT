extends Node
## Database — 모든 콘텐츠 Resource의 로드·조회 창구 (id → 데이터).
## 실제 인덱싱 로직은 순수 클래스 ContentIndex에 있고, 이 autoload는 얇은 창구다.

## 카테고리 → 데이터 디렉터리. 콘텐츠 종류가 늘면 여기에 항목만 추가한다.
const CATEGORY_DIRS: Dictionary = {
	&"cards": "res://data/cards",
	&"characters": "res://data/characters",
	&"enemies": "res://data/enemies",
	&"relics": "res://data/relics",
	&"events": "res://data/events",
	&"statuses": "res://data/statuses",
	&"potions": "res://data/potions",
	&"balance": "res://data/balance",
}

## 모드 루트. 각 하위 폴더가 하나의 모드이며, 그 안에 카테고리 폴더(cards/…)를 둔다.
## user:// 는 사용자가 설치하는 모드(쓰기 가능), res://mods 는 동봉 예시.
const MOD_ROOTS: Array = ["user://mods", "res://mods"]

var _content: ContentIndex = ContentIndex.new()
var _loaded: bool = false
## 로드된 모드 이름 목록 (표시/디버그용)
var _loaded_mods: Array[String] = []


func _ready() -> void:
	reload_all()


## data/ 전체 + 모드를 다시 읽는다. 반환: 카테고리별 로드 개수.
func reload_all() -> Dictionary:
	_content.clear()
	_loaded_mods.clear()
	var counts: Dictionary = {}
	for category: StringName in CATEGORY_DIRS:
		counts[category] = _content.load_dir(category, CATEGORY_DIRS[category])
	_load_mods()
	_loaded = true
	return counts


## 로드된 모드 이름 목록.
func loaded_mods() -> Array[String]:
	return _loaded_mods.duplicate()


## 모드 루트를 스캔해 각 모드의 카테고리 콘텐츠를 로드(기존 id 덮어쓰기 허용).
func _load_mods() -> void:
	for root: String in MOD_ROOTS:
		var root_dir: DirAccess = DirAccess.open(root)
		if root_dir == null:
			continue
		root_dir.list_dir_begin()
		var entry: String = root_dir.get_next()
		while entry != "":
			if root_dir.current_is_dir() and not entry.begins_with("."):
				_load_one_mod(root.path_join(entry), entry)
			entry = root_dir.get_next()
		root_dir.list_dir_end()


## 모드 폴더 하나를 로드. 카테고리별 하위 폴더(cards/, relics/ …)를 병합 등록한다.
func _load_one_mod(mod_path: String, mod_name: String) -> void:
	var loaded_any: bool = false
	for category: StringName in CATEGORY_DIRS:
		var sub: String = mod_path.path_join(String(category))
		if DirAccess.dir_exists_absolute(sub):
			var n: int = _content.load_dir(category, sub, true)  # overwrite=true
			if n > 0:
				loaded_any = true
	if loaded_any:
		_loaded_mods.append(mod_name)
		print("모드 로드: %s (%s)" % [mod_name, mod_path])


## 최초 조회 전에 한 번은 로드되도록 보장 (--script 모드 등 _ready 미보장 상황 대비).
func _ensure_loaded() -> void:
	if not _loaded:
		reload_all()


func get_entry(category: StringName, id: StringName) -> Resource:
	_ensure_loaded()
	return _content.get_entry(category, id)


func has_entry(category: StringName, id: StringName) -> bool:
	_ensure_loaded()
	return _content.has_entry(category, id)


func get_all(category: StringName) -> Array[Resource]:
	_ensure_loaded()
	return _content.get_all(category)


func get_ids(category: StringName) -> Array[StringName]:
	_ensure_loaded()
	return _content.get_ids(category)
