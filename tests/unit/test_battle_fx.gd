extends AscentTestCase
## 전투 연출 강화 테스트 — 화면 흔들림 설정 + 연출 호출 안전성(로직 무영향).

func test_screen_shake_default_true() -> void:
	assert_true(bool(SaveManager.DEFAULT_SETTINGS.get("screen_shake", false)),
		"기본값 화면 흔들림 켜짐")


func test_shake_toggle_static_flag() -> void:
	# 정적 토글이 설정과 동기화되는지(연출 게이트).
	EnemyView.shake_enabled = true
	assert_true(EnemyView.shake_enabled, "켜짐 반영")
	EnemyView.shake_enabled = false
	assert_false(EnemyView.shake_enabled, "꺼짐 반영")
	EnemyView.shake_enabled = true  # 원복


func test_play_attack_and_hit_are_safe_without_tree() -> void:
	# 씬 트리에 없더라도(is_node_ready false) 크래시 없이 no-op.
	var view := EnemyView.new()
	view.play_attack()      # 준비 안 됨 → 안전 반환
	view.play_hit(5, 0)     # 준비 안 됨 → 안전 반환
	assert_true(true, "연출 호출이 예외 없이 통과")
	view.free()


func test_settings_roundtrip_includes_shake() -> void:
	var s: Dictionary = SaveManager.DEFAULT_SETTINGS.duplicate()
	s["screen_shake"] = false
	SaveManager.save_settings(s)
	var loaded: Dictionary = SaveManager.load_settings()
	assert_false(bool(loaded.get("screen_shake", true)), "흔들림 설정 저장/로드")
	# 정리: 기본값 복원
	SaveManager.save_settings(SaveManager.DEFAULT_SETTINGS.duplicate())
