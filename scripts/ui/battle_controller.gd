extends Control
## BattleController — 전투 화면 오케스트레이터.
## BattleEngine(순수 로직)을 소유하고, 시그널을 구독해 뷰를 갱신하며, 입력을 엔진 호출로 옮긴다.
## 게임 규칙은 전혀 담지 않는다 — 표시와 입력 변환만 담당한다.
## 입력: 클릭 방식 (대상 지정 카드는 카드 클릭→적 클릭).

const MAX_LOG_LINES: int = 6

var engine: BattleEngine = null
var _args: Dictionary = {}
var _started: bool = false
var _ui_built: bool = false

var _enemy_row: HBoxContainer
var _hand_row: HBoxContainer
var _player_panel: PlayerPanel
var _end_turn_button: Button
var _draw_button: Button
var _discard_button: Button
var _exhaust_button: Button
var _pile_viewer: PileViewer = null
var _overlay_layer: CanvasLayer
var _log_box: VBoxContainer
var _banner: Label
var _potion_bar: HBoxContainer
var _result_overlay: Control

var _enemy_views: Array[EnemyView] = []
var _selected_card_view: CardView = null


func setup(args: Dictionary) -> void:
	_args = args
	EnemyView.shake_enabled = bool(SaveManager.load_settings().get("screen_shake", true))
	_start()


func _ready() -> void:
	_ensure_ui_built()
	call_deferred("_autostart")


func _autostart() -> void:
	if not _started:
		_start()


# ── UI 구성 ──────────────────────────────────────────────────

## add_child 가 _ready 를 즉시 부르지 않는 컨텍스트(--script 등)에서도
## setup()→_start() 가 UI 구성보다 먼저 실행되지 않도록 멱등 보장한다.
func _ensure_ui_built() -> void:
	if _ui_built:
		return
	_ui_built = true
	_build_ui()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.09, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# 적 행 (상단 중앙)
	_enemy_row = HBoxContainer.new()
	_enemy_row.add_theme_constant_override("separation", 24)
	_enemy_row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_enemy_row.position = Vector2(0, 60)
	_enemy_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_enemy_row)

	# 전투 로그 (좌측)
	_log_box = VBoxContainer.new()
	_log_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_log_box.position = Vector2(24, 24)
	_log_box.add_theme_constant_override("separation", 2)
	add_child(_log_box)

	# 배너 (턴/결과 안내, 상단 중앙)
	_banner = Label.new()
	_banner.add_theme_font_size_override("font_size", 20)
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.position = Vector2(0, 20)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_banner)

	# 물약 바 (상단 우측) — 클릭 시 사용
	_potion_bar = HBoxContainer.new()
	_potion_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_potion_bar.position = Vector2(-24, 24)
	_potion_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_potion_bar.add_theme_constant_override("separation", 8)
	add_child(_potion_bar)

	# 하단 바: 플레이어 패널 + 손패 + 턴 종료. 화면 가장자리와 겹치지 않도록 안전 여백을 둔다.
	var bottom_shell := MarginContainer.new()
	bottom_shell.name = "BottomSafeArea"
	bottom_shell.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_shell.offset_left = 24
	bottom_shell.offset_right = -24
	bottom_shell.offset_top = -264
	bottom_shell.offset_bottom = -20
	add_child(bottom_shell)

	var bottom := HBoxContainer.new()
	bottom.custom_minimum_size = Vector2(0, 240)
	bottom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom.add_theme_constant_override("separation", 20)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_shell.add_child(bottom)

	_player_panel = PlayerPanel.new()
	_player_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_player_panel)

	_hand_row = HBoxContainer.new()
	_hand_row.add_theme_constant_override("separation", 10)
	_hand_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hand_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_hand_row)

	var right := VBoxContainer.new()
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_theme_constant_override("separation", 8)
	bottom.add_child(right)
	_end_turn_button = Button.new()
	_end_turn_button.text = "턴 종료"
	_end_turn_button.custom_minimum_size = Vector2(132, 52)
	_end_turn_button.pressed.connect(_on_end_turn_pressed)
	right.add_child(_end_turn_button)

	# 더미 카운트 = 클릭 시 열람 버튼
	_draw_button = _make_pile_button(right, _on_view_draw)
	_discard_button = _make_pile_button(right, _on_view_discard)
	_exhaust_button = _make_pile_button(right, _on_view_exhaust)

	# 오버레이(더미 열람/결과)는 전용 레이어에 올려 항상 최상단에 그린다
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 50
	add_child(_overlay_layer)


