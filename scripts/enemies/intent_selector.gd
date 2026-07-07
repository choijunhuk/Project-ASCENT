class_name IntentSelector
extends RefCounted
## IntentSelector — 적 행동 선정 전략 인터페이스 (전략 패턴).
## 적마다 AIPatternData 로 셀렉터를 고른다. 모든 랜덤은 RNGService battle 스트림 경유.
##
## 셀렉터 종류:
##   FixedSequence — sequence 를 순서대로 반복 (5단계)
##   WeightedRandom — weight 비례 랜덤 + max_consecutive 연속 제한
##   Conditional — conditions 충족 행동 우선(배열 순), 없으면 가중치 랜덤
##   Phase — 체력 구간별 하위 패턴 위임 (엘리트/보스)
##   Scripted — script_path 의 커스텀 셀렉터에 위임 (보스 기믹)


## 다음 행동 선정. battle 은 duck-typed BattleEngine.
func select_move(_enemy: EnemyInstance, _battle: RefCounted) -> EnemyMoveData:
	push_error("IntentSelector.select_move 는 서브클래스에서 구현해야 한다")
	return null


## 패턴 데이터에 맞는 셀렉터 생성.
static func make_for(pattern: AIPatternData) -> IntentSelector:
	if pattern == null:
		return WeightedRandomSelector.new()
	match pattern.pattern_type:
		AIPatternData.PatternType.FIXED_SEQUENCE:
			return FixedSequenceSelector.new()
		AIPatternData.PatternType.WEIGHTED_RANDOM:
			return WeightedRandomSelector.new()
		AIPatternData.PatternType.CONDITIONAL:
			return ConditionalSelector.new()
		AIPatternData.PatternType.PHASE:
			return PhaseSelector.new(pattern)
		AIPatternData.PatternType.SCRIPTED:
			return ScriptedSelector.make(pattern)
	return WeightedRandomSelector.new()


# ── 공용 헬퍼 ────────────────────────────────────────────────

## conditions 사전을 적/전투 상태에 대해 평가. 빈 사전은 항상 참.
## 지원 키: hp_below(자기 체력 비율 <), hp_above(>), hp_ratio_at_most(<=),
##   turn_eq, turn_gte, turn_lte, player_block_gte, player_hp_below(플레이어 비율 <)
static func conditions_met(conditions: Dictionary, enemy: EnemyInstance, battle: RefCounted) -> bool:
	if conditions.is_empty():
		return true
	var hp_ratio: float = float(enemy.hp) / float(maxi(1, enemy.max_hp))
	var turn: int = battle.turn_number
	for key: String in conditions:
		var value: Variant = conditions[key]
		match key:
			"hp_below":
				if not (hp_ratio < float(value)):
					return false
			"hp_above":
				if not (hp_ratio > float(value)):
					return false
			"hp_ratio_at_most":
				if not (hp_ratio <= float(value)):
					return false
			"turn_eq":
				if turn != int(value):
					return false
			"turn_gte":
				if turn < int(value):
					return false
			"turn_lte":
				if turn > int(value):
					return false
			"player_block_gte":
				if battle.player.block < int(value):
					return false
			"player_hp_below":
				var pr: float = float(battle.player.hp) / float(maxi(1, battle.player.max_hp))
				if not (pr < float(value)):
					return false
			_:
				push_warning("IntentSelector: 알 수 없는 조건 키 %s" % key)
	return true


## max_consecutive 연속 제한에 걸리지 않는 행동인지.
static func not_consecutive_blocked(move: EnemyMoveData, enemy: EnemyInstance) -> bool:
	if move.max_consecutive <= 0:
		return true
	return enemy.consecutive_count(move.id) < move.max_consecutive


## 후보 목록에서 weight 비례 랜덤 1개. 비었으면 null.
static func weighted_pick_move(candidates: Array[EnemyMoveData], battle: RefCounted) -> EnemyMoveData:
	if candidates.is_empty():
		return null
	var weights: Array[float] = []
	for move: EnemyMoveData in candidates:
		weights.append(maxf(0.0, move.weight))
	var idx: int = battle.rng.weighted_pick(RNGService.STREAM_BATTLE, weights)
	if idx < 0:
		# 모든 가중치가 0 이면 균등 폴백
		return battle.rng.pick(RNGService.STREAM_BATTLE, candidates)
	return candidates[idx]


# ── 셀렉터 구현 ──────────────────────────────────────────────

class FixedSequenceSelector:
	extends IntentSelector
	## sequence 의 move id 를 순서대로 반복

	func select_move(enemy: EnemyInstance, _battle: RefCounted) -> EnemyMoveData:
		var sequence: Array[StringName] = enemy.data.ai_pattern.sequence
		if sequence.is_empty():
			return enemy.data.moves[0] if not enemy.data.moves.is_empty() else null
		var move_id: StringName = sequence[enemy.move_history.size() % sequence.size()]
		var move: EnemyMoveData = enemy.data.get_move(move_id)
		if move == null:
			push_warning("FixedSequenceSelector: 없는 행동 id %s (%s)" % [move_id, enemy.data.id])
		return move


