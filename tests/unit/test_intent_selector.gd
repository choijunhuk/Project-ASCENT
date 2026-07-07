extends AscentTestCase
## 7단계 DoD: IntentSelector 패턴별(고정/가중치/조건/페이즈/스크립트) 의도 선정 규칙 + 의도 사전 계산.

var config: BattleConfig
var rng: RNGService
var statuses: Dictionary = {}


func before_each() -> void:
	config = load("res://data/balance/battle_config.tres")
	rng = RNGService.new(31337)
	statuses.clear()
	var index := ContentIndex.new()
	index.load_dir(&"statuses", "res://data/statuses")
	for id: StringName in index.get_ids(&"statuses"):
		statuses[id] = index.get_entry(&"statuses", id)


# ── 헬퍼: 데이터/엔진 구성 ───────────────────────────────────

func _mk_move(id: StringName, weight: float = 1.0, max_consec: int = 0, conditions: Dictionary = {},
		effect_type: EffectData.EffectType = EffectData.EffectType.DEAL_DAMAGE, amount: int = 5) -> EnemyMoveData:
	var move := EnemyMoveData.new()
	move.id = id
	move.weight = weight
	move.max_consecutive = max_consec
	move.conditions = conditions
	var eff := EffectData.new()
	eff.effect_type = effect_type
	eff.amount = amount
	move.effects = [eff] as Array[EffectData]
	return move


func _mk_pattern(pattern_type: AIPatternData.PatternType, sequence: Array[StringName] = [],
		phases: Array[Dictionary] = [], script_path: String = "") -> AIPatternData:
	var pattern := AIPatternData.new()
	pattern.pattern_type = pattern_type
	pattern.sequence = sequence
	pattern.phases = phases
	pattern.script_path = script_path
	return pattern


func _mk_enemy(hp: int, moves: Array[EnemyMoveData], pattern: AIPatternData) -> EnemyInstance:
	var data := EnemyData.new()
	data.id = &"en_t"
	data.min_hp = hp
	data.max_hp = hp
	data.moves = moves
	data.ai_pattern = pattern
	return EnemyInstance.new(data, rng)


## 셀렉터 테스트용 최소 전투 스텁 (turn_number/player/rng 만 제공)
func _mk_battle(player_hp: int = 70, player_block: int = 0, turn: int = 1) -> BattleEngine:
	var engine := BattleEngine.new(config, rng)
	var player := PlayerCombatant.new(player_hp, player_hp)
	player.gain_block(player_block)
	engine.player = player
	engine.turn_number = turn
	return engine


# ── FixedSequence ────────────────────────────────────────────

func test_fixed_sequence_order() -> void:
	var moves: Array[EnemyMoveData] = [_mk_move(&"a"), _mk_move(&"b"), _mk_move(&"c")]
	var enemy := _mk_enemy(30, moves, _mk_pattern(AIPatternData.PatternType.FIXED_SEQUENCE,
		[&"a", &"b", &"c"] as Array[StringName]))
	var selector := IntentSelector.make_for(enemy.data.ai_pattern)
	assert_true(selector is IntentSelector.FixedSequenceSelector)
	var seen: Array[StringName] = []
	for i in 5:
		var move: EnemyMoveData = selector.select_move(enemy, _mk_battle())
		seen.append(move.id)
		enemy.record_move(move.id)
	assert_eq(seen, [&"a", &"b", &"c", &"a", &"b"] as Array[StringName], "고정 순서 순환")


# ── WeightedRandom ───────────────────────────────────────────

func test_weighted_random_respects_weights() -> void:
	# 가중치 0 인 행동은 절대 선택되지 않아야 한다
	var moves: Array[EnemyMoveData] = [_mk_move(&"never", 0.0), _mk_move(&"always", 5.0)]
	var enemy := _mk_enemy(30, moves, _mk_pattern(AIPatternData.PatternType.WEIGHTED_RANDOM))
	var selector := IntentSelector.make_for(enemy.data.ai_pattern)
	assert_true(selector is IntentSelector.WeightedRandomSelector)
	var battle := _mk_battle()
	for i in 40:
		assert_eq(selector.select_move(enemy, battle).id, &"always", "가중치 0 행동 선택됨")