func _make_pile_button(parent: Node, handler: Callable) -> Button:
	var button := Button.new()
	button.add_theme_font_size_override("font_size", 13)
	button.custom_minimum_size = Vector2(132, 36)
	button.pressed.connect(handler)
	parent.add_child(button)
	return button


# ── 전투 시작/배선 ───────────────────────────────────────────

func _start() -> void:
	if _started:
		return
	_ensure_ui_built()
	_started = true
	var content: Object = Database
	var config: BattleConfig = Database.get_entry(&"balance", &"battle_config") as BattleConfig
	if config == null:
		config = BattleConfig.new()
	var run_state: RunState = RunManager.run_state if RunManager.has_active_run() else null
	var encounter: Dictionary = {
		"enemy_ids": _args.get("enemy_ids", [&"en_gnawer_rat"]),
		"character_id": _args.get("character_id", &"ch_novice_gladiator"),
		"seed": _args.get("seed", 20260706),
	}
	engine = BattleFactory.build(content, config, encounter, run_state)
	_build_enemy_views()
	_subscribe()
	# 유물 발동 관리자를 전투에 연결 (전투 시작 전 — ON_BATTLE_START 유물이 발동하도록)
	if RunManager.relic_manager != null:
		RunManager.relic_manager.attach_to_battle(engine)
	engine.start_battle()
	_refresh_all()


func _build_enemy_views() -> void:
	for view: EnemyView in _enemy_views:
		view.queue_free()
	_enemy_views.clear()
	for enemy: EnemyInstance in engine.enemies:
		var view := EnemyView.new()
		_enemy_row.add_child(view)
		view.bind(enemy, engine)
		view.clicked.connect(_on_enemy_clicked)
		_enemy_views.append(view)


func _subscribe() -> void:
	engine.turn_started.connect(_on_turn_started)
	engine.card_played.connect(_on_card_played)
	engine.damage_dealt.connect(_on_damage_dealt)
	engine.enemy_killed.connect(_on_enemy_killed)
	engine.enemy_intent_updated.connect(func(_e: EnemyInstance) -> void: _refresh_enemies())
	engine.piles_changed.connect(_refresh_hand)
	engine.hp_changed.connect(func(_c: Combatant) -> void: _refresh_combatants())
	engine.block_gained.connect(func(_c: Combatant, _a: int) -> void:
		AudioManager.play_sfx(&"sfx_block")
		_refresh_combatants())
	engine.status_applied.connect(func(_c: Combatant, _s: StringName, _n: int) -> void: _refresh_combatants())
	engine.energy_changed.connect(func(_e: int) -> void: _refresh_hand())
	engine.battle_won.connect(_on_battle_won)
	engine.battle_lost.connect(_on_battle_lost)


# ── 입력 ────────────────────────────────────────────────────

func _on_card_clicked(view: CardView) -> void:
	if engine.state != BattleEngine.State.PLAYER_TURN or not view.playable:
		return
	var card: CardInstance = view.card
	if card.data.target_type == CardData.TargetType.SINGLE_ENEMY:
		if _selected_card_view == view:
			_clear_selection()  # 다시 클릭하면 취소
		else:
			_select_card(view)
	else:
		_clear_selection()
		engine.play_card(card, null)


func _on_enemy_clicked(view: EnemyView) -> void:
	if _selected_card_view == null or engine.state != BattleEngine.State.PLAYER_TURN:
		return
	var card: CardInstance = _selected_card_view.card
	_clear_selection()
	engine.play_card(card, view.enemy)


func _select_card(view: CardView) -> void:
	_clear_selection()
	_selected_card_view = view
	view.set_selected(true)
	for ev: EnemyView in _enemy_views:
		ev.set_targetable(true)
	_banner.text = "대상을 선택하세요"


func _clear_selection() -> void:
	if _selected_card_view != null:
		_selected_card_view.set_selected(false)
		_selected_card_view = null
	for ev: EnemyView in _enemy_views:
		ev.set_targetable(false)
	_update_banner()


func _on_end_turn_pressed() -> void:
	if engine.state != BattleEngine.State.PLAYER_TURN:
		return
	_clear_selection()
	engine.end_player_turn()


# ── 더미 열람 ────────────────────────────────────────────────

func _on_view_draw() -> void:
	# 뽑기 더미는 순서를 감추려 이름순 정렬해 보여준다
	_open_pile_viewer("뽑기 더미", engine.piles.draw_pile, true)


func _on_view_discard() -> void:
	_open_pile_viewer("버림 더미", engine.piles.discard_pile, false)


