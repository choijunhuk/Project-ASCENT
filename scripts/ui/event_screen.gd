extends Control
## EventScreen — 이벤트 화면. EventData 를 표시하고 선택지→결과를 처리한다.
## setup(args): {event_id?, next_screen}. event_id 없으면 층/once_per_run 규칙으로 추첨.

var _args: Dictionary = {}
var _event: EventData
var _title: Label
var _desc: Label
var _choice_box: VBoxContainer
var _result_label: Label
var _continue_button: Button


func setup(args: Dictionary) -> void:
	_args = args
	_start()


func _ready() -> void:
	call_deferred("_start")


func _start() -> void:
	if _event != null:
		return
	_event = _resolve_event()
	_build()


func _resolve_event() -> EventData:
	var run: RunState = RunManager.run_state
	var explicit: StringName = _args.get("event_id", &"")
	if explicit != &"":
		return Database.get_entry(&"events", explicit) as EventData
	# 층/once_per_run 규칙으로 후보 추림 → 가중치 추첨
	var used: Array = run.flags.get("used_events", []) if run != null else []
	var candidates: Array = []
	var weights: Array[float] = []
	for res: Resource in Database.get_all(&"events"):
		var ev := res as EventData
		if run != null and (run.act < ev.min_act or run.act > ev.max_act):
			continue
		if ev.once_per_run and used.has(String(ev.id)):
			continue
		candidates.append(ev)
		weights.append(ev.weight)
	if candidates.is_empty():
		return Database.get_all(&"events")[0] as EventData if not Database.get_all(&"events").is_empty() else null
	var idx: int = run.rng.weighted_pick(RNGService.STREAM_EVENTS, weights) if run != null else 0
	return candidates[idx if idx >= 0 else 0] as EventData


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.14)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 100)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 32)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_title)

	_desc = Label.new()
	_desc.add_theme_font_size_override("font_size", 17)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(0, 80)
	root.add_child(_desc)

	root.add_child(HSeparator.new())

	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 8)
	root.add_child(_choice_box)

	_result_label = Label.new()
	_result_label.add_theme_font_size_override("font_size", 17)
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.modulate = Color(1.0, 0.95, 0.7)
	root.add_child(_result_label)

	_continue_button = Button.new()
	_continue_button.text = "계속"
	_continue_button.custom_minimum_size = Vector2(180, 46)
	_continue_button.visible = false
	_continue_button.pressed.connect(_on_continue)
	root.add_child(_continue_button)

	if _event == null:
		_result_label.text = "(이벤트를 불러올 수 없습니다)"
		_continue_button.visible = true
		return
	_title.text = _event.title
	_desc.text = _event.description
	_render_choices()


func _render_choices() -> void:
	var run: RunState = RunManager.run_state
	if run == null:
		_result_label.text = "진행 중인 런이 없어 이벤트 선택지를 사용할 수 없습니다."
		_continue_button.visible = true
		return
	for choice: EventChoiceData in _event.choices:
		var eval: Dictionary = EventResolver.evaluate_conditions(choice.conditions, run)
		var button := Button.new()
		button.text = choice.text if eval["met"] else "%s  — %s" % [choice.text, eval["reason"]]
		button.custom_minimum_size = Vector2(0, 44)
		button.disabled = not eval["met"]
		if eval["met"]:
			button.pressed.connect(_on_choice.bind(choice))
		else:
			button.modulate = Color(0.6, 0.6, 0.6)
		_choice_box.add_child(button)


func _on_choice(choice: EventChoiceData) -> void:
	var run: RunState = RunManager.run_state
	if _event.once_per_run and run != null:
		var used: Array = run.flags.get("used_events", [])
		used.append(String(_event.id))
		run.flags["used_events"] = used
	var outcome: EventOutcomeData = EventResolver.pick_outcome(run.rng, choice)
	var result: Dictionary = EventResolver.apply_outcome(outcome, run, Database)
	for child: Node in _choice_box.get_children():
		child.queue_free()
	_result_label.text = result["text"]
	if result["transition"] == &"battle":
		# 결과 표시 후 전투로 — "계속"이 전투를 시작
		_continue_button.text = "전투 시작"
		_continue_button.pressed.disconnect(_on_continue)
		_continue_button.pressed.connect(_go_battle.bind(result))
	elif result["transition"] == &"shop":
		_continue_button.text = "상점으로"
		_continue_button.pressed.disconnect(_on_continue)
		_continue_button.pressed.connect(_go_shop)
	_continue_button.visible = true


func _go_battle(result: Dictionary) -> void:
	SceneLoader.change_screen(Screens.BATTLE, {
		"enemy_ids": result["enemies"],
		"battle_type": result["battle_type"],
		"next_screen": _args.get("next_screen", Screens.RUN_MAP),
	})


func _go_shop() -> void:
	SceneLoader.change_screen(Screens.SHOP, {
		"next_screen": _args.get("next_screen", Screens.RUN_MAP),
	})


func _on_continue() -> void:
	if SceneLoader.can_change_screen():
		SceneLoader.change_screen(_args.get("next_screen", Screens.RUN_MAP))
