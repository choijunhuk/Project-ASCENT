extends AscentTestCase
## 3단계 DoD: Database(ContentIndex)에서 카드 조회 + 설명 치환 렌더 + CardInstance 규칙.

const CARDS_DIR: String = "res://data/cards"
const BASE_CARD_IDS: Array[StringName] = [
	&"atk_strike_basic", &"def_guard_basic", &"atk_cleave_all",
	&"skl_focus_draw", &"atk_venom_jab",
]

var _index: ContentIndex


func before_each() -> void:
	_index = ContentIndex.new()
	_index.load_dir(&"cards", CARDS_DIR)


func _card(id: StringName) -> CardData:
	return _index.get_entry(&"cards", id) as CardData


func test_database_loads_all_sample_cards() -> void:
	assert_eq(_index.count(&"cards"), 87, "포스트-데모 확장 카드 세트")
	for id: StringName in BASE_CARD_IDS:
		assert_true(_index.has_entry(&"cards", id), "카드 없음: %s" % id)
		assert_true(_index.has_entry(&"cards", StringName(String(id) + "_up")), "강화판 없음: %s" % id)


func test_card_fields_and_upgrade_links() -> void:
	var strike: CardData = _card(&"atk_strike_basic")
	assert_eq(strike.display_name, "일격")
	assert_eq(strike.cost, 1)
	assert_eq(strike.damage, 6)
	assert_eq(strike.card_type, CardData.CardType.ATTACK)
	assert_eq(strike.rarity, CardData.Rarity.STARTER)
	assert_eq(strike.target_type, CardData.TargetType.SINGLE_ENEMY)
	assert_false(strike.is_upgrade_variant)
	assert_not_null(strike.upgraded_version, "강화판 링크 없음")
	assert_eq(strike.upgraded_version.id, &"atk_strike_basic_up")
	assert_true(strike.upgraded_version.is_upgrade_variant, "강화판 표식 누락")
	assert_eq(strike.upgraded_version.damage, 9)

	for id: StringName in BASE_CARD_IDS:
		var card: CardData = _card(id)
		assert_true(card.can_upgrade(), "샘플 기본 카드는 전부 강화 가능해야 함: %s" % id)
		assert_gt(card.effects.size(), 0, "효과 없는 카드: %s" % id)


func test_effect_data_contents() -> void:
	var cleave: CardData = _card(&"atk_cleave_all")
	assert_eq(cleave.effects[0].effect_type, EffectData.EffectType.DEAL_DAMAGE_ALL)
	assert_eq(cleave.effects[0].amount, 4)
	assert_eq(cleave.target_type, CardData.TargetType.ALL_ENEMIES)
	assert_true(cleave.tags.has(&"aoe"))

	var focus: CardData = _card(&"skl_focus_draw")
	assert_eq(focus.effects[0].effect_type, EffectData.EffectType.DRAW_CARDS)
	assert_eq(focus.effects[0].amount, 2)
	assert_eq(focus.target_type, CardData.TargetType.NONE)

	var venom: CardData = _card(&"atk_venom_jab")
	assert_eq(venom.status_effects.size(), 1, "독침은 상태이상 1건 부여")
	var app: StatusApplication = venom.status_effects[0]
	assert_eq(app.status_id, &"st_toxin")
	assert_eq(app.stacks, 2)
	assert_eq(app.apply_target, StatusApplication.ApplyTarget.CARD_TARGET)


func test_description_rendering() -> void:
	var strike: CardData = _card(&"atk_strike_basic")
	var inst := CardInstance.new(strike)
	assert_eq(inst.get_description(), "적 하나에게 6 피해를 준다.", "기본 수치 치환")
	assert_eq(inst.get_description({"damage": 11}), "적 하나에게 11 피해를 준다.", "보정치 덮어쓰기")

	var venom := CardInstance.new(_card(&"atk_venom_jab"))
	assert_eq(venom.get_description(), "적 하나에게 3 피해를 주고 맹독을 2 부여한다.", "복수 플레이스홀더")

	assert_eq(CardData.render_description("{unknown} 유지", {"damage": 5}), "{unknown} 유지",
		"미지 키는 그대로 남긴다")


func test_card_instance_upgrade() -> void:
	var strike: CardData = _card(&"atk_strike_basic")
	var inst := CardInstance.new(strike)
	assert_false(inst.is_upgraded)
	assert_true(inst.can_upgrade())
	assert_true(inst.upgrade())
	assert_true(inst.is_upgraded)
	assert_eq(inst.data.id, &"atk_strike_basic_up", "강화 시 정의 교체")
	assert_eq(inst.base_data.id, &"atk_strike_basic", "원본 정의 유지")
	assert_eq(inst.get_display_name(), "일격+")
	assert_eq(inst.get_description(), "적 하나에게 9 피해를 준다.", "강화 수치로 렌더")
	assert_false(inst.can_upgrade(), "이중 강화 불가")
	assert_false(inst.upgrade())

	var pre_upgraded := CardInstance.new(strike, true)
	assert_true(pre_upgraded.is_upgraded, "생성자 강화 플래그")
	assert_eq(pre_upgraded.data.id, &"atk_strike_basic_up")


func test_card_instance_cost_and_save() -> void:
	var strike: CardData = _card(&"atk_strike_basic")
	var inst := CardInstance.new(strike)
	assert_eq(inst.get_cost(), 1)
	assert_false(inst.is_x_cost())
	inst.cost_override = 0
	assert_eq(inst.get_cost(), 0, "전투 중 임시 비용 적용")
	inst.cost_override = CardInstance.NO_COST_OVERRIDE
	assert_eq(inst.get_cost(), 1, "임시 비용 해제")

	inst.upgrade()
	assert_eq(inst.to_save_dict(), {"id": "atk_strike_basic", "upgraded": true},
		"세이브는 원본 id + 강화 플래그")


func test_upgrade_variants_excluded_flag() -> void:
	# 보상/상점 추첨 풀은 강화판(is_upgrade_variant) + 저주/상태 카드를 제외한다.
	var pool: Array[CardData] = []
	for card: Resource in _index.get_all(&"cards"):
		var c := card as CardData
		if c.is_upgrade_variant:
			continue
		if c.card_type == CardData.CardType.CURSE or c.card_type == CardData.CardType.STATUS:
			continue
		pool.append(c)
	assert_gt(pool.size(), 20, "확장 카드 세트에서 추첨 풀이 충분히 크다")
	for c: CardData in pool:
		assert_false(c.is_upgrade_variant, "강화판 제외: %s" % c.id)
		assert_ne(c.card_type, CardData.CardType.CURSE, "저주 제외: %s" % c.id)
	# 저주/강화판이 실제로 배제됐는지 대표 사례 확인
	var ids: Array = pool.map(func(c: CardData) -> StringName: return c.id)
	assert_false(ids.has(&"cur_dead_weight"), "저주 카드 배제")
	assert_false(ids.has(&"atk_strike_basic_up"), "강화판 배제")
