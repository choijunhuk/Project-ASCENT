extends Node
## Main — 루트 씬. SceneLoader에 화면 컨테이너를 등록하고 첫 화면을 띄운다.

@onready var screen_container: Control = %ScreenContainer


func _ready() -> void:
	SceneLoader.register_container(screen_container)
	SceneLoader.change_screen_instant(Screens.MAIN_MENU)
