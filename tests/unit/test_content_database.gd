extends AscentTestCase
## 4단계 DoD: 캐릭터/적/유물/상태이상 샘플이 전부 Database 로 로드된다.

var _index: ContentIndex


func before_each() -> void:
	_index = ContentIndex.new()
	for category: StringName in ["cards", "characters", "enemies", "relics", "statuses"]:
		_index.load_dir(category, "res://data/%s" % category)


func test_all_categories_load() -> void:
	assert_eq(_index.count(&"cards"), 63, "카드 63종+ (베타 확장)")
	assert_eq(_index.count(&"characters"), 3, "캐릭터 3명 (수습 검투사 + 철벽 수문장 + 독칼 밀정)")
	assert_eq(_index.count(&"enemies"), 22, "적 22종 (Act 1~3, 일반14 + 엘리트5 + 보스3)")
	assert_eq(_index.count(&"relics"), 17, "유물 17종")
	assert_eq(_index.count(&"statuses"), 7, "상태이상 7종")


func test_database_autoload_reload_all() -> void:
	# 실제 Database autoload 경유로도 동일하게 로드되는지 (DoD 직접 검증)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var db: Node = tree.root.get_node_or_null("Database")
	assert_not_null(db, "Database autoload 없음")
	if db == null:
		return
	var counts: Dictionary = db.call("reload_all")
	assert_eq(counts[&"cards"], 63)
	assert_eq(counts[&"characters"], 3)
	assert_eq(counts[&"enemies"], 22)
	assert_eq(counts[&"relics"], 17)
	assert_eq(counts[&"statuses"], 7)
	assert_not_null(db.call("get_entry", &"characters", &"ch_novice_gladiator"))


func test_character_definition() -> void:
	var ch: CharacterData = _index.get_entry(&"characters", &"ch_novice_gladiator") as CharacterData
	assert_not_null(ch)
	assert_eq(ch.display_name, "수습 검투사")
	assert_eq(ch.max_hp, 70)
	assert_eq(ch.starting_gold, 99)
	assert_eq(ch.starting_deck.size(), 10, "시작 덱 10장")
	var strike_count: int = 0
	for card: CardData in ch.starting_deck:
		assert_not_null(card, "시작 덱에 빈 항목")
		if card.id == &"atk_strike_basic":
			strike_count += 1
	assert_eq(strike_count, 5, "일격 5장")
	assert_eq(ch.starting_relics.size(), 1)
	assert_eq(ch.starting_relics[0].id, &"rl_whetstone_old")
	assert_eq(ch.card_pool.size(), 12, "전용 카드 풀 12종 (밸런스 튜닝으로 확장 — 보상 희석 방지)")
	for card: CardData in ch.card_pool:
		assert_false(card.is_upgrade_variant, "카드 풀에 강화판 금지")


func test_enemy_definitions() -> void:
	for id: StringName in [&"en_gnawer_rat", &"en_pit_bruiser", &"en_web_lurker"]:
		var enemy: EnemyData = _index.get_entry(&"enemies", id) as EnemyData
		assert_not_null(enemy, "적 없음: %s" % id)
		if enemy == null:
			continue
		assert_true(enemy.min_hp >= 1 and enemy.min_hp <= enemy.max_hp, "체력 범위 오류: %s" % id)
		assert_gt(enemy.moves.size(), 0, "행동 없는 적: %s" % id)
		assert_not_null(enemy.ai_pattern, "AI 패턴 없음: %s" % id)
		for move: EnemyMoveData in enemy.moves:
			assert_gt(move.weight, 0.0, "가중치는 양수: %s/%s" % [id, move.id])
			assert_gt(move.effects.size(), 0, "효과 없는 행동: %s/%s" % [id, move.id])

	var rat: EnemyData = _index.get_entry(&"enemies", &"en_gnawer_rat") as EnemyData
	assert_eq(rat.ai_pattern.pattern_type, AIPatternData.PatternType.FIXED_SEQUENCE)
	assert_eq(rat.ai_pattern.sequence, [&"mv_bite", &"mv_bite", &"mv_crouch"] as Array[StringName])
	assert_not_null(rat.get_move(&"mv_bite"), "get_move 조회")
	assert_null(rat.get_move(&"mv_none"), "없는 행동은 null")

	var lurker: EnemyData = _index.get_entry(&"enemies", &"en_web_lurker") as EnemyData
	assert_eq(lurker.ai_pattern.pattern_type, AIPatternData.PatternType.CONDITIONAL)
	assert_eq(lurker.get_move(&"mv_web").conditions.get("turn_eq"), 1, "첫 턴 조건")
	var fang: EnemyMoveData = lurker.get_move(&"mv_fang")
	assert_eq(fang.effects.size(), 2, "독니는 피해+맹독 2효과")
	assert_eq(fang.effects[1].status_id, &"st_toxin")


