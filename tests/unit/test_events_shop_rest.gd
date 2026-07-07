extends AscentTestCase
## 12단계 DoD: 이벤트 결과 처리 + 상점 생성/구매 + 휴식 + 노드 타입별 진입·복귀 배선.

var content: ContentIndex


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _db() -> Node:
	return _tree().root.get_node("Database")


func _rm() -> Node:
	return _tree().root.get_node("RunManager")


func before_each() -> void:
	_rm().run_state = null
	content = ContentIndex.new()
	for cat: StringName in ["cards", "relics", "events", "characters"]:
		content.load_dir(cat, "res://data/%s" % cat)


func _new_run(gold: int = 100, hp: int = 50, max_hp: int = 70) -> RunState:
	# 시작 덱을 채우기 위해 캐릭터로 런을 생성한 뒤 수치만 조정
	var ch: CharacterData = content.get_entry(&"characters", &"ch_novice_gladiator") as CharacterData
	var run: RunState = _rm().start_run_from_character(ch, 123)
	run.gold = gold
	run.max_hp = max_hp
	run.current_hp = hp
	return run


# ── 이벤트 결과 처리 ─────────────────────────────────────────

func test_event_data_loads() -> void:
	assert_eq(content.count(&"events"), 11, "이벤트 11종")
	var medic: EventData = content.get_entry(&"events", &"ev_wandering_medic") as EventData
	assert_not_null(medic)
	assert_eq(medic.choices.size(), 3)
	var armory: EventData = content.get_entry(&"events", &"ev_hidden_armory") as EventData
	assert_not_null(armory, "숨겨진 무기고 이벤트 로드")
	if armory != null:
		assert_eq(armory.choices.size(), 3, "숨겨진 무기고 선택지 3개")


func test_event_conditions() -> void:
	var run: RunState = _new_run(20, 50)  # 골드 20
	var medic: EventData = content.get_entry(&"events", &"ev_wandering_medic") as EventData
	# 유료 치료(골드 30 필요)는 조건 미충족
	var pay_choice: EventChoiceData = medic.choices[1]
	var eval: Dictionary = EventResolver.evaluate_conditions(pay_choice.conditions, run)
	assert_false(eval["met"], "골드 부족")
	run.gain_gold(20)  # 40
	assert_true(EventResolver.evaluate_conditions(pay_choice.conditions, run)["met"], "충족")


func test_event_outcome_applies_hp_gold() -> void:
	var run: RunState = _new_run(100, 50)
	var medic: EventData = content.get_entry(&"events", &"ev_wandering_medic") as EventData
	var outcome: EventOutcomeData = EventResolver.pick_outcome(run.rng, medic.choices[1])  # 유료
	var result: Dictionary = EventResolver.apply_outcome(outcome, run, content)
	assert_eq(run.gold, 70, "골드 -30")
	assert_eq(run.current_hp, 72 if false else mini(70, 50 + 22), "체력 +22 (최대 70)")
	assert_eq(result["transition"], &"")


func test_event_outcome_curse_card() -> void:
	var run: RunState = _new_run(0, 50)
	var altar: EventData = content.get_entry(&"events", &"ev_cursed_altar") as EventData
	var deck_before: int = run.deck.size()
	var outcome: EventOutcomeData = EventResolver.pick_outcome(run.rng, altar.choices[0])  # 챙긴다
	EventResolver.apply_outcome(outcome, run, content)
	assert_eq(run.gold, 75, "골드 +75")
	assert_eq(run.deck.size(), deck_before + 1, "저주 카드 추가")
	assert_eq((run.deck[run.deck.size() - 1] as CardInstance).base_data.id, &"cur_dead_weight")


func test_event_probability_branch_deterministic() -> void:
	# 같은 시드 → 같은 분기 결과
	var cache: EventData = content.get_entry(&"events", &"ev_forgotten_cache") as EventData
	var a: EventOutcomeData = EventResolver.pick_outcome(RNGService.new(555), cache.choices[0])
	var b: EventOutcomeData = EventResolver.pick_outcome(RNGService.new(555), cache.choices[0])
	assert_true(a == b, "같은 시드 동일 분기")


func test_event_battle_transition() -> void:
	var run: RunState = _new_run(0, 50)
	var ambush: EventData = content.get_entry(&"events", &"ev_ambush") as EventData
	var outcome: EventOutcomeData = EventResolver.pick_outcome(run.rng, ambush.choices[0])  # 선제공격
	var result: Dictionary = EventResolver.apply_outcome(outcome, run, content)
	assert_eq(result["transition"], &"battle")
	assert_eq(result["enemies"], [&"en_web_lurker"])


func test_event_shop_transition() -> void:
	var run: RunState = _new_run(0, 50)
	var door: EventData = content.get_entry(&"events", &"ev_mysterious_door") as EventData
	var outcome: EventOutcomeData = EventResolver.pick_outcome(run.rng, door.choices[0])
	var result: Dictionary = EventResolver.apply_outcome(outcome, run, content)
	assert_eq(result["transition"], &"shop", "상점 이벤트 전환값 보존")


# ── 상점 ─────────────────────────────────────────────────────

