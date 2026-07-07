class_name EnemyView
extends PanelContainer
## EnemyView — 적 1기 표시 (의도/체력/방어도/상태이상). 클릭 시 타겟 시그널.
## 멱등 지연 빌드(_ensure_built)로 _ready 타이밍과 무관하게 안전.

signal clicked(view: EnemyView)

const INTENT_LABELS: Dictionary = {
	EnemyMoveData.IntentType.ATTACK: "공격",
	EnemyMoveData.IntentType.DEFEND: "방어",
	EnemyMoveData.IntentType.BUFF: "강화",
	EnemyMoveData.IntentType.DEBUFF: "약화",
	EnemyMoveData.IntentType.SPECIAL: "특수",
	EnemyMoveData.IntentType.UNKNOWN: "???",
}

var enemy: EnemyInstance = null
var _battle: RefCounted = null

var _built: bool = false
var _name_label: Label
var _intent_label: Label
var _art_rect: TextureRect
var _hp_bar: ProgressBar
var _hp_label: Label
var _block_label: Label
var _status_strip: StatusStrip


func _ready() -> void:
	_ensure_built()
	if enemy != null:
		refresh()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	custom_minimum_size = Vector2(190, 200)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	_intent_label = _mk_label(vbox, 15)
	_intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intent_label.modulate = Color(1.0, 0.85, 0.4)

	_name_label = _mk_label(vbox, 16)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# 아트 영역: art_path 가 있으면 스프라이트 표시, 없으면 숨겨 텍스트 폴백.
	_art_rect = TextureRect.new()
	_art_rect.custom_minimum_size = Vector2(0, 80)
	_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_rect.visible = false
	vbox.add_child(_art_rect)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 20)
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_hp_bar)

	_hp_label = _mk_label(vbox, 13)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_block_label = _mk_label(vbox, 13)
	_block_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_block_label.modulate = Color(0.6, 0.8, 1.0)

	_status_strip = StatusStrip.new()
	vbox.add_child(_status_strip)

	gui_input.connect(_on_gui_input)


func _mk_label(parent: Node, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func bind(p_enemy: EnemyInstance, p_battle: RefCounted) -> void:
	enemy = p_enemy
	_battle = p_battle
	_ensure_built()
	refresh()


func set_targetable(value: bool) -> void:
	_ensure_built()
	self_modulate = Color(1.4, 1.2, 0.6) if value else Color.WHITE


func refresh() -> void:
	if enemy == null:
		return
	_ensure_built()
	_name_label.text = enemy.display_name
	var art: Texture2D = ArtUtil.load_texture(enemy.data.art_path)
	_art_rect.texture = art
	_art_rect.visible = art != null
	_hp_bar.max_value = enemy.max_hp
	_hp_bar.value = enemy.hp
	_hp_label.text = "%d / %d" % [enemy.hp, enemy.max_hp]
	_block_label.text = ("방어 %d" % enemy.block) if enemy.block > 0 else ""
	_status_strip.refresh(enemy.statuses)
	_intent_label.text = _intent_text()
	visible = not enemy.is_dead()


func _intent_text() -> String:
	if enemy.is_dead() or enemy.intent == null:
		return ""
	var kind: String = INTENT_LABELS.get(enemy.intent.intent_type, "?")
	if enemy.intent.intent_type == EnemyMoveData.IntentType.ATTACK and _battle != null:
		return "%s %d" % [kind, _battle.get_intent_preview(enemy)]
	return kind


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)


## 흔들림/러지 연출 전역 토글 (설정에서 제어; 팝업/숫자는 항상 표시).
static var shake_enabled: bool = true

## 피격 연출: 흔들림 + 피해 숫자 팝업 (스킵해도 로직에 영향 없음).
func play_hit(hp_lost: int, blocked: int) -> void:
	if not is_node_ready():
		return
	if shake_enabled:
		var base: Vector2 = position
		var tween: Tween = create_tween()
		tween.tween_property(self, "position", base + Vector2(6, 0), 0.03)
		tween.tween_property(self, "position", base - Vector2(6, 0), 0.03)
		tween.tween_property(self, "position", base, 0.03)
	_popup("-%d" % hp_lost if hp_lost > 0 else "막힘", Color(1, 0.5, 0.4) if hp_lost > 0 else Color(0.6, 0.8, 1.0))


## 공격 러지: 적이 공격할 때 플레이어(하단) 쪽으로 잠깐 돌진하는 연출.
func play_attack() -> void:
	if not is_node_ready() or not shake_enabled:
		return
	var base: Vector2 = position
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", base + Vector2(0, 22), 0.08).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "position", base, 0.12).set_trans(Tween.TRANS_QUAD)


func _popup(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 22)
	label.modulate = color
	label.position = Vector2(size.x * 0.5 - 12, 10)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	var t: Tween = create_tween()
	t.set_parallel(true)
	t.tween_property(label, "position:y", -20.0, 0.6)
	t.tween_property(label, "modulate:a", 0.0, 0.6)
	t.chain().tween_callback(label.queue_free)