func test_relic_definitions() -> void:
	var whetstone: RelicData = _index.get_entry(&"relics", &"rl_whetstone_old") as RelicData
	assert_not_null(whetstone)
	assert_eq(whetstone.triggers.size(), 1)
	assert_eq(whetstone.triggers[0].timing, TriggerTiming.Timing.ON_BATTLE_START)
	assert_eq(whetstone.triggers[0].effects[0].effect_type, EffectData.EffectType.APPLY_STATUS)
	assert_eq(whetstone.triggers[0].effects[0].status_id, &"st_might")
	assert_eq(whetstone.triggers[0].effects[0].params.get("target"), "self", "자기 대상 부여")

	var flask: RelicData = _index.get_entry(&"relics", &"rl_traveler_flask") as RelicData
	assert_eq(flask.triggers[0].timing, TriggerTiming.Timing.ON_BATTLE_WON)
	assert_eq(flask.triggers[0].effects[0].effect_type, EffectData.EffectType.HEAL)

	var drum: RelicData = _index.get_entry(&"relics", &"rl_battle_drum") as RelicData
	assert_eq(drum.triggers[0].timing, TriggerTiming.Timing.AFTER_CARD_PLAYED)
	assert_eq(drum.triggers[0].counter_max, 6, "카운터형 유물")
	assert_eq(drum.rarity, RelicData.RelicRarity.RARE)


func test_status_definitions() -> void:
	var expected: Dictionary = {
		&"st_might": [false, StatusData.StackBehavior.INTENSITY, StatusData.Decay.BATTLE_END_CLEAR],
		&"st_agility": [false, StatusData.StackBehavior.INTENSITY, StatusData.Decay.BATTLE_END_CLEAR],
		&"st_sap": [true, StatusData.StackBehavior.DURATION, StatusData.Decay.TURN_END_DECREASE],
		&"st_expose": [true, StatusData.StackBehavior.DURATION, StatusData.Decay.TURN_END_DECREASE],
		&"st_toxin": [true, StatusData.StackBehavior.INTENSITY, StatusData.Decay.TURN_START_DECREASE],
	}
	for id: StringName in expected:
		var status: StatusData = _index.get_entry(&"statuses", id) as StatusData
		assert_not_null(status, "상태이상 없음: %s" % id)
		if status == null:
			continue
		assert_eq(status.is_debuff, expected[id][0], "is_debuff: %s" % id)
		assert_eq(status.stack_behavior, expected[id][1], "stack_behavior: %s" % id)
		assert_eq(status.decay, expected[id][2], "decay: %s" % id)

	var might: StatusData = _index.get_entry(&"statuses", &"st_might") as StatusData
	assert_eq(might.modifiers.get("attack_damage_flat"), 1)
	var expose: StatusData = _index.get_entry(&"statuses", &"st_expose") as StatusData
	assert_eq(expose.modifiers.get("damage_taken_mult"), 1.5)
	var toxin: StatusData = _index.get_entry(&"statuses", &"st_toxin") as StatusData
	assert_eq(toxin.turn_start_effects.size(), 1, "맹독은 턴 시작 틱 효과")
	assert_eq(toxin.turn_start_effects[0].effect_type, EffectData.EffectType.LOSE_HP)
	assert_eq(toxin.turn_start_effects[0].params.get("scale"), "stacks", "스택 비례 표식")


func test_cross_references_resolve() -> void:
	# 데이터 간 참조 무결성: 카드/적/유물이 가리키는 상태이상 id 가 실제로 존재해야 한다.
	var referenced: Array[StringName] = []
	for card: Resource in _index.get_all(&"cards"):
		for app: StatusApplication in (card as CardData).status_effects:
			referenced.append(app.status_id)
	for enemy: Resource in _index.get_all(&"enemies"):
		for move: EnemyMoveData in (enemy as EnemyData).moves:
			for eff: EffectData in move.effects:
				if eff.status_id != &"":
					referenced.append(eff.status_id)
	for relic: Resource in _index.get_all(&"relics"):
		for trigger: RelicTriggerData in (relic as RelicData).triggers:
			for eff: EffectData in trigger.effects:
				if eff.status_id != &"":
					referenced.append(eff.status_id)
	assert_gt(referenced.size(), 0, "참조 수집 실패")
	for status_id: StringName in referenced:
		assert_true(_index.has_entry(&"statuses", status_id), "미정의 상태이상 참조: %s" % status_id)
