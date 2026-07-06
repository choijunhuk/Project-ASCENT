extends AscentTestCase
## 모드 시스템 테스트.
## - ContentIndex.register overwrite 동작(모드가 기존 id 교체)
## - Database 가 user://mods/<mod>/<category>/ 를 자동 로드
## 임시 모드를 user://mods 에 써서 검증하고 정리한다.

const TEST_MOD_ROOT: String = "user://mods/__test_mod__"


func _db() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Database")


# ── ContentIndex overwrite ───────────────────────────────────
func test_register_skips_duplicate_by_default() -> void:
	var idx := ContentIndex.new()
	var a := CardData.new()
	a.id = &"dup_card"
	a.display_name = "A"
	var b := CardData.new()
	b.id = &"dup_card"
	b.display_name = "B"
	assert_true(idx.register(&"cards", a), "첫 등록 성공")
	assert_false(idx.register(&"cards", b), "중복은 기본 무시")
	assert_eq((idx.get_entry(&"cards", &"dup_card") as CardData).display_name, "A", "원본 유지")


func test_register_overwrite_replaces() -> void:
	var idx := ContentIndex.new()
	var a := CardData.new()
	a.id = &"ov_card"
	a.display_name = "A"
	var b := CardData.new()
	b.id = &"ov_card"
	b.display_name = "B"
	idx.register(&"cards", a)
	assert_true(idx.register(&"cards", b, true), "overwrite=true 등록 성공")
	assert_eq((idx.get_entry(&"cards", &"ov_card") as CardData).display_name, "B", "모드가 교체")


# ── Database 모드 자동 로드 ──────────────────────────────────
func test_database_loads_mod_from_user_dir() -> void:
	_write_test_mod()
	var db: Node = _db()
	db.call("reload_all")
	var mods: Array = db.call("loaded_mods")
	assert_true(mods.has("__test_mod__"), "임시 모드가 로드 목록에 있음")
	assert_true(db.call("has_entry", &"cards", &"mod_test_blade"), "모드 카드 등록됨")
	var card: CardData = db.call("get_entry", &"cards", &"mod_test_blade") as CardData
	assert_not_null(card, "모드 카드 조회")
	if card != null:
		assert_eq(card.display_name, "테스트 검", "모드 카드 이름")
	# 정리: 임시 모드 제거 후 재로드해 기본 상태 복원
	_cleanup_test_mod()
	db.call("reload_all")
	assert_false(db.call("has_entry", &"cards", &"mod_test_blade"), "정리 후 미존재")


func _write_test_mod() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_MOD_ROOT.path_join("cards"))
	var card := CardData.new()
	card.id = &"mod_test_blade"
	card.display_name = "테스트 검"
	card.cost = 1
	card.card_type = CardData.CardType.ATTACK
	card.target_type = CardData.TargetType.SINGLE_ENEMY
	var dmg := EffectData.new()
	dmg.effect_type = EffectData.EffectType.DEAL_DAMAGE
	dmg.amount = 7
	card.effects = [dmg] as Array[EffectData]
	ResourceSaver.save(card, TEST_MOD_ROOT.path_join("cards/mod_test_blade.tres"))


func _cleanup_test_mod() -> void:
	var cards_dir: String = TEST_MOD_ROOT.path_join("cards")
	var d: DirAccess = DirAccess.open(cards_dir)
	if d != null:
		d.list_dir_begin()
		var f: String = d.get_next()
		while f != "":
			if not d.current_is_dir():
				d.remove(f)
			f = d.get_next()
		d.list_dir_end()
	DirAccess.remove_absolute(cards_dir)
	DirAccess.remove_absolute(TEST_MOD_ROOT)
