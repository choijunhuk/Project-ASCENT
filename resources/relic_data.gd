class_name RelicData
extends Resource
## RelicData — 유물 1종의 정의. 카운터 등 런타임 상태는 RelicInstance(13단계)가 가진다.

enum RelicRarity { COMMON, RARE, BOSS, SHOP, EVENT }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var rarity: RelicRarity = RelicRarity.COMMON
@export var triggers: Array[RelicTriggerData] = []
## 수치 보정형 (트리거가 아니라 DamageCalculator 체인에 등록 — StatusData.modifiers 와 동일 키 체계)
@export var modifiers: Dictionary = {}
@export var art_path: String = ""
