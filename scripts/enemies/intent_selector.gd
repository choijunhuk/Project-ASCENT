class_name IntentSelector
extends RefCounted
## IntentSelector — 적 행동 선정 전략 인터페이스 (전략 패턴).
## 5단계: FixedSequence + 순환 폴백만 구현. 가중치/조건/페이즈/스크립트는 7단계.


## 다음 행동 선정. battle 은 duck-typed BattleEngine.
func select_move(_enemy: EnemyInstance, _battle: RefCounted) -> EnemyMoveData:
	push_error("IntentSelector.select_move 는 서브클래스에서 구현해야 한다")
	return null


## 패턴 데이터에 맞는 셀렉터 생성 (7단계에서 타입별로 확장)
static func make_for(pattern: AIPatternData) -> IntentSelector:
	if pattern != null and pattern.pattern_type == AIPatternData.PatternType.FIXED_SEQUENCE:
		return FixedSequenceSelector.new()
	# TODO(7단계): WEIGHTED_RANDOM / CONDITIONAL / PHASE / SCRIPTED — 임시로 순환 폴백
	return CyclicSelector.new()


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


class CyclicSelector:
	extends IntentSelector
	## 폴백: moves 배열을 순서대로 순환 (7단계 전까지의 임시 동작)

	func select_move(enemy: EnemyInstance, _battle: RefCounted) -> EnemyMoveData:
		if enemy.data.moves.is_empty():
			return null
		return enemy.data.moves[enemy.move_history.size() % enemy.data.moves.size()]
