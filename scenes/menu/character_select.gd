extends Control
## CharacterSelect — Database 의 CharacterData 목록을 순회해 표시하고, 선택 시 전투를 시작한다.
## 캐릭터를 하드코딩하지 않는다 (두 번째 캐릭터 추가 = .tres 추가만으로 목록에 반영).
## 8단계에서는 맵/런 흐름 전(10~11단계)이라 선택 즉시 데모 전투로 진입한다.

var _selected_id: StringName = &""
var _detail_label: Label
var _start_button: Button
var _ascension: int = 0
var _ascension_label: Label
var _seed_input: LineEdit


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_CENTER)
	root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 16)
	add_child(root)

	var title := Label.new()
	title.text = "캐릭터 선택"
	title.add_theme_font_size_override("font_size", 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)

	var list := HBoxContainer.new()
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("separation", 12)
	root.add_child(list)

	var profile: PlayerProfile = SaveManager.load_profile()
	var characters: Array[Resource] = Database.get_all(&"characters")
	var first_unlocked: CharacterData = null
	for res: Resource in characters:
		var ch := res as CharacterData
		var unlocked: bool = Achievements.is_character_unlocked(ch.id, profile)
		var button := Button.new()
		button.custom_minimum_size = Vector2(180, 60)
		button.disabled = not unlocked
		if unlocked:
			button.text = ch.display_name
			button.pressed.connect(_on_character_chosen.bind(ch))
			if first_unlocked == null:
				first_unlocked = ch
		else:
			var req: Dictionary = Achievements.unlock_requirement(ch.id)
			var hint: String = String(req.get("desc", "잠김"))
			button.text = "🔒 %s\n(%s)" % [ch.display_name, hint]
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(button)

	_detail_label = Label.new()
	_detail_label.add_theme_font_size_override("font_size", 15)
	_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_label.custom_minimum_size = Vector2(560, 80)
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_detail_label)

	root.add_child(_build_ascension_row())
	root.add_child(_build_seed_row())

	_start_button = Button.new()
	_start_button.text = "모험 시작"
	_start_button.custom_minimum_size = Vector2(220, 52)
	_start_button.disabled = true
	_start_button.pressed.connect(_on_start_pressed)
	root.add_child(_start_button)

	var back := Button.new()
	back.text = "뒤로"
	back.pressed.connect(func() -> void: SceneLoader.change_screen(Screens.MAIN_MENU))
	root.add_child(back)

	if first_unlocked != null:
		_on_character_chosen(first_unlocked)


## 승천(난이도) 선택 행: [-] 승천 N [+].
func _build_ascension_row() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)

	var minus := Button.new()
	minus.text = "−"
	minus.custom_minimum_size = Vector2(44, 40)
	minus.pressed.connect(_on_ascension_changed.bind(-1))
	row.add_child(minus)

	_ascension_label = Label.new()
	_ascension_label.custom_minimum_size = Vector2(160, 40)
	_ascension_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ascension_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ascension_label.add_theme_font_size_override("font_size", 18)
	row.add_child(_ascension_label)

	var plus := Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(44, 40)
	plus.pressed.connect(_on_ascension_changed.bind(1))
	row.add_child(plus)

	_update_ascension_label()
	return row


## 시드 입력 행: [시드 입력] [오늘의 도전]. 비우면 랜덤 시드.
func _build_seed_row() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)

	_seed_input = LineEdit.new()
	_seed_input.placeholder_text = "시드 (비우면 랜덤)"
	_seed_input.custom_minimum_size = Vector2(220, 40)
	_seed_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_seed_input)

	var daily := Button.new()
	daily.text = "오늘의 도전"
	daily.custom_minimum_size = Vector2(130, 40)
	daily.pressed.connect(_on_daily_pressed)
	row.add_child(daily)
	return row


func _on_daily_pressed() -> void:
	AudioManager.play_sfx(&"sfx_button")
	_seed_input.text = str(_daily_seed())


## 오늘 날짜에서 파생한 안정적 시드 — 같은 날엔 같은 맵/전투(일일 도전).
func _daily_seed() -> int:
	var d: Dictionary = Time.get_date_dict_from_system()
	var key: String = "daily:%04d-%02d-%02d" % [int(d.get("year", 2026)), int(d.get("month", 1)), int(d.get("day", 1))]
	return absi(hash(key)) + 1  # 0(=랜덤)과 겹치지 않도록 +1


## 입력된 시드를 정수로 파싱. 비었거나 유효하지 않으면 0(랜덤).
func _parse_seed() -> int:
	if _seed_input == null:
		return 0
	var text: String = _seed_input.text.strip_edges()
	if text.is_empty() or not text.is_valid_int():
		return 0
	return int(text)


func _on_ascension_changed(delta: int) -> void:
	var cfg: AscensionConfig = Database.get_entry(&"balance", &"ascension_config") as AscensionConfig
	var max_level: int = cfg.max_level if cfg != null else 10
	_ascension = clampi(_ascension + delta, 0, max_level)
	AudioManager.play_sfx(&"sfx_button")
	_update_ascension_label()


func _update_ascension_label() -> void:
	if _ascension_label == null:
		return
	if _ascension <= 0:
		_ascension_label.text = "승천 0 (표준)"
		_ascension_label.modulate = Color(0.8, 0.8, 0.85)
		_ascension_label.tooltip_text = ""
	else:
		_ascension_label.text = "승천 %d" % _ascension
		_ascension_label.modulate = Color(1.0, 0.6, 0.5)
		var cfg: AscensionConfig = Database.get_entry(&"balance", &"ascension_config") as AscensionConfig
		if cfg != null:
			var rules: Array[String] = cfg.active_rules(_ascension)
			_ascension_label.tooltip_text = "활성 규칙: " + (", ".join(rules) if not rules.is_empty() else "없음")


func _on_character_chosen(ch: CharacterData) -> void:
	_selected_id = ch.id
	var best: int = SaveManager.load_profile().best_ascension_for(ch.id)
	var best_txt: String = "\n최고 클리어 승천 %d" % best if best >= 0 else ""
	var passive_txt: String = ""
	if ch.signature_relic_id != &"":
		var sig: RelicData = Database.get_entry(&"relics", ch.signature_relic_id) as RelicData
		if sig != null:
			passive_txt = "\n\n[패시브] %s — %s" % [sig.display_name, sig.description.replace("[패시브] ", "")]
	_detail_label.text = "%s\n\n%s\n최대 체력 %d · 시작 골드 %d · 시작 덱 %d장%s%s" % [
		ch.play_style_summary, ch.description, ch.max_hp, ch.starting_gold, ch.starting_deck.size(), passive_txt, best_txt]
	_start_button.disabled = false


func _on_start_pressed() -> void:
	if _selected_id == &"":
		return
	# 런을 시작해 캐릭터 시작 덱/체력/유물을 RunState 에 채운 뒤 맵으로 진입한다.
	var character: CharacterData = Database.get_entry(&"characters", _selected_id) as CharacterData
	RunManager.start_run_from_character(character, _parse_seed(), _ascension)
	SceneLoader.change_screen(Screens.RUN_MAP)
