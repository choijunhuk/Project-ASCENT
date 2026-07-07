extends AscentTestCase
## 14단계 DoD: 저장→로드 라운드트립 동등성 + JSON 직렬화 안전성 + 마이그레이션.

var content: ContentIndex
var save_mgr: Node


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func before_each() -> void:
	content = ContentIndex.new()
	for cat: StringName in ["cards", "relics", "characters", "enemies", "balance"]:
		content.load_dir(cat, "res://data/%s" % cat)
	save_mgr = _tree().root.get_node("SaveManager")


## 진행 상태를 흉내낸 런 구성 (덱 강화/유물 카운터/방문/플래그/RNG 소비)
func _make_run() -> RunState:
	var ch: CharacterData = content.get_entry(&"characters", &"ch_novice_gladiator") as CharacterData
	var run := RunState.new(&"ch_novice_gladiator", ch.max_hp, 137, 4242)
	run.current_hp = 44
	run.act = 1
	for card_data: CardData in ch.starting_deck:
		run.deck.append(CardInstance.new(card_data))
	# 덱 일부 강화
	for i in run.deck.size():
		if (run.deck[i] as CardInstance).can_upgrade() and i % 3 == 0:
			(run.deck[i] as CardInstance).upgrade()
	# 유물 + 카운터
	var relic: RelicData = content.get_entry(&"relics", &"rl_battle_drum") as RelicData
	var inst := RelicInstance.new(relic)
	inst.counters[0] = 3
	run.relics.append(inst)
	# 방문/노드/이벤트로그/플래그
	run.visit_node(2)
	run.visit_node(5)
	run.log_event({"type": "test", "text": "샘플"})
	run.flags["card_removals"] = 2
	run.flags["used_events"] = ["ev_wandering_medic"]
	run.flags["rare_pity"] = 0.08
	# 저장 불가 항목(Resource 참조)도 섞어 필터링 검증
	run.flags["shop_5"] = {"cards": [content.get_entry(&"cards", &"atk_strike_basic")]}
	# RNG 소비
	for i in 17:
		run.rng.randi_range(RNGService.STREAM_CARD_REWARDS, 0, 1000)
	return run


func test_json_stringify_parse_roundtrip() -> void:
	var run: RunState = _make_run()
	var payload: Dictionary = save_mgr.call("serialize_run", run)
	var text: String = JSON.stringify(payload)
	var parsed: Variant = JSON.parse_string(text)
	assert_not_null(parsed, "JSON 파싱 성공 (직렬화 불가 항목 없음)")
	assert_true(parsed is Dictionary)
	assert_eq(int(parsed["save_version"]), 1)


func test_flags_filtered_to_json_safe() -> void:
	var run: RunState = _make_run()
	var d: Dictionary = run.to_save_dict()
	var flags: Dictionary = d["flags"]
	assert_true(flags.has("card_removals"), "primitive 플래그 유지")
	assert_true(flags.has("used_events"))
	assert_false(flags.has("shop_5"), "Resource 참조 플래그 제외")


func test_run_roundtrip_equivalence() -> void:
	var run: RunState = _make_run()
	var payload: Dictionary = save_mgr.call("serialize_run", run)
	# JSON 을 실제로 한 번 통과시켜 정밀도/타입 손실까지 검증
	var text: String = JSON.stringify(payload)
	var reparsed: Dictionary = JSON.parse_string(text)
	var restored: RunState = save_mgr.call("deserialize_run", reparsed, content)

	assert_eq(restored.run_seed, run.run_seed, "시드 보존")
	assert_eq(restored.character_id, run.character_id)
	assert_eq(restored.max_hp, run.max_hp)
	assert_eq(restored.current_hp, run.current_hp)
	assert_eq(restored.gold, run.gold)
	assert_eq(restored.act, run.act)
	assert_eq(restored.current_node_id, run.current_node_id)
	assert_eq(restored.visited_node_ids, run.visited_node_ids)

	# 덱: id + 강화 여부 동등
	assert_eq(restored.deck.size(), run.deck.size(), "덱 크기 보존")
	for i in run.deck.size():
		var a := run.deck[i] as CardInstance
		var b := restored.deck[i] as CardInstance
		assert_eq(b.base_data.id, a.base_data.id, "카드 id 보존 (i=%d)" % i)
		assert_eq(b.is_upgraded, a.is_upgraded, "강화 여부 보존 (i=%d)" % i)

	# 유물: id + 카운터 동등
	assert_eq(restored.relics.size(), 1)
	var ra := run.relics[0] as RelicInstance
	var rb := restored.relics[0] as RelicInstance
	assert_eq(rb.data.id, ra.data.id)
	assert_eq(int(rb.counters.get(0, -1)), 3, "유물 카운터 보존")

	assert_eq(restored.flags.get("card_removals"), 2)
	assert_eq(restored.event_log.size(), 1)


