extends AscentTestCase
## 5단계 DoD: BattleEngine 상태 머신·턴 진행·승패 판정 — 전투 1판 시뮬레이션 통과.

var config: BattleConfig
var rng: RNGService
var statuses: Dictionary = {}  # id -> StatusData


func before_each() -> void:
	config = load("res://data/balance/battle_config.tres")
	rng = RNGService.new(999)
	statuses.clear()
	var index := ContentIndex.new()
	index.load_dir(&"statuses", "res://data/statuses")
	for id: StringName in index.get_ids(&"statuses"):
		statuses[id] = index.get_entry(&"statuses", id)


# ── 헬퍼 ─────────────────────────────────────────────────────

func _mk_effect(effect_type: EffectData.EffectType, amount: int, status_id: StringName = &"") -> EffectData:
	var effect := EffectData.new()
	effect.effect_type = effect_type
	effect.amount = amount
	effect.status_id = status_id
	return effect


func _mk_card(id: StringName, effects: Array[EffectData],
		target_type: CardData.TargetType = CardData.TargetType.SINGLE_ENEMY,
		cost: int = 1) -> CardInstance:
	var data := CardData.new()
	data.id = id
	data.display_name = String(id)
	data.cost = cost
	data.target_type = target_type
	data.effects = effects
	return CardInstance.new(data)


func _mk_enemy(hp: int, moves: Array[EnemyMoveData], sequence: Array[StringName]) -> EnemyInstance:
	var data := EnemyData.new()
	data.id = &"en_test"
	data.display_name = "테스트 적"
	data.min_hp = hp
	data.max_hp = hp
	data.moves = moves
	var pattern := AIPatternData.new()
	pattern.pattern_type = AIPatternData.PatternType.FIXED_SEQUENCE
	pattern.sequence = sequence
	data.ai_pattern = pattern
	return EnemyInstance.new(data, rng)


func _mk_move(id: StringName, effect_type: EffectData.EffectType, amount: int, status_id: StringName = &"") -> EnemyMoveData:
	var move := EnemyMoveData.new()
	move.id = id
	move.effects = [_mk_effect(effect_type, amount, status_id)] as Array[EffectData]
	return move


func _attack_move(id: StringName, damage: int) -> EnemyMoveData:
	return _mk_move(id, EffectData.EffectType.DEAL_DAMAGE, damage)


## 표준 구성: 일격 6피해 카드 count장 덱 + 5피해 공격만 하는 적 1기
func _mk_engine(enemy_hp: int = 20, deck_size: int = 10) -> BattleEngine:
	var deck: Array[CardInstance] = []
	for i in deck_size:
		deck.append(_mk_card(&"c_hit", [_mk_effect(EffectData.EffectType.DEAL_DAMAGE, 6)] as Array[EffectData]))
	var enemy := _mk_enemy(enemy_hp, [_attack_move(&"mv_hit", 5)] as Array[EnemyMoveData], [&"mv_hit"] as Array[StringName])
	var engine := BattleEngine.new(config, rng)
	engine.setup(PlayerCombatant.new(70, 70), [enemy] as Array[EnemyInstance], deck, statuses)
	return engine


# ── 상태 머신·턴 구조 ────────────────────────────────────────

func test_battle_start_state() -> void:
	var engine := _mk_engine()
	assert_eq(engine.state, BattleEngine.State.IDLE)
	engine.start_battle()
	assert_eq(engine.state, BattleEngine.State.PLAYER_TURN)
	assert_eq(engine.turn_number, 1)
	assert_eq(engine.player.energy, 3, "시작 에너지는 설정값 3")
	assert_eq(engine.piles.hand.size(), 5, "시작 드로우 5장")
	assert_eq(engine.piles.draw_pile.size(), 5, "덱 10장 중 5장 남음")
	assert_not_null(engine.enemies[0].intent, "전투 시작 시 의도 공개")
	assert_eq(engine.enemies[0].intent.id, &"mv_hit")


func test_turn_cycle_energy_and_block_reset() -> void:
	var engine := _mk_engine()
	engine.start_battle()
	var card: CardInstance = engine.piles.hand[0]
	engine.play_card(card, engine.enemies[0])
	assert_eq(engine.player.energy, 2)
	engine.player.gain_block(3)
	engine.end_player_turn()
	# 적 턴(5피해, 방어 3 → 체력 -2) 후 플레이어 턴 2 시작
	assert_eq(engine.state, BattleEngine.State.PLAYER_TURN)
	assert_eq(engine.turn_number, 2)
	assert_eq(engine.player.energy, 3, "턴 시작 에너지 리셋")
	assert_eq(engine.player.block, 0, "턴 시작 방어도 초기화")
	assert_eq(engine.player.hp, 68, "방어 3이 5피해 중 3 흡수")
	assert_eq(engine.piles.hand.size(), 5, "턴 시작 5장 드로우")


