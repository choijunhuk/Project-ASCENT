extends Control
## RunMap — 노드 기반 맵 화면. RunState 의 GameMap 을 표시하고 이동을 처리한다.
## 노드 선택 → pending_node 기록 → 노드 완료 후 맵 복귀 시 RunState.visit_node 확정.
## 각 노드 완료 후 이 화면으로 복귀하도록 next_screen 을 RUN_MAP 으로 넘긴다.

const NODE_SIZE: Vector2 = Vector2(64, 64)
const COL_SPACING: float = 150.0
const ROW_SPACING: float = 74.0
const CANVAS_MARGIN_X: float = 96.0
const CANVAS_MARGIN_Y: float = 80.0
const PENDING_NODE_FLAG: String = "pending_node_id"

const TYPE_LABEL: Dictionary = {
	&"battle": "전투", &"elite": "정예", &"event": "?", &"shop": "상점", &"rest": "휴식", &"boss": "보스",
}
const TYPE_COLOR: Dictionary = {
	&"battle": Color(0.75, 0.75, 0.8), &"elite": Color(1.0, 0.5, 0.5),
	&"event": Color(0.6, 0.85, 1.0), &"shop": Color(1.0, 0.9, 0.5),
	&"rest": Color(0.6, 1.0, 0.7), &"boss": Color(1.0, 0.4, 0.4),
}

var _map: GameMap
var _node_buttons: Dictionary = {}  # int -> Button
var _lines: Control
var _scroll: ScrollContainer
var _canvas: Control
var _no_run_built: bool = false


func setup(_args: Dictionary) -> void:
	_start()


func _ready() -> void:
	call_deferred("_start")


func _start() -> void:
	if _map != null:
		return
	if not RunManager.has_active_run():
		_build_no_run()
		return
	# 직전 층의 보스를 잡고 돌아온 경우 다음 층으로 진입(맵 재생성).
	var run: RunState = RunManager.run_state
	_commit_pending_node(run)
	if run != null and run.is_act_cleared() and not run.is_final_act():
		run.advance_act()
	_ensure_map()
	_build_ui()
	_render_map()
	# 노드 완료 후 맵 복귀 = 자동 저장 시점 (런 시작 시에도 초기 저장)
	SaveManager.autosave()


func _commit_pending_node(run: RunState) -> void:
	if run == null or not run.flags.has(PENDING_NODE_FLAG):
		return
	var node_id: int = int(run.flags.get(PENDING_NODE_FLAG, -1))
	run.flags.erase(PENDING_NODE_FLAG)
	if node_id >= 0 and not run.visited_node_ids.has(node_id):
		run.visit_node(node_id)


func _build_no_run() -> void:
	if _no_run_built:
		return
	_no_run_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.09, 0.12)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var label := Label.new()
	label.text = "진행 중인 런이 없습니다"
	label.add_theme_font_size_override("font_size", 28)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	var button := Button.new()
	button.text = "메인 메뉴"
	button.custom_minimum_size = Vector2(180, 44)
	button.pressed.connect(func() -> void:
		SceneLoader.change_screen(Screens.MAIN_MENU))
	box.add_child(button)


func _ensure_map() -> void:
	var run: RunState = RunManager.run_state
	if run == null:
		return
	if run.map_data == null:
		var config: MapConfig = Database.get_entry(&"balance", &"map_config") as MapConfig
		if config == null:
			config = MapConfig.new()
		var seed: int = MapGenerator.derive_map_seed(run.run_seed, run.act)
		run.map_data = MapGenerator.generate(seed, config, run.act)
	_map = run.map_data


func _build_ui() -> void:
	if _scroll != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.09, 0.12)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var title := Label.new()
	title.text = "%d층 지도" % _map.act
	title.add_theme_font_size_override("font_size", 24)
	title.position = Vector2(24, 16)
	add_child(title)

	var hud := Label.new()
	hud.name = "Hud"
	hud.add_theme_font_size_override("font_size", 16)
	hud.position = Vector2(24, 50)
	add_child(hud)

	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_top = 84
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)

	_canvas = Control.new()
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_update_canvas_size()
	_scroll.add_child(_canvas)

	_lines = Control.new()
	_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_edges)
	_canvas.add_child(_lines)


