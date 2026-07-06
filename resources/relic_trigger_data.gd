class_name RelicTriggerData
extends Resource
## RelicTriggerData — 유물 트리거 1건 (타이밍 + 효과 + 발동 제한).

@export var timing: TriggerTiming.Timing = TriggerTiming.Timing.ON_BATTLE_START
@export var effects: Array[EffectData] = []
## 0 이면 카운터 없음. N 이면 타이밍이 N번 쌓일 때마다 1회 발동 (RelicManager 가 관리)
@export var counter_max: int = 0
@export var once_per_battle: bool = false
@export var once_per_turn: bool = false
