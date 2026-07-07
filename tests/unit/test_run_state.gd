extends AscentTestCase
## RunState — 생성·수정 규칙 (2단계 DoD).


func _make() -> RunState:
	return RunState.new(&"char_test", 70, 99, 12345)


func test_init_values() -> void:
	var state := _make()
	assert_eq(state.character_id, &"char_test")
	assert_eq(state.max_hp, 70)
	assert_eq(state.current_hp, 70, "시작 체력은 최대 체력")
	assert_eq(state.gold, 99)
	assert_eq(state.run_seed, 12345, "지정 시드 유지")
	assert_not_null(state.rng, "RNGService 생성됨")
	assert_false(state.is_dead())
	assert_eq(state.act, 1)
	assert_eq(state.current_node_id, -1)


func test_take_damage_and_death() -> void:
	var state := _make()
	assert_eq(state.take_damage(30), 30, "실제 피해량 반환")
	assert_eq(state.current_hp, 40)
	assert_eq(state.take_damage(0), 0, "0 피해는 무시")
	assert_eq(state.take_damage(-5), 0, "음수 피해는 무시")
	assert_eq(state.take_damage(999), 40, "체력은 0 밑으로 안 내려감")
	assert_eq(state.current_hp, 0)
	assert_true(state.is_dead())


func test_heal_caps_at_max() -> void:
	var state := _make()
	state.take_damage(50)
	assert_eq(state.heal(20), 20, "실제 회복량 반환")
	assert_eq(state.heal(999), 30, "최대 체력까지만 회복")
	assert_eq(state.current_hp, 70)
	assert_eq(state.heal(5), 0, "만피에서 회복량 0")


func test_change_max_hp() -> void:
	var state := _make()
	state.change_max_hp(10)
	assert_eq(state.max_hp, 80)
	assert_eq(state.current_hp, 80, "최대 체력 증가분만큼 현재 체력도 증가")
	state.take_damage(79)
	state.change_max_hp(-100)
	assert_eq(state.max_hp, 1, "최대 체력 최소 1")
	assert_eq(state.current_hp, 1, "현재 체력 최소 1 유지")


func test_gold_rules() -> void:
	var state := _make()
	state.gain_gold(51)
	assert_eq(state.gold, 150)
	state.gain_gold(-10)
	assert_eq(state.gold, 150, "음수 획득 무시")
	assert_false(state.spend_gold(151), "잔액 부족이면 실패")
	assert_eq(state.gold, 150, "실패 시 잔액 불변")
	assert_true(state.spend_gold(150))
	assert_eq(state.gold, 0)
	assert_false(state.spend_gold(-1), "음수 지불 거부")


func test_deck_add_remove() -> void:
	var state := _make()
	var card_a := RefCounted.new()
	var card_b := RefCounted.new()
	state.add_card(card_a)
	state.add_card(card_b)
	assert_eq(state.deck.size(), 2)
	assert_true(state.remove_card(card_a))
	assert_eq(state.deck.size(), 1)
	assert_false(state.remove_card(card_a), "이미 없는 카드는 실패")
	assert_true(state.deck.has(card_b))


func test_signals_emitted() -> void:
	var state := _make()
	var hp_events: Array = []
	var gold_events: Array = []
	var deck_events: Array = []
	state.hp_changed.connect(func(c: int, m: int, d: int) -> void: hp_events.append([c, m, d]))
	state.gold_changed.connect(func(c: int, d: int) -> void: gold_events.append([c, d]))
	state.deck_changed.connect(func() -> void: deck_events.append(true))

	state.take_damage(10)
	assert_eq(hp_events.size(), 1)
	assert_eq(hp_events[0], [60, 70, -10], "hp_changed(현재, 최대, 증감)")
	state.take_damage(0)
	assert_eq(hp_events.size(), 1, "변화 없으면 시그널 없음")
	state.gain_gold(5)
	state.spend_gold(3)
	assert_eq(gold_events, [[104, 5], [101, -3]])
	state.add_card(RefCounted.new())
	assert_eq(deck_events.size(), 1)


func test_visit_node_and_log() -> void:
	var state := _make()
	state.visit_node(3)
	state.visit_node(7)
	state.visit_node(7)
	assert_eq(state.current_node_id, 7)
	assert_eq(state.visited_node_ids, [3, 7] as Array[int])
	state.log_event({"type": &"test", "value": 1})
	assert_eq(state.event_log.size(), 1)
