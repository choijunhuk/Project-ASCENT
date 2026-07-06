class_name EventChoiceData
extends Resource
## EventChoiceData — 이벤트 선택지 1개.
## conditions 미충족 시 회색 처리 + 이유 표시. outcomes 는 확률 분기(weight).

@export_multiline var text: String = ""
## 조건 키: min_gold, min_hp, min_hp_ratio(0~1), has_relic(StringName), has_card(StringName)
@export var conditions: Dictionary = {}
@export var outcomes: Array[EventOutcomeData] = []


func has_single_outcome() -> bool:
	return outcomes.size() == 1