func test_enemy_executes_intent_and_records_history() -> void:
	var engine := _mk_engine()
	engine.start_battle()
	engine.end_player_turn()
	assert_eq(engine.player.hp, 65, "적 5피해 실행")
	assert_eq(engine.enemies[0].move_history, [&"mv_hit"] as Array[StringName])


# ── 카드 사용 규칙 ───────────────────────────────────────────

func test_play_card_rules() -> void:
	var engine := _mk_engine()
	engine.start_battle()
	var enemy: EnemyInstance = engine.enemies[0]
	var card: CardInstance = engine.piles.hand[0]

	assert_false(engine.play_card(card, null), "대상 지정 카드는 대상 필수")
	assert_eq(engine.player.energy, 3, "실패 시 에너지 불변")

	assert_true(engine.play_card(card, enemy))
	assert_eq(enemy.hp, 14, "6피해 적용")
	assert_eq(engine.player.energy, 2)
	assert_false(engine.piles.hand.has(card), "사용 카드는 손패에서 제거")
	assert_true(engine.piles.discard_pile.has(card), "버림 더미로 이동")
	assert_false(engine.play_card(card, enemy), "손패에 없는 카드 사용 불가")

	engine.play_card(engine.piles.hand[0], enemy)
	engine.play_card(engine.piles.hand[0], enemy)
	assert_eq(engine.player.energy, 0)
	assert_false(engine.play_card(engine.piles.hand[0], enemy), "에너지 부족 시 사용 불가")


func test_x_cost_consumes_all_energy() -> void:
	var engine := _mk_engine()
	engine.start_battle()
	var x_card := _mk_card(&"c_x", [_mk_effect(EffectData.EffectType.GAIN_BLOCK, 4)] as Array[EffectData],
		CardData.TargetType.SELF, CardData.X_COST)
	engine.piles.hand.append(x_card)
	assert_true(engine.play_card(x_card))
	assert_eq(engine.player.energy, 0, "X비용은 에너지 전부 소모")


func test_exhaust_card_goes_to_exhaust_pile() -> void:
	var engine := _mk_engine()
	engine.start_battle()
	var exhaust_card := _mk_card(&"c_ex", [_mk_effect(EffectData.EffectType.GAIN_BLOCK, 2)] as Array[EffectData],
		CardData.TargetType.SELF)
	exhaust_card.data.exhaust = true
	engine.piles.hand.append(exhaust_card)
	engine.play_card(exhaust_card)
	assert_true(engine.piles.exhaust_pile.has(exhaust_card), "exhaust 카드는 소멸 더미로")
	assert_false(engine.piles.discard_pile.has(exhaust_card))


func test_retain_and_ethereal_at_turn_end() -> void:
	var engine := _mk_engine(50)
	engine.start_battle()
	var retain_card := _mk_card(&"c_keep", [] as Array[EffectData], CardData.TargetType.NONE)
	retain_card.data.retain = true
	var ethereal_card := _mk_card(&"c_fade", [] as Array[EffectData], CardData.TargetType.NONE)
	ethereal_card.data.ethereal = true
	engine.piles.hand.append(retain_card)
	engine.piles.hand.append(ethereal_card)
	var normal_count: int = engine.piles.hand.size() - 2
	engine.end_player_turn()
	assert_true(engine.piles.hand.has(retain_card), "retain 카드는 손패 유지")
	assert_true(engine.piles.exhaust_pile.has(ethereal_card), "ethereal 카드는 소멸")
	assert_eq(engine.piles.discard_pile.size(), normal_count, "일반 카드는 전부 버림")


func test_draw_reshuffles_discard() -> void:
	var engine := _mk_engine(50, 6)  # 덱 6장: 5장 드로우 후 뽑기 더미 1장
	engine.start_battle()
	var enemy: EnemyInstance = engine.enemies[0]
	engine.play_card(engine.piles.hand[0], enemy)
	engine.play_card(engine.piles.hand[0], enemy)  # 버림 2장
	var shuffle_events: Array = []
	engine.shuffled.connect(func() -> void: shuffle_events.append(true))
	engine.end_player_turn()  # 손패 3장 버림 → 버림 5, 뽑기 1 → 드로우 5: 셔플 발생
	assert_eq(engine.piles.hand.size(), 5, "재셔플로 5장 확보")
	assert_eq(shuffle_events.size(), 1, "버림 더미 셔플 1회")
	assert_eq(engine.piles.draw_pile.size() + engine.piles.hand.size() + engine.piles.discard_pile.size(), 6,
		"카드 총량 보존")


