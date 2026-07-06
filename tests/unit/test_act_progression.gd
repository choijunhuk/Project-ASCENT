extends AscentTestCase
## 층(Act) 진행·범위 스코핑 테스트 (포스트-데모 콘텐츠 확장).
## - EnemyData.appears_in_act 범위 판정
## - RunState 층 클리어/전진 규칙
## - Database 에 층별 일반/엘리트/보스가 모두 존재하는지 (콘텐츠 커버리지)

var _index: ContentIndex


func before_each() -> void:
	if _index != null:
		return
	_index = ContentIndex.new()
	_index.load_dir(&"enemies", "res://data/enemies")
	_index.load_dir(&"characters", "res://data/characters")


# ── EnemyData 층 범위 ────────────────────────────────────────
func test_enemy_appears_in_act_range() -> void:
	var e := EnemyData.new()
	e.min_act = 2
	e.max_act = 2
	assert_false(e.appears_in_act(1), "2층 전용은 1층 미등장")
	assert_true(e.appears_in_act(2), "2층 등장")
	assert_false(e.appears_in_act(3), "2층 전용은 3층 미등장")


func test_enemy_default_act_span_all() -> void:
	var e := EnemyData.new()
	assert_true(e.appears_in_act(1) and e.appears_in_act(3), "기본값은 전 층 등장(하위 호환)")


# ── RunState 층 전진 ─────────────────────────────────────────
func test_run_state_final_act() -> void:
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 42)
	assert_false(run.is_final_act(), "1층은 마지막 층 아님")
	run.act = RunState.FINAL_ACT
	assert_true(run.is_final_act(), "마지막 층 도달")


func test_advance_act_resets_map_progress() -> void:
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 42)
	run.act = 1
	run.current_node_id = 5
	run.visited_node_ids = [0, 3, 5]
	run.map_data = null  # 다음 층 진입 시 재생성됨
	run.advance_act()
	assert_eq(run.act, 2, "층 +1")
	assert_eq(run.current_node_id, -1, "노드 진행 초기화")
	assert_eq(run.visited_node_ids.size(), 0, "방문 기록 초기화")
	assert_null(run.map_data, "맵은 재생성 대상이므로 비움")


func test_is_act_cleared_needs_boss_visited() -> void:
	var config := MapConfig.new()
	var seed: int = MapGenerator.derive_map_seed(999, 1)
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 999)
	run.map_data = MapGenerator.generate(seed, config, 1)
	assert_false(run.is_act_cleared(), "보스 미방문 시 미클리어")
	# 보스 노드를 찾아 방문 처리
	var map := run.map_data as GameMap
	var boss_id: int = -1
	for id: int in map.nodes:
		if map.get_node(id).type == &"boss":
			boss_id = id
			break
	assert_gt(boss_id, -1, "맵에 보스 노드 존재")
	run.visited_node_ids.append(boss_id)
	assert_true(run.is_act_cleared(), "보스 방문 후 클리어")


# ── 콘텐츠 커버리지: 각 층에 일반/엘리트/보스 존재 ───────────
func test_every_act_has_full_encounter_set() -> void:
	for act: int in range(1, RunState.FINAL_ACT + 1):
		var normals: int = 0
		var elites: int = 0
		var bosses: int = 0
		for res: Resource in _index.get_all(&"enemies"):
			var e := res as EnemyData
			if not e.appears_in_act(act):
				continue
			if e.is_boss:
				bosses += 1
			elif e.is_elite:
				elites += 1
			else:
				normals += 1
		assert_gt(normals, 0, "%d층 일반 적 존재" % act)
		assert_gt(elites, 0, "%d층 엘리트 존재" % act)
		assert_eq(bosses, 1, "%d층 보스 정확히 1종" % act)


# ── 신규 캐릭터 무결성 ───────────────────────────────────────
func test_new_characters_valid() -> void:
	for cid: StringName in [&"ch_bulwark_warden", &"ch_venom_agent"]:
		var ch: CharacterData = _index.get_entry(&"characters", cid) as CharacterData
		assert_not_null(ch, "캐릭터 %s 로드" % cid)
		if ch == null:
			continue
		assert_gt(ch.max_hp, 0, "%s 체력 양수" % cid)
		assert_gt(ch.starting_deck.size(), 0, "%s 시작 덱 존재" % cid)
		assert_gt(ch.card_pool.size(), 8, "%s 카드 풀 9종+ (보상 추첨용)" % cid)
		for card: Variant in ch.starting_deck:
			assert_not_null(card, "%s 덱에 null 카드 없음" % cid)
