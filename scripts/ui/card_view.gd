class_name CardView
extends PanelContainer
## CardView — 카드 1장의 시각 표현 (전투/보상/상점/덱보기 공용).
## 자식 노드를 코드로 구성하되 멱등 지연 빌드(_ensure_built)로 만들어,
## _ready 타이밍과 무관하게 set_card/refresh 가 안전하게 동작한다.
## 로직은 갖지 않는다 — 클릭을 시그널로 올려보내고 표시만 한다.

signal clicked(view: CardView)

const CARD_TYPE_NAMES: Dictionary = {
	CardData.CardType.ATTACK: "공격",
	CardData.CardType.SKILL: "스킬",
	CardData.CardType.POWER: "파워",
	CardData.CardType.STATUS: "상태",
	CardData.CardType.CURSE: "저주",
}

var card: CardInstance = null
var playable: bool = true
var selected: bool = false

var _built: bool = false
var _cost_label: Label
var _name_label: Label
var _type_label: Label
var _desc_label: Label
var _badge_row: HBoxContainer
var _art_rect: TextureRect


func _ready() -> void:
	_ensure_built()
	_render()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	custom_minimum_size = Vector2(150, 210)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(header)
	_cost_label = _make_label(header, 22)
	_cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_cost_label.custom_minimum_size = Vector2(28, 0)
	_type_label = _make_label(header, 12)
	_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_type_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_name_label = _make_label(vbox, 16)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# 아트 영역: art_path 가 있으면 여기 그림을 넣고, 없으면 숨겨 텍스트로 폴백.
	_art_rect = TextureRect.new()
	_art_rect.custom_minimum_size = Vector2(0, 72)
	_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_rect.visible = false
	vbox.add_child(_art_rect)

	vbox.add_child(HSeparator.new())

	_desc_label = _make_label(vbox, 13)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_desc_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	_badge_row = HBoxContainer.new()
	_badge_row.add_theme_constant_override("separation", 4)
	_badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_badge_row)

	gui_input.connect(_on_gui_input)


func _make_label(parent: Node, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func set_card(p_card: CardInstance, p_playable: bool = true) -> void:
	card = p_card
	playable = p_playable
	_ensure_built()
	_render()


func set_playable(p_playable: bool) -> void:
	playable = p_playable
	_ensure_built()
	_render()


func set_selected(p_selected: bool) -> void:
	selected = p_selected
	_ensure_built()
	_render()


func _render() -> void:
	if card == null:
		return
	_cost_label.text = "X" if card.is_x_cost() else str(card.get_cost())
	_name_label.text = card.get_display_name()
	_type_label.text = CARD_TYPE_NAMES.get(card.data.card_type, "")
	_desc_label.text = card.get_description()
	var art: Texture2D = ArtUtil.load_texture(card.data.art_path)
	_art_rect.texture = art
	_art_rect.visible = art != null
	_render_badges()
	modulate = Color.WHITE if playable else Color(0.55, 0.55, 0.55)
	position.y = -18.0 if selected else 0.0
	self_modulate = Color(1.3, 1.3, 0.8) if selected else Color.WHITE


func _render_badges() -> void:
	for child: Node in _badge_row.get_children():
		child.queue_free()
	if card.data.exhaust:
		_add_badge("소멸", Color(1.0, 0.6, 0.4))
	if card.data.ethereal:
		_add_badge("휘발", Color(0.7, 0.7, 1.0))
	if card.data.retain:
		_add_badge("보존", Color(0.6, 1.0, 0.7))


func _add_badge(text: String, color: Color) -> void:
	var badge := Label.new()
	badge.add_theme_font_size_override("font_size", 11)
	badge.text = text
	badge.modulate = color
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_row.add_child(badge)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
