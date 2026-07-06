extends AscentTestCase
## 캐릭터 밸런스 회귀 가드 (포스트-데모 튜닝).
## 정밀 완주율은 tools/balance_sim.gd 로 측정한다. 여기서는 "어떤 캐릭터도
## 시작 상태로 1막조차 못 넘기는 사태(DOA)"를 막는 가벼운 불변식만 검증한다.
## - 구조 무결성(풀 9종+/시작 덱/유물/체력)
## - 보상 성장 모델로 1막을 여러 시드 중 다수 완주

const CHARACTERS: Array = ["ch_novice_gladiator", "ch_bulwark_warden", "ch_venom_agent",
	"ch_flame_duelist", "ch_blood_berserker"]
const SEEDS: Array = [11, 3003, 707]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _db() -> Node:
	return _tree().root.get_node("Database")


func _rm() -> Node:
	return _tree().root.get_node("RunManager")


func before_each() -> void:
	_rm().run_state = null
	_rm().relic_manager = null


# ── 구조 불변식 ──────────────────────────────────────────────
func test_all_characters_have_focused_pool() -> void:
	for cid: String in CHARACTERS:
		var ch: CharacterData = _db().get_entry(&"characters", StringName(cid)) as CharacterData
		assert_not_null(ch, "%s 로드" % cid)
		if ch == null:
			continue
		# 풀 9종+ 여야 보상이 전체 카드로 희석되지 않는다(character_card_pool 규칙).
		assert_gt(ch.card_pool.size(), 8, "%s 큐레이션 풀 9종+" % cid)
		assert_between(ch.starting_deck.size(), 8, 12, "%s 시작 덱 8~12장" % cid)
		assert_gt(ch.starting_relics.size(), 0, "%s 시작 유물 존재" % cid)
		assert_between(ch.max_hp, 40, 120, "%s 체력 합리 범위" % cid)


# ── DOA 방지: 1막 완주 가능성 ────────────────────────────────
func test_no_character_is_dead_on_arrival() -> void:
	for cid: String in CHARACTERS:
		var clears: int = 0
		for seed: int in SEEDS:
			if _act1_clears(StringName(cid), seed):
				clears += 1
		assert_gt(clears, 1, "%s: 3시드 중 2회+ 1막 완주(DOA 방지, 실제 %d)" % [cid, clears])


# ── 압축 시뮬 (보상 성장 포함, 1막) ─────────────────────────
func _act1_clears(cid: StringName, seed: int) -> bool:
	var run: RunState = _rm().start_run_from_character(
		_db().get_entry(&"characters", cid), seed)
	var map_cfg: MapConfig = _db().get_entry(&"balance", &"map_config") as MapConfig
	run.act = 1
	run.map_data = MapGenerator.generate(
		MapGenerator.derive_map_seed(run.run_seed, 1), map_cfg, 1)
	var map := run.map_data as GameMap
	var np: Array = _pool(false, false)
	var ep: Array = _pool(true, false)
	var bp: Array = _pool(false, true)
	var cur: int = -1
	var steps: int = 0
	while steps < 40:
		steps += 1
		var opts: Array[int] = map.selectable_from(cur)
		if opts.is_empty():
			break
		var node: MapNode = map.get_node(opts[0])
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
				return _fight(run, [run.rng.pick(RNGService.STREAM_MAP, bp)], &"boss")
			&"rest":
				run.heal(int(run.max_hp * 0.3))
	return false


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
		var guard: int = 0
		while engine.state == BattleEngine.State.PLAYER_TURN and guard < 50:
			guard += 1
			var played: bool = false
			for card: CardInstance in engine.piles.hand.duplicate():
				if engine.state != BattleEngine.State.PLAYER_TURN:
					break
				if not engine.piles.hand.has(card):
					continue
				var affordable: bool = (engine.player.energy > 0) if card.is_x_cost() \
					else (engine.player.energy >= card.get_cost())
				if not affordable:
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
		if engine.state == BattleEngine.State.PLAYER_TURN:
			engine.end_player_turn()
	if engine.state != BattleEngine.State.WON:
		run.current_hp = 0
		return false
	run.current_hp = engine.player.hp
	_grant_reward(run, battle_type)
	return true


func _grant_reward(run: RunState, battle_type: StringName) -> void:
	var reward_config: RewardConfig = _db().get_entry(&"balance", &"reward_config") as RewardConfig
	if reward_config == null:
		reward_config = RewardConfig.new()
	var gen := RewardGenerator.new(reward_config)
	var reward: Dictionary = gen.generate(
		run.rng, battle_type, _rm().character_card_pool(),
		_db().get_all(&"relics"), _rm().owned_relic_ids(), run)
	run.gain_gold(int(reward.get("gold", 0)))
	var cards: Array = reward.get("cards", [])
	var best: CardData = null
	var best_dmg: int = -1
	for card: CardData in cards:
		var dmg: int = 0
		for eff: EffectData in card.effects:
			if eff.effect_type == EffectData.EffectType.DEAL_DAMAGE:
				dmg += eff.amount
		if dmg > best_dmg:
			best_dmg = dmg
			best = card
	if best != null:
		run.add_card(CardInstance.new(best))
	var relic: Variant = reward.get("relic", null)
	if relic != null:
		_rm().add_relic(relic)


func _pool(want_elite: bool, want_boss: bool) -> Array:
	var pool: Array = []
	for res: Resource in _db().get_all(&"enemies"):
		var e := res as EnemyData
		if not e.appears_in_act(1):
			continue
		if want_boss and e.is_boss:
			pool.append(e.id)
		elif want_elite and e.is_elite:
			pool.append(e.id)
		elif not want_boss and not want_elite and not e.is_boss and not e.is_elite:
			pool.append(e.id)
	return pool
