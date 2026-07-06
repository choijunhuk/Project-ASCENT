extends AscentTestCase
## PlayerProfile(메타 진행/통계) 테스트 — 기록 누적·최고 승천·직렬화 라운드트립.

func test_record_increments_totals() -> void:
	var p := PlayerProfile.new()
	p.record({"character": "ch_novice_gladiator", "ascension": 0, "act": 1, "won": false, "turns": 5})
	p.record({"character": "ch_novice_gladiator", "ascension": 2, "act": 3, "won": true, "turns": 40})
	assert_eq(p.total_runs, 2, "총 런 2")
	assert_eq(p.total_wins, 1, "승리 1")
	assert_between(p.win_rate(), 0.49, 0.51, "승률 0.5")


func test_best_ascension_only_counts_wins() -> void:
	var p := PlayerProfile.new()
	# 승천 5 패배는 최고 기록에 반영되지 않음
	p.record({"character": "ch_venom_agent", "ascension": 5, "act": 2, "won": false, "turns": 20})
	assert_eq(p.best_ascension_for(&"ch_venom_agent"), -1, "패배는 최고 승천에 미반영")
	p.record({"character": "ch_venom_agent", "ascension": 3, "act": 3, "won": true, "turns": 30})
	assert_eq(p.best_ascension_for(&"ch_venom_agent"), 3, "승천 3 승리 기록")
	# 더 낮은 승천 승리는 최고치를 낮추지 않음
	p.record({"character": "ch_venom_agent", "ascension": 1, "act": 3, "won": true, "turns": 28})
	assert_eq(p.best_ascension_for(&"ch_venom_agent"), 3, "최고치 유지")


func test_history_newest_first_and_capped() -> void:
	var p := PlayerProfile.new()
	for i in range(PlayerProfile.HISTORY_CAP + 5):
		p.record({"character": "ch_novice_gladiator", "ascension": i, "act": 1, "won": false, "turns": i})
	assert_eq(p.history.size(), PlayerProfile.HISTORY_CAP, "히스토리 상한 적용")
	# 최신이 맨 앞
	assert_eq(int(p.history[0]["ascension"]), PlayerProfile.HISTORY_CAP + 4, "최신 기록이 앞")


func test_serialization_roundtrip() -> void:
	var p := PlayerProfile.new()
	p.record({"character": "ch_bulwark_warden", "ascension": 4, "act": 3, "won": true, "turns": 33})
	p.record({"character": "ch_novice_gladiator", "ascension": 0, "act": 2, "won": false, "turns": 12})
	var restored: PlayerProfile = PlayerProfile.from_dict(p.to_dict())
	assert_eq(restored.total_runs, p.total_runs, "총 런 보존")
	assert_eq(restored.total_wins, p.total_wins, "승리 보존")
	assert_eq(restored.best_ascension_for(&"ch_bulwark_warden"), 4, "최고 승천 보존")
	assert_eq(restored.history.size(), p.history.size(), "히스토리 보존")
	assert_eq(String(restored.history[0]["character"]), "ch_novice_gladiator", "히스토리 순서 보존")


func test_from_empty_dict_is_safe() -> void:
	var p: PlayerProfile = PlayerProfile.from_dict({})
	assert_eq(p.total_runs, 0, "빈 dict → 0 런")
	assert_eq(p.history.size(), 0, "빈 dict → 빈 히스토리")
