class_name TriggerHub
extends RefCounted
## TriggerHub — TriggerTiming 훅의 발화/구독 허브.
## BattleEngine 이 소유하고, RelicManager(13단계)·파워류가 여기에 구독한다.
## 리스너 시그니처: func(payload: Dictionary) -> void

var _listeners: Dictionary = {}  # TriggerTiming.Timing -> Array[Callable]


func subscribe(timing: TriggerTiming.Timing, listener: Callable) -> void:
	if not _listeners.has(timing):
		_listeners[timing] = []
	_listeners[timing].append(listener)


func unsubscribe(timing: TriggerTiming.Timing, listener: Callable) -> void:
	if not _listeners.has(timing):
		return
	_listeners[timing].erase(listener)


## 등록 순서대로 발화 (유물 획득 순서 발동 보장의 기반)
func fire(timing: TriggerTiming.Timing, payload: Dictionary = {}) -> void:
	if not _listeners.has(timing):
		return
	for listener: Callable in _listeners[timing].duplicate():
		listener.call(payload)


func clear() -> void:
	_listeners.clear()