# ── 상태이상 ─────────────────────────────────────────────────

func test_status_intensity_merge_and_duration_decay() -> void:
	var engine := _mk_engine(50)
	engine.start_battle()
	var player: PlayerCombatant = engine.player
	player.apply_status(statuses[&"st_might"], 2)
	player.apply_status(statuses[&"st_might"], 3)
	assert_eq(player.get_status_stacks(&"st_might"), 5, "강도 누적 병합")

	player.apply_status(statuses[&"st_sap"], 2)
	engine.end_player_turn()  # 턴 종료: 무기력 2→1
	assert_eq(player.get_status_stacks(&"st_sap"), 1, "지속형은 턴 종료 1 감소")
	assert_eq(player.get_status_stacks(&"st_might"), 5, "전투 유지형은 감소 없음")
	engine.end_player_turn()
	assert_eq(player.get_status_stacks(&"st_sap"), 0, "0이 되면 제거")
	assert_null(player.get_status(&"st_sap"))


func test_duration_status_without_tick_effect_still_decays() -> void:
	var engine := _mk_engine(50)
	engine.start_battle()
	var enemy: EnemyInstance = engine.enemies[0]
	enemy.apply_status(statuses[&"st_expose"], 2)
	engine.end_player_turn()
	assert_eq(enemy.get_status_stacks(&"st_expose"), 1, "효과 없는 지속 상태도 턴 종료 감소")
	engine.end_player_turn()
	assert_null(enemy.get_status(&"st_expose"), "지속시간 0이면 제거")


func test_toxin_ticks_at_turn_start() -> void:
	var engine := _mk_engine(50)
	engine.start_battle()
	engine.player.apply_status(statuses[&"st_toxin"], 3)
	var hp_before: int = engine.player.hp
	engine.end_player_turn()  # 적 5피해 + 다음 턴 시작 맹독 3틱
	assert_eq(engine.player.hp, hp_before - 5 - 3, "맹독은 스택만큼 턴 시작 피해")
	assert_eq(engine.player.get_status_stacks(&"st_toxin"), 2, "틱 후 스택 1 감소")


func test_enemy_buff_move_applies_status_to_self() -> void:
	var buff_move := _mk_move(&"mv_buff", EffectData.EffectType.APPLY_STATUS, 2, &"st_might")
	buff_move.effects[0].params = {"target": "self"}
	var enemy := _mk_enemy(30, [buff_move] as Array[EnemyMoveData], [&"mv_buff"] as Array[StringName])
	var deck: Array[CardInstance] = []
	for i in 5:
		deck.append(_mk_card(&"c_n", [] as Array[EffectData], CardData.TargetType.NONE))
	var engine := BattleEngine.new(config, rng)
	engine.setup(PlayerCombatant.new(70, 70), [enemy] as Array[EnemyInstance], deck, statuses)
	engine.start_battle()
	engine.end_player_turn()
	assert_eq(enemy.get_status_stacks(&"st_might"), 2, "적 버프는 자신에게")
	assert_eq(engine.player.get_status_stacks(&"st_might"), 0)


# ── 승패 판정 ────────────────────────────────────────────────

func test_victory_when_all_enemies_dead() -> void:
	var engine := _mk_engine(12)  # 6피해 x2 로 처치 가능
	var won: Array = []
	var killed: Array = []
	engine.battle_won.connect(func() -> void: won.append(true))
	engine.enemy_killed.connect(func(e: EnemyInstance) -> void: killed.append(e))
	engine.start_battle()
	var enemy: EnemyInstance = engine.enemies[0]
	engine.player.apply_status(statuses[&"st_might"], 1)  # 승리 시 전투 상태 소멸 확인용
	engine.play_card(engine.piles.hand[0], enemy)
	assert_eq(engine.state, BattleEngine.State.PLAYER_TURN, "적 생존 중 전투 계속")
	engine.play_card(engine.piles.hand[0], enemy)
	assert_eq(engine.state, BattleEngine.State.WON, "전멸 시 즉시 승리")
	assert_eq(won.size(), 1, "battle_won 1회")
	assert_eq(killed.size(), 1, "enemy_killed 1회")
	assert_eq(engine.player.get_status_stacks(&"st_might"), 0, "전투 종료 시 전투 상태 소멸")
	assert_false(engine.play_card(engine.piles.hand[0], enemy), "종료 후 카드 사용 불가")


