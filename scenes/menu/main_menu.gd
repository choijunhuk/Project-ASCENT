extends Control
## MainMenu — 새 게임 / 이어하기 / 설정 / 종료.
## 1단계: 화면 전환 데모 수준. 이어하기는 14단계(저장)에서 활성화된다.

@onready var new_game_button: Button = %NewGameButton
@onready var continue_button: Button = %ContinueButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	continue_button.disabled = not SaveManager.has_run_save()
	new_game_button.pressed.connect(_on_new_game)
	continue_button.pressed.connect(_on_continue)
	settings_button.pressed.connect(_on_settings)
	quit_button.pressed.connect(_on_quit)
	_add_records_button()
	_add_version_label()


## 기록(메타 진행/통계) 버튼을 설정 버튼 앞에 삽입한다.
func _add_records_button() -> void:
	var button := Button.new()
	button.text = "기록"
	var parent: Node = settings_button.get_parent()
	parent.add_child(button)
	parent.move_child(button, settings_button.get_index())
	button.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"sfx_button")
		SceneLoader.change_screen(Screens.RECORDS))


func _add_version_label() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	var label := Label.new()
	label.text = "v%s" % version
	label.add_theme_font_size_override("font_size", 14)
	label.modulate = Color(0.7, 0.7, 0.75)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	label.position += Vector2(-90, -30)
	add_child(label)


func _on_new_game() -> void:
	AudioManager.play_sfx(&"sfx_button")
	SceneLoader.change_screen(Screens.CHARACTER_SELECT)


func _on_continue() -> void:
	if SaveManager.load_run():
		SceneLoader.change_screen(Screens.RUN_MAP)


func _on_settings() -> void:
	SceneLoader.change_screen(Screens.SETTINGS)


func _on_quit() -> void:
	GameManager.quit_game()
