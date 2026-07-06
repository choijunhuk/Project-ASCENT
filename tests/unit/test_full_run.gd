extends AscentTestCase
## 16단계 DoD: 확장 콘텐츠로 1층(Act 1) 런이 완주 가능한지 통합 시뮬레이션.
## 맵을 따라 모든 전투를 자동 정책으로 치르고, 보스까지 도달·처치하는지 확인한다.

func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _db() -> Node:
	return _tree().root.get_node("Database")


func _rm() -> Node:
	return _tree().root.get_node("RunManager")


func before_each() -> void:
	_rm().run_state = null
	_rm().relic_manager = null


## 한 전투를 자동 정책으로 시뮬레이션 (BattleFactory + 자동 플레이). 승리 시 true.
func _sim_battle(run: RunState, enemy_ids: Array, battle_type: StringName) -> bool:
	var config: BattleConfig = _db().get_entry(&"balance", &"battle_config") as BattleConfig
	var engine: BattleEngine = BattleFactory.build(_db(), config,
		{"enemy_ids": enemy_ids, "battle_type": battle_type}, run)
	if _rm().relic_manager != null:
		_rm().relic_manager.attach_to_battle(engine)
	engine.start_battle()

	var safety: int = 0
	while engine.state == BattleEngine.State.PLAYER_TURN and safety < 300:
		safety += 1
		var acted: bool = false
		for card: CardInstance in engine.piles.hand.duplicate():
			if engine.state != BattleEngine.State.PLAYER_TURN:
				break
			if not engine.piles.hand.has(card):
				continue
			if not _affordable(engine, card):
				continue
			var target: Combatant = _pick_target(engine, card)
			if card.data.target_type == CardData.TargetType.SINGLE_ENEMY and target == null:
				continue
			if engine.play_card(card, target):
				acted = true
		if engine.state == BattleEngine.State.PLAYER_TURN:
			engine.end_player_turn()
		if not acted and engine.turn_number > 40:
			break
	# 전투 결과를 런에 반영
	if engine.state == BattleEngine.State.WON:
		run.current_hp = engine.player.hp
		return true
	if engine.state == BattleEngine.State.LOST:
		run.current_hp = 0
	return false


func _affordable(engine: BattleEngine, card: CardInstance) -> bool:
	if card.is_x_cost():
		return engine.player.energy > 0
	return engine.player.energy >= card.get_cost()


func _pick_target(engine: BattleEngine, card: CardInstance) -> Combatant:
	if card.data.target_type == CardData.TargetType.SINGLE_ENEMY:
		var alive: Array[Combatant] = engine.alive_enemies()
		return alive[0] if not alive.is_empty() else null
	return null


func _pick_enemy(want_elite: bool, want_boss: bool, act: int = 1) -> Array:
	var pool: Array = []
	for res: Resource in _db().get_all(&"enemies"):
		var e := res as EnemyData
		if not e.appears_in_act(act):
			continue
		if want_boss and e.is_boss:
			pool.append(e.id)
		elif want_elite and e.is_elite:
			pool.append(e.id)
		elif not want_boss and not want_elite and not e.is_boss and not e.is_elite:
			pool.append(e.id)
	return pool


func test_act1_run_completes() -> void:
	var run: RunState = _rm().start_run_from_character(
		_db().get_entry(&"characters", &"ch_novice_gladiator"), 4242)
	var cfg: MapConfig = _db().get_entry(&"balance", &"map_config") as MapConfig
	run.map_data = MapGenerator.generate(MapGenerator.derive_map_seed(run.run_seed, run.act), cfg)
	var map := run.map_data as GameMap

	# 맵을 따라 진행 (탐욕적으로 next 첫 노드 선택). 전투 노드만 시뮬.
	var normal_pool: Array = _pick_enemy(false, false, 1)
	var elite_pool: Array = _pick_enemy(true, false, 1)
	var boss_pool: Array = _pick_enemy(false, true, 1)
	assert_gt(normal_pool.size(), 0, "일반 적 풀")
	assert_gt(elite_pool.size(), 0, "엘리트 풀")
	assert_gt(boss_pool.size(), 0, "보스 풀")

	var current: int = -1
	var battles: int = 0
	var steps: int = 0
	while steps < 40:
		steps += 1
		var options: Array[int] = map.selectable_from(current)
		if options.is_empty():
			break
		var node: MapNode = map.get_node(options[0])
		current = node.id
		run.visit_node(node.id)
		var won: bool = true
		match node.type:
			&"battle":
				won = _sim_battle(run, [run.rng.pick(RNGService.STREAM_MAP, normal_pool)], &"normal")
				battles += 1
			&"elite":
				won = _sim_battle(run, [run.rng.pick(RNGService.STREAM_MAP, elite_pool)], &"elite")
				battles += 1
			&"boss":
				won = _sim_battle(run, [run.rng.pick(RNGService.STREAM_MAP, boss_pool)], &"boss")
				battles += 1
			&"rest":
				run.heal(int(run.max_hp * 0.3))
			# event/shop 은 스킵(자원만 소비 안 함)
		assert_true(won, "전투 패배 — 밸런스 붕괴 (노드 %d, 타입 %s, 체력 %d)" % [node.id, node.type, run.current_hp])
		if not won:
			break
		if node.type == &"boss":
			break

	assert_eq(map.get_node(current).type, &"boss", "보스 노드까지 도달·처치")
	assert_gt(battles, 3, "여러 전투를 거침 (실제 %d)" % battles)
	assert_true(run.current_hp > 0, "생존 완주 (체력 %d)" % run.current_hp)
	_rm().run_state = null
	_rm().relic_manager = null
