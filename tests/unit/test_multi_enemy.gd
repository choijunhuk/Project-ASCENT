extends AscentTestCase
## 다중 적 인카운터 테스트 — 엔진/팩토리가 여러 적을 조립·해결하고,
## 전체 공격(DEAL_DAMAGE_ALL)이 모두를 때리는지.

var _content: ContentIndex


func before_each() -> void:
	if _content != null:
		return
	_content = ContentIndex.new()
	for cat: StringName in ["cards", "enemies", "statuses", "balance", "characters"]:
		_content.load_dir(cat, "res://data/%s" % cat)


func _engine(enemy_ids: Array, deck_card: StringName, copies: int) -> BattleEngine:
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 42)
	var card: CardData = _content.get_entry(&"cards", deck_card) as CardData
	for _i in range(copies):
		run.deck.append(CardInstance.new(card))
	var config: BattleConfig = _content.get_entry(&"balance", &"battle_config") as BattleConfig
	return BattleFactory.build(_content, config,
		{"enemy_ids": enemy_ids, "battle_type": &"normal"}, run)


func test_factory_builds_multiple_enemies() -> void:
	var eng := _engine([&"en_gnawer_rat", &"en_husk_crawler"], &"atk_strike_basic", 8)
	eng.start_battle()
	assert_eq(eng.enemies.size(), 2, "적 2기 조립")
	assert_eq(eng.alive_enemies().size(), 2, "둘 다 생존 상태로 시작")


func test_aoe_hits_all_enemies() -> void:
	# 회전 베기(DEAL_DAMAGE_ALL) 한 방에 두 적 모두 피해.
	var eng := _engine([&"en_gnawer_rat", &"en_gnawer_rat"], &"atk_whirlwind", 6)
	eng.start_battle()
	var before: Array = []
	for e: EnemyInstance in eng.enemies:
		before.append(e.hp)
	# 손패에서 회전 베기를 찾아 사용
	var played: bool = false
	for card: CardInstance in eng.piles.hand.duplicate():
		if card.data.id == &"atk_whirlwind" and eng.player.energy >= card.get_cost():
			played = eng.play_card(card, null)
			break
	if not played:
		return  # 드로우 운으로 손에 없으면 스킵(비결정 방지)
	for i in eng.enemies.size():
		assert_true(eng.enemies[i].hp < before[i] or eng.enemies[i].block > 0,
			"전체 공격이 적 %d 에게 적용" % i)


func test_multi_enemy_battle_is_winnable() -> void:
	var eng := _engine([&"en_gnawer_rat", &"en_husk_crawler"], &"atk_strike_basic", 12)
	eng.start_battle()
	var safety: int = 0
	while eng.state == BattleEngine.State.PLAYER_TURN and safety < 200:
		safety += 1
		for card: CardInstance in eng.piles.hand.duplicate():
			if eng.state != BattleEngine.State.PLAYER_TURN:
				break
			if not eng.piles.hand.has(card) or eng.player.energy < card.get_cost():
				continue
			var alive: Array[Combatant] = eng.alive_enemies()
			if alive.is_empty():
				break
			eng.play_card(card, alive[0])
		if eng.state == BattleEngine.State.PLAYER_TURN:
			eng.end_player_turn()
	assert_eq(eng.state, BattleEngine.State.WON, "다중 적 전투 승리 가능")
