extends AscentTestCase
## 6단계 DoD: 피해 파이프라인(힘/약화/취약/유물/방어도 조합) + 잔여 효과 + 트리거 훅.

var config: BattleConfig
var rng: RNGService
var statuses: Dictionary = {}
var cards_db: Dictionary = {}


func before_each() -> void:
	config = load("res://data/balance/battle_config.tres")
	rng = RNGService.new(4242)
	statuses.clear()
	cards_db.clear()
	var index := ContentIndex.new()
	index.load_dir(&"statuses", "res://data/statuses")
	for id: StringName in index.get_ids(&"statuses"):
		statuses[id] = index.get_entry(&"statuses", id)
	index.load_dir(&"cards", "res://data/cards")
	for id: StringName in index.get_ids(&"cards"):
		cards_db[id] = index.get_entry(&"cards", id)


func _mk_effect(effect_type: EffectData.EffectType, amount: int, status_id: StringName = &"",
		card_id: StringName = &"", params: Dictionary = {}) -> EffectData:
	var effect := EffectData.new()
	effect.effect_type = effect_type
	effect.amount = amount
	effect.status_id = status_id
	effect.card_id = card_id
	effect.params = params
	return effect


func _mk_card(id: StringName, effects: Array[EffectData],
		target_type: CardData.TargetType = CardData.TargetType.SINGLE_ENEMY, cost: int = 1) -> CardInstance:
	var data := CardData.new()
	data.id = id
	data.display_name = String(id)
	data.cost = cost
	data.target_type = target_type
	data.effects = effects
	return CardInstance.new(data)


func _mk_engine(enemy_hp: int = 40, deck: Array[CardInstance] = []) -> BattleEngine:
	if deck.is_empty():
		for i in 10:
			deck.append(_mk_card(&"c_pad", [] as Array[EffectData], CardData.TargetType.NONE))
	var enemy_data := EnemyData.new()
	enemy_data.id = &"en_dummy"
	enemy_data.min_hp = enemy_hp
	enemy_data.max_hp = enemy_hp
	var move := EnemyMoveData.new()
	move.id = &"mv_hit"
	move.effects = [_mk_effect(EffectData.EffectType.DEAL_DAMAGE, 5)] as Array[EffectData]
	enemy_data.moves = [move] as Array[EnemyMoveData]
	var pattern := AIPatternData.new()
	pattern.pattern_type = AIPatternData.PatternType.FIXED_SEQUENCE
	pattern.sequence = [&"mv_hit"] as Array[StringName]
	enemy_data.ai_pattern = pattern
	var engine := BattleEngine.new(config, rng)
	engine.setup(PlayerCombatant.new(70, 70),
		[EnemyInstance.new(enemy_data, rng)] as Array[EnemyInstance], deck, statuses, cards_db)
	return engine


# ── 피해 계산 파이프라인 ─────────────────────────────────────

func test_pipeline_strength_flat() -> void:
	var attacker := PlayerCombatant.new(70, 70)
	var target := PlayerCombatant.new(70, 70)
	attacker.apply_status(statuses[&"st_might"], 3)
	assert_eq(DamageCalculator.attack_damage(attacker, target, 6), 9, "힘 3 → +3")


func test_pipeline_weak_and_expose_multipliers() -> void:
	var attacker := PlayerCombatant.new(70, 70)
	var target := PlayerCombatant.new(70, 70)
	attacker.apply_status(statuses[&"st_sap"], 1)
	assert_eq(DamageCalculator.attack_damage(attacker, target, 8), 6, "무기력 ×0.75 (8→6)")
	target.apply_status(statuses[&"st_expose"], 1)
	assert_eq(DamageCalculator.attack_damage(attacker, target, 8), 9, "무기력+노출 8×0.75×1.5=9")


func test_pipeline_combined_order_and_floor() -> void:
	var attacker := PlayerCombatant.new(70, 70)
	var target := PlayerCombatant.new(70, 70)
	attacker.apply_status(statuses[&"st_might"], 3)
	attacker.apply_status(statuses[&"st_sap"], 1)
	target.apply_status(statuses[&"st_expose"], 1)
	# (6+3) × 0.75 × 1.5 = 10.125 → 내림 10
	assert_eq(DamageCalculator.attack_damage(attacker, target, 6), 10, "파이프라인 순서+내림")
	assert_eq(DamageCalculator.attack_damage(attacker, target, 0), 3, "(0+3)×0.75×1.5=3.375→3")