func test_rng_state_reproduces_after_load() -> void:
	# 로드된 런의 RNG 가 이후 동일한 수열을 낸다 (JSON 문자열 인코딩으로 정밀도 보존)
	var run: RunState = _make_run()
	var payload: Dictionary = save_mgr.call("serialize_run", run)
	var reparsed: Dictionary = JSON.parse_string(JSON.stringify(payload))
	var restored: RunState = save_mgr.call("deserialize_run", reparsed, content)
	for i in 20:
		assert_eq(
			restored.rng.randi_range(RNGService.STREAM_CARD_REWARDS, 0, 100000),
			run.rng.randi_range(RNGService.STREAM_CARD_REWARDS, 0, 100000),
			"로드 후 RNG 수열 일치 (i=%d)" % i)


func test_file_save_and_load() -> void:
	# 실제 파일 저장 → RunManager 로 로드까지 왕복
	var rm: Node = _tree().root.get_node("RunManager")
	var run: RunState = _make_run()
	rm.run_state = run
	rm.relic_manager = RelicManager.new(run)
	assert_true(save_mgr.call("save_run"), "파일 저장 성공")
	assert_true(save_mgr.call("has_run_save"), "세이브 존재")

	rm.run_state = null
	rm.relic_manager = null
	assert_true(save_mgr.call("load_run"), "파일 로드 성공")
	assert_not_null(rm.run_state, "런 복원")
	assert_eq(rm.run_state.gold, 137)
	assert_eq(rm.run_state.current_hp, 44)
	assert_not_null(rm.relic_manager, "유물 관리자 재생성")
	assert_not_null(rm.run_state.map_data, "맵 재생성")
	assert_true((rm.run_state.map_data as GameMap).all_starts_reach_boss(), "복원 맵 유효")

	# 정리
	save_mgr.call("delete_run_save")
	assert_false(save_mgr.call("has_run_save"), "삭제됨")
	rm.run_state = null
	rm.relic_manager = null


func test_finish_run_records_and_deletes_run_save() -> void:
	var rm: Node = _tree().root.get_node("RunManager")
	var run: RunState = _make_run()
	rm.run_state = run
	rm.relic_manager = RelicManager.new(run)
	assert_true(save_mgr.call("save_run"), "종료 전 세이브 생성")
	assert_true(save_mgr.call("has_run_save"), "세이브 존재")
	var before: PlayerProfile = save_mgr.call("load_profile")
	rm.call("finish_run", {
		"character": String(run.character_id),
		"ascension": run.ascension,
		"act": run.act,
		"won": false,
		"turns": 9,
	})
	var after: PlayerProfile = save_mgr.call("load_profile")
	assert_null(rm.run_state, "런 상태 정리")
	assert_false(save_mgr.call("has_run_save"), "종료 후 세이브 삭제")
	assert_eq(after.total_runs, before.total_runs + 1, "프로필에 1회 기록")
	rm.run_state = null
	rm.relic_manager = null


func test_migration_hook_passes_through() -> void:
	var run: RunState = _make_run()
	var payload: Dictionary = save_mgr.call("serialize_run", run)
	# 버전 필드 유지
	var restored: RunState = save_mgr.call("deserialize_run", payload, content)
	assert_eq(restored.gold, run.gold, "현재 버전은 변환 없이 통과")
