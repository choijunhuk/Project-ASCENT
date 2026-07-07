extends AscentTestCase
## 9단계: 더미 열람 오버레이(PileViewer) + 카드 속성 뱃지 + 컨트롤러 열람 배선.

const BATTLE_SCENE: String = "res://scenes/battle/BattleScene.tscn"


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _mk_card(id: StringName, exhaust: bool = false, ethereal: bool = false, retain: bool = false) -> CardInstance:
	var data := CardData.new()
	data.id = id
	data.display_name = String(id)
	data.target_type = CardData.TargetType.NONE
	data.exhaust = exhaust
	data.ethereal = ethereal
	data.retain = retain
	return CardInstance.new(data)


# ── PileViewer ───────────────────────────────────────────────

func test_pile_viewer_lists_cards() -> void:
	var viewer := PileViewer.new()
	_tree().root.add_child(viewer)
	var cards: Array[CardInstance] = [_mk_card(&"c_b"), _mk_card(&"c_a"), _mk_card(&"c_c")]
	viewer.show_pile("테스트 더미", cards, false)
	var grid: HFlowContainer = viewer.get("_grid")
	assert_eq(grid.get_child_count(), 3, "카드 3장 표시")
	for child: Node in grid.get_children():
		assert_true(child is CardView, "그리드 항목은 CardView")
	viewer.free()


func test_pile_viewer_sorts_by_name_when_requested() -> void:
	var viewer := PileViewer.new()
	_tree().root.add_child(viewer)
	var cards: Array[CardInstance] = [_mk_card(&"zeta"), _mk_card(&"alpha"), _mk_card(&"mid")]
	viewer.show_pile("뽑기", cards, true)
	var grid: HFlowContainer = viewer.get("_grid")
	var names: Array[String] = []
	for child: Node in grid.get_children():
		names.append((child as CardView).card.get_display_name())
	assert_eq(names, ["alpha", "mid", "zeta"], "이름순 정렬(뽑기 순서 은닉)")
	viewer.free()


func test_pile_viewer_empty() -> void:
	var viewer := PileViewer.new()
	_tree().root.add_child(viewer)
	viewer.show_pile("빈 더미", [] as Array[CardInstance], false)
	var grid: HFlowContainer = viewer.get("_grid")
	assert_eq(grid.get_child_count(), 1, "빈 더미는 안내 라벨 1개")
	assert_true(grid.get_child(0) is Label)
	viewer.free()


func test_pile_viewer_emits_card_selected() -> void:
	var viewer := PileViewer.new()
	_tree().root.add_child(viewer)
	var cards: Array[CardInstance] = [_mk_card(&"pick_me")]
	var selected: Array[StringName] = []
	viewer.card_selected.connect(func(view: CardView) -> void:
		selected.append(view.card.base_data.id))
	viewer.show_pile("선택", cards, false)
	var grid: HFlowContainer = viewer.get("_grid")
	var view: CardView = grid.get_child(0) as CardView
	view.clicked.emit(view)
	assert_eq(selected, [&"pick_me"] as Array[StringName], "카드 선택 시그널")
	viewer.free()


func test_pile_viewer_close_emits_and_frees() -> void:
	var viewer := PileViewer.new()
	_tree().root.add_child(viewer)
	viewer.show_pile("x", [] as Array[CardInstance], false)
	var closed: Array = []
	viewer.closed.connect(func() -> void: closed.append(true))
	viewer.call("_on_close")
	assert_eq(closed.size(), 1, "closed 시그널 발신")
	assert_true(viewer.is_queued_for_deletion(), "닫으면 자체 해제")


# ── CardView 뱃지 ────────────────────────────────────────────

func test_card_view_badges() -> void:
	var view := CardView.new()
	_tree().root.add_child(view)  # _ready → 빌드
	view.set_card(_mk_card(&"plain"), true)
	var badges: HBoxContainer = view.get("_badge_row")
	assert_eq(badges.get_child_count(), 0, "속성 없으면 뱃지 없음")
	view.set_card(_mk_card(&"ex", true, false, false), true)
	assert_eq(_badge_texts(badges), ["소멸"], "소멸 뱃지")
	view.set_card(_mk_card(&"multi", true, true, true), true)
	assert_eq(_badge_texts(badges), ["소멸", "휘발", "보존"], "복합 속성 뱃지")
	view.free()


func _badge_texts(badges: HBoxContainer) -> Array[String]:
	var out: Array[String] = []
	for child: Node in badges.get_children():
		if child is Label and not child.is_queued_for_deletion():
			out.append((child as Label).text)
	return out


# ── 컨트롤러 열람 배선 ───────────────────────────────────────

func test_controller_opens_pile_viewer() -> void:
	var packed: PackedScene = load(BATTLE_SCENE)
	var scene: Node = packed.instantiate()
	_tree().root.add_child(scene)
	scene.call("setup", {"enemy_ids": [&"en_gnawer_rat"], "character_id": &"ch_novice_gladiator", "seed": 7})
	scene.call("_on_view_draw")
	var viewer: PileViewer = scene.get("_pile_viewer")
	assert_not_null(viewer, "뽑기 열람 시 뷰어 생성")
	var grid: HFlowContainer = viewer.get("_grid")
	# 뽑기 더미 = 덱 10장 - 손패 5장 = 5장
	assert_eq(grid.get_child_count(), engine_draw_count(scene), "뽑기 더미 장수 일치")
	scene.free()


func engine_draw_count(scene: Node) -> int:
	var engine: BattleEngine = scene.get("engine")
	return engine.piles.draw_pile.size()


func test_end_turn_cleanup_reflects_retain_ethereal() -> void:
	# retain 은 손패 유지, ethereal 은 소멸 더미로 — 컨트롤러 갱신 후 카운트로 확인
	var packed: PackedScene = load(BATTLE_SCENE)
	var scene: Node = packed.instantiate()
	_tree().root.add_child(scene)
	scene.call("setup", {"enemy_ids": [&"en_gnawer_rat"], "character_id": &"ch_novice_gladiator", "seed": 7})
	var engine: BattleEngine = scene.get("engine")
	engine.piles.hand.clear()
	var retain_card := _mk_card(&"keep", false, false, true)
	var ethereal_card := _mk_card(&"fade", false, true, false)
	engine.piles.hand.append(retain_card)
	engine.piles.hand.append(ethereal_card)
	engine.end_player_turn()
	assert_true(engine.piles.hand.has(retain_card), "retain 카드 손패 유지")
	assert_true(engine.piles.exhaust_pile.has(ethereal_card), "ethereal 카드 소멸 더미")
	scene.free()