func _on_view_exhaust() -> void:
	_open_pile_viewer("소멸 더미", engine.piles.exhaust_pile, false)


func _open_pile_viewer(title: String, cards: Array[CardInstance], sort_by_name: bool) -> void:
	if _pile_viewer != null and is_instance_valid(_pile_viewer):
		_pile_viewer.queue_free()
	_pile_viewer = PileViewer.new()
	_overlay_layer.add_child(_pile_viewer)
	_pile_viewer.closed.connect(func() -> void: _pile_viewer = null)
	_pile_viewer.show_pile(title, cards, sort_by_name)


# ── 시그널 → 갱신 ────────────────────────────────────────────

func _on_turn_started(is_player: bool, turn_number: int) -> void:
	_update_banner()
	if is_player:
		_log("── %d턴 시작 ──" % turn_number)
	_refresh_all()


func _on_card_played(card: CardInstance) -> void:
	_log("카드 사용: %s" % card.get_display_name())
	AudioManager.play_sfx(card.data.sound_key if card.data.sound_key != &"" else &"sfx_card")


func _on_damage_dealt(attacker: Combatant, target: Combatant, blocked: int, hp_lost: int) -> void:
	var src: String = attacker.display_name if attacker != null else "효과"
	_log("%s → %s: 피해 %d (방어 %d)" % [src, target.display_name, hp_lost, blocked])
	AudioManager.play_sfx(&"sfx_hit")
	# 연출: 공격자가 적이면 러지, 대상이 적이면 흔들림+팝업
	for view: EnemyView in _enemy_views:
		if view.enemy == attacker:
			view.play_attack()
		if view.enemy == target:
			view.play_hit(hp_lost, blocked)


func _on_enemy_killed(enemy: EnemyInstance) -> void:
	_log("%s 처치!" % enemy.display_name)
	_refresh_enemies()


func _on_battle_won() -> void:
	AudioManager.play_sfx(&"sfx_win")
	_sync_hp_to_run()
	if RunManager.has_active_run():
		var battle_type: StringName = _args.get("battle_type", &"normal")
		var final_boss: bool = battle_type == &"boss" and RunManager.run_state.is_final_act()
		_go_to_rewards(_build_run_result(true) if final_boss else {})
	else:
		_show_result("승리!", Color(0.6, 1.0, 0.6))


func _on_battle_lost() -> void:
	AudioManager.play_sfx(&"sfx_lose")
	_sync_hp_to_run()
	var result: Dictionary = _build_run_result(false)
	if not result.is_empty():
		RunManager.finish_run(result)
		SceneLoader.change_screen(Screens.RESULT, {"result": result})
	else:
		_show_result("패배...", Color(1.0, 0.5, 0.5))


## 런 종료 결과 payload 생성. 기록/세이브 정리는 RunManager.finish_run() 한 경로만 쓴다.
func _build_run_result(won: bool) -> Dictionary:
	if not RunManager.has_active_run():
		return {}
	var run: RunState = RunManager.run_state
	return {
		"character": String(run.character_id),
		"ascension": run.ascension,
		"act": run.act,
		"won": won,
		"turns": engine.turn_number if engine != null else 0,
		"current_hp": run.current_hp,
		"max_hp": run.max_hp,
		"gold": run.gold,
		"deck_size": run.deck.size(),
		"relic_count": run.relics.size(),
	}


## 전투 종료 시 전투용 PlayerCombatant 체력을 런 상태로 반영 (전투 상태는 소멸).
func _sync_hp_to_run() -> void:
	if RunManager.has_active_run() or (RunManager.run_state != null):
		RunManager.run_state.current_hp = engine.player.hp


func _go_to_rewards(final_result: Dictionary = {}) -> void:
	var run_state: RunState = RunManager.run_state
	var reward_config: RewardConfig = Database.get_entry(&"balance", &"reward_config") as RewardConfig
	if reward_config == null:
		reward_config = RewardConfig.new()
	var generator := RewardGenerator.new(reward_config)
	var card_pool: Array = RunManager.character_card_pool()
	# 시그니처 패시브 유물(sig_)은 보상 풀에서 제외 (캐릭터 전용).
	var relic_pool: Array = Database.get_all(&"relics").filter(
		func(r: RelicData) -> bool: return not String(r.id).begins_with("sig_"))
	var battle_type: StringName = _args.get("battle_type", &"normal")
	var potion_pool: Array = Database.get_all(&"potions")
	var reward: Dictionary = generator.generate(
		run_state.rng, battle_type, card_pool, relic_pool, RunManager.owned_relic_ids(),
		run_state, potion_pool)
	# 전투 후 복귀 화면(맵 등)을 보상 화면에 이어 넘긴다
	var next_screen: StringName = _args.get("next_screen", Screens.MAIN_MENU)
	var reward_args: Dictionary = {"reward": reward, "next_screen": next_screen}
	if not final_result.is_empty():
		reward_args["finish_run_result"] = final_result
		reward_args["next_args"] = {"result": final_result}
	SceneLoader.change_screen(Screens.REWARD, reward_args)


