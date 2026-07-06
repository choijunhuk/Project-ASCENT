extends AscentTestCase
## 11단계 DoD: 시드 고정 시 동일 맵 + 모든 진입점→보스 도달 보장 + 배치 규칙.

var config: MapConfig


func before_each() -> void:
	config = load("res://data/balance/map_config.tres")


func _serialize(map: GameMap) -> String:
	# 결정성 비교용 안정 직렬화 (노드 id/타입/간선)
	var parts: PackedStringArray = []
	var ids: Array = map.nodes.keys()
	ids.sort()
	for id: int in ids:
		var n: MapNode = map.get_node(id)
		var nexts: Array = n.next.duplicate()
		nexts.sort()
		parts.append("%d:%d,%d:%s:%s" % [n.id, n.row, n.col, n.type, str(nexts)])
	return "|".join(parts)


func test_same_seed_same_map() -> void:
	var a: GameMap = MapGenerator.generate(12345, config)
	var b: GameMap = MapGenerator.generate(12345, config)
	assert_eq(_serialize(a), _serialize(b), "같은 시드 → 동일 맵")


func test_different_seed_different_map() -> void:
	var a: GameMap = MapGenerator.generate(1, config)
	var b: GameMap = MapGenerator.generate(2, config)
	assert_ne(_serialize(a), _serialize(b), "다른 시드 → 다른 맵")


func test_all_starts_reach_boss() -> void:
	for seed in [1, 7, 42, 100, 999, 20260706]:
		var map: GameMap = MapGenerator.generate(seed, config)
		assert_true(map.all_starts_reach_boss(), "모든 진입점→보스 도달 (seed=%d)" % seed)
		assert_gt(map.start_ids.size(), 0, "진입점 존재 (seed=%d)" % seed)


func test_structure_rows_and_boss() -> void:
	var map: GameMap = MapGenerator.generate(555, config)
	assert_eq(map.rows.size(), config.content_rows + 1, "콘텐츠 %d행 + 보스행" % config.content_rows)
	assert_eq(map.get_row(config.content_rows).size(), 1, "보스행 노드 1개")
	var boss: MapNode = map.get_node(map.boss_id)
	assert_eq(boss.type, MapNode.TYPE_BOSS)
	assert_true(boss.next.is_empty(), "보스는 다음 노드 없음")


func test_type_placement_rules() -> void:
	# 여러 시드에 걸쳐 규칙 위반이 없어야 한다
	for seed in [3, 11, 77, 404, 2024]:
		var map: GameMap = MapGenerator.generate(seed, config)
		for id: int in map.nodes:
			var n: MapNode = map.get_node(id)
			if n.type == MapNode.TYPE_BOSS:
				continue
			# 0행은 전투
			if n.row == 0:
				assert_eq(n.type, MapNode.TYPE_BATTLE, "0행은 전투 (seed=%d)" % seed)
			# 엘리트는 elite_min_row 이상
			if n.type == MapNode.TYPE_ELITE:
				assert_true(n.row >= config.elite_min_row, "엘리트 최소 행 (seed=%d, row=%d)" % [seed, n.row])
			# 상점/휴식은 shop_rest_min_row 이상 (보스 직전 휴식 행 제외)
			if n.type == MapNode.TYPE_SHOP:
				assert_true(n.row >= config.shop_rest_min_row, "상점 최소 행 (seed=%d)" % seed)
			# 보스 직전 콘텐츠 행은 전부 휴식
			if n.row == config.content_rows - 1 and config.rest_before_boss:
				assert_eq(n.type, MapNode.TYPE_REST, "보스 직전 휴식 (seed=%d)" % seed)


func test_selectable_from() -> void:
	var map: GameMap = MapGenerator.generate(88, config)
	# 런 시작(-1) → 진입점
	var starts: Array[int] = map.selectable_from(-1)
	assert_eq(starts, map.start_ids, "시작 시 진입점 선택 가능")
	# 진입점의 다음 = 그 노드의 next
	var first: MapNode = map.get_node(map.start_ids[0])
	assert_eq(map.selectable_from(first.id), first.next, "노드 이동 시 next 만 선택 가능")
	assert_gt(first.next.size(), 0, "진입점은 다음 노드를 가진다")


func test_serialize_roundtrip() -> void:
	var map: GameMap = MapGenerator.generate(2026, config)
	var restored: GameMap = GameMap.from_dict(map.to_dict())
	assert_eq(_serialize(restored), _serialize(map), "직렬화 왕복 동등")
	assert_eq(restored.boss_id, map.boss_id)
	assert_eq(restored.start_ids, map.start_ids)
	assert_true(restored.all_starts_reach_boss(), "복원 맵도 도달 보장")


func test_derive_map_seed_stable() -> void:
	assert_eq(MapGenerator.derive_map_seed(999, 1), MapGenerator.derive_map_seed(999, 1), "동일 (seed,act) 동일")
	assert_ne(MapGenerator.derive_map_seed(999, 1), MapGenerator.derive_map_seed(999, 2), "act 다르면 다름")
	assert_ne(MapGenerator.derive_map_seed(1, 1), MapGenerator.derive_map_seed(2, 1), "run_seed 다르면 다름")
