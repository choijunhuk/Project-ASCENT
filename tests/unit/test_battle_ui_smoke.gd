extends AscentTestCase
## 8단계 스모크: BattleScene(컨트롤러+뷰)이 실제 씬 트리에서 오류 없이 구동되고,
## 컨트롤러 경유로 카드 사용/턴 종료/승리까지 전투 1판이 완주되는지 검증한다.
## (창 없이 헤드리스로 배선을 확인 — 실제 마우스 조작은 창 실행 시 동일 경로를 탄다.)

const BATTLE_SCENE: String = "res://scenes/battle/BattleScene.tscn"


func _make_battle_scene(enemy_ids: Array) -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load(BATTLE_SCENE)
	var scene: Node = packed.instantiate()
	tree.root.add_child(scene)  # _ready 실행 (UI 구성)
	scene.call("setup", {"enemy_ids": enemy_ids, "character_id": &"ch_novice_gladiator", "seed": 12345})
	return scene


func test_battle_scene_instantiates_and_starts() -> void:
	var scene: Node = _make_battle_scene([&"en_gnawer_rat"])
	var engine: BattleEngine = scene.get("engine")
	assert_not_null(engine, "컨트롤러가 엔진을 생성해야 함")
	assert_eq(engine.state, BattleEngine.State.PLAYER_TURN, "전투 시작 상태")
	assert_eq(engine.enemies.size(), 1)
	assert_eq(engine.piles.hand.size(), 5, "시작 손패 5장")
	# 뷰가 생성됐는지 (적 뷰 1, 손패 카드뷰 5)
	assert_eq(scene.get("_enemy_views").size(), 1, "적 뷰 1개")
	var bottom_safe: Control = scene.get_node_or_null("BottomSafeArea")
	assert_not_null(bottom_safe, "전투 하단 HUD 안전 여백 컨테이너")
	if bottom_safe != null:
		assert_true(bottom_safe.offset_left > 0 and bottom_safe.offset_right < 0, "하단 HUD 좌우 여백")
	scene.free()


func test_full_battle_playthrough_via_controller() -> void:
	var scene: Node = _make_battle_scene([&"en_gnawer_rat"])
	var engine: BattleEngine = scene.get("engine")

	# 컨트롤러의 공개 입력 경로(_on_card_clicked/_on_enemy_clicked/_on_end_turn_pressed)를
	# 직접 호출해 마우스 조작과 동일한 흐름을 재현한다.
	var safety: int = 0
	while engine.state == BattleEngine.State.PLAYER_TURN and safety < 100:
		safety += 1
		var acted: bool = _play_first_playable_attack(scene, engine)
		if not acted:
			scene.call("_on_end_turn_pressed")
	assert_ne(engine.state, BattleEngine.State.PLAYER_TURN, "전투가 종료 상태로 수렴")
	assert_true(engine.state in [BattleEngine.State.WON, BattleEngine.State.LOST])
	scene.free()


## 손패에서 사용 가능한 첫 공격 카드를 컨트롤러 경유로 사용. 성공 시 true.
func _play_first_playable_attack(scene: Node, engine: BattleEngine) -> bool:
	var hand_row: HBoxContainer = scene.get("_hand_row")
	for child: Node in hand_row.get_children():
		if not child is CardView:
			continue
		var view := child as CardView
		# queue_free 는 idle 프레임에서 처리되므로 --script 모드에선 stale 뷰가 남는다.
		# 삭제 예약됐거나 엔진 손패에 없는 카드의 뷰는 건너뛴다.
		if view.is_queued_for_deletion() or not engine.piles.hand.has(view.card):
			continue
		if not view.playable:
			continue
		if not _card_can_damage_enemy(view.card):
			continue
		if view.card.data.target_type == CardData.TargetType.SINGLE_ENEMY:
			scene.call("_on_card_clicked", view)  # 카드 선택 → 타겟 대기
			# 첫 적 뷰 클릭으로 대상 지정
			var enemy_views: Array = scene.get("_enemy_views")
			for ev: Variant in enemy_views:
				if not ev.enemy.is_dead():
					scene.call("_on_enemy_clicked", ev)
					return true
			scene.call("_clear_selection")
			return false
		else:
			scene.call("_on_card_clicked", view)  # 비대상 카드 즉시 사용
			return true
	return false


func _card_can_damage_enemy(card: CardInstance) -> bool:
	for effect: EffectData in card.data.effects:
		if effect.effect_type in [
			EffectData.EffectType.DEAL_DAMAGE,
			EffectData.EffectType.DEAL_DAMAGE_ALL,
		]:
			return true
	return false


func test_win_shows_result_overlay() -> void:
	# 약한 적 + 강제 킬로 승리 오버레이 표시 확인
	var scene: Node = _make_battle_scene([&"en_gnawer_rat"])
	var engine: BattleEngine = scene.get("engine")
	# 적 체력을 1로 낮추고 공격 카드로 마무리
	engine.enemies[0].hp = 1
	var acted: bool = _play_first_playable_attack(scene, engine)
	assert_true(acted, "마무리 공격 사용")
	assert_eq(engine.state, BattleEngine.State.WON)
	assert_not_null(scene.get("_result_overlay"), "승리 시 결과 오버레이 생성")
	scene.free()


func test_targeting_selection_and_cancel() -> void:
	var scene: Node = _make_battle_scene([&"en_gnawer_rat"])
	var engine: BattleEngine = scene.get("engine")
	var hand_row: HBoxContainer = scene.get("_hand_row")
	var attack_view: CardView = null
	for child: Node in hand_row.get_children():
		if child is CardView and (child as CardView).card.data.target_type == CardData.TargetType.SINGLE_ENEMY:
			attack_view = child
			break
	assert_not_null(attack_view, "공격 카드 뷰 존재")
	scene.call("_on_card_clicked", attack_view)
	assert_eq(scene.get("_selected_card_view"), attack_view, "선택됨")
	scene.call("_on_card_clicked", attack_view)  # 다시 클릭 → 취소
	assert_null(scene.get("_selected_card_view"), "재클릭 시 선택 취소")
	scene.free()
