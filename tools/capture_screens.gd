extends SceneTree
## 스크린샷 캡처 도구 (출시 마무리). 주요 화면을 실제 렌더해 PNG로 저장한다.
## 실행: tools/capture_screens.sh
## 주의: --headless/dummy display driver는 실제 viewport texture를 제공하지 않는다.
## 산출물: screenshots/*.png (git 미추적 — 배포/문서용으로만 사용)

const OUT_DIR: String = "res://screenshots"
const VIEWPORT_SIZE: Vector2i = Vector2i(1920, 1080)


func _initialize() -> void:
	await _run()


func _run() -> void:
	# --script 모드에서는 오토로드 전역 식별자가 컴파일 시점에 안 보이므로 노드로 접근.
	var loader: Node = root.get_node("SceneLoader")
	var db: Node = root.get_node("Database")
	var rm: Node = root.get_node("RunManager")
	root.size = VIEWPORT_SIZE

	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var container := Control.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(container)
	loader.register_container(container)

	loader.change_screen_instant(Screens.MAIN_MENU)
	if not await _capture("01_main_menu"):
		return

	loader.change_screen_instant(Screens.CHARACTER_SELECT)
	if not await _capture("02_character_select"):
		return

	# 맵·전투 캡처를 위해 런 시작
	var novice: CharacterData = db.get_entry(&"characters", &"ch_novice_gladiator") as CharacterData
	rm.start_run_from_character(novice, 4242)
	loader.change_screen_instant(Screens.RUN_MAP)
	if not await _capture("03_run_map"):
		return

	loader.change_screen_instant(Screens.BATTLE,
		{"enemy_ids": [&"en_gnawer_rat"], "battle_type": &"normal"})
	if not await _capture("04_battle"):
		return

	loader.change_screen_instant(Screens.SETTINGS)
	if not await _capture("05_settings"):
		return

	print("스크린샷 캡처 완료")
	quit(0)


func _capture(shot_name: String) -> bool:
	if not _can_capture_viewport():
		printerr("캡처 실패: 현재 display driver(%s)는 viewport PNG 캡처를 지원하지 않습니다. tools/capture_screens.sh로 실제 렌더러(macOS 창 또는 Linux Xvfb)를 사용하세요." % DisplayServer.get_name())
		quit(1)
		return false
	# 레이아웃 확정 + 렌더 완료를 기다린다.
	for _i in range(10):
		await process_frame
	var draw_done: bool = false
	var mark_draw_done := func() -> void:
		draw_done = true
	RenderingServer.frame_post_draw.connect(mark_draw_done, Object.CONNECT_ONE_SHOT)
	for _i in range(30):
		if draw_done:
			break
		await process_frame
	var texture: ViewportTexture = root.get_texture()
	if texture == null:
		printerr("캡처 실패: 현재 display driver가 viewport texture를 제공하지 않습니다. --headless/dummy 환경에서는 PNG 캡처가 불가능합니다.")
		quit(1)
		return false
	var img: Image = texture.get_image()
	if img == null or img.is_empty():
		printerr("캡처 실패: viewport image가 비어 있습니다. 실제 display driver로 다시 실행하세요.")
		quit(1)
		return false
	var path: String = "%s/%s.png" % [OUT_DIR, shot_name]
	var err: int = img.save_png(path)
	if err == OK:
		print("저장: ", path)
		return true
	printerr("저장 실패 %s: %d" % [path, err])
	quit(1)
	return false


func _can_capture_viewport() -> bool:
	var display_name: String = String(DisplayServer.get_name()).to_lower()
	return not (display_name == "headless" or display_name == "dummy")
