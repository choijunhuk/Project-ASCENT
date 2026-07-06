extends AscentTestCase
## 승천(Ascension) 난이도 시스템 테스트.
## - AscensionConfig 수치 계산
## - BattleFactory 가 적 체력/완력을 승천에 따라 강화
## - 시작 최대 체력 감소(하한 적용)
## - 저장/복원에 ascension 포함

var _content: ContentIndex


func before_each() -> void:
	if _content != null:
		return
	_content = ContentIndex.new()
	for cat: StringName in ["cards", "characters", "enemies", "relics", "statuses", "balance"]:
		_content.load_dir(cat, "res://data/%s" % cat)


func _cfg() -> AscensionConfig:
	return _content.get_entry(&"balance", &"ascension_config") as AscensionConfig


# ── AscensionConfig 계산 ─────────────────────────────────────
func test_config_loaded() -> void:
	assert_not_null(_cfg(), "ascension_config 로드")


func test_hp_multiplier_scales_with_level() -> void:
	var cfg := _cfg()
	assert_eq(cfg.enemy_hp_multiplier(0), 1.0, "0레벨은 배수 1.0")
	assert_gt(cfg.enemy_hp_multiplier(5), cfg.enemy_hp_multiplier(1), "레벨 높을수록 체력 배수 증가")


func test_starting_might_floors() -> void:
	var cfg := _cfg()
	# might_per_level=0.5 → 2레벨마다 +1
	assert_eq(cfg.enemy_starting_might(0), 0, "0레벨 완력 0")
	assert_eq(cfg.enemy_starting_might(2), 1, "2레벨 완력 1(내림)")


func test_player_hp_penalty_respects_floor() -> void:
	var cfg := _cfg()
	assert_eq(cfg.adjusted_max_hp(70, 0), 70, "0레벨은 체력 그대로")
	assert_gt(70, cfg.adjusted_max_hp(70, 5), "승천 시 시작 체력 감소")
	assert_true(cfg.adjusted_max_hp(40, 100) >= cfg.player_hp_floor, "하한 아래로 안 내려감")


func test_clamp_level() -> void:
	var cfg := _cfg()
	assert_eq(cfg.clamp_level(-3), 0, "음수는 0")
	assert_eq(cfg.clamp_level(999), cfg.max_level, "최대 초과는 max_level")


# ── BattleFactory 적 강화 ────────────────────────────────────
func _build_engine(ascension: int) -> BattleEngine:
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 4242)
	run.ascension = ascension
	# 최소한의 덱 (강타 1장)
	var strike: CardData = _content.get_entry(&"cards", &"atk_strike_basic") as CardData
	run.deck.append(CardInstance.new(strike))
	var config: BattleConfig = _content.get_entry(&"balance", &"battle_config") as BattleConfig
	return BattleFactory.build(_content, config,
		{"enemy_ids": [&"en_gnawer_rat"], "battle_type": &"normal"}, run)


func test_ascension_raises_enemy_hp() -> void:
	var base := _build_engine(0)
	var hard := _build_engine(6)
	base.start_battle()
	hard.start_battle()
	var base_hp: int = base.enemies[0].max_hp
	var hard_hp: int = hard.enemies[0].max_hp
	assert_gt(hard_hp, base_hp, "승천 6에서 적 최대 체력 증가 (기준 %d → %d)" % [base_hp, hard_hp])


func test_ascension_grants_enemy_might() -> void:
	var hard := _build_engine(4)
	hard.start_battle()
	var enemy: EnemyInstance = hard.enemies[0]
	var might: int = 0
	for st: StatusInstance in enemy.statuses:
		if st.data.id == &"st_might":
			might = st.stacks
	assert_gt(might, 0, "승천 4에서 적 시작 완력 부여")


func test_no_modifiers_at_ascension_zero() -> void:
	var eng := _build_engine(0)
	eng.start_battle()
	var enemy: EnemyInstance = eng.enemies[0]
	for st: StatusInstance in enemy.statuses:
		assert_ne(st.data.id, &"st_might", "0레벨에선 시작 완력 없음")


# ── 저장/복원 ────────────────────────────────────────────────
func test_ascension_persists_in_save_dict() -> void:
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 4242)
	run.ascension = 7
	var saved: Dictionary = run.to_save_dict()
	assert_eq(int(saved["ascension"]), 7, "저장 dict 에 ascension 포함")
