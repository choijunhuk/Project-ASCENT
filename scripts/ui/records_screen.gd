extends Control
## RecordsScreen — 영구 프로필(메타 진행/통계) 열람 화면.
## 총 런/승리/승률, 캐릭터별 최고 승천, 최근 런 기록. 표시 전용(로직 없음).

func setup(_args: Dictionary) -> void:
	_build()


func _ready() -> void:
	if get_child_count() == 0:
		_build()


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.09, 0.12)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var profile: PlayerProfile = SaveManager.load_profile()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 48)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var title := Label.new()
	title.text = "기록"
	title.add_theme_font_size_override("font_size", 34)
	root.add_child(title)

	var summary := Label.new()
	summary.add_theme_font_size_override("font_size", 18)
	summary.text = "총 런 %d · 승리 %d · 승률 %d%%" % [
		profile.total_runs, profile.total_wins, int(round(profile.win_rate() * 100.0))]
	root.add_child(summary)

	root.add_child(_section_label("캐릭터별 최고 승천"))
	root.add_child(_best_ascension_view(profile))

	root.add_child(_section_label("업적"))
	root.add_child(_achievements_view(profile))

	root.add_child(_section_label("로드된 모드"))
	root.add_child(_mods_view())

	root.add_child(_section_label("최근 런"))
	root.add_child(_history_view(profile))

	var back := Button.new()
	back.text = "뒤로"
	back.custom_minimum_size = Vector2(160, 44)
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"sfx_button")
		SceneLoader.change_screen(Screens.MAIN_MENU))
	root.add_child(back)


func _section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.modulate = Color(1.0, 0.85, 0.5)
	return l


func _best_ascension_view(profile: PlayerProfile) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var characters: Array[Resource] = Database.get_all(&"characters")
	if characters.is_empty():
		box.add_child(_dim_label("데이터 없음"))
		return box
	for res: Resource in characters:
		var ch := res as CharacterData
		var best: int = profile.best_ascension_for(ch.id)
		var text: String = "%s — 최고 승천 %d" % [ch.display_name, best] if best >= 0 \
			else "%s — 클리어 기록 없음" % ch.display_name
		box.add_child(_dim_label(text))
	return box


func _history_view(profile: PlayerProfile) -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 300)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if profile.history.is_empty():
		list.add_child(_dim_label("아직 완료한 런이 없습니다."))
		return scroll
	for entry: Dictionary in profile.history:
		var name: String = _character_name(String(entry.get("character", "")))
		var won: bool = bool(entry.get("won", false))
		var asc: int = int(entry.get("ascension", 0))
		var act: int = int(entry.get("act", 1))
		var turns: int = int(entry.get("turns", 0))
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 15)
		var result: String = "승리" if won else "패배(%d층)" % act
		var asc_txt: String = " · 승천 %d" % asc if asc > 0 else ""
		row.text = "%s — %s%s · %d턴" % [name, result, asc_txt, turns]
		row.modulate = Color(0.7, 1.0, 0.7) if won else Color(0.95, 0.7, 0.7)
		list.add_child(row)
	return scroll


func _achievements_view(profile: PlayerProfile) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	for def: Dictionary in Achievements.DEFS:
		var earned: bool = profile.has_achievement(def["id"])
		var mark: String = "✔" if earned else "🔒"
		var label := Label.new()
		label.text = "%s %s — %s" % [mark, def["name"], def["desc"]]
		label.add_theme_font_size_override("font_size", 15)
		label.modulate = Color(0.7, 1.0, 0.7) if earned else Color(0.6, 0.6, 0.65)
		box.add_child(label)
	return box


func _mods_view() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var mods: Array = Database.loaded_mods()
	if mods.is_empty():
		box.add_child(_dim_label("로드된 모드 없음 (user://mods/ 에 설치)"))
		return box
	for mod_name: String in mods:
		box.add_child(_dim_label("🧩 %s" % mod_name))
	return box


func _character_name(character_id: String) -> String:
	var ch: CharacterData = Database.get_entry(&"characters", StringName(character_id)) as CharacterData
	return ch.display_name if ch != null else character_id


func _dim_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.modulate = Color(0.8, 0.8, 0.85)
	return l
