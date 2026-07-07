extends Control
## RewardScreen — 전투 보상 수령 화면. 보상을 하나씩 수령하며 즉시 RunState 에 반영한다.
## setup(args) 로 보상 데이터를 받는다: {gold:int, cards:Array[CardData], relic:RelicData|null, next_screen}
## 카드 3택1은 스킵 가능. 수령 완료/스킵 후 "계속"으로 다음 화면 전환.

var _args: Dictionary = {}
var _reward: Dictionary = {}
var _list: VBoxContainer
var _continue_button: Button
var _card_row: HBoxContainer = null
var _gold_claimed: bool = false
var _relic_claimed: bool = false
var _potion_resolved: bool = false
var _card_resolved: bool = false


func setup(args: Dictionary) -> void:
	_args = args
	_reward = args.get("reward", {})
	_build()


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.09, 0.13)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 14)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 120)
	margin.add_theme_constant_override("margin_right", 120)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 48)
	add_child(margin)
	margin.add_child(root)

	var title := Label.new()
	title.text = "전투 보상"
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_list)

	_continue_button = Button.new()
	_continue_button.text = "계속"
	_continue_button.custom_minimum_size = Vector2(200, 50)
	_continue_button.pressed.connect(_on_continue)
	root.add_child(_continue_button)

	_populate_rewards()


func _populate_rewards() -> void:
	var gold: int = int(_reward.get("gold", 0))
	if gold > 0:
		_add_reward_button("골드 %d 획득" % gold, _claim_gold)
	else:
		_gold_claimed = true

	var relic: RelicData = _reward.get("relic", null)
	if relic != null:
		_add_reward_button("유물 획득: %s — %s" % [relic.display_name, relic.description], _claim_relic)
	else:
		_relic_claimed = true

	var potion: PotionData = _reward.get("potion", null)
	if potion != null:
		_add_reward_button("물약 획득: %s — %s" % [potion.display_name, potion.description], _claim_potion)
	else:
		_potion_resolved = true

	var cards: Array = _reward.get("cards", [])
	if cards.is_empty():
		_card_resolved = true
	else:
		_add_card_reward(cards)
	_refresh_continue()


func _claim_potion(button: Button) -> void:
	if _potion_resolved:
		return
	var potion: PotionData = _reward.get("potion", null)
	if potion == null or not RunManager.has_active_run():
		_potion_resolved = true
		_refresh_continue()
		return
	if RunManager.run_state.add_potion(potion.id):
		_potion_resolved = true
		button.queue_free()
		EventBus.reward_claimed.emit(&"potion")
	else:
		button.text = "물약 슬롯이 가득 참 (%d/%d)" % [RunManager.run_state.potions.size(), RunState.MAX_POTIONS]
		button.disabled = true
		_potion_resolved = true
	_refresh_continue()


func _add_reward_button(text: String, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 44)
	button.pressed.connect(handler.bind(button))
	_list.add_child(button)
	return button


func _add_card_reward(cards: Array) -> void:
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 6)
	_list.add_child(panel)
	var header := HBoxContainer.new()
	panel.add_child(header)
	var label := Label.new()
	label.text = "카드 보상 (1장 선택 또는 스킵)"
	label.add_theme_font_size_override("font_size", 18)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(label)
	var skip := Button.new()
	skip.text = "스킵"
	skip.pressed.connect(_skip_card.bind(panel))
	header.add_child(skip)

	_card_row = HBoxContainer.new()
	_card_row.add_theme_constant_override("separation", 10)
	panel.add_child(_card_row)
	for card_data: CardData in cards:
		var view := CardView.new()
		_card_row.add_child(view)
		view.set_card(CardInstance.new(card_data), true)
		view.clicked.connect(_on_card_chosen.bind(card_data, panel))


func _claim_gold(button: Button) -> void:
	if _gold_claimed:
		return
	_gold_claimed = true
	if RunManager.has_active_run():
		RunManager.run_state.gain_gold(int(_reward.get("gold", 0)))
	button.queue_free()
	EventBus.reward_claimed.emit(&"gold")
	_refresh_continue()


func _claim_relic(button: Button) -> void:
	if _relic_claimed:
		return
	_relic_claimed = true
	var relic: RelicData = _reward.get("relic", null)
	if relic != null and RunManager.has_active_run():
		RunManager.add_relic(relic)
	button.queue_free()
	EventBus.reward_claimed.emit(&"relic")
	_refresh_continue()


func _on_card_chosen(_view: CardView, card_data: CardData, panel: Node) -> void:
	if _card_resolved:
		return
	_card_resolved = true
	if RunManager.has_active_run():
		RunManager.run_state.add_card(CardInstance.new(card_data))
	panel.queue_free()
	EventBus.reward_claimed.emit(&"card")
	_refresh_continue()


func _skip_card(panel: Node) -> void:
	if _card_resolved:
		return
	_card_resolved = true
	panel.queue_free()
	_refresh_continue()


func _refresh_continue() -> void:
	var ready: bool = _gold_claimed and _relic_claimed and _potion_resolved and _card_resolved
	_continue_button.disabled = not ready
	_continue_button.text = "계속" if ready else "보상 처리 필요"


func _on_continue() -> void:
	var next_screen: StringName = _args.get("next_screen", Screens.MAIN_MENU)
	if _args.has("finish_run_result"):
		var result: Dictionary = (_args.get("finish_run_result", {}) as Dictionary).duplicate(true)
		if not result.is_empty() and RunManager.has_active_run():
			result["current_hp"] = RunManager.run_state.current_hp
			result["gold"] = RunManager.run_state.gold
			result["deck_size"] = RunManager.run_state.deck.size()
			result["relic_count"] = RunManager.run_state.relics.size()
			RunManager.finish_run(result)
			_args["next_args"] = {"result": result}
	SceneLoader.change_screen(next_screen, _args.get("next_args", {}))
