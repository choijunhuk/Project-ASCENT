extends AscentTestCase
## 13단계 DoD: RelicManager 타이밍별 발동 + 카운터/once + 수치 보정형 등록.

var config: BattleConfig
var statuses: Dictionary = {}
var cards_db: Dictionary = {}
var relics_index: ContentIndex


func before_each() -> void:
	config = load("res://data/balance/battle_config.tres")
	statuses.clear()
	cards_db.clear()
	var idx := ContentIndex.new()
	idx.load_dir(&"statuses", "res://data/statuses")
	for id: StringName in idx.get_ids(&"statuses"):
		statuses[id] = idx.get_entry(&"statuses", id)
	idx.load_dir(&"cards", "res://data/cards")
	for id: StringName in idx.get_ids(&"cards"):
		cards_db[id] = idx.get_entry(&"cards", id)
	relics_index = ContentIndex.new()
	relics_index.load_dir(&"relics", "res://data/relics")


func _relic(id: StringName) -> RelicData:
	return relics_index.get_entry(&"relics", id) as RelicData


# 유물 목록을 가진 런 + 그 유물이 붙은 전투를 구성
func _battle_with_relics(relic_ids: Array, enemy_hp: int = 40) -> Dictionary:
	var run := RunState.new(&"ch", 70, 50, 99)
	run.current_hp = 40
	for rid: StringName in relic_ids:
		run.relics.append(RelicInstance.new(_relic(rid)))

	var deck: Array[CardInstance] = []
	for i in 10:
		var d := CardData.new()
		d.id = &"c_atk"
		d.display_name = "타격"
		d.cost = 1
		d.target_type = CardData.TargetType.SINGLE_ENEMY
		var eff := EffectData.new()
		eff.effect_type = EffectData.EffectType.DEAL_DAMAGE
		eff.amount = 6
		d.effects = [eff] as Array[EffectData]
		deck.append(CardInstance.new(d))

	var enemy_data := EnemyData.new()
	enemy_data.id = &"en_d"
	enemy_data.min_hp = enemy_hp
	enemy_data.max_hp = enemy_hp
	var move := EnemyMoveData.new()
	move.id = &"mv"
	var meff := EffectData.new()
	meff.effect_type = EffectData.EffectType.DEAL_DAMAGE
	meff.amount = 4
	move.effects = [meff] as Array[EffectData]
	enemy_data.moves = [move] as Array[EnemyMoveData]
	var pattern := AIPatternData.new()
	pattern.pattern_type = AIPatternData.PatternType.FIXED_SEQUENCE
	pattern.sequence = [&"mv"] as Array[StringName]
	enemy_data.ai_pattern = pattern

	var engine := BattleEngine.new(config, run.rng)
	engine.run_state = run
	var enemy := EnemyInstance.new(enemy_data, run.rng)
	engine.setup(PlayerCombatant.new(70, 40), [enemy] as Array[EnemyInstance], deck, statuses, cards_db)
	var manager := RelicManager.new(run)
	manager.attach_to_battle(engine)
	return {"run": run, "engine": engine, "manager": manager, "enemy": enemy}


# ── 타이밍별 발동 ────────────────────────────────────────────

func test_battle_start_relic() -> void:
	var ctx: Dictionary = _battle_with_relics([&"rl_whetstone_old"])
	ctx["engine"].start_battle()
	assert_eq(ctx["engine"].player.get_status_stacks(&"st_might"), 1, "전투 시작 시 완력 +1")


func test_turn_start_block_relic() -> void:
	var ctx: Dictionary = _battle_with_relics([&"rl_stone_carapace"])
	var engine: BattleEngine = ctx["engine"]
	engine.start_battle()
	assert_eq(engine.player.block, 3, "턴 시작 방어도 +3")
	# 다음 턴에도 발동 (방어도 초기화 후 +3)
	engine.end_player_turn()
	assert_eq(engine.player.block, 3, "매 턴 발동")


func test_once_per_battle_relic() -> void:
	var ctx: Dictionary = _battle_with_relics([&"rl_war_horn"])
	var engine: BattleEngine = ctx["engine"]
	engine.start_battle()
	assert_eq(engine.player.energy, 4, "첫 턴 에너지 3+1")
	engine.end_player_turn()
	assert_eq(engine.player.energy, 3, "둘째 턴은 발동 안 함(once_per_battle)")


