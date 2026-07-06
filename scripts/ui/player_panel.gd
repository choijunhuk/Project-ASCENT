class_name PlayerPanel
extends PanelContainer
## PlayerPanel — 플레이어 체력/방어도/에너지/상태이상 표시.
## 멱등 지연 빌드(_ensure_built)로 _ready 타이밍과 무관하게 안전.

var _built: bool = false
var _hp_bar: ProgressBar
var _hp_label: Label
var _block_label: Label
var _energy_label: Label
var _status_strip: StatusStrip


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	custom_minimum_size = Vector2(230, 0)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	var title := Label.new()
	title.add_theme_font_size_override("font_size", 16)
	title.text = "플레이어"
	vbox.add_child(title)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 22)
	_hp_bar.show_percentage = false
	vbox.add_child(_hp_bar)

	_hp_label = _mk_label(vbox, 14)
	_block_label = _mk_label(vbox, 14)
	_block_label.modulate = Color(0.6, 0.8, 1.0)
	_energy_label = _mk_label(vbox, 18)
	_energy_label.modulate = Color(1.0, 0.9, 0.4)

	_status_strip = StatusStrip.new()
	vbox.add_child(_status_strip)


func _mk_label(parent: Node, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func refresh(player: PlayerCombatant) -> void:
	if player == null:
		return
	_ensure_built()
	_hp_bar.max_value = player.max_hp
	_hp_bar.value = player.hp
	_hp_label.text = "체력 %d / %d" % [player.hp, player.max_hp]
	_block_label.text = ("방어도 %d" % player.block) if player.block > 0 else "방어도 0"
	_energy_label.text = "에너지 %d" % player.energy
	_status_strip.refresh(player.statuses)
