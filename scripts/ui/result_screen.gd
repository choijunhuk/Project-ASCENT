extends Control
## ResultScreen — 종료된 런 결과 요약. RunManager.finish_run() 이후의 payload 를 표시한다.

var _args: Dictionary = {}
var _main_button: Button
var _built: bool = false


func setup(args: Dictionary) -> void:
	_args = args
	if is_inside_tree():
		_rebuild_ui()


func _ready() -> void:
	if not _built:
		_build_ui()


func default_focus_control() -> Control:
	return _main_button


func _build_ui() -> void:
	_built = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.075, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var raw_result: Variant = _args.get("result", {})
	var result: Dictionary = raw_result if raw_result is Dictionary else {}
	var won: bool = bool(result.get("won", false))

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	var title := Label.new()
	title.text = "승천 성공" if won else "런 종료"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.modulate = Color(0.75, 1.0, 0.72) if won else Color(1.0, 0.64, 0.58)
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = _summary_text(result)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.modulate = Color(0.86, 0.86, 0.9)
	box.add_child(subtitle)

	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 28)
	stats.add_theme_constant_override("v_separation", 8)
	box.add_child(stats)
	_add_stat(stats, "도달 층", "%d층" % int(result.get("act", 1)))
	_add_stat(stats, "턴 수", "%d턴" % int(result.get("turns", 0)))
	_add_stat(stats, "체력", "%d / %d" % [int(result.get("current_hp", 0)), int(result.get("max_hp", 0))])
	_add_stat(stats, "골드", "%d" % int(result.get("gold", 0)))
	_add_stat(stats, "덱", "%d장" % int(result.get("deck_size", 0)))
	_add_stat(stats, "유물", "%d개" % int(result.get("relic_count", 0)))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)

	_main_button = Button.new()
	_main_button.text = "메인 메뉴"
	_main_button.custom_minimum_size = Vector2(150, 44)
	_main_button.pressed.connect(func() -> void:
		SceneLoader.change_screen(Screens.MAIN_MENU))
	buttons.add_child(_main_button)

	var records_button := Button.new()
	records_button.text = "기록 보기"
	records_button.custom_minimum_size = Vector2(150, 44)
	records_button.pressed.connect(func() -> void:
		SceneLoader.change_screen(Screens.RECORDS))
	buttons.add_child(records_button)

	var retry_button := Button.new()
	retry_button.text = "새 게임"
	retry_button.custom_minimum_size = Vector2(150, 44)
	retry_button.pressed.connect(func() -> void:
		SceneLoader.change_screen(Screens.CHARACTER_SELECT))
	buttons.add_child(retry_button)


func _add_stat(parent: GridContainer, label_text: String, value_text: String) -> void:
	var label := Label.new()
	label.text = label_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.modulate = Color(0.62, 0.64, 0.7)
	parent.add_child(label)

	var value := Label.new()
	value.text = value_text
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	value.add_theme_font_size_override("font_size", 17)
	parent.add_child(value)


func _summary_text(result: Dictionary) -> String:
	if result.is_empty():
		return "결과 정보를 찾을 수 없습니다."
	var character: String = String(result.get("character", ""))
	var asc: int = int(result.get("ascension", 0))
	var outcome: String = "승리" if bool(result.get("won", false)) else "패배"
	return "%s · 승천 %d · %s" % [character, asc, outcome]


func _rebuild_ui() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_main_button = null
	_built = false
	_build_ui()