func test_pipeline_relic_modifiers_last() -> void:
	var attacker := PlayerCombatant.new(70, 70)
	var target := PlayerCombatant.new(70, 70)
	attacker.apply_status(statuses[&"st_sap"], 1)
	var relics: Array[Dictionary] = [{"attack_damage_flat": 2}]
	# 8×0.75=6 → 유물 +2 = 8 (유물 보정은 배율 뒤)
	assert_eq(DamageCalculator.attack_damage(attacker, target, 8, relics), 8)
	relics = [{"damage_dealt_mult": 2.0}]
	assert_eq(DamageCalculator.attack_damage(attacker, target, 8, relics), 12, "8×0.75×2")


func test_pipeline_block_gain() -> void:
	var owner := PlayerCombatant.new(70, 70)
	owner.apply_status(statuses[&"st_agility"], 2)
	assert_eq(DamageCalculator.block_gain(owner, 5), 7, "민첩 2 → +2")
	assert_eq(DamageCalculator.block_gain(owner, 5, [{"block_gain_mult": 2.0}] as Array[Dictionary]), 14)
	assert_eq(DamageCalculator.block_gain(owner, -3), 0, "음수 방지")


func test_engine_damage_uses_pipeline_and_block() -> void:
	var atk := _mk_card(&"c_atk", [_mk_effect(EffectData.EffectType.DEAL_DAMAGE, 6)] as Array[EffectData])
	var deck: Array[CardInstance] = [atk]
	for i in 6:
		deck.append(_mk_card(&"c_pad", [] as Array[EffectData], CardData.TargetType.NONE))
	var engine := _mk_engine(40, deck)
	engine.start_battle()
	engine.player.apply_status(statuses[&"st_might"], 2)
	var enemy: EnemyInstance = engine.enemies[0]
	enemy.gain_block(3)
	var card_in_hand: CardInstance = null
	for card: CardInstance in engine.piles.hand:
		if card.data.id == &"c_atk":
			card_in_hand = card
	if card_in_hand == null:
		card_in_hand = atk
		engine.piles.hand.append(atk)
	engine.play_card(card_in_hand, enemy)
	# 6+2=8 피해, 방어 3 흡수 → 체력 -5
	assert_eq(enemy.hp, 35, "파이프라인+방어도 조합")
	assert_eq(enemy.block, 0)


func test_intent_preview_reflects_debuff() -> void:
	var engine := _mk_engine()
	engine.start_battle()
	var enemy: EnemyInstance = engine.enemies[0]
	assert_eq(engine.get_intent_preview(enemy), 5, "기본 의도 수치")
	enemy.apply_status(statuses[&"st_sap"], 1)
	assert_eq(engine.get_intent_preview(enemy), 3, "무기력 반영 5×0.75=3.75→3")


# ── DoD: 효과 조합 카드 ──────────────────────────────────────

func test_combo_card_damage_draw_status() -> void:
	var combo := _mk_card(&"c_combo", [
		_mk_effect(EffectData.EffectType.DEAL_DAMAGE, 4),
		_mk_effect(EffectData.EffectType.DRAW_CARDS, 2),
		_mk_effect(EffectData.EffectType.APPLY_STATUS, 2, &"st_sap"),
		_mk_effect(EffectData.EffectType.GAIN_ENERGY, 1),
	] as Array[EffectData])
	var deck: Array[CardInstance] = [combo]
	for i in 9:
		deck.append(_mk_card(&"c_pad", [] as Array[EffectData], CardData.TargetType.NONE))
	var engine := _mk_engine(40, deck)
	engine.start_battle()
	if not engine.piles.hand.has(combo):
		engine.piles.hand.append(combo)
	var enemy: EnemyInstance = engine.enemies[0]
	var hand_before: int = engine.piles.hand.size()
	engine.play_card(combo, enemy)
	assert_eq(enemy.hp, 36, "복합: 피해 4")
	assert_eq(enemy.get_status_stacks(&"st_sap"), 2, "복합: 상태 부여")
	assert_eq(engine.player.energy, 3, "복합: 비용 1 - 에너지 획득 1 = 3 유지")
	assert_eq(engine.piles.hand.size(), hand_before - 1 + 2, "복합: 2장 드로우, 사용 카드 제거")


