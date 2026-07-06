extends AscentTestCase
## 15단계 DoD: 디버그 도구(BattleEngine debug_* + DebugPanel 액션) + 시드 재현 재료.

var config: BattleConfig
var statuses: Dictionary = {}


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func before_each() -> void:
	config = load("res://data/balance/battle_config.tres")
	statuses.clear()
	var idx := ContentIndex.new()
	idx.load_dir(&"statuses", "res://data/statuses")
	for id: StringName in idx.get_ids(&"statuses"):
		statuses[id] = idx.get_entry(&"statuses", id)


func _mk_engine(enemy_hp: int = 40) -> BattleEngine:
	var deck: Array[CardInstance] = []
	for i in 8:
		var d := CardData.new()
		d.id = &"c"
		d.target_type = CardData.TargetType.NONE
		deck.append(CardInstance.new(d))
	var ed := EnemyData.new()
	ed.id = &"e"
	ed.min_hp = enemy_hp
	ed.max_hp = enemy_hp
	var mv := EnemyMoveData.new()
	mv.id = &"m"
	var eff := EffectData.new()
	eff.effect_type = EffectData.EffectType.DEAL_DAMAGE
	eff.amount = 3
	mv.effects = [eff] as Array[EffectData]
	ed.moves = [mv] as Array[EnemyMoveData]
	var pat := AIPatternData.new()
	pat.pattern_type = AIPatternData.PatternType.FIXED_SEQUENCE
	pat.sequence = [&"m"] as Array[StringName]
	ed.ai_pattern = pat
	var engine := BattleEngine.new(config, RNGService.new(1))
	engine.setup(PlayerCombatant.new(70, 40), [EnemyInstance.new(ed, engine.rng)] as Array[EnemyInstance], deck, statuses)
	return engine


# ── BattleEngine 디버그 헬퍼 ─────────────────────────────────

func test_debug_set_energy_and_heal() -> void:
	var engine := _mk_engine()
	engine.start_battle()
	engine.debug_set_energy(9)
	assert_eq(engine.player.energy, 9)
	engine.debug_heal_full()
	assert_eq(engine.player.hp, engine.player.max_hp)


func test_debug_set_enemy_hp() -> void:
	var engine := _mk_engine()
	engine.start_battle()
	var enemy: EnemyInstance = engine.enemies[0]
	engine.debug_set_enemy_hp(enemy, 1)
	assert_eq(enemy.hp, 1, "적 체력 1로")
	assert_eq(engine.state, BattleEngine.State.PLAYER_TURN, "생존 중")


func test_debug_win() -> void:
	var engine := _mk_engine()
	var won: Array = []
	engine.battle_won.connect(func() -> void: won.append(true))
	engine.start_battle()
	engine.debug_win()
	assert_eq(engine.state, BattleEngine.State.WON, "즉시 승리")
	assert_eq(won.size(), 1)


# ── DebugPanel 액션 (입력 없이 직접 호출) ────────────────────

func test_debug_panel_run_actions() -> void:
	var rm: Node = _tree().root.get_node("RunManager")
	var db: Node = _tree().root.get_node("Database")
	var run: RunState = rm.start_run_from_character(db.get_entry(&"characters", &"ch_novice_gladiator"), 42)
	run.gold = 0
	var deck_before: int = run.deck.size()

	var panel: Node = load("res://scenes/debug/DebugPanel.tscn").instantiate()
	_tree().root.add_child(panel)
	# 액션 메서드 직접 검증 (F1/버튼 없이)
	panel.call("_add_card", &"atk_cleave_all")
	assert_eq(run.deck.size(), deck_before + 1, "카드 추가")
	assert_eq((run.deck[run.deck.size() - 1] as CardInstance).base_data.id, &"atk_cleave_all")

	var relics_before: int = run.relics.size()
	panel.call("_add_relic", &"rl_honed_edge")
	assert_eq(run.relics.size(), relics_before + 1, "유물 추가")

	panel.free()
	rm.run_state = null
	rm.relic_manager = null


func test_debug_panel_gated_on_debug_build() -> void:
	# GameManager.debug_enabled 로 게이트됨 (헤드리스 테스트는 디버그 빌드)
	var gm: Node = _tree().root.get_node("GameManager")
	assert_true(gm.debug_enabled, "테스트는 디버그 빌드로 실행")


func test_seed_is_accessible_for_reproduction() -> void:
	# 시드 고정 재현 플레이의 핵심: run_seed 노출 + 동일 시드 동일 맵
	var rm: Node = _tree().root.get_node("RunManager")
	var db: Node = _tree().root.get_node("Database")
	var run: RunState = rm.start_run_from_character(db.get_entry(&"characters", &"ch_novice_gladiator"), 777)
	assert_eq(run.run_seed, 777, "지정 시드 노출")
	var cfg: MapConfig = load("res://data/balance/map_config.tres")
	var m1: GameMap = MapGenerator.generate(MapGenerator.derive_map_seed(777, 1), cfg)
	var m2: GameMap = MapGenerator.generate(MapGenerator.derive_map_seed(777, 1), cfg)
	assert_eq(m1.node_count(), m2.node_count(), "동일 시드 동일 맵 (재현)")
	rm.run_state = null
	rm.relic_manager = null
