class_name RelicInstance
extends RefCounted
## RelicInstance — 보유 유물 1개의 런타임 상태 (정의 + 카운터/발동 플래그).

var data: RelicData
## 카운터형 트리거용 (RelicTriggerData 별로 누적). key: trigger 인덱스 -> int
var counters: Dictionary = {}
## once_per_battle/turn 발동 여부. key: trigger 인덱스 -> bool
var fired_battle: Dictionary = {}
var fired_turn: Dictionary = {}


func _init(p_data: RelicData) -> void:
	data = p_data


func id() -> StringName:
	return data.id


func reset_battle() -> void:
	counters.clear()
	fired_battle.clear()
	fired_turn.clear()


func reset_turn() -> void:
	fired_turn.clear()


func to_save_dict() -> Dictionary:
	return {"id": String(data.id), "counters": counters.duplicate()}