func _update_canvas_size() -> void:
	if _canvas == null or _map == null:
		return
	var max_cols: int = _map.rows.reduce(func(acc: int, r: Array) -> int: return maxi(acc, r.size()), 1)
	var min_width: float = max_cols * COL_SPACING + CANVAS_MARGIN_X * 2.0
	var tree := Engine.get_main_loop() as SceneTree
	var viewport_width: float = 960.0
	if tree != null and tree.root != null:
		viewport_width = maxf(viewport_width, float(tree.root.size.x))
	elif is_inside_tree():
		viewport_width = maxf(viewport_width, get_viewport_rect().size.x)
	var width: float = maxf(min_width, viewport_width)
	var height: float = (_map.rows.size() + 1) * ROW_SPACING + CANVAS_MARGIN_Y
	_canvas.custom_minimum_size = Vector2(width, height)
	_canvas.size = _canvas.custom_minimum_size
	if _lines != null:
		_lines.custom_minimum_size = _canvas.custom_minimum_size


func _node_position(node: MapNode) -> Vector2:
	# 아래(0행)가 화면 하단, 위로 갈수록 상단. 행을 뒤집어 배치.
	var row_count: int = _map.rows.size()
	var y: float = (row_count - 1 - node.row) * ROW_SPACING + CANVAS_MARGIN_Y
	var row_ids: Array = _map.get_row(node.row)
	var idx: int = row_ids.find(node.id)
	var count: int = row_ids.size()
	var canvas_w: float = _canvas.custom_minimum_size.x
	var x: float = canvas_w * 0.5 + (idx - (count - 1) * 0.5) * COL_SPACING
	return Vector2(x, y)


func _render_map() -> void:
	for child: Node in _node_buttons.values():
		child.queue_free()
	_node_buttons.clear()
	_update_canvas_size()
	var selectable: Array[int] = RunManager.run_state.selectable_nodes()
	var visited: Array[int] = RunManager.run_state.visited_node_ids
	for id: int in _map.nodes:
		var node: MapNode = _map.get_node(id)
		var button := Button.new()
		button.text = TYPE_LABEL.get(node.type, "?")
		button.custom_minimum_size = NODE_SIZE
		button.size = NODE_SIZE
		button.position = _node_position(node) - NODE_SIZE * 0.5
		button.add_theme_font_size_override("font_size", 13)
		var is_selectable: bool = selectable.has(id)
		var is_visited: bool = visited.has(id)
		button.disabled = not is_selectable
		var base: Color = TYPE_COLOR.get(node.type, Color.WHITE)
		if is_visited:
			button.modulate = base.darkened(0.5)
		elif is_selectable:
			button.modulate = base
		else:
			button.modulate = base.darkened(0.25)
		if is_selectable:
			button.pressed.connect(_on_node_pressed.bind(node))
		_canvas.add_child(button)
		_node_buttons[id] = button
	_lines.queue_redraw()
	_update_hud()
	# 진입 시 하단(진입점) 이 보이도록 스크롤을 맞춘다
	call_deferred("_scroll_to_current")


func _scroll_to_current() -> void:
	if _scroll == null:
		return
	# 아직 이동 전이면 맨 아래(진입점), 이동 중이면 현재 노드 근처로
	if RunManager.run_state.current_node_id < 0:
		_scroll.scroll_vertical = int(_canvas.custom_minimum_size.y)
	else:
		var node: MapNode = _map.get_node(RunManager.run_state.current_node_id)
		if node != null:
			_scroll.scroll_vertical = int(_node_position(node).y - _scroll.size.y * 0.5)