# ── 잔여 효과들 ──────────────────────────────────────────────

func test_exhaust_and_discard_effects() -> void:
	var ex_card := _mk_card(&"c_ex", [_mk_effect(EffectData.EffectType.EXHAUST_CARD, 1)] as Array[EffectData],
		CardData.TargetType.NONE)
	var dc_card := _mk_card(&"c_dc", [_mk_effect(EffectData.EffectType.DISCARD_CARD, 2)] as Array[EffectData],
		CardData.TargetType.NONE)
	var engine := _mk_engine()
	engine.start_battle()
	engine.piles.hand.append(ex_card)
	engine.piles.hand.append(dc_card)
	var hand_before: int = engine.piles.hand.size()
	engine.play_card(ex_card)
	assert_eq(engine.piles.exhaust_pile.size(), 1, "무작위 1장 소멸")
	assert_eq(engine.piles.hand.size(), hand_before - 2, "소멸 1 + 사용 카드 1")
	if not engine.piles.hand.has(dc_card):
		engine.piles.hand.append(dc_card)
	var hand_before_discard: int = engine.piles.hand.size()
	engine.play_card(dc_card)
	assert_eq(engine.piles.hand.size(), hand_before_discard - 3, "버림 2 + 사용 카드 1")


func test_add_temp_card_and_duplicate() -> void:
	var summon := _mk_card(&"c_add", [_mk_effect(EffectData.EffectType.ADD_TEMP_CARD, 2, &"", &"atk_strike_basic")] as Array[EffectData],
		CardData.TargetType.NONE)
	var engine := _mk_engine()
	engine.start_battle()
	engine.piles.hand.append(summon)
	var hand_before: int = engine.piles.hand.size()
	engine.play_card(summon)
	assert_eq(engine.piles.hand.size(), hand_before - 1 + 2, "임시 카드 2장 손패 추가")
	var added: int = 0
	for card: CardInstance in engine.piles.hand:
		if card.base_data.id == &"atk_strike_basic":
			added += 1
	assert_eq(added, 2)

	var dup := _mk_card(&"c_dup", [_mk_effect(EffectData.EffectType.DUPLICATE_CARD, 1)] as Array[EffectData],
		CardData.TargetType.NONE)
	engine.piles.hand.append(dup)
	var discard_before: int = engine.piles.discard_pile.size()
	engine.play_card(dup)
	# 복제본 + 사용한 카드 자신 = 버림 +2
	assert_eq(engine.piles.discard_pile.size(), discard_before + 2, "복제본은 버림 더미로")


func test_upgrade_and_transform_effects() -> void:
	var strike := CardInstance.new(cards_db[&"atk_strike_basic"])
	var up_card := _mk_card(&"c_up", [_mk_effect(EffectData.EffectType.UPGRADE_CARD, 1)] as Array[EffectData],
		CardData.TargetType.NONE)
	var engine := _mk_engine()
	engine.start_battle()
	# 손패를 비우고 통제된 구성으로
	engine.piles.hand.clear()
	engine.piles.hand.append(strike)
	engine.piles.hand.append(up_card)
	engine.play_card(up_card)
	assert_true(strike.is_upgraded, "손패 유일 강화 후보가 강화됨")

	var transform := _mk_card(&"c_tr", [_mk_effect(EffectData.EffectType.TRANSFORM_CARD, 1, &"", &"def_guard_basic")] as Array[EffectData],
		CardData.TargetType.NONE)
	engine.piles.hand.append(transform)
	engine.play_card(transform)
	assert_eq(engine.piles.hand.size(), 1, "변환 후 손패 1장")
	assert_eq(engine.piles.hand[0].base_data.id, &"def_guard_basic", "지정 카드로 변환")


