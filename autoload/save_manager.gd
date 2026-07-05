extends Node
## SaveManager — 직렬화/역직렬화 + 파일 IO 스텁 (14단계에서 실제 구현).
## 포맷: JSON. 콘텐츠는 전부 id로 저장하고 로드 시 Database에서 재해석한다.

const SAVE_DIR: String = "user://save"
const RUN_SAVE_PATH: String = "user://save/run_save.json"
const PROFILE_PATH: String = "user://save/profile.json"
const SETTINGS_PATH: String = "user://save/settings.json"
const SAVE_VERSION: int = 1


func has_run_save() -> bool:
	return FileAccess.file_exists(RUN_SAVE_PATH)


func save_run() -> bool:
	push_warning("SaveManager.save_run: 14단계에서 구현 예정")
	return false


func load_run() -> bool:
	push_warning("SaveManager.load_run: 14단계에서 구현 예정")
	return false


func delete_run_save() -> void:
	if has_run_save():
		DirAccess.remove_absolute(RUN_SAVE_PATH)
