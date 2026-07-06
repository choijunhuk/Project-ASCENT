class_name StatusInstance
extends RefCounted
## StatusInstance — 소유자(플레이어/적)에게 붙은 상태이상 1건의 런타임 스택.

var data: StatusData
var stacks: int = 0


func _init(p_data: StatusData, p_stacks: int) -> void:
	data = p_data
	stacks = maxi(0, p_stacks)


## 같은 id 재부여 시 병합 규칙 (stack_behavior 에 따름)
func merge(added_stacks: int) -> void:
	match data.stack_behavior:
		StatusData.StackBehavior.INTENSITY, StatusData.StackBehavior.DURATION:
			stacks += added_stacks
		StatusData.StackBehavior.SINGLE:
			stacks = maxi(stacks, added_stacks)


## 1 스택 감소. 0 이하가 되면 true (제거 대상).
func decay_one() -> bool:
	stacks -= 1
	return stacks <= 0


func get_description() -> String:
	return data.description.replace("{stacks}", str(stacks))
