class_name EventData
extends Resource
## EventData — 이벤트 1종의 정의.

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
@export var art_path: String = ""
@export var choices: Array[EventChoiceData] = []
@export var weight: float = 1.0
@export var min_act: int = 1
@export var max_act: int = 99
@export var once_per_run: bool = false
