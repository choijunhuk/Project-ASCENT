extends CanvasLayer
## DebugPanel — F1 토글 개발용 오버레이 (디버그 빌드 전용).
## 현재 화면(전투/맵 등)에 맞춰 도구 버튼을 구성한다. 릴리즈 빌드에서는 비활성.
## 액션 메서드는 입력 없이도 호출 가능해 테스트로 검증한다.

var _panel: PanelContainer
var _content: VBoxContainer
var _seed_label: Label
var _visible: bool = false


func _ready() -> void:
	layer = 90
	if not GameManager.debug_enabled:
		return
	_build()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.position = Vector2(-380, 20)
	_panel.custom_minimum_size = Vector2(360, 0)
	_panel.visible = false
	add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	_panel.add_child(outer)

	var title := Label.new()
	title.text = "DEBUG (F1)"
	title.add_theme_font_size_override("font_size", 18)
	outer.add_child(title)

	_seed_label = Label.new()
	_seed_label.add_theme_font_size_override("font_size", 12)
	outer.add_child(_seed_label)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 4)
	outer.add_child(_content)


func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.debug_enabled:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	_visible = not _visible
	if _panel == null:
		return
	_panel.visible = _visible
	if _visible:
		_rebuild_buttons()


func _rebuild_buttons() -> void:
	for child: Node in _content.get_children():
		child.queue_free()
	var run: RunState = RunManager.run_state
	_seed_label.text = "시드: %s" % (str(run.run_seed) if run != null else "(런 없음)")

	if run != null:
		_add_button("골드 +100", func() -> void: run.gain_gold(100))
		_add_button("체력 완전 회복", func() -> void: run.heal(run.max_hp))
		_add_button("카드 추가: 휩쓸기", func() -> void: _add_card(&"atk_cleave_all"))
		_add_button("유물 추가: 벼려진 날", func() -> void: _add_relic(&"rl_honed_edge"))

	var battle: Node = _current_battle()
	if battle != null:
		var engine: BattleEngine = battle.get("engine")
		_add_button("카드 1장 드로우", func() -> void: engine.draw_cards(1))
		_add_button("에너지 = 9", func() -> void: engine.debug_set_energy(9))
		_add_button("플레이어 완전 회복", func() -> void: engine.debug_heal_full())
		_add_button("적 체력 1로", func() -> void: _weaken_enemies(engine))
		_add_button("전투 즉시 승리", func() -> void: engine.debug_win())


func _add_button(text: String, handler: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 32)
	b.pressed.connect(handler)
	_content.add_child(b)


func _current_battle() -> Node:
	var screen: Node = SceneLoader.get_current_screen()
	if screen != null and screen.get("engine") != null:
		return screen
	return null


func _add_card(card_id: StringName) -> void:
	var data: CardData = Database.get_entry(&"cards", card_id) as CardData
	if data != null and RunManager.run_state != null:
		RunManager.run_state.add_card(CardInstance.new(data))


func _add_relic(relic_id: StringName) -> void:
	var data: RelicData = Database.get_entry(&"relics", relic_id) as RelicData
	RunManager.add_relic(data)


func _weaken_enemies(engine: BattleEngine) -> void:
	for enemy: Combatant in engine.alive_enemies():
		engine.debug_set_enemy_hp(enemy as EnemyInstance, 1)