func test_shop_generation() -> void:
	var config: ShopConfig = load("res://data/balance/shop_config.tres")
	var gen := ShopGenerator.new(config)
	var run: RunState = _new_run()
	var character: CharacterData = content.get_entry(&"characters", &"ch_novice_gladiator") as CharacterData
	var stock: Dictionary = gen.generate(run.rng, character.card_pool, content.get_all(&"relics"), [], 0)
	assert_true(stock["cards"].size() > 0, "카드 재고")
	assert_true(stock["cards"].size() <= config.card_slots)
	for entry: Dictionary in stock["cards"]:
		assert_gt(entry["price"], 0, "카드 가격 양수")
		assert_false((entry["card"] as CardData).is_upgrade_variant, "강화판 미판매")
	for entry: Dictionary in stock["relics"]:
		assert_gt(entry["price"], 0)
	assert_gt(stock["removal_price"], 0)


func test_shop_removal_price_rises() -> void:
	var config: ShopConfig = load("res://data/balance/shop_config.tres")
	var gen := ShopGenerator.new(config)
	assert_eq(gen.removal_price(0), config.card_removal_base)
	assert_eq(gen.removal_price(1), config.card_removal_base + config.card_removal_increment)
	assert_gt(gen.removal_price(3), gen.removal_price(1), "사용할수록 상승")


func test_shop_purchase_deducts_and_adds() -> void:
	var run: RunState = _new_run(500)
	var packed: PackedScene = load("res://scenes/shop/ShopScreen.tscn")
	var screen: Node = packed.instantiate()
	_tree().root.add_child(screen)
	screen.call("setup", {"next_screen": Screens.RUN_MAP})
	var stock: Dictionary = screen.get("_stock")
	var deck_before: int = run.deck.size()
	var gold_before: int = run.gold
	var card_entry: Dictionary = stock["cards"][0]
	screen.call("_buy_card", card_entry)
	assert_eq(run.gold, gold_before - int(card_entry["price"]), "골드 차감")
	assert_eq(run.deck.size(), deck_before + 1, "카드 덱 추가")
	assert_false(stock["cards"].has(card_entry), "구매 슬롯 제거")
	screen.free()
	_rm().run_state = null


func test_shop_stock_flag_is_json_safe_and_stable() -> void:
	var run: RunState = _new_run(500)
	run.current_node_id = 7
	var packed: PackedScene = load("res://scenes/shop/ShopScreen.tscn")
	var screen: Node = packed.instantiate()
	_tree().root.add_child(screen)
	screen.call("setup", {"next_screen": Screens.RUN_MAP})
	var saved: Dictionary = run.flags.get("shop_7", {})
	assert_true(saved.has("cards"), "상점 재고 플래그 저장")
	var saved_cards: Array = saved["cards"] as Array
	assert_gt(saved_cards.size(), 0, "카드 재고 저장")
	var saved_first: Dictionary = saved_cards[0] as Dictionary
	assert_true(saved_first.has("id"), "카드는 id 로 저장")
	assert_false(saved_first.has("card"), "Resource 직접 저장 금지")
	assert_not_null(JSON.parse_string(JSON.stringify(saved)), "상점 재고 JSON 직렬화 가능")
	var first_id: String = String(saved_first["id"])
	screen.free()

	var restored := RunState.new(&"ch_novice_gladiator", 70, 500, 123)
	restored.current_node_id = 7
	restored.flags["shop_7"] = saved.duplicate(true)
	_rm().run_state = restored
	_rm().relic_manager = RelicManager.new(restored)
	var screen2: Node = packed.instantiate()
	_tree().root.add_child(screen2)
	screen2.call("setup", {"next_screen": Screens.RUN_MAP})
	var stock: Dictionary = screen2.get("_stock")
	var stock_cards: Array = stock["cards"] as Array
	var stock_first: Dictionary = stock_cards[0] as Dictionary
	assert_eq(String((stock_first["card"] as CardData).id), first_id, "저장된 id 로 동일 재고 복원")
	screen2.free()
	_rm().run_state = null
	_rm().relic_manager = null


# ── 휴식 ─────────────────────────────────────────────────────

func test_rest_heal() -> void:
	var run: RunState = _new_run(0, 40, 70)
	var packed: PackedScene = load("res://scenes/rest/RestScreen.tscn")
	var screen: Node = packed.instantiate()
	_tree().root.add_child(screen)
	screen.call("setup", {"next_screen": Screens.RUN_MAP})
	screen.call("_on_rest", 21)  # 30% of 70
	assert_eq(run.current_hp, 61, "회복 반영")
	screen.free()
	_rm().run_state = null


func test_rest_smith_upgrades() -> void:
	var run: RunState = _new_run(0, 50)
	# 시작 덱의 강화 가능한 첫 카드
	var target: CardInstance = null
	for c: Variant in run.deck:
		if (c as CardInstance).can_upgrade():
			target = c
			break
	assert_not_null(target, "강화 가능 카드 존재")
	var packed: PackedScene = load("res://scenes/rest/RestScreen.tscn")
	var screen: Node = packed.instantiate()
	_tree().root.add_child(screen)
	screen.call("setup", {"next_screen": Screens.RUN_MAP})
	var view := CardView.new()
	view.set_card(target, true)
	screen.call("_confirm_smith", view, PileViewer.new())
	assert_true(target.is_upgraded, "휴식 단련으로 강화")
	screen.free()
	_rm().run_state = null


# ── 노드 타입별 화면 존재 (진입 배선) ────────────────────────

func test_all_node_screens_registered() -> void:
	for screen_id: StringName in [Screens.EVENT, Screens.SHOP, Screens.REST, Screens.BATTLE, Screens.REWARD]:
		assert_true(Screens.SCENE_PATHS.has(screen_id), "화면 등록: %s" % screen_id)
		assert_true(ResourceLoader.exists(Screens.SCENE_PATHS[screen_id]), "씬 존재: %s" % screen_id)
