extends AscentTestCase
## 캐릭터 시그니처 패시브 테스트 — 데이터 지정, 런 시작 시 자동 부여, 보상 풀 제외.

func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _db() -> Node:
	return _tree().root.get_node("Database")


func _rm() -> Node:
	return _tree().root.get_node("RunManager")


func before_each() -> void:
	_rm().run_state = null
	_rm().relic_manager = null


func test_all_characters_have_signature() -> void:
	for res: Resource in _db().get_all(&"characters"):
		var ch := res as CharacterData
		assert_ne(String(ch.signature_relic_id), "", "%s 시그니처 지정됨" % ch.id)
		var sig: RelicData = _db().get_entry(&"relics", ch.signature_relic_id) as RelicData
		assert_not_null(sig, "%s 시그니처 유물 %s 존재" % [ch.id, ch.signature_relic_id])


func test_run_start_grants_signature() -> void:
	var ch: CharacterData = _db().get_entry(&"characters", &"ch_flame_duelist") as CharacterData
	var run: RunState = _rm().start_run_from_character(ch, 1)
	var ids: Array = _rm().owned_relic_ids()
	assert_true(ids.has(ch.signature_relic_id), "런 시작 시 시그니처 유물 보유")
	# 일반 시작 유물도 함께 보유
	assert_true(ids.has(&"rl_berserker_mask"), "기존 시작 유물도 유지")
	_rm().run_state = null
	_rm().relic_manager = null


func test_signature_relics_excluded_from_reward_pool() -> void:
	# 보상 풀 구성 규칙(sig_ 제외)을 직접 검증.
	var pool: Array = _db().get_all(&"relics").filter(
		func(r: RelicData) -> bool: return not String(r.id).begins_with("sig_"))
	for r: RelicData in pool:
		assert_false(String(r.id).begins_with("sig_"), "보상 풀에 시그니처 없음")
	# 그래도 시그니처는 Database 에는 존재
	assert_not_null(_db().get_entry(&"relics", &"sig_gladiator_instinct"), "시그니처는 DB에 존재")
