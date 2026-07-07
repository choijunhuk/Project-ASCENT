extends SceneTree
## 밸런스 시뮬레이터 (포스트-데모 튜닝).
## 각 캐릭터로 여러 시드의 4층 런을 자동 정책 + 보상 성장 모델로 완주 시도.
## 층/전체 완주율을 집계해 밸런스 튜닝의 정량 신호로 쓴다.
##
## 실행: godot --headless --path . --script res://tools/balance_sim.gd
## 자동 정책은 최적이 아니므로 수치는 "상대 신호"로 해석한다.

const SEEDS: Array = [11, 202, 3003, 44004, 55, 707, 8080, 919, 1234, 6789,
	2468, 13579, 314, 2718, 1618, 42, 9001, 555, 77777, 100]
const ACTS: Array = [1, 2, 3, 4]


func _db() -> Node:
	return root.get_node("Database")


func _rm() -> Node:
	return root.get_node("RunManager")


func _initialize() -> void:
	print("=== 밸런스 시뮬 (%d시드 × 4층) ===" % SEEDS.size())
	var characters: Array = ["ch_novice_gladiator", "ch_bulwark_warden", "ch_venom_agent",
		"ch_flame_duelist", "ch_blood_berserker"]
	for cid: String in characters:
		var full_wins: int = 0
		var act_clears: Array = [0, 0, 0, 0]  # 각 층 클리어 수
		var hp_end: Array = []
		for seed: int in SEEDS:
			var res: Dictionary = _run_once(StringName(cid), seed)
			for a: int in res["cleared_acts"]:
				act_clears[a - 1] += 1
			if res["won"]:
				full_wins += 1
				hp_end.append(res["hp"])
		var avg_hp: float = 0.0
		if not hp_end.is_empty():
			for h: int in hp_end:
				avg_hp += h
			avg_hp /= hp_end.size()
		print("%s: 전체완주 %d/%d (%.0f%%) | 층 클리어 1:%d 2:%d 3:%d 4:%d | 완주시 평균체력 %.0f" % [
			cid, full_wins, SEEDS.size(), 100.0 * full_wins / SEEDS.size(),
			act_clears[0], act_clears[1], act_clears[2], act_clears[3], avg_hp])
	quit(0)


## 한 번의 4층 런. {won, hp, cleared_acts:[...]} 반환.
func _run_once(cid: StringName, seed: int) -> Dictionary:
	_rm().run_state = null
	_rm().relic_manager = null
	var character: CharacterData = _db().get_entry(&"characters", cid) as CharacterData
	var run: RunState = _rm().start_run_from_character(character, seed)
	var map_cfg: MapConfig = _db().get_entry(&"balance", &"map_config") as MapConfig
	var cleared: Array = []
	for act: int in ACTS:
		run.act = act
		run.map_data = MapGenerator.generate(
			MapGenerator.derive_map_seed(run.run_seed, act), map_cfg, act)
		if not _run_act(run, act):
			return {"won": false, "hp": 0, "cleared_acts": cleared}
		cleared.append(act)
	return {"won": true, "hp": run.current_hp, "cleared_acts": cleared}


## 한 막을 탐욕적 경로로 완주 시도. 보스 처치 시 true.
func _run_act(run: RunState, act: int) -> bool:
	var map := run.map_data as GameMap
	var np: Array = _pool(false, false, act)
	var ep: Array = _pool(true, false, act)
	var bp: Array = _pool(false, true, act)
	var cur: int = -1
	var steps: int = 0
	while steps < 40:
		steps += 1
		var opts: Array[int] = map.selectable_from(cur)
		if opts.is_empty():
			break
		var node: MapNode = map.get_node(_choose_node(map, opts))
		cur = node.id
		run.visit_node(node.id)
		match node.type:
			&"battle":
				if not _fight(run, [run.rng.pick(RNGService.STREAM_MAP, np)], &"normal"):
					return false
			&"elite":
				if not _fight(run, [run.rng.pick(RNGService.STREAM_MAP, ep)], &"elite"):
					return false
			&"boss":
				if not _fight(run, [run.rng.pick(RNGService.STREAM_MAP, bp)], &"boss"):
					return false
				return true
			&"rest":
				run.heal(int(run.max_hp * 0.3))
			# event/shop 은 스킵(자원 소비 없음 — 보수적)
	return false


## 경로 선택 휴리스틱: 체력이 낮으면 휴식 > 상점 > 이벤트 > 전투 순 선호.
func _choose_node(map: GameMap, opts: Array[int]) -> int:
	var low_hp: bool = _rm().run_state.current_hp < _rm().run_state.max_hp * 0.5
	var priority: Array = ["rest", "shop", "event"] if low_hp else ["event", "shop"]
	for want: String in priority:
		for id: int in opts:
			if map.get_node(id).type == StringName(want):
				return id
	return opts[0]


