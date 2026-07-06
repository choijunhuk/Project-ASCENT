class_name EnemyData
extends Resource
## EnemyData — 적 1종의 정의. 런타임 상태(현재 체력/의도/이력)는 EnemyInstance(5단계)가 가진다.

@export var id: StringName = &""
@export var display_name: String = ""
@export var art_path: String = ""
## 체력은 [min_hp, max_hp] 범위에서 전투 RNG 스트림으로 굴린다
@export var min_hp: int = 1
@export var max_hp: int = 1
@export var is_elite: bool = false
@export var is_boss: bool = false
## 이 적이 등장하는 층(Act) 범위. 기본값은 전 층 등장(하위 호환).
@export var min_act: int = 1
@export var max_act: int = 99
@export var ai_pattern: AIPatternData = null
@export var moves: Array[EnemyMoveData] = []


func get_move(move_id: StringName) -> EnemyMoveData:
	for move: EnemyMoveData in moves:
		if move.id == move_id:
			return move
	return null


## 주어진 층에 이 적이 등장할 수 있는지.
func appears_in_act(act: int) -> bool:
	return act >= min_act and act <= max_act
