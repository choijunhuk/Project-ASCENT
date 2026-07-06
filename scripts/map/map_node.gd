class_name MapNode
extends RefCounted
## MapNode — 맵의 노드 1개. 순수 데이터.

const TYPE_BATTLE := &"battle"
const TYPE_ELITE := &"elite"
const TYPE_EVENT := &"event"
const TYPE_SHOP := &"shop"
const TYPE_REST := &"rest"
const TYPE_BOSS := &"boss"

var id: int = -1
var row: int = 0
var col: int = 0
var type: StringName = TYPE_BATTLE
## 다음 행에서 이 노드와 간선으로 이어진 노드 id 목록
var next: Array[int] = []


func _init(p_id: int = -1, p_row: int = 0, p_col: int = 0, p_type: StringName = TYPE_BATTLE) -> void:
	id = p_id
	row = p_row
	col = p_col
	type = p_type


func to_dict() -> Dictionary:
	return {"id": id, "row": row, "col": col, "type": String(type), "next": next.duplicate()}


static func from_dict(d: Dictionary) -> MapNode:
	var node := MapNode.new(int(d["id"]), int(d["row"]), int(d["col"]), StringName(d["type"]))
	for n: Variant in d.get("next", []):
		node.next.append(int(n))
	return node
