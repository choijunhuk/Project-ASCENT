extends Control
## RestScreen — 휴식 지점. 회복(최대 체력 30%) 또는 단련(카드 1장 강화) 중 택1.
## 선택지는 데이터 기반 목록(캐릭터/유물 훅으로 확장 가능). 하나만 선택 후 맵 복귀.

const HEAL_RATIO: float = 0.30

var _args: Dictionary = {}
var _root: VBoxContainer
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
	_build()


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.11, 0.1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_root = VBoxContainer.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_theme_constant_override("separation", 16)
	add_child(_root)

	var title := Label.new()
	title.text = "휴식 지점"
	title.add_theme_font_size_override("font_size", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(title)

	var run: RunState = RunManager.run_state
	if run == null:
		var empty := Label.new()
		empty.text = "진행 중인 런이 없습니다."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(empty)
		return
	var sub := Label.new()
	sub.text = "체력 %d/%d — 하나만 선택할 수 있다." % [run.current_hp, run.max_hp]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(sub)

	var heal_amount: int = int(round(run.max_hp * HEAL_RATIO))
	var rest_button := _choice_button("휴식 — 체력 %d 회복" % heal_amount)
	rest_button.pressed.connect(_on_rest.bind(heal_amount))
	_root.add_child(rest_button)

	var can_upgrade: bool = _has_upgradable()
	var smith_button := _choice_button("단련 — 카드 1장 강화")
	smith_button.disabled = not can_upgrade
	if not can_upgrade:
		smith_button.text += "  (강화 가능한 카드 없음)"
	smith_button.pressed.connect(_on_smith)
	_root.add_child(smith_button)


func _choice_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 56)
	return b


func _has_upgradable() -> bool:
	for card: Variant in RunManager.run_state.deck:
		if (card as CardInstance).can_upgrade():
			return true
	return false


func _on_rest(amount: int) -> void:
	RunManager.run_state.heal(amount)
	EventBus.rest_action_taken.emit(&"heal")
	_leave()


func _on_smith() -> void:
	# 강화할 카드 선택 오버레이
	var viewer := PileViewer.new()
	add_child(viewer)
	var upgradable: Array[CardInstance] = []
	for c: Variant in RunManager.run_state.deck:
		if (c as CardInstance).can_upgrade():
			upgradable.append(c)
	viewer.show_pile("강화할 카드 선택", upgradable, true)
	viewer.card_selected.connect(_confirm_smith.bind(viewer))


func _confirm_smith(view: CardView, viewer: PileViewer) -> void:
	view.card.upgrade()
	RunManager.run_state.deck_changed.emit()
	EventBus.rest_action_taken.emit(&"smith")
	viewer.queue_free()
	_leave()


func _leave() -> void:
	if SceneLoader.can_change_screen():
		SceneLoader.change_screen(_args.get("next_screen", Screens.RUN_MAP))