func _draw_edges() -> void:
	for id: int in _map.nodes:
		var node: MapNode = _map.get_node(id)
		var from: Vector2 = _node_position(node)
		for nxt: int in node.next:
			var to: Vector2 = _node_position(_map.get_node(nxt))
			_lines.draw_line(from, to, Color(0.4, 0.4, 0.45), 2.0)


func _update_hud() -> void:
	var run: RunState = RunManager.run_state
	var hud: Label = get_node_or_null("Hud")
	if hud != null:
		var asc: String = "   승천 %d" % run.ascension if run.ascension > 0 else ""
		hud.text = "체력 %d/%d   골드 %d   유물 %d%s   시드 %d" % [
			run.current_hp, run.max_hp, run.gold, run.relics.size(), asc, run.run_seed]


func _on_node_pressed(node: MapNode) -> void:
	var run: RunState = RunManager.run_state
	if run == null or not run.selectable_nodes().has(node.id):
		return
	run.flags[PENDING_NODE_FLAG] = node.id
	match node.type:
		&"battle", &"elite", &"boss":
			_enter_battle(node)
		&"event":
			SceneLoader.change_screen(Screens.EVENT, {"next_screen": Screens.RUN_MAP})
		&"shop":
			SceneLoader.change_screen(Screens.SHOP, {"next_screen": Screens.RUN_MAP})
		&"rest":
			SceneLoader.change_screen(Screens.REST, {"next_screen": Screens.RUN_MAP})
		_:
			SceneLoader.change_screen(Screens.RUN_MAP)


func _enter_battle(node: MapNode) -> void:
	var battle_type: StringName = node.type if node.type != &"battle" else &"normal"
	var enemy_ids: Array = _pick_encounter(node.type)
	# 마지막 층 보스 처치 시 결과 화면(런 승리), 그 외 보스는 맵 복귀 후 다음 층 진입.
	var next_screen: StringName = Screens.RUN_MAP
	if node.type == &"boss" and RunManager.run_state.is_final_act():
		next_screen = Screens.RESULT
	SceneLoader.change_screen(Screens.BATTLE, {
		"enemy_ids": enemy_ids,
		"battle_type": battle_type,
		"next_screen": next_screen,
	})


## 노드 타입별 인카운터 선택: Database 의 적을 is_elite/is_boss 로 분류해 현재 층에서 추첨.
func _pick_encounter(node_type: StringName) -> Array:
	var want_elite: bool = node_type == &"elite"
	var want_boss: bool = node_type == &"boss"
	var act: int = RunManager.run_state.act
	var pool: Array = []
	for res: Resource in Database.get_all(&"enemies"):
		var e := res as EnemyData
		if not e.appears_in_act(act):
			continue
		if want_boss and e.is_boss:
			pool.append(e.id)
		elif want_elite and e.is_elite:
			pool.append(e.id)
		elif not want_boss and not want_elite and not e.is_boss and not e.is_elite:
			pool.append(e.id)
	# 해당 층 전용 풀이 비면 층 무관 전체에서 다시 추첨(안전망).
	if pool.is_empty():
		for res: Resource in Database.get_all(&"enemies"):
			var e := res as EnemyData
			if want_boss == e.is_boss and want_elite == e.is_elite:
				pool.append(e.id)
	if pool.is_empty():
		pool = [&"en_gnawer_rat"]
	var rng: RNGService = RunManager.run_state.rng
	# 엘리트·보스는 항상 단일. 일반 전투만 확률적으로 무리 구성.
	var group_size: int = 1
	if not want_elite and not want_boss:
		var config: MapConfig = Database.get_entry(&"balance", &"map_config") as MapConfig
		if config != null and rng.chance(RNGService.STREAM_MAP, config.normal_multi_enemy_chance):
			group_size = rng.randi_range(RNGService.STREAM_MAP, 2, maxi(2, config.normal_multi_enemy_max))
	var ids: Array = []
	for _i in range(group_size):
		ids.append(rng.pick(RNGService.STREAM_MAP, pool))
	return ids
