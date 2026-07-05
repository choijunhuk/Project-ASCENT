extends Control
## 플레이스홀더 화면 (1단계용) — 화면 이름과 "메인 메뉴로" 버튼만 표시한다.
## 각 화면이 실제 구현되는 단계에서 이 스크립트를 교체한다.

var _args: Dictionary = {}


func setup(args: Dictionary) -> void:
	_args = args


func _ready() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)

	var title := Label.new()
	title.text = "[ %s ]" % name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	box.add_child(title)

	var note := Label.new()
	note.text = "구현 예정 화면 (플레이스홀더)"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)

	var back := Button.new()
	back.text = "메인 메뉴로"
	back.pressed.connect(func() -> void:
		SceneLoader.change_screen(Screens.MAIN_MENU))
	box.add_child(back)