func test_defeat_when_player_dead() -> void:
	var engine := _mk_engine(50)
	var lost: Array = []
	engine.battle_lost.connect(func() -> void: lost.append(true))
	engine.start_battle()
	engine.player.hp = 3  # 적 5피해에 사망하도록
	engine.end_player_turn()
	assert_eq(engine.state, BattleEngine.State.LOST)
	assert_eq(lost.size(), 1)
	assert_true(engine.player.is_dead())
	assert_false(engine.play_card(engine.piles.hand[0] if not engine.piles.hand.is_empty() else null, null),
		"패배 후 행동 불가")


func test_all_enemies_attack_and_fixed_sequence_order() -> void:
	var moves: Array[EnemyMoveData] = [_attack_move(&"mv_a", 2), _mk_move(&"mv_b", EffectData.EffectType.GAIN_BLOCK, 3)]
	moves[1].effects[0].params = {"target": "self"}
	var enemy := _mk_enemy(30, moves, [&"mv_a", &"mv_a", &"mv_b"] as Array[StringName])
	var deck: Array[CardInstance] = []
	for i in 8:
		deck.append(_mk_card(&"c_n", [] as Array[EffectData], CardData.TargetType.NONE))
	var engine := BattleEngine.new(config, rng)
	engine.setup(PlayerCombatant.new(70, 70), [enemy] as Array[EnemyInstance], deck, statuses)
	engine.start_battle()
	engine.end_player_turn()
	engine.end_player_turn()
	engine.end_player_turn()
	assert_eq(enemy.move_history, [&"mv_a", &"mv_a", &"mv_b"] as Array[StringName], "고정 순서 실행")
	assert_eq(engine.player.hp, 66, "공격 2회만 피해 (2+2)")


# ── DoD: 실데이터 전투 1판 시뮬레이션 ────────────────────────

func test_full_battle_simulation_with_real_data() -> void:
	var index := ContentIndex.new()
	index.load_dir(&"cards", "res://data/cards")
	index.load_dir(&"enemies", "res://data/enemies")
	index.load_dir(&"characters", "res://data/characters")

	var character: CharacterData = index.get_entry(&"characters", &"ch_novice_gladiator")
	var deck: Array[CardInstance] = []
	for card_data: CardData in character.starting_deck:
		deck.append(CardInstance.new(card_data))

	var sim_rng := RNGService.new(20260706)
	var rat := EnemyInstance.new(index.get_entry(&"enemies", &"en_gnawer_rat"), sim_rng)
	var engine := BattleEngine.new(config, sim_rng)
	engine.setup(PlayerCombatant.new(character.max_hp, character.max_hp),
		[rat] as Array[EnemyInstance], deck, statuses)

	var events: Array[String] = []
	engine.battle_won.connect(func() -> void: events.append("won"))
	engine.battle_lost.connect(func() -> void: events.append("lost"))
	engine.start_battle()

	# 단순 정책: 공격 카드를 첫 생존 적에게, 스킬은 자신에게 — 최대 20턴
	var safety: int = 0
	while engine.state in [BattleEngine.State.PLAYER_TURN] and safety < 200:
		safety += 1
		var played_any: bool = false
		for card: CardInstance in engine.piles.hand.duplicate():
			if engine.state != BattleEngine.State.PLAYER_TURN:
				break
			var target: Combatant = null
			if card.data.target_type == CardData.TargetType.SINGLE_ENEMY:
				var alive: Array[Combatant] = engine.alive_enemies()
				if alive.is_empty():
					break
				target = alive[0]
			if engine.play_card(card, target):
				played_any = true
		if engine.state == BattleEngine.State.PLAYER_TURN:
			engine.end_player_turn()
		if not played_any and engine.turn_number > 20:
			break

	assert_eq(engine.state, BattleEngine.State.WON, "이빨쥐전 시뮬레이션은 승리해야 함")
	assert_eq(events, ["won"] as Array[String])
	assert_true(engine.player.hp > 0)
	assert_true(engine.turn_number <= 10, "10턴 내 승리 (실제: %d)" % engine.turn_number)


func test_simulation_is_seed_deterministic() -> void:
	# 같은 시드 → 같은 적 체력 굴림 (재현성 스모크)
	var index := ContentIndex.new()
	index.load_dir(&"enemies", "res://data/enemies")
	var data: EnemyData = index.get_entry(&"enemies", &"en_pit_bruiser")
	var a := EnemyInstance.new(data, RNGService.new(777))
	var b := EnemyInstance.new(data, RNGService.new(777))
	assert_eq(a.max_hp, b.max_hp, "같은 시드는 같은 체력")
	assert_between(a.max_hp, data.min_hp, data.max_hp)
