class_name GameMap
extends RefCounted
## GameMap — 한 층(Act)의 노드 그래프. 순수 데이터 + 조회/검증.

var act: int = 1
var nodes: Dictionary = {}     # int -> MapNode
var rows: Array = []           # Array[Array[int]] : 행별 노드 id
var start_ids: Array[int] = [] # 최하단 행(진입점) 노드 id
var boss_id: int = -1


func add_node(node: MapNode) -> void:
	nodes[node.id] = node
	while rows.size() <= node.row:
		rows.append([] as Array[int])
	rows[node.row].append(node.id)


func get_node(id: int) -> MapNode:
	return nodes.get(id, null)


func get_row(r: int) -> Array:
	return rows[r] if r >= 0 and r < rows.size() else []


func node_count() -> int:
	return nodes.size()


## start_id 에서 boss 까지 next 간선으로 도달 가능한지 (BFS)
func is_reachable_to_boss(start_id: int) -> bool:
	if boss_id < 0:
		return false
	var visited: Dictionary = {}
	var queue: Array[int] = [start_id]
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		if cur == boss_id:
			return true
		if visited.has(cur):
			continue
		visited[cur] = true
		var node: MapNode = get_node(cur)
		if node != null:
			for nxt: int in node.next:
				queue.append(nxt)
	return false


func all_starts_reach_boss() -> bool:
	if start_ids.is_empty():
		return false
	for sid: int in start_ids:
		if not is_reachable_to_boss(sid):
			return false
	return true


## 현재 노드에서 선택 가능한 다음 노드 id 목록.
## current_id < 0 (런 시작)이면 진입점 노드들.
func selectable_from(current_id: int) -> Array[int]:
	if current_id < 0:
		return start_ids.duplicate()
	var node: MapNode = get_node(current_id)
	return node.next.duplicate() if node != null else ([] as Array[int])


func to_dict() -> Dictionary:
	var node_dicts: Array = []
	for id: int in nodes:
		node_dicts.append(nodes[id].to_dict())
	return {
		"act": act,
		"nodes": node_dicts,
		"start_ids": start_ids.duplicate(),
		"boss_id": boss_id,
	}


static func from_dict(d: Dictionary) -> GameMap:
	var map := GameMap.new()
	map.act = int(d.get("act", 1))
	map.boss_id = int(d.get("boss_id", -1))
	for raw: Variant in d.get("nodes", []):
		map.add_node(MapNode.from_dict(raw))
	for sid: Variant in d.get("start_ids", []):
		map.start_ids.append(int(sid))
	return map