func _refresh_all() -> void:
	_refresh_hand()
	_refresh_combatants()
	_refresh_potions()


## 물약 바 재구성 — 런 인벤토리의 물약을 버튼으로. 클릭 시 사용.
func _refresh_potions() -> void:
	if _potion_bar == null:
		return
	for child: Node in _potion_bar.get_children():
		child.queue_free()
	if not RunManager.has_active_run():
		return
	for pid: StringName in RunManager.run_state.potions:
		var potion: PotionData = Database.get_entry(&"potions", pid) as PotionData
		if potion == null:
			continue
		var button := Button.new()
		button.text = "🧪 %s" % potion.display_name
		button.tooltip_text = potion.description
		button.custom_minimum_size = Vector2(0, 40)
		button.pressed.connect(_on_potion_pressed.bind(pid))
		_potion_bar.add_child(button)


func _on_potion_pressed(potion_id: StringName) -> void:
	if engine == null or engine.state != BattleEngine.State.PLAYER_TURN:
		return
	var potion: PotionData = Database.get_entry(&"potions", potion_id) as PotionData
	if potion == null:
		return
	# 데모 물약은 SELF/ALL_ENEMIES 라 대상 지정 불필요. 단일 대상 물약은 첫 적에게.
	var target: Combatant = null
	if potion.target_type == CardData.TargetType.SINGLE_ENEMY:
		var alive: Array[Combatant] = engine.alive_enemies()
		if alive.is_empty():
			return
		target = alive[0]
	if engine.use_potion(potion, target):
		AudioManager.play_sfx(&"sfx_card")
		RunManager.run_state.remove_potion(potion_id)
		_refresh_all()


func _refresh_combatants() -> void:
	_player_panel.refresh(engine.player)
	_refresh_enemies()


func _refresh_enemies() -> void:
	for view: EnemyView in _enemy_views:
		view.refresh()


func _refresh_hand() -> void:
	for child: Node in _hand_row.get_children():
		child.queue_free()
	for card: CardInstance in engine.piles.hand:
		var view := CardView.new()
		_hand_row.add_child(view)
		view.set_card(card, _is_playable(card))
		view.clicked.connect(_on_card_clicked)
	var c: Dictionary = engine.piles.counts()
	_draw_button.text = "뽑기 %d" % c["draw"]
	_discard_button.text = "버림 %d" % c["discard"]
	_exhaust_button.text = "소멸 %d" % c["exhaust"]
	_end_turn_button.disabled = engine.state != BattleEngine.State.PLAYER_TURN


func _is_playable(card: CardInstance) -> bool:
	if engine.state != BattleEngine.State.PLAYER_TURN:
		return false
	if card.is_x_cost():
		return engine.player.energy > 0
	return engine.player.energy >= card.get_cost()


func _update_banner() -> void:
	if engine == null:
		return
	match engine.state:
		BattleEngine.State.PLAYER_TURN:
			_banner.text = "당신의 턴"
		BattleEngine.State.ENEMY_TURN:
			_banner.text = "적의 턴"
		_:
			_banner.text = ""


func _log(message: String) -> void:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 13)
	label.text = message
	_log_box.add_child(label)
	while _log_box.get_child_count() > MAX_LOG_LINES:
		var oldest: Node = _log_box.get_child(0)
		_log_box.remove_child(oldest)
		oldest.queue_free()


func _show_result(text: String, color: Color) -> void:
	_clear_selection()
	if _result_overlay != null:
		return
	_result_overlay = ColorRect.new()
	_result_overlay.color = Color(0, 0, 0, 0.7)
	_result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.add_child(_result_overlay)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	_result_overlay.add_child(box)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 48)
	label.text = text
	label.modulate = color
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	var button := Button.new()
	button.text = "메인 메뉴로"
	button.custom_minimum_size = Vector2(180, 48)
	button.pressed.connect(func() -> void: SceneLoader.change_screen(Screens.MAIN_MENU))
	box.add_child(button)
