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
	&"balance": "res://data/balance",
}

var _content: ContentIndex = ContentIndex.new()


func _ready() -> void:
	reload_all()


## data/ 전체를 다시 읽는다. 반환: 카테고리별 로드 개수.
func reload_all() -> Dictionary:
	_content.clear()
	var counts: Dictionary = {}
	for category: StringName in CATEGORY_DIRS:
		counts[category] = _content.load_dir(category, CATEGORY_DIRS[category])
	return counts


func get_entry(category: StringName, id: StringName) -> Resource:
	return _content.get_entry(category, id)


func has_entry(category: StringName, id: StringName) -> bool:
	return _content.has_entry(category, id)


func get_all(category: StringName) -> Array[Resource]:
	return _content.get_all(category)


func get_ids(category: StringName) -> Array[StringName]:
	return _content.get_ids(category)