func test_weighted_random_distribution() -> void:
	var moves: Array[EnemyMoveData] = [_mk_move(&"a", 3.0), _mk_move(&"b", 1.0)]
	var enemy := _mk_enemy(30, moves, _mk_pattern(AIPatternData.PatternType.WEIGHTED_RANDOM))
	var selector := IntentSelector.make_for(enemy.data.ai_pattern)
	var battle := _mk_battle()
	var counts: Dictionary = {&"a": 0, &"b": 0}
	for i in 400:
		counts[selector.select_move(enemy, battle).id] += 1
	assert_gt(counts[&"a"], counts[&"b"], "가중치 3:1 이면 a 가 더 많아야")
	assert_gt(counts[&"b"], 0, "b 도 가끔 선택")


func test_weighted_random_max_consecutive() -> void:
	# max_consecutive=2 인 행동은 2연속 후 배제된다 (다른 행동 강제)
	var moves: Array[EnemyMoveData] = [_mk_move(&"spam", 100.0, 2), _mk_move(&"other", 1.0)]
	var enemy := _mk_enemy(30, moves, _mk_pattern(AIPatternData.PatternType.WEIGHTED_RANDOM))
	var selector := IntentSelector.make_for(enemy.data.ai_pattern)
	var battle := _mk_battle()
	var result: Array[StringName] = []
	for i in 6:
		var move: EnemyMoveData = selector.select_move(enemy, battle)
		result.append(move.id)
		enemy.record_move(move.id)
	# spam 이 3연속 나오면 안 됨
	var max_run: int = 0
	var cur: int = 0
	var prev: StringName = &""
	for id: StringName in result:
		cur = cur + 1 if id == prev else 1
		prev = id
		max_run = maxi(max_run, cur if id == &"spam" else 0)
	assert_true(max_run <= 2, "spam 연속 %d회 (최대 2 초과)" % max_run)


# ── Conditional ──────────────────────────────────────────────

func test_conditional_priority_and_fallback() -> void:
	# 체력 50% 미만이면 격노(조건 행동) 우선, 아니면 기본 공격
	var moves: Array[EnemyMoveData] = [
		_mk_move(&"enrage", 1.0, 0, {"hp_below": 0.5}),
		_mk_move(&"attack", 1.0),
	]
	var enemy := _mk_enemy(100, moves, _mk_pattern(AIPatternData.PatternType.CONDITIONAL))
	var selector := IntentSelector.make_for(enemy.data.ai_pattern)
	assert_true(selector is IntentSelector.ConditionalSelector)
	var battle := _mk_battle()

	assert_eq(selector.select_move(enemy, battle).id, &"attack", "체력 100% → 조건 미충족, 폴백")
	enemy.hp = 40  # 40%
	assert_eq(selector.select_move(enemy, battle).id, &"enrage", "체력 40% → 조건 충족 우선")


func test_conditional_turn_and_player_block() -> void:
	var moves: Array[EnemyMoveData] = [
		_mk_move(&"opener", 1.0, 0, {"turn_eq": 1}),
		_mk_move(&"punish", 1.0, 0, {"player_block_gte": 10}),
		_mk_move(&"basic", 1.0),
	]
	var enemy := _mk_enemy(50, moves, _mk_pattern(AIPatternData.PatternType.CONDITIONAL))
	var selector := IntentSelector.make_for(enemy.data.ai_pattern)

	assert_eq(selector.select_move(enemy, _mk_battle(70, 0, 1)).id, &"opener", "1턴 오프너")
	assert_eq(selector.select_move(enemy, _mk_battle(70, 15, 2)).id, &"punish", "플레이어 방어 15 → 응징")
	assert_eq(selector.select_move(enemy, _mk_battle(70, 0, 2)).id, &"basic", "조건 미충족 → 기본")


