class_name EnemyInstance
extends Combatant
## EnemyInstance — 적 1기의 런타임 상태. 체력은 정의 범위에서 전투 RNG로 굴린다.

var data: EnemyData
## 이번 턴 공개된 의도 (select_intent 전에는 null)
var intent: EnemyMoveData = null
## 실행한 행동 id 이력 (패턴 선정·연속 제한용)
var move_history: Array[StringName] = []


func _init(p_data: EnemyData, rng: RNGService) -> void:
	data = p_data
	display_name = p_data.display_name
	max_hp = rng.randi_range(RNGService.STREAM_BATTLE, p_data.min_hp, p_data.max_hp)
	hp = max_hp


func record_move(move_id: StringName) -> void:
	move_history.append(move_id)


## 직전 행동이 몇 번 연속됐는지 (연속 제한 판정용)
func consecutive_count(move_id: StringName) -> int:
	var count: int = 0
	for i in range(move_history.size() - 1, -1, -1):
		if move_history[i] == move_id:
			count += 1
		else:
			break
	return count
