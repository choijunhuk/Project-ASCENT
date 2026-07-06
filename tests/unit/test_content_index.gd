extends AscentTestCase
## ContentIndex — Database의 핵심 로직 (id → Resource 인덱싱).

const DummyContent := preload("res://tests/fixtures/dummy_content.gd")
const FIXTURE_DIR: String = "res://tests/fixtures/content"


func _make_res(id: StringName) -> Resource:
	var res: Resource = DummyContent.new()
	res.id = id
	return res


func test_register_and_get() -> void:
	var index := ContentIndex.new()
	assert_true(index.register(&"cards", _make_res(&"card_x")))
	assert_true(index.has_entry(&"cards", &"card_x"))
	assert_not_null(index.get_entry(&"cards", &"card_x"))
	assert_null(index.get_entry(&"cards", &"missing"), "없는 id는 null")
	assert_null(index.get_entry(&"relics", &"card_x"), "카테고리 분리")
	assert_eq(index.count(&"cards"), 1)


func test_duplicate_and_missing_id_rejected() -> void:
	var index := ContentIndex.new()
	assert_true(index.register(&"cards", _make_res(&"same")))
	assert_false(index.register(&"cards", _make_res(&"same")), "중복 id 거부")
	assert_eq(index.count(&"cards"), 1)
	assert_false(index.register(&"cards", _make_res(&"")), "빈 id 거부")
	assert_false(index.register(&"cards", Resource.new()), "id 프로퍼티 없는 리소스 거부")


func test_load_dir_from_fixtures() -> void:
	var index := ContentIndex.new()
	var loaded: int = index.load_dir(&"dummies", FIXTURE_DIR)
	assert_eq(loaded, 2, "픽스처 2개 로드")
	assert_true(index.has_entry(&"dummies", &"dummy_a"))
	assert_true(index.has_entry(&"dummies", &"dummy_b"))
	var entry: Resource = index.get_entry(&"dummies", &"dummy_a")
	assert_eq(entry.get("value"), 10, "리소스 내용 보존")
	# StringName 정렬은 사전순이 아니므로 String 으로 비교한다
	var ids: Array = index.get_ids(&"dummies").map(func(id: StringName) -> String: return String(id))
	ids.sort()
	assert_eq(ids, ["dummy_a", "dummy_b"])


func test_load_dir_missing_path() -> void:
	var index := ContentIndex.new()
	assert_eq(index.load_dir(&"nope", "res://does/not/exist"), 0, "없는 디렉터리는 0")


func test_get_all_and_clear() -> void:
	var index := ContentIndex.new()
	index.register(&"cards", _make_res(&"a"))
	index.register(&"cards", _make_res(&"b"))
	assert_eq(index.get_all(&"cards").size(), 2)
	assert_eq(index.get_all(&"unknown").size(), 0, "없는 카테고리는 빈 배열")
	index.clear()
	assert_eq(index.count(&"cards"), 0)
