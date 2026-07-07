class_name MapGenerator
extends RefCounted
## MapGenerator — 시드 결정적 노드 맵 생성 (순수 로직).
## 경로 워킹 방식: num_paths 개의 경로를 최하단→최상단으로 걷게 해 방문 셀의 합집합이 맵이 된다.
## 각 경로가 최상단까지 도달하므로 "모든 진입점 → 보스 도달"이 구조적으로 보장된다.
##
## 재현성: 공유 RNGService 스트림을 소비하지 않고, 전달된 seed 로 독립 RNG 를 만든다.
## → 저장은 (run_seed, act) 만으로 동일 맵을 재생성할 수 있다.


## act 별 맵 시드 파생 (run_seed 로부터).
static func derive_map_seed(run_seed: int, act: int) -> int:
	return RNGService.stable_hash(str(run_seed) + "::map::" + str(act))


static func generate(seed: int, config: MapConfig, act: int = 1) -> GameMap:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var height: int = config.content_rows      # 콘텐츠 행 0..height-1, 보스는 height 행
	var width: int = config.width

	# 1) 경로 워킹으로 방문 셀 + 간선 수집
	var cells: Dictionary = {}   # "row,col" -> true
	var edges: Dictionary = {}   # "row,col" -> Dictionary(next_col -> true)
	for p in config.num_paths:
		var col: int = rng.randi_range(0, width - 1)
		_mark_cell(cells, 0, col)
		for row in range(0, height - 1):
			var ncol: int = clampi(col + rng.randi_range(-1, 1), 0, width - 1)
			_mark_cell(cells, row + 1, ncol)
			_add_edge(edges, row, col, ncol)
			col = ncol

	# 2) 셀 → 노드 id 부여 (행,열 순서로 안정적으로)
	var cell_to_id: Dictionary = {}  # "row,col" -> int
	var map := GameMap.new()
	map.act = act
	var next_id: int = 0
	for row in range(0, height):
		var cols: Array = []
		for key: String in cells:
			var parts: PackedStringArray = key.split(",")
			if int(parts[0]) == row:
				cols.append(int(parts[1]))
		cols.sort()
		for c: int in cols:
			var node := MapNode.new(next_id, row, c, MapNode.TYPE_BATTLE)
			cell_to_id["%d,%d" % [row, c]] = next_id
			map.add_node(node)
			next_id += 1

	# 3) 보스 노드 + 간선 연결
	var boss := MapNode.new(next_id, height, width / 2, MapNode.TYPE_BOSS)
	map.add_node(boss)
	map.boss_id = boss.id

	# 콘텐츠 행 간선
	for key: String in edges:
		var parts: PackedStringArray = key.split(",")
		var row: int = int(parts[0])
		var col: int = int(parts[1])
		var from_id: int = cell_to_id["%d,%d" % [row, col]]
		var from_node: MapNode = map.get_node(from_id)
		for ncol: int in edges[key]:
			from_node.next.append(cell_to_id["%d,%d" % [row + 1, ncol]])
	# 최상단 콘텐츠 행 → 보스
	for id: int in map.get_row(height - 1):
		map.get_node(id).next.append(boss.id)

	# 진입점 = 0행 노드
	for id: int in map.get_row(0):
		map.start_ids.append(id)

	# 4) 노드 타입 배치
	_assign_types(map, config, rng, height)

	return map


static func _mark_cell(cells: Dictionary, row: int, col: int) -> void:
	cells["%d,%d" % [row, col]] = true


static func _add_edge(edges: Dictionary, row: int, col: int, ncol: int) -> void:
	var key: String = "%d,%d" % [row, col]
	if not edges.has(key):
		edges[key] = {}
	edges[key][ncol] = true


static func _assign_types(map: GameMap, config: MapConfig, rng: RandomNumberGenerator, height: int) -> void:
	var last_content_row: int = height - 1
	for row in range(0, height):
		for id: int in map.get_row(row):
			var node: MapNode = map.get_node(id)
			if row == 0:
				node.type = MapNode.TYPE_BATTLE  # 첫 행은 일반 전투
			elif row == last_content_row and config.rest_before_boss:
				node.type = MapNode.TYPE_REST     # 보스 직전은 휴식
			else:
				node.type = _weighted_type(config, rng, row)


static func _weighted_type(config: MapConfig, rng: RandomNumberGenerator, row: int) -> StringName:
	var types: Array[StringName] = [MapNode.TYPE_BATTLE, MapNode.TYPE_EVENT]
	var weights: Array[float] = [config.weight_battle, config.weight_event]
	if row >= config.elite_min_row:
		types.append(MapNode.TYPE_ELITE)
		weights.append(config.weight_elite)
	if row >= config.shop_rest_min_row:
		types.append(MapNode.TYPE_SHOP)
		weights.append(config.weight_shop)
		types.append(MapNode.TYPE_REST)
		weights.append(config.weight_rest)
	var total: float = 0.0
	for w: float in weights:
		total += w
	var roll: float = rng.randf() * total
	var acc: float = 0.0
	for i in weights.size():
		acc += weights[i]
		if roll < acc:
			return types[i]
	return MapNode.TYPE_BATTLE