func test_counter_relic() -> void:
	var ctx: Dictionary = _battle_with_relics([&"rl_battle_drum"], 200)  # 안 죽는 적
	var engine: BattleEngine = ctx["engine"]
	engine.start_battle()
	# 6장 사용마다 에너지 +1. 5장까진 무발동, 6장째 발동
	for i in 5:
		engine.player.energy = 3  # 매번 리셋해 사용 가능하게
		engine.play_card(engine.piles.hand[0], engine.enemies[0])
	engine.player.energy = 0
	engine.play_card(_add_hand_card(engine), engine.enemies[0])  # 6장째
	assert_eq(engine.player.energy, 1, "6장째에 에너지 +1")


func _add_hand_card(engine: BattleEngine) -> CardInstance:
	# 손패 보충 (드로우 없이 통제)
	if engine.piles.hand.is_empty():
		engine.draw_cards(1)
	engine.player.energy = 1
	return engine.piles.hand[0]


func test_enemy_killed_heal_relic() -> void:
	var ctx: Dictionary = _battle_with_relics([&"rl_crimson_pendant"], 6)  # 6피해 1방에 처치
	var engine: BattleEngine = ctx["engine"]
	engine.start_battle()
	var hp_before: int = engine.player.hp
	engine.play_card(engine.piles.hand[0], engine.enemies[0])  # 적 처치
	assert_eq(engine.state, BattleEngine.State.WON)
	assert_eq(engine.player.hp, hp_before + 2, "적 처치 시 체력 +2")


func test_battle_won_gold_relic() -> void:
	var ctx: Dictionary = _battle_with_relics([&"rl_lucky_coin"], 6)
	var engine: BattleEngine = ctx["engine"]
	var run: RunState = ctx["run"]
	var gold_before: int = run.gold
	engine.start_battle()
	engine.play_card(engine.piles.hand[0], engine.enemies[0])
	assert_eq(engine.state, BattleEngine.State.WON)
	assert_eq(run.gold, gold_before + 10, "승리 시 골드 +10")


func test_battle_won_heal_relic() -> void:
	var ctx: Dictionary = _battle_with_relics([&"rl_traveler_flask"], 6)
	var engine: BattleEngine = ctx["engine"]
	var hp_before: int = engine.player.hp
	engine.start_battle()
	engine.play_card(engine.piles.hand[0], engine.enemies[0])
	assert_eq(engine.player.hp, hp_before + 3, "승리 시 체력 +3")


# ── 수치 보정형 유물 ─────────────────────────────────────────

func test_numeric_modifier_relic() -> void:
	var ctx: Dictionary = _battle_with_relics([&"rl_honed_edge"])
	var engine: BattleEngine = ctx["engine"]
	engine.start_battle()
	assert_eq(engine.relic_modifiers.size(), 1, "수치 보정 등록")
	var enemy: EnemyInstance = engine.enemies[0]
	var hp_before: int = enemy.hp
	engine.play_card(engine.piles.hand[0], enemy)  # 6 + 2 = 8 피해
	assert_eq(enemy.hp, hp_before - 8, "공격 피해 +2 반영")


# ── 획득 순서 발동 ───────────────────────────────────────────

func test_relics_fire_in_acquisition_order() -> void:
	var ctx: Dictionary = _battle_with_relics([&"rl_whetstone_old", &"rl_war_horn"])
	var order: Array[StringName] = []
	var cb: Callable = func(id: StringName) -> void: order.append(id)
	EventBus.relic_triggered.connect(cb)
	ctx["engine"].start_battle()  # whetstone(전투시작) + war_horn(턴시작) 발동
	EventBus.relic_triggered.disconnect(cb)
	assert_true(order.has(&"rl_whetstone_old"), "숫돌 발동")
	assert_true(order.has(&"rl_war_horn"), "뿔피리 발동")
	# 전투 시작(whetstone)이 첫 턴 시작(war_horn)보다 먼저 발화한다
	assert_true(order.find(&"rl_whetstone_old") < order.find(&"rl_war_horn"), "타이밍 순서")


# ── 데이터 로드 ──────────────────────────────────────────────

func test_all_relics_load() -> void:
	assert_eq(relics_index.count(&"relics"), 17, "유물 17종")
	for rid: StringName in [&"rl_whetstone_old", &"rl_traveler_flask", &"rl_battle_drum",
			&"rl_honed_edge", &"rl_stone_carapace", &"rl_crimson_pendant", &"rl_war_horn", &"rl_lucky_coin"]:
		assert_not_null(_relic(rid), "유물 없음: %s" % rid)
