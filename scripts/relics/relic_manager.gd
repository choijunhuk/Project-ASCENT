class_name RelicManager
extends RefCounted
## RelicManager — 런 단위 유물 발동 관리자.
## 전투의 TriggerHub 에 구독해 보유 유물을 획득 순서대로 타이밍별 발동한다.
## 수치 보정형 유물(modifiers)은 트리거가 아니라 DamageCalculator 체인(battle.relic_modifiers)에 등록한다.
## autoload 가 아니라 RunManager 가 소유하는 순수 객체다 (설계 13번).

var run: RunState
var _battle: RefCounted = null


func _init(p_run: RunState) -> void:
	run = p_run


## 전투 시작 전에 호출: TriggerHub 구독 + 수치 보정 등록.
func attach_to_battle(battle: RefCounted) -> void:
	_battle = battle
	for relic: RelicInstance in run.relics:
		relic.reset_battle()
		# 수치 보정형 유물을 DamageCalculator 체인에 등록
		if not relic.data.modifiers.is_empty():
			battle.relic_modifiers.append(relic.data.modifiers)
	# 턴 시작 시 turn 플래그 리셋 (발동 평가보다 먼저 실행되도록 가장 먼저 구독)
	var hub: TriggerHub = battle.trigger_hub
	hub.subscribe(TriggerTiming.Timing.ON_TURN_START, func(_p: Dictionary) -> void:
		for relic: RelicInstance in run.relics:
			relic.reset_turn())
	# 관심 타이밍만 구독
	for timing: int in _used_timings():
		hub.subscribe(timing, _on_timing.bind(timing))


## 보유 유물이 사용하는 타이밍 집합
func _used_timings() -> Array:
	var timings: Dictionary = {}
	for relic: RelicInstance in run.relics:
		for trigger: RelicTriggerData in relic.data.triggers:
			timings[trigger.timing] = true
	return timings.keys()


func _on_timing(payload: Dictionary, timing: int) -> void:
	# 획득 순서대로 발동
	for relic: RelicInstance in run.relics:
		for i in relic.data.triggers.size():
			var trigger: RelicTriggerData = relic.data.triggers[i]
			if trigger.timing != timing:
				continue
			_try_fire(relic, i, trigger, payload)


func _try_fire(relic: RelicInstance, idx: int, trigger: RelicTriggerData, _payload: Dictionary) -> void:
	if trigger.once_per_battle and relic.fired_battle.get(idx, false):
		return
	if trigger.once_per_turn and relic.fired_turn.get(idx, false):
		return
	# 카운터형: N번째마다 발동
	if trigger.counter_max > 0:
		var c: int = int(relic.counters.get(idx, 0)) + 1
		if c < trigger.counter_max:
			relic.counters[idx] = c
			return
		relic.counters[idx] = 0

	_execute(relic, trigger)
	relic.fired_battle[idx] = true
	relic.fired_turn[idx] = true
	EventBus.relic_triggered.emit(relic.data.id)


func _execute(relic: RelicInstance, trigger: RelicTriggerData) -> void:
	if _battle == null:
		return
	var ctx := EffectContext.new(_battle, _battle.player, [_battle.player] as Array[Combatant], _battle.rng)
	ctx.source = relic
	ctx.run_state = run
	_battle.resolver.execute_effects(trigger.effects, ctx)


func relic_ids() -> Array:
	var ids: Array = []
	for relic: RelicInstance in run.relics:
		ids.append(relic.data.id)
	return ids
