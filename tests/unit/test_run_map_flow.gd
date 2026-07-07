extends AscentTestCase
## 11단계: RunMap 화면 배선 + RunState 맵 이동 규칙(선택 가능 노드/방문).

const RUN_MAP_SCENE: String = "res://scenes/map/RunMap.tscn"


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _rm() -> Node:
	return _tree().root.get_node("RunManager")


func before_each() -> void:
	# 이전 테스트의 런 상태를 초기화
	_rm().run_state = null


func test_runstate_selectable_nodes_progression() -> void:
	var run: RunState = _rm().start_run_from_character(
		_tree().root.get_node("Database").get_entry(&"characters", &"ch_novice_gladiator"), 42)
	var config: MapConfig = load("res://data/balance/map_config.tres")
	run.map_data = MapGenerator.generate(MapGenerator.derive_map_seed(run.run_seed, run.act), config)

	# 시작: 진입점만 선택 가능
	var starts: Array[int] = run.selectable_nodes()
	assert_eq(starts, (run.map_data as GameMap).start_ids, "시작 시 진입점")
	# 진입점 하나 방문 → 그 노드의 next 만 선택 가능
	var first_id: int = starts[0]
	run.visit_node(first_id)
	var next_sel: Array[int] = run.selectable_nodes()
	assert_eq(next_sel, (run.map_data as GameMap).get_node(first_id).next, "이동 후 next 선택")
	assert_true(run.visited_node_ids.has(first_id), "방문 기록")
	assert_eq(run.current_node_id, first_id)
	_rm().run_state = null


func test_run_map_scene_builds_and_shows_start_nodes() -> void:
	var ch: CharacterData = _tree().root.get_node("Database").get_entry(&"characters", &"ch_novice_gladiator")
	_rm().start_run_from_character(ch, 7)
	var packed: PackedScene = load(RUN_MAP_SCENE)
	var scene: Node = packed.instantiate()
	_tree().root.add_child(scene)
	scene.call("setup", {})
	var map: GameMap = scene.get("_map")
	assert_not_null(map, "맵 생성됨")
	assert_true(map.all_starts_reach_boss(), "맵 도달 보장")
	# 노드 버튼이 생성되고, 진입점만 활성
	var buttons: Dictionary = scene.get("_node_buttons")
	assert_eq(buttons.size(), map.node_count(), "모든 노드에 버튼")
	var canvas: Control = scene.get("_canvas")
	var root_width: float = float(_tree().root.size.x)
	assert_true(canvas.custom_minimum_size.x >= root_width,
		"맵 캔버스는 뷰포트 폭을 채워 넓은 화면에서 중앙 정렬되어야 함")
	var enabled: int = 0
	for id: int in buttons:
		if not (buttons[id] as Button).disabled:
			enabled += 1
	assert_eq(enabled, map.start_ids.size(), "진입점 노드만 선택 가능")
	scene.free()
	_rm().run_state = null


func test_map_persists_across_scene_rebuild() -> void:
	# 맵은 RunState 에 보존되어 화면 재진입 시 재생성되지 않는다
	var ch: CharacterData = _tree().root.get_node("Database").get_entry(&"characters", &"ch_novice_gladiator")
	var run: RunState = _rm().start_run_from_character(ch, 13)
	var packed: PackedScene = load(RUN_MAP_SCENE)
	var scene1: Node = packed.instantiate()
	_tree().root.add_child(scene1)
	scene1.call("setup", {})
	var map1: GameMap = scene1.get("_map")
	scene1.free()

	var scene2: Node = packed.instantiate()
	_tree().root.add_child(scene2)
	scene2.call("setup", {})
	var map2: GameMap = scene2.get("_map")
	assert_true(map1 == map2, "같은 GameMap 인스턴스 재사용(재생성 없음)")
	scene2.free()
	_rm().run_state = null


func test_pending_node_commits_on_map_return() -> void:
	var ch: CharacterData = _tree().root.get_node("Database").get_entry(&"characters", &"ch_novice_gladiator")
	var run: RunState = _rm().start_run_from_character(ch, 22)
	run.map_data = MapGenerator.generate(MapGenerator.derive_map_seed(run.run_seed, run.act),
		load("res://data/balance/map_config.tres"))
	var first_id: int = run.selectable_nodes()[0]
	run.flags["pending_node_id"] = first_id
	var packed: PackedScene = load(RUN_MAP_SCENE)
	var scene: Node = packed.instantiate()
	_tree().root.add_child(scene)
	scene.call("setup", {})
	assert_true(run.visited_node_ids.has(first_id), "복귀 시 pending 노드 방문 확정")
	assert_false(run.flags.has("pending_node_id"), "pending 플래그 제거")
	scene.free()
	_rm().run_state = null


func test_run_map_without_active_run_does_not_start_debug_run() -> void:
	var packed: PackedScene = load(RUN_MAP_SCENE)
	var scene: Node = packed.instantiate()
	_tree().root.add_child(scene)
	scene.call("setup", {})
	assert_null(_rm().run_state, "런 없이 맵 진입해도 새 런 자동 생성 금지")
	assert_null(scene.get("_map"), "맵도 생성하지 않음")
	scene.free()