func test_conditional_consecutive_block_skips_condition() -> void:
	# 조건 충족해도 연속 제한이면 건너뛰고 폴백
	var moves: Array[EnemyMoveData] = [
		_mk_move(&"cond", 1.0, 1, {"hp_above": 0.0}),  # 항상 조건 충족(hp>0), 연속 1 제한
		_mk_move(&"fb", 1.0),
	]
	var enemy := _mk_enemy(50, moves, _mk_pattern(AIPatternData.PatternType.CONDITIONAL))
	var selector := IntentSelector.make_for(enemy.data.ai_pattern)
	var battle := _mk_battle()
	var first: EnemyMoveData = selector.select_move(enemy, battle)
	assert_eq(first.id, &"cond", "1회차는 조건 행동")
	enemy.record_move(&"cond")
	assert_eq(selector.select_move(enemy, battle).id, &"fb", "연속 제한 → 폴백")


# ── Phase ────────────────────────────────────────────────────

func test_phase_switches_by_hp() -> void:
	var moves: Array[EnemyMoveData] = [
		_mk_move(&"normal", 1.0), _mk_move(&"guard", 1.0, 0, {}, EffectData.EffectType.GAIN_BLOCK, 5),
		_mk_move(&"rage", 5.0), _mk_move(&"crush", 5.0),
	]
	var phases: Array[Dictionary] = [
		{"hp_ratio_below": 0.5, "moves": ["rage", "crush"]},
		{"hp_ratio_below": 1.01, "moves": ["normal", "guard"]},
	]
	var enemy := _mk_enemy(100, moves, _mk_pattern(AIPatternData.PatternType.PHASE, [], phases))
	var selector := IntentSelector.make_for(enemy.data.ai_pattern)
	assert_true(selector is IntentSelector.PhaseSelector)
	var battle := _mk_battle()

	# 고체력 페이즈: normal/guard 만
	enemy.hp = 80
	for i in 20:
		assert_true(selector.select_move(enemy, battle).id in [&"normal", &"guard"], "고체력 페이즈 행동")
	# 저체력 페이즈: rage/crush 만
	enemy.hp = 30
	for i in 20:
		assert_true(selector.select_move(enemy, battle).id in [&"rage", &"crush"], "저체력 페이즈 행동")


func test_phase_boss_real_data() -> void:
	var index := ContentIndex.new()
	index.load_dir(&"enemies", "res://data/enemies")
	var data: EnemyData = index.get_entry(&"enemies", &"en_tower_gatekeeper")
	assert_not_null(data, "탑의 문지기 없음")
	assert_true(data.is_boss)
	assert_eq(data.ai_pattern.pattern_type, AIPatternData.PatternType.PHASE)
	var enemy := EnemyInstance.new(data, rng)
	var selector := IntentSelector.make_for(data.ai_pattern)
	var battle := _mk_battle()
	enemy.hp = enemy.max_hp  # 만체력
	for i in 15:
		assert_true(selector.select_move(enemy, battle).id in [&"mv_swipe", &"mv_guard"], "보스 1페이즈")
	enemy.hp = int(enemy.max_hp * 0.3)  # 저체력
	for i in 15:
		assert_true(selector.select_move(enemy, battle).id in [&"mv_enrage", &"mv_crush"], "보스 격노 페이즈")


# ── Scripted ─────────────────────────────────────────────────

func test_scripted_boss_charge_blast() -> void:
	var index := ContentIndex.new()
	index.load_dir(&"enemies", "res://data/enemies")
	var data: EnemyData = index.get_entry(&"enemies", &"en_rift_devourer")
	assert_not_null(data, "균열의 포식자 없음")
	assert_eq(data.ai_pattern.pattern_type, AIPatternData.PatternType.SCRIPTED)
	var enemy := EnemyInstance.new(data, rng)
	var selector := IntentSelector.make_for(data.ai_pattern)
	assert_not_null(selector, "스크립트 셀렉터 생성 실패")
	var battle := _mk_battle()
	# 충전 2회 → 강타 1회 → 다시 충전 순환
	var pattern: Array[StringName] = []
	for i in 6:
		var move: EnemyMoveData = selector.select_move(enemy, battle)
		pattern.append(move.id)
		enemy.record_move(move.id)
	assert_eq(pattern, [&"mv_charge", &"mv_charge", &"mv_blast",
		&"mv_charge", &"mv_charge", &"mv_blast"] as Array[StringName], "충전×2 → 강타 순환")


