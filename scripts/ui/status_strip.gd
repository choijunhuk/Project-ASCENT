class_name StatusStrip
extends HBoxContainer
## StatusStrip — 상태이상 아이콘 행 (스택 수 표시). 아이콘 에셋 전까지는 축약명 + 스택 텍스트.

func _ready() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh(statuses: Array[StatusInstance]) -> void:
	for child: Node in get_children():
		child.queue_free()
	for status: StatusInstance in statuses:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 13)
		label.text = "%s %d" % [status.data.display_name, status.stacks]
		label.modulate = Color(1.0, 0.6, 0.6) if status.data.is_debuff else Color(0.6, 1.0, 0.7)
		label.tooltip_text = status.get_description()
		add_child(label)
