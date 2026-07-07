class_name PileViewer
extends Control
## PileViewer — 더미(뽑기/버림/소멸/덱) 카드 목록을 스크롤 그리드로 열람하는 오버레이.
## 전투 위에 덮어씌우는 오버레이라 SceneLoader 화면 전환이 아니라 add_child 로 붙인다.
## 기본은 열람용이지만, 선택형 화면은 card_selected 시그널을 구독할 수 있다.

signal closed()
signal card_selected(view: CardView)

var _built: bool = false
var _title_label: Label
var _grid: HFlowContainer


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	# CanvasLayer 하위 Control 은 오프셋까지 지정해야 뷰포트를 채운다
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.82)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP  # 뒤 클릭 차단
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 26)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)
	var close := Button.new()
	close.text = "닫기 (X)"
	close.custom_minimum_size = Vector2(120, 40)
	close.pressed.connect(_on_close)
	header.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_grid = HFlowContainer.new()
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)


## 카드 목록을 표시. sort_by_name=true 면 뽑기 순서를 감추기 위해 이름순 정렬.
func show_pile(title: String, cards: Array[CardInstance], sort_by_name: bool = false) -> void:
	_ensure_built()
	_title_label.text = "%s (%d장)" % [title, cards.size()]
	for child: Node in _grid.get_children():
		child.queue_free()
	var ordered: Array[CardInstance] = cards.duplicate()
	if sort_by_name:
		ordered.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
			return a.get_display_name() < b.get_display_name())
	if ordered.is_empty():
		var empty := Label.new()
		empty.add_theme_font_size_override("font_size", 16)
		empty.text = "(비어 있음)"
		_grid.add_child(empty)
		return
	for card: CardInstance in ordered:
		var view := CardView.new()
		_grid.add_child(view)
		view.set_card(card, true)
		view.clicked.connect(func(clicked: CardView) -> void:
			card_selected.emit(clicked))


func _on_close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_close()