## 전투 시뮬 + 승리 시 보상 성장(골드/카드/유물) 반영. 승리 시 true.
func _fight(run: RunState, enemy_ids: Array, battle_type: StringName) -> bool:
	var config: BattleConfig = _db().get_entry(&"balance", &"battle_config") as BattleConfig
	var engine: BattleEngine = BattleFactory.build(_db(), config,
		{"enemy_ids": enemy_ids, "battle_type": battle_type}, run)
	if _rm().relic_manager != null:
		_rm().relic_manager.attach_to_battle(engine)
	engine.start_battle()

	var safety: int = 0
	while engine.state == BattleEngine.State.PLAYER_TURN and safety < 400:
		safety += 1
		_play_turn(engine)
		if engine.state == BattleEngine.State.PLAYER_TURN:
			engine.end_player_turn()

	if engine.state != BattleEngine.State.WON:
		run.current_hp = 0
		return false
	run.current_hp = engine.player.hp
	_grant_reward(run, battle_type)
	return true


## 한 턴 카드 플레이: 공격 카드는 첫 적, 그 외는 발동. 여러 번 시도.
func _play_turn(engine: BattleEngine) -> void:
	var guard: int = 0
	while engine.state == BattleEngine.State.PLAYER_TURN and guard < 50:
		guard += 1
		var played: bool = false
		for card: CardInstance in engine.piles.hand.duplicate():
			if engine.state != BattleEngine.State.PLAYER_TURN:
				break
			if not engine.piles.hand.has(card):
				continue
			if not _affordable(engine, card):
				continue
			var target: Combatant = null
			if card.data.target_type == CardData.TargetType.SINGLE_ENEMY:
				var alive: Array[Combatant] = engine.alive_enemies()
				if alive.is_empty():
					continue
				target = alive[0]
			if engine.play_card(card, target):
				played = true
		if not played:
			break


func _affordable(engine: BattleEngine, card: CardInstance) -> bool:
	if card.is_x_cost():
		return engine.player.energy > 0
	return engine.player.energy >= card.get_cost()


## 보상: 골드 획득 + 카드 3택 중 최고 점수 1장 추가 + 엘리트/보스 유물 획득.
func _grant_reward(run: RunState, battle_type: StringName) -> void:
	var reward_config: RewardConfig = _db().get_entry(&"balance", &"reward_config") as RewardConfig
	if reward_config == null:
		reward_config = RewardConfig.new()
	var gen := RewardGenerator.new(reward_config)
	var card_pool: Array = _rm().character_card_pool()
	var relic_pool: Array = _db().get_all(&"relics")
	var reward: Dictionary = gen.generate(
		run.rng, battle_type, card_pool, relic_pool, _rm().owned_relic_ids(), run)
	run.gain_gold(int(reward.get("gold", 0)))
	var best: CardData = _best_card(reward.get("cards", []))
	if best != null:
		run.add_card(CardInstance.new(best))
	var relic: Variant = reward.get("relic", null)
	if relic != null:
		_rm().add_relic(relic)


## 카드 점수: 피해 + 방어*0.7 + 부가효과 가산. 성장 방향을 대략 모사.
func _best_card(cards: Array) -> CardData:
	var best: CardData = null
	var best_score: float = -1.0
	for card: CardData in cards:
		var score: float = _score_card(card)
		if score > best_score:
			best_score = score
			best = card
	return best


func _score_card(card: CardData) -> float:
	var score: float = 0.0
	for eff: EffectData in card.effects:
		match eff.effect_type:
			EffectData.EffectType.DEAL_DAMAGE, EffectData.EffectType.DEAL_DAMAGE_ALL:
				score += eff.amount
			EffectData.EffectType.GAIN_BLOCK:
				score += eff.amount * 0.7
			EffectData.EffectType.DRAW_CARDS:
				score += eff.amount * 3.0
			EffectData.EffectType.GAIN_ENERGY:
				score += eff.amount * 4.0
			EffectData.EffectType.APPLY_STATUS:
				score += eff.amount * 1.5
			_:
				score += 1.0
	# 코스트가 낮을수록 효율 가산(파워/유틸 편향 완화)
	return score - card.cost * 0.5


func _pool(want_elite: bool, want_boss: bool, act: int) -> Array:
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
	if pool.is_empty():
		pool = [&"en_gnawer_rat"]
	return pool