func test_scripted_missing_path_falls_back() -> void:
	var moves: Array[EnemyMoveData] = [_mk_move(&"a", 1.0)]
	var enemy := _mk_enemy(30, moves, _mk_pattern(AIPatternData.PatternType.SCRIPTED, [], [], "res://nonexistent.gd"))
	var selector := IntentSelector.make_for(enemy.data.ai_pattern)
	assert_true(selector is IntentSelector.WeightedRandomSelector, "무효 경로는 가중치 랜덤 폴백")
	assert_eq(selector.select_move(enemy, _mk_battle()).id, &"a")


func test_scripted_disallows_non_boss_script_path() -> void:
	var moves: Array[EnemyMoveData] = [_mk_move(&"a", 1.0)]
	var enemy := _mk_enemy(30, moves, _mk_pattern(AIPatternData.PatternType.SCRIPTED, [], [],
		"res://scripts/ui/card_view.gd"))
	var selector := IntentSelector.make_for(enemy.data.ai_pattern)
	assert_true(selector is IntentSelector.WeightedRandomSelector, "보스 스크립트 폴더 밖은 폴백")


# ── 의도 사전 계산 (엔진 통합) ───────────────────────────────

func test_intents_selected_and_previewed_in_battle() -> void:
	var index := ContentIndex.new()
	index.load_dir(&"enemies", "res://data/enemies")
	var bruiser := EnemyInstance.new(index.get_entry(&"enemies", &"en_pit_bruiser"), rng)
	var deck: Array[CardInstance] = []
	for i in 5:
		var d := CardData.new()
		d.id = &"c_pad"
		d.target_type = CardData.TargetType.NONE
		deck.append(CardInstance.new(d))
	var engine := BattleEngine.new(config, rng)
	engine.setup(PlayerCombatant.new(70, 70), [bruiser] as Array[EnemyInstance], deck, statuses)
	engine.start_battle()
	assert_not_null(bruiser.intent, "전투 시작 시 의도 공개")

	# 공격 의도의 예상 피해가 파이프라인을 거친다 (무기력 시 감소)
	# 공격 의도가 뽑힐 때까지 상태를 강제해 검증
	bruiser.intent = index.get_entry(&"enemies", &"en_pit_bruiser").get_move(&"mv_smash")
	assert_eq(engine.get_intent_preview(bruiser), 9, "내려찍기 기본 예상 9")
	bruiser.apply_status(statuses[&"st_sap"], 1)
	assert_eq(engine.get_intent_preview(bruiser), 6, "무기력 시 예상 피해 감소 9×0.75=6")


func test_intent_reselected_after_enemy_turn() -> void:
	var index := ContentIndex.new()
	index.load_dir(&"enemies", "res://data/enemies")
	var rat := EnemyInstance.new(index.get_entry(&"enemies", &"en_gnawer_rat"), rng)  # 고정 순서
	var deck: Array[CardInstance] = []
	for i in 5:
		var d := CardData.new()
		d.id = &"c_pad"
		d.target_type = CardData.TargetType.NONE
		deck.append(CardInstance.new(d))
	var engine := BattleEngine.new(config, rng)
	engine.setup(PlayerCombatant.new(70, 70), [rat] as Array[EnemyInstance], deck, statuses)
	engine.start_battle()
	var first_intent: StringName = rat.intent.id
	engine.end_player_turn()  # 적 턴 실행 → 차기 의도 선정
	assert_eq(rat.move_history.size(), 1, "적 행동 1회 기록")
	assert_not_null(rat.intent, "차기 의도 재선정")
	# 이빨쥐 고정 순서: mv_bite, mv_bite, mv_crouch
	assert_eq(first_intent, &"mv_bite")
	assert_eq(rat.intent.id, &"mv_bite", "2번째 의도도 mv_bite")
