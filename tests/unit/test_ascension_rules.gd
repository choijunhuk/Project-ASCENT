extends AscentTestCase
## 승천 레벨별 고유 규칙 테스트 — 임계 도달 시 저주/적 방어/보스 체력.

var _content: ContentIndex


func before_each() -> void:
	if _content != null:
		return
	_content = ContentIndex.new()
	for cat: StringName in ["cards", "enemies", "statuses", "balance", "characters"]:
		_content.load_dir(cat, "res://data/%s" % cat)


func _cfg() -> AscensionConfig:
	return _content.get_entry(&"balance", &"ascension_config") as AscensionConfig


func test_rules_gate_on_thresholds() -> void:
	var c := _cfg()
	assert_false(c.applies_curse(c.curse_level - 1), "저주 임계 미달")
	assert_true(c.applies_curse(c.curse_level), "저주 임계 도달")
	assert_eq(c.enemy_start_block_for(c.enemy_start_block_level - 1), 0, "적 방어 임계 미달")
	assert_gt(c.enemy_start_block_for(c.enemy_start_block_level), 0, "적 방어 임계 도달")
	assert_eq(c.boss_hp_multiplier(c.boss_bonus_hp_level - 1), 1.0, "보스 체력 임계 미달")
	assert_gt(c.boss_hp_multiplier(c.boss_bonus_hp_level), 1.0, "보스 체력 임계 도달")


func test_active_rules_accumulate() -> void:
	var c := _cfg()
	assert_eq(c.active_rules(0).size(), 0, "승천0 규칙 없음")
	assert_gt(c.active_rules(c.max_level).size(), 0, "최대 레벨에 규칙 활성")
	# 최고 레벨은 낮은 임계 규칙을 모두 포함
	assert_true(c.active_rules(c.max_level).size() >= c.active_rules(c.curse_level).size(),
		"레벨 높을수록 규칙 누적")


func test_enemy_start_block_applied_in_battle() -> void:
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 7)
	run.ascension = _cfg().enemy_start_block_level  # 적 방어 규칙 활성 레벨
	var strike: CardData = _content.get_entry(&"cards", &"atk_strike_basic") as CardData
	run.deck.append(CardInstance.new(strike))
	var config: BattleConfig = _content.get_entry(&"balance", &"battle_config") as BattleConfig
	var eng: BattleEngine = BattleFactory.build(_content, config,
		{"enemy_ids": [&"en_gnawer_rat"], "battle_type": &"normal"}, run)
	eng.start_battle()
	assert_gt(eng.enemies[0].block, 0, "임계 레벨에서 적이 시작 방어도 보유")


func test_boss_bonus_hp_applied() -> void:
	var config: BattleConfig = _content.get_entry(&"balance", &"battle_config") as BattleConfig
	# 승천 0 보스 체력
	var run0 := RunState.new(&"ch_novice_gladiator", 70, 99, 3)
	run0.ascension = 0
	var e0: BattleEngine = BattleFactory.build(_content, config,
		{"enemy_ids": [&"en_tower_gatekeeper"], "battle_type": &"boss"}, run0)
	e0.start_battle()
	# 승천 boss_bonus_hp_level 보스 체력
	var run1 := RunState.new(&"ch_novice_gladiator", 70, 99, 3)
	run1.ascension = _cfg().boss_bonus_hp_level
	var e1: BattleEngine = BattleFactory.build(_content, config,
		{"enemy_ids": [&"en_tower_gatekeeper"], "battle_type": &"boss"}, run1)
	e1.start_battle()
	assert_gt(e1.enemies[0].max_hp, e0.enemies[0].max_hp, "고승천 보스 체력이 더 큼")
