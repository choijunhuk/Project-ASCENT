extends AscentTestCase
## 17단계: AudioManager 절차적 SFX + 볼륨 + 설정 저장/로드 + 피격 연출 스모크.

func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func test_audio_manager_has_sfx() -> void:
	var am: Node = _tree().root.get_node("AudioManager")
	am.call("ensure_ready")
	var streams: Dictionary = am.get("_sfx_streams")
	for key: StringName in [&"sfx_card", &"sfx_hit", &"sfx_block", &"sfx_win", &"sfx_button"]:
		assert_true(streams.has(key), "SFX 존재: %s" % key)
		assert_true(streams[key] is AudioStreamWAV, "구운 스트림 타입")
		assert_gt((streams[key] as AudioStreamWAV).data.size(), 0, "PCM 데이터 있음")


func test_audio_play_no_crash() -> void:
	var am: Node = _tree().root.get_node("AudioManager")
	am.call("play_sfx", &"sfx_hit")   # 미등록 키/정상 키 모두 크래시 없어야
	am.call("play_sfx", &"nonexistent")
	assert_true(true, "재생 호출 크래시 없음")


func test_bgm_play_stop_no_crash() -> void:
	var am: Node = _tree().root.get_node("AudioManager")
	am.call("ensure_ready")
	var streams: Dictionary = am.get("_bgm_streams")
	assert_true(streams.has(&"bgm_default"), "기본 BGM 존재")
	assert_gt((streams[&"bgm_default"] as AudioStreamWAV).data.size(), 0, "BGM PCM 데이터 있음")
	am.call("play_bgm", &"bgm_default")
	assert_eq(am.get("_current_bgm"), &"bgm_default")
	am.call("stop_bgm")
	assert_eq(am.get("_current_bgm"), &"")


func test_volume_setters() -> void:
	var am: Node = _tree().root.get_node("AudioManager")
	am.call("set_master_volume", 0.5)
	assert_eq(am.get("master_volume"), 0.5)
	am.call("set_master_volume", 2.0)  # 클램프
	assert_eq(am.get("master_volume"), 1.0)
	am.call("set_sfx_volume", 0.3)
	assert_eq(am.get("sfx_volume"), 0.3)


func test_settings_save_load_roundtrip() -> void:
	var sm: Node = _tree().root.get_node("SaveManager")
	var s: Dictionary = {"master_volume": 0.4, "sfx_volume": 0.6, "input_mode": "drag"}
	sm.call("save_settings", s)
	var loaded: Dictionary = sm.call("load_settings")
	assert_eq(loaded["master_volume"], 0.4)
	assert_eq(loaded["sfx_volume"], 0.6)
	assert_eq(loaded["input_mode"], "drag")
	# 기본값 병합 확인 (누락 키는 기본값)
	sm.call("save_settings", {"master_volume": 0.2})
	var partial: Dictionary = sm.call("load_settings")
	assert_eq(partial["master_volume"], 0.2)
	assert_true(partial.has("sfx_volume"), "누락 키는 기본값 병합")
	# 정리
	if FileAccess.file_exists("user://save/settings.json"):
		DirAccess.remove_absolute("user://save/settings.json")


func test_settings_screen_builds() -> void:
	var packed: PackedScene = load("res://scenes/ui/SettingsScreen.tscn")
	var screen: Node = packed.instantiate()
	_tree().root.add_child(screen)
	screen.call("setup", {})
	assert_gt(screen.get_child_count(), 0, "설정 화면 구성됨")
	assert_true((screen.get("_input_button") as Button).disabled, "미구현 입력 모드는 토글 금지")
	screen.free()


func test_enemy_view_play_hit_no_crash() -> void:
	# 연출 호출이 로직과 무관하게 안전한지
	var view := EnemyView.new()
	_tree().root.add_child(view)
	var ed := EnemyData.new()
	ed.id = &"e"
	ed.min_hp = 20
	ed.max_hp = 20
	var mv := EnemyMoveData.new()
	mv.id = &"m"
	var eff := EffectData.new()
	eff.effect_type = EffectData.EffectType.DEAL_DAMAGE
	eff.amount = 1
	mv.effects = [eff] as Array[EffectData]
	ed.moves = [mv] as Array[EnemyMoveData]
	var enemy := EnemyInstance.new(ed, RNGService.new(1))
	view.bind(enemy, null)
	view.play_hit(5, 0)
	view.play_hit(0, 3)
	assert_true(true, "피격 연출 크래시 없음")
	view.free()