class WeightedRandomSelector:
	extends IntentSelector
	## weight 비례 랜덤 + max_consecutive 연속 제한. 필요 시 지정 후보 목록으로도 동작.

	## restrict_to 가 주어지면 그 move id 들로만 후보를 한정한다 (PhaseSelector 용).
	func select_move(enemy: EnemyInstance, battle: RefCounted, restrict_to: Array[StringName] = []) -> EnemyMoveData:
		var pool: Array[EnemyMoveData] = _pool(enemy, restrict_to)
		if pool.is_empty():
			return null
		var allowed: Array[EnemyMoveData] = pool.filter(
			func(m: EnemyMoveData) -> bool: return IntentSelector.not_consecutive_blocked(m, enemy))
		if allowed.is_empty():
			allowed = pool  # 전부 제한에 걸리면 제한 무시 (교착 방지)
		return IntentSelector.weighted_pick_move(allowed, battle)

	func _pool(enemy: EnemyInstance, restrict_to: Array[StringName]) -> Array[EnemyMoveData]:
		if restrict_to.is_empty():
			return enemy.data.moves
		var pool: Array[EnemyMoveData] = []
		for id: StringName in restrict_to:
			var move: EnemyMoveData = enemy.data.get_move(id)
			if move != null:
				pool.append(move)
		return pool


class ConditionalSelector:
	extends IntentSelector
	## 조건 있는 행동을 배열 순서(우선순위)로 평가 → 첫 충족 행동 선택.
	## 조건 행동이 없거나 아무도 충족 못하면 무조건 행동들로 가중치 랜덤.

	var _weighted := WeightedRandomSelector.new()

	func select_move(enemy: EnemyInstance, battle: RefCounted) -> EnemyMoveData:
		var unconditional: Array[EnemyMoveData] = []
		for move: EnemyMoveData in enemy.data.moves:
			if move.conditions.is_empty():
				unconditional.append(move)
				continue
			if IntentSelector.conditions_met(move.conditions, enemy, battle) \
					and IntentSelector.not_consecutive_blocked(move, enemy):
				return move  # 우선순위(배열 순) 첫 충족 조건 행동
		# 폴백: 무조건 행동들로 가중치 랜덤 (없으면 전체)
		var fallback: Array[EnemyMoveData] = unconditional if not unconditional.is_empty() else enemy.data.moves
		var allowed: Array[EnemyMoveData] = fallback.filter(
			func(m: EnemyMoveData) -> bool: return IntentSelector.not_consecutive_blocked(m, enemy))
		if allowed.is_empty():
			allowed = fallback
		return IntentSelector.weighted_pick_move(allowed, battle)


class PhaseSelector:
	extends IntentSelector
	## 체력 비율 구간별로 서로 다른 행동 풀을 쓴다 (엘리트/보스).
	## phases 각 항목: { "hp_ratio_below": float, "moves": Array (StringName 문자열들) }
	##   hp_ratio_below 오름차순 정렬 후, 현재 비율이 그 값 미만인 첫 구간을 활성화.
	##   최상위 구간은 hp_ratio_below >= 1.0 (예: 1.01) 로 둔다.

	var _phases: Array[Dictionary] = []
	var _weighted := WeightedRandomSelector.new()

	func _init(pattern: AIPatternData) -> void:
		_phases = pattern.phases.duplicate()
		_phases.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a.get("hp_ratio_below", 1.01)) < float(b.get("hp_ratio_below", 1.01)))

	func select_move(enemy: EnemyInstance, battle: RefCounted) -> EnemyMoveData:
		if _phases.is_empty():
			return _weighted.select_move(enemy, battle)
		var hp_ratio: float = float(enemy.hp) / float(maxi(1, enemy.max_hp))
		var active: Dictionary = _phases[_phases.size() - 1]
		for phase: Dictionary in _phases:
			if hp_ratio < float(phase.get("hp_ratio_below", 1.01)):
				active = phase
				break
		var move_ids: Array[StringName] = []
		for raw: Variant in active.get("moves", []):
			move_ids.append(StringName(raw))
		return _weighted.select_move(enemy, battle, move_ids)


class ScriptedSelector:
	extends IntentSelector
	## 보스 전용 커스텀 셀렉터에 위임. script_path 의 스크립트는 IntentSelector 를 상속하고
	## select_move(enemy, battle) 를 구현해야 한다 (소환/카운트다운/손패 오염 등 기믹).

	const ALLOWED_SCRIPT_PREFIX: String = "res://scripts/enemies/bosses/"

	var _delegate: IntentSelector = null

	static func make(pattern: AIPatternData) -> IntentSelector:
		var selector := ScriptedSelector.new()
		if not pattern.script_path.begins_with(ALLOWED_SCRIPT_PREFIX):
			push_warning("ScriptedSelector: 허용되지 않은 script_path (%s) — 가중치 랜덤 폴백" % pattern.script_path)
			return WeightedRandomSelector.new()
		if pattern.script_path.is_empty() or not ResourceLoader.exists(pattern.script_path):
			push_warning("ScriptedSelector: script_path 없음/무효 (%s) — 가중치 랜덤 폴백" % pattern.script_path)
			return WeightedRandomSelector.new()
		var script: GDScript = load(pattern.script_path)
		var instance: Object = script.new()
		if not instance is IntentSelector:
			push_warning("ScriptedSelector: %s 는 IntentSelector 아님 — 폴백" % pattern.script_path)
			return WeightedRandomSelector.new()
		selector._delegate = instance
		return selector

	func select_move(enemy: EnemyInstance, battle: RefCounted) -> EnemyMoveData:
		if _delegate == null:
			return null
		return _delegate.select_move(enemy, battle)
