extends Node
## RunManager — 현재 런(RunState)의 보유·수명 관리.
## RunState는 순수 클래스이므로, 전역 시그널(EventBus) 중계는 여기서 담당한다.

var run_state: RunState = null


func has_active_run() -> bool:
	return run_state != null and not run_state.is_dead()


## 새 런 시작. 캐릭터 데이터 연동(4단계) 전까지는 기본 수치로 생성한다.
func start_new_run(character_id: StringName, run_seed: int = 0, max_hp: int = 70, gold: int = 99) -> RunState:
	run_state = RunState.new(character_id, max_hp, gold, run_seed)
	_connect_relays(run_state)
	GameManager.app_mode = GameManager.AppMode.IN_RUN
	EventBus.run_started.emit(character_id, run_state.run_seed)
	return run_state


func end_run(victory: bool) -> void:
	GameManager.app_mode = GameManager.AppMode.RESULT
	EventBus.run_ended.emit(victory)
	run_state = null


func _connect_relays(state: RunState) -> void:
	state.hp_changed.connect(func(current: int, max_hp: int, delta: int) -> void:
		EventBus.player_hp_changed.emit(current, max_hp, delta))
	state.gold_changed.connect(func(current: int, delta: int) -> void:
		EventBus.gold_changed.emit(current, delta))
	state.deck_changed.connect(func() -> void:
		EventBus.deck_changed.emit())
