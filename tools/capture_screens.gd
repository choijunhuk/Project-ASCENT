extends SceneTree
## 스크린샷 캡처 도구 (출시 마무리). 주요 화면을 실제 렌더해 PNG로 저장한다.
## 실행: xvfb-run -a -s "-screen 0 1920x1080x24" \
##          godot --path . --script res://tools/capture_screens.gd
## 산출물: screenshots/*.png (git 미추적 — 배포/문서용으로만 사용)

const OUT_DIR: String = "res://screenshots"


func _initialize() -> void:
	await _run()


func _run() -> void:
	# --script 모드에서는 오토로드 전역 식별자가 컴파일 시점에 안 보이므로 노드로 접근.
	var loader: Node = root.get_node("SceneLoader")
	var db: Node = root.get_node("Database")
	var rm: Node = root.get_node("RunManager")

	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var container := Control.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(container)
	loader.register_container(container)

	loader.change_screen_instant(Screens.MAIN_MENU)
	await _capture("01_main_menu")

	loader.change_screen_instant(Screens.CHARACTER_SELECT)
	await _capture("02_character_select")

	# 맵·전투 캡처를 위해 런 시작
	var novice: CharacterData = db.get_entry(&"characters", &"ch_novice_gladiator") as CharacterData
	rm.start_run_from_character(novice, 4242)
	loader.change_screen_instant(Screens.RUN_MAP)
	await _capture("03_run_map")

	loader.change_screen_instant(Screens.BATTLE,
		{"enemy_ids": [&"en_gnawer_rat"], "battle_type": &"normal"})
	await _capture("04_battle")

	loader.change_screen_instant(Screens.SETTINGS)
	await _capture("05_settings")

	print("스크린샷 캡처 완료")
	quit(0)


func _capture(shot_name: String) -> void:
	# 레이아웃 확정 + 렌더 완료를 기다린다.
	for _i in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var path: String = "%s/%s.png" % [OUT_DIR, shot_name]
	var err: int = img.save_png(path)
	if err == OK:
		print("저장: ", path)
	else:
		push_error("저장 실패 %s: %d" % [path, err])