func test_modify_strength_dexterity_and_gold() -> void:
	var buff := _mk_card(&"c_buff", [
		_mk_effect(EffectData.EffectType.MODIFY_STRENGTH, 2),
		_mk_effect(EffectData.EffectType.MODIFY_DEXTERITY, 1),
		_mk_effect(EffectData.EffectType.GAIN_GOLD, 30),
	] as Array[EffectData], CardData.TargetType.SELF)
	var engine := _mk_engine()
	engine.run_state = RunState.new(&"ch_test", 70, 10, 1)
	engine.start_battle()
	engine.piles.hand.append(buff)
	engine.play_card(buff)
	assert_eq(engine.player.get_status_stacks(&"st_might"), 2, "힘 위임 부여")
	assert_eq(engine.player.get_status_stacks(&"st_agility"), 1, "민첩 위임 부여")
	assert_eq(engine.run_state.gold, 40, "런 골드 +30")


# ── TriggerTiming 훅 ────────────────────────────────────────

func test_trigger_hub_card_played_hooks_order() -> void:
	var engine := _mk_engine()
	var log: Array[String] = []
	engine.trigger_hub.subscribe(TriggerTiming.Timing.BEFORE_CARD_PLAYED,
		func(_p: Dictionary) -> void: log.append("before"))
	engine.trigger_hub.subscribe(TriggerTiming.Timing.AFTER_CARD_PLAYED,
		func(_p: Dictionary) -> void: log.append("after"))
	engine.start_battle()
	engine.play_card(engine.piles.hand[0])
	assert_eq(log, ["before", "after"] as Array[String], "카드 사용 전후 훅 순서")


func test_trigger_hub_battle_and_turn_hooks() -> void:
	var engine := _mk_engine(10)
	var counts: Dictionary = {"battle_start": 0, "turn_start": 0, "turn_end": 0, "drawn": 0, "won": 0, "killed": 0}
	engine.trigger_hub.subscribe(TriggerTiming.Timing.ON_BATTLE_START,
		func(_p: Dictionary) -> void: counts["battle_start"] += 1)
	engine.trigger_hub.subscribe(TriggerTiming.Timing.ON_TURN_START,
		func(_p: Dictionary) -> void: counts["turn_start"] += 1)
	engine.trigger_hub.subscribe(TriggerTiming.Timing.ON_TURN_END,
		func(_p: Dictionary) -> void: counts["turn_end"] += 1)
	engine.trigger_hub.subscribe(TriggerTiming.Timing.ON_CARD_DRAWN,
		func(_p: Dictionary) -> void: counts["drawn"] += 1)
	engine.trigger_hub.subscribe(TriggerTiming.Timing.ON_BATTLE_WON,
		func(_p: Dictionary) -> void: counts["won"] += 1)
	engine.trigger_hub.subscribe(TriggerTiming.Timing.ON_ENEMY_KILLED,
		func(_p: Dictionary) -> void: counts["killed"] += 1)
	engine.start_battle()
	assert_eq(counts["battle_start"], 1)
	assert_eq(counts["turn_start"], 1)
	assert_eq(counts["drawn"], 5, "5장 드로우 훅")
	engine.end_player_turn()
	assert_eq(counts["turn_end"], 1)
	assert_eq(counts["turn_start"], 2)
	# 10체력 적을 즉사시켜 승리 훅 확인
	var killer := _mk_card(&"c_kill", [_mk_effect(EffectData.EffectType.DEAL_DAMAGE, 99)] as Array[EffectData])
	engine.piles.hand.append(killer)
	engine.play_card(killer, engine.enemies[0])
	assert_eq(counts["killed"], 1)
	assert_eq(counts["won"], 1)


func test_trigger_hub_exhaust_and_unsubscribe() -> void:
	var engine := _mk_engine()
	var count: Array = [0]
	var listener: Callable = func(_p: Dictionary) -> void: count[0] += 1
	engine.trigger_hub.subscribe(TriggerTiming.Timing.ON_CARD_EXHAUSTED, listener)
	engine.start_battle()
	var ex := _mk_card(&"c_e", [] as Array[EffectData], CardData.TargetType.NONE)
	ex.data.exhaust = true
	engine.piles.hand.append(ex)
	engine.play_card(ex)
	assert_eq(count[0], 1, "exhaust 속성 사용 훅")
	engine.trigger_hub.unsubscribe(TriggerTiming.Timing.ON_CARD_EXHAUSTED, listener)
	var ex2 := _mk_card(&"c_e2", [] as Array[EffectData], CardData.TargetType.NONE)
	ex2.data.exhaust = true
	engine.piles.hand.append(ex2)
	engine.play_card(ex2)
	assert_eq(count[0], 1, "구독 해제 후 미발화")
