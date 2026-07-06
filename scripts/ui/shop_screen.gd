extends Control
## ShopScreen — 상점. 카드/유물 구매 + 카드 제거 서비스. 구매 즉시 RunState 반영.
## 재고는 RunState 에 노드 단위로 보존한다(재진입 시 동일 재고).

var _args: Dictionary = {}
var _stock: Dictionary = {}
var _gold_label: Label
var _card_row: HBoxContainer
var _relic_row: HBoxContainer
var _removal_button: Button
var _built: bool = false


func setup(args: Dictionary) -> void:
	_args = args
	_start()


func _ready() -> void:
	call_deferred("_start")


func _start() -> void:
	if _built:
		return
	_built = true
	_ensure_stock()
	_build()
	_refresh()


func _ensure_stock() -> void:
	var run: RunState = RunManager.run_state
	if run == null:
		return
	# 이 노드의 상점 재고를 flags 에 보존 (재진입 시 동일)
	var key: String = "shop_%d" % run.current_node_id
	if run.flags.has(key):
		_stock = run.flags[key]
		return
	var config: ShopConfig = Database.get_entry(&"balance", &"shop_config") as ShopConfig
	if config == null:
		config = ShopConfig.new()
	var character: CharacterData = Database.get_entry(&"characters", run.character_id) as CharacterData
	var gen := ShopGenerator.new(config)
	_stock = gen.generate(run.rng, character.card_pool if character else [],
		Database.get_all(&"relics"), RunManager.owned_relic_ids(),
		int(run.flags.get("card_removals", 0)))
	run.flags[key] = _stock


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.1, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 48)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "상점"
	title.add_theme_font_size_override("font_size", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_gold_label = Label.new()
	_gold_label.add_theme_font_size_override("font_size", 20)
	header.add_child(_gold_label)

	root.add_child(_label("카드", 20))
	_card_row = HBoxContainer.new()
	_card_row.add_theme_constant_override("separation", 10)
	root.add_child(_card_row)

	root.add_child(_label("유물", 20))
	_relic_row = HBoxContainer.new()
	_relic_row.add_theme_constant_override("separation", 10)
	root.add_child(_relic_row)

	_removal_button = Button.new()
	_removal_button.custom_minimum_size = Vector2(260, 40)
	_removal_button.pressed.connect(_toggle_removal)
	root.add_child(_removal_button)

	var leave := Button.new()
	leave.text = "상점을 나선다"
	leave.custom_minimum_size = Vector2(200, 46)
	leave.pressed.connect(_on_leave)
	root.add_child(leave)


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	return l


func _refresh() -> void:
	var run: RunState = RunManager.run_state
	_gold_label.text = "골드 %d" % run.gold
	for row: HBoxContainer in [_card_row, _relic_row]:
		for child: Node in row.get_children():
			child.queue_free()
	for entry: Dictionary in _stock.get("cards", []):
		_add_shop_item(_card_row, (entry["card"] as CardData).display_name, entry["price"],
			_buy_card.bind(entry))
	for entry: Dictionary in _stock.get("relics", []):
		_add_shop_item(_relic_row, (entry["relic"] as RelicData).display_name, entry["price"],
			_buy_relic.bind(entry))
	var rprice: int = int(_stock.get("removal_price", 60))
	_removal_button.text = "카드 제거 서비스 (%d골드)" % rprice
	_removal_button.disabled = run.gold < rprice or run.deck.is_empty()


func _add_shop_item(row: HBoxContainer, name: String, price: int, handler: Callable) -> void:
	var run: RunState = RunManager.run_state
	var button := Button.new()
	button.custom_minimum_size = Vector2(150, 90)
	button.text = "%s\n%d골드" % [name, price]
	button.disabled = run.gold < price
	if run.gold < price:
		button.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	button.pressed.connect(handler)
	row.add_child(button)


func _buy_card(entry: Dictionary) -> void:
	var run: RunState = RunManager.run_state
	if not run.spend_gold(int(entry["price"])):
		return
	run.add_card(CardInstance.new(entry["card"] as CardData))
	_stock["cards"].erase(entry)
	EventBus.shop_purchase.emit((entry["card"] as CardData).id, int(entry["price"]))
	_refresh()


func _buy_relic(entry: Dictionary) -> void:
	var run: RunState = RunManager.run_state
	if not run.spend_gold(int(entry["price"])):
		return
	run.relics.append(entry["relic"] as RelicData)
	EventBus.relic_added.emit((entry["relic"] as RelicData).id)
	_stock["relics"].erase(entry)
	_refresh()


func _toggle_removal() -> void:
	var run: RunState = RunManager.run_state
	var price: int = int(_stock.get("removal_price", 60))
	if run.gold < price or run.deck.is_empty():
		return
	# 덱에서 제거할 카드를 고르는 오버레이 (PileViewer 재사용)
	var viewer := PileViewer.new()
	add_child(viewer)
	var deck_copy: Array[CardInstance] = []
	for c: Variant in run.deck:
		deck_copy.append(c)
	viewer.show_pile("제거할 카드 선택 (%d골드)" % price, deck_copy, true)
	# 뷰어의 카드뷰 클릭 → 제거
	for child: Node in viewer.get("_grid").get_children():
		if child is CardView:
			(child as CardView).clicked.connect(_confirm_removal.bind(viewer))


func _confirm_removal(view: CardView, viewer: PileViewer) -> void:
	var run: RunState = RunManager.run_state
	var price: int = int(_stock.get("removal_price", 60))
	if not run.spend_gold(price):
		return
	run.remove_card(view.card)
	run.flags["card_removals"] = int(run.flags.get("card_removals", 0)) + 1
	# 재고의 제거 가격 갱신
	var config: ShopConfig = Database.get_entry(&"balance", &"shop_config") as ShopConfig
	if config != null:
		_stock["removal_price"] = config.removal_price(int(run.flags["card_removals"]))
	viewer.queue_free()
	_refresh()


func _on_leave() -> void:
	SceneLoader.change_screen(_args.get("next_screen", Screens.RUN_MAP))
