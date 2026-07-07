extends Control
## SettingsScreen — 볼륨(마스터/SFX) + 입력 방식 설정. 변경 즉시 적용·저장.

var _args: Dictionary = {}
var _settings: Dictionary = {}
var _input_button: Button
var _shake_button: Button
var _built: bool = false


func setup(args: Dictionary) -> void:
	_args = args
	_ensure_built()


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_settings = SaveManager.load_settings()
	_build()


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.13)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.custom_minimum_size = Vector2(480, 0)
	box.add_theme_constant_override("separation", 18)
	add_child(box)

	var title := Label.new()
	title.text = "설정"
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_add_slider(box, "마스터 볼륨", "master_volume", func(v: float) -> void: AudioManager.set_master_volume(v))
	_add_slider(box, "효과음 볼륨", "sfx_volume", func(v: float) -> void:
		AudioManager.set_sfx_volume(v)
		AudioManager.play_sfx(&"sfx_button"))

	# 입력 방식 (클릭/드래그 — 드래그는 후속 과제, 표기만 토글)
	var input_row := HBoxContainer.new()
	box.add_child(input_row)
	var input_label := Label.new()
	input_label.text = "카드 입력 방식"
	input_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_label.add_theme_font_size_override("font_size", 16)
	input_row.add_child(input_label)
	_input_button = Button.new()
	_input_button.custom_minimum_size = Vector2(160, 36)
	_input_button.pressed.connect(_toggle_input_mode)
	input_row.add_child(_input_button)
	_refresh_input_button()

	# 화면 흔들림 연출 토글
	var shake_row := HBoxContainer.new()
	box.add_child(shake_row)
	var shake_label := Label.new()
	shake_label.text = "화면 흔들림"
	shake_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_label.add_theme_font_size_override("font_size", 16)
	shake_row.add_child(shake_label)
	_shake_button = Button.new()
	_shake_button.custom_minimum_size = Vector2(160, 36)
	_shake_button.pressed.connect(_toggle_shake)
	shake_row.add_child(_shake_button)
	_refresh_shake_button()

	var back := Button.new()
	back.text = "돌아가기"
	back.custom_minimum_size = Vector2(200, 46)
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"sfx_button")
		SceneLoader.change_screen(Screens.MAIN_MENU))
	box.add_child(back)


func _add_slider(parent: Node, label_text: String, key: String, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(150, 0)
	label.add_theme_font_size_override("font_size", 16)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = float(_settings.get(key, 0.8))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(240, 0)
	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(50, 0)
	value_label.text = "%d%%" % int(slider.value * 100)
	slider.value_changed.connect(func(v: float) -> void:
		_settings[key] = v
		value_label.text = "%d%%" % int(v * 100)
		on_change.call(v)
		SaveManager.save_settings(_settings))
	row.add_child(slider)
	row.add_child(value_label)


func _toggle_input_mode() -> void:
	_settings["input_mode"] = "drag" if _settings.get("input_mode", "click") == "click" else "click"
	_refresh_input_button()
	SaveManager.save_settings(_settings)
	AudioManager.play_sfx(&"sfx_button")


func _refresh_input_button() -> void:
	var mode: String = _settings.get("input_mode", "click")
	_input_button.text = "클릭" if mode == "click" else "드래그(예정)"


func _toggle_shake() -> void:
	_settings["screen_shake"] = not bool(_settings.get("screen_shake", true))
	EnemyView.shake_enabled = _settings["screen_shake"]
	_refresh_shake_button()
	SaveManager.save_settings(_settings)
	AudioManager.play_sfx(&"sfx_button")


func _refresh_shake_button() -> void:
	_shake_button.text = "켜짐" if bool(_settings.get("screen_shake", true)) else "꺼짐"
