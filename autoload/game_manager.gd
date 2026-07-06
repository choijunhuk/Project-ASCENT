extends Node
## GameManager — 앱 전역 상태. 의도적으로 최소한만 갖는다.

enum AppMode { MENU, IN_RUN, RESULT }

var app_mode: AppMode = AppMode.MENU
## 릴리즈 빌드에서 false — DebugPanel 등 개발 기능 게이트
var debug_enabled: bool = OS.is_debug_build()


func quit_game() -> void:
	get_tree().quit()
