extends AscentTestCase
## 업적 + 해금 시스템 테스트.

func _win(profile: PlayerProfile, character: String, ascension: int) -> void:
	profile.record({"character": character, "ascension": ascension, "act": 4, "won": true, "turns": 30})


func test_first_win_achievement() -> void:
	var p := PlayerProfile.new()
	assert_true(Achievements.newly_earned(p).is_empty(), "런 없으면 업적 없음")
	_win(p, "ch_novice_gladiator", 0)
	var earned: Array = Achievements.newly_earned(p)
	assert_true(earned.has(&"ach_first_win"), "첫 승리 업적 획득")


func test_ascension_achievement_threshold() -> void:
	var p := PlayerProfile.new()
	_win(p, "ch_venom_agent", 4)
	assert_false(Achievements.newly_earned(p).has(&"ach_climber"), "승천 4는 미달")
	_win(p, "ch_venom_agent", 5)
	assert_true(Achievements.newly_earned(p).has(&"ach_climber"), "승천 5 클리어 업적")


func test_character_count_achievement() -> void:
	var p := PlayerProfile.new()
	_win(p, "ch_novice_gladiator", 0)
	_win(p, "ch_venom_agent", 0)
	assert_false(Achievements.newly_earned(p).has(&"ach_versatile"), "2명은 미달")
	_win(p, "ch_bulwark_warden", 0)
	assert_true(Achievements.newly_earned(p).has(&"ach_versatile"), "3명 완주 업적")


func test_newly_earned_excludes_already_owned() -> void:
	var p := PlayerProfile.new()
	_win(p, "ch_novice_gladiator", 0)
	p.achievements.append(&"ach_first_win")
	assert_false(Achievements.newly_earned(p).has(&"ach_first_win"), "이미 보유한 업적은 제외")


# ── 해금 ─────────────────────────────────────────────────────
func test_base_characters_always_unlocked() -> void:
	var p := PlayerProfile.new()
	for cid: StringName in [&"ch_novice_gladiator", &"ch_bulwark_warden", &"ch_venom_agent"]:
		assert_true(Achievements.is_character_unlocked(cid, p), "%s 기본 해금" % cid)


func test_locked_characters_require_achievement() -> void:
	var p := PlayerProfile.new()
	assert_false(Achievements.is_character_unlocked(&"ch_flame_duelist", p), "첫 승리 전 잠김")
	assert_false(Achievements.is_character_unlocked(&"ch_blood_berserker", p), "승천 5 전 잠김")
	p.achievements.append(&"ach_first_win")
	assert_true(Achievements.is_character_unlocked(&"ch_flame_duelist", p), "첫 승리 후 불꽃 검객 해금")
	assert_false(Achievements.is_character_unlocked(&"ch_blood_berserker", p), "아직 광전사는 잠김")
	p.achievements.append(&"ach_climber")
	assert_true(Achievements.is_character_unlocked(&"ch_blood_berserker", p), "승천5 업적 후 광전사 해금")


func test_achievements_persist_roundtrip() -> void:
	var p := PlayerProfile.new()
	p.achievements.append(&"ach_first_win")
	p.achievements.append(&"ach_climber")
	var restored: PlayerProfile = PlayerProfile.from_dict(p.to_dict())
	assert_true(restored.has_achievement(&"ach_first_win"), "업적 저장 라운드트립")
	assert_eq(restored.achievements.size(), 2, "업적 개수 보존")
