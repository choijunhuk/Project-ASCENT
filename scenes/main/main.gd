extends Node
## Main — 루트 씬. SceneLoader에 화면 컨테이너를 등록하고 첫 화면을 띄운다.

@onready var screen_container: Control = %ScreenContainer


func _ready() -> void:
	SceneLoader.register_container(screen_container)
	_add_debug_panel()
	SceneLoader.change_screen_instant(Screens.MAIN_MENU)


## 디버그 빌드에서만 F1 디버그 오버레이를 붙인다.
func _add_debug_panel() -> void:
	if not GameManager.debug_enabled:
		return
	var packed: PackedScene = load("res://scenes/debug/DebugPanel.tscn")
	var panel: Node = packed.instantiate()
	add_child(panel)
