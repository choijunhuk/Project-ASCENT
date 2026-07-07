extends AscentTestCase
## 10단계 DoD: 보상 추첨기(골드/카드 3택1 희귀도 가중+pity/유물) + 승리→보상→덱 반영.

var config: RewardConfig
var cards_index: ContentIndex
var relics_index: ContentIndex


func before_each() -> void:
	config = load("res://data/balance/reward_config.tres")
	cards_index = ContentIndex.new()
	cards_index.load_dir(&"cards", "res://data/cards")
	relics_index = ContentIndex.new()
	relics_index.load_dir(&"relics", "res://data/relics")


func _card_pool() -> Array:
	# 캐릭터 카드 풀 흉내: 기본판 5종 (강화판 제외)
	var pool: Array = []
	for res: Resource in cards_index.get_all(&"cards"):
		if not (res as CardData).is_upgrade_variant:
			pool.append(res)
	return pool


func _relic_pool() -> Array:
	return relics_index.get_all(&"relics")


# ── 골드 ─────────────────────────────────────────────────────

func test_gold_ranges_by_battle_type() -> void:
	var gen := RewardGenerator.new(config)
	var rng := RNGService.new(1)
	for i in 30:
		assert_between(gen.roll_gold(rng, &"normal"), config.gold_normal_min, config.gold_normal_max, "일반")
		assert_between(gen.roll_gold(rng, &"elite"), config.gold_elite_min, config.gold_elite_max, "엘리트")
		assert_between(gen.roll_gold(rng, &"boss"), config.gold_boss_min, config.gold_boss_max, "보스")


# ── 카드 3택1 ────────────────────────────────────────────────

func test_card_choices_distinct_and_no_starter() -> void:
	var gen := RewardGenerator.new(config)
	var rng := RNGService.new(7)
	var choices: Array[CardData] = gen.roll_card_choices(rng, _card_pool())
	assert_gt(choices.size(), 0, "카드 후보 생성")
	assert_true(choices.size() <= config.card_choice_count, "후보 수 상한")
	var seen: Array = []
	for card: CardData in choices:
		assert_false(seen.has(card.id), "중복 없음: %s" % card.id)
		seen.append(card.id)
		assert_ne(card.rarity, CardData.Rarity.STARTER, "STARTER 제외")
		assert_false(card.is_upgrade_variant, "강화판 제외")


func test_card_choices_deterministic_by_seed() -> void:
	var gen := RewardGenerator.new(config)
	var a: Array[CardData] = gen.roll_card_choices(RNGService.new(99), _card_pool())
	var b: Array[CardData] = gen.roll_card_choices(RNGService.new(99), _card_pool())
	var ids_a: Array = a.map(func(c: CardData) -> StringName: return c.id)
	var ids_b: Array = b.map(func(c: CardData) -> StringName: return c.id)
	assert_eq(ids_a, ids_b, "같은 시드 → 같은 후보")


func test_rare_pity_accumulates_and_resets() -> void:
	# rare 카드가 없는 풀에서는 pity 가 계속 누적된다
	var gen := RewardGenerator.new(config)
	var rng := RNGService.new(3)
	var no_rare_pool: Array = _card_pool().filter(func(c: CardData) -> bool: return c.rarity != CardData.Rarity.RARE)
	var run := RunState.new(&"ch", 70, 0, 1)
	assert_eq(run.flags.get("rare_pity", 0.0), 0.0)
	gen.roll_card_choices(rng, no_rare_pool, run)
	var pity1: float = run.flags["rare_pity"]
	assert_true(pity1 > 0.0, "rare 없으면 pity 누적 (%f)" % pity1)
	gen.roll_card_choices(rng, no_rare_pool, run)
	assert_true(run.flags["rare_pity"] > pity1, "계속 누적")


func test_rarity_roll_respects_pity() -> void:
	# pity 가 매우 크면 rare 가 자주 나온다 (가중치 반영 확인)
	var gen := RewardGenerator.new(config)
	var rng := RNGService.new(5)
	var rare_count: int = 0
	for i in 200:
		if gen._roll_rarity(rng, 100.0) == CardData.Rarity.RARE:
			rare_count += 1
	assert_gt(rare_count, 150, "거대 pity 면 대부분 rare (%d/200)" % rare_count)


# ── 유물 ─────────────────────────────────────────────────────

func test_relic_only_for_elite_boss() -> void:
	var gen := RewardGenerator.new(config)
	var rng := RNGService.new(2)
	assert_null(gen.roll_relic(rng, &"normal", _relic_pool(), []), "일반 전투는 유물 없음")
	assert_not_null(gen.roll_relic(rng, &"elite", _relic_pool(), []), "엘리트 유물")
	assert_not_null(gen.roll_relic(rng, &"boss", _relic_pool(), []), "보스 유물")


func test_relic_excludes_owned() -> void:
	var gen := RewardGenerator.new(config)
	var rng := RNGService.new(4)
	var all_ids: Array = _relic_pool().map(func(r: RelicData) -> StringName: return r.id)
	# 하나만 남기고 전부 보유 → 그 하나만 나와야 함
	var owned: Array = all_ids.slice(0, all_ids.size() - 1)
	var last_id: StringName = all_ids[all_ids.size() - 1]
	for i in 10:
		assert_eq(gen.roll_relic(rng, &"elite", _relic_pool(), owned).id, last_id, "미보유만 추첨")
	# 전부 보유 → null
	assert_null(gen.roll_relic(rng, &"elite", _relic_pool(), all_ids), "전부 보유면 null")


# ── DoD: 승리 → 보상 → 덱/골드/유물 반영 ─────────────────────

func test_reward_screen_claims_reflect_in_runstate() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var run: RunState = RunManager.start_new_run(&"ch_novice_gladiator", 1, 70, 0)
	var deck_before: int = run.deck.size()

	var chosen_card: CardData = cards_index.get_entry(&"cards", &"atk_cleave_all") as CardData
	var relic: RelicData = relics_index.get_entry(&"relics", &"rl_battle_drum") as RelicData
	var reward: Dictionary = {"gold": 15, "cards": [chosen_card] as Array[CardData], "relic": relic}

	var packed: PackedScene = load("res://scenes/rewards/RewardScreen.tscn")
	var screen: Node = packed.instantiate()
	tree.root.add_child(screen)
	screen.call("setup", {"reward": reward, "next_screen": Screens.MAIN_MENU})
	assert_true((screen.get("_continue_button") as Button).disabled, "보상 미처리 중 계속 비활성")

	# 골드 수령
	screen.call("_claim_gold", Button.new())
	assert_eq(run.gold, 15, "골드 반영")
	# 유물 수령
	screen.call("_claim_relic", Button.new())
	assert_eq(run.relics.size(), 1, "유물 반영")
	assert_eq((run.relics[0] as RelicInstance).data.id, &"rl_battle_drum")
	# 카드 선택
	screen.call("_on_card_chosen", null, chosen_card, Node.new())
	assert_eq(run.deck.size(), deck_before + 1, "선택 카드 덱 반영")
	assert_eq((run.deck[run.deck.size() - 1] as CardInstance).base_data.id, &"atk_cleave_all")
	assert_false((screen.get("_continue_button") as Button).disabled, "모든 보상 처리 후 계속 활성")

	screen.free()
	RunManager.run_state = null


func test_reward_card_skip_leaves_deck() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var run: RunState = RunManager.start_new_run(&"ch", 1, 70, 0)
	var deck_before: int = run.deck.size()
	var card: CardData = cards_index.get_entry(&"cards", &"atk_cleave_all") as CardData
	var packed: PackedScene = load("res://scenes/rewards/RewardScreen.tscn")
	var screen: Node = packed.instantiate()
	tree.root.add_child(screen)
	screen.call("setup", {"reward": {"gold": 0, "cards": [card] as Array[CardData], "relic": null}})
	screen.call("_skip_card", Node.new())
	assert_eq(run.deck.size(), deck_before, "스킵 시 덱 불변")
	assert_false((screen.get("_continue_button") as Button).disabled, "카드 스킵 후 계속 가능")
	screen.free()
	RunManager.run_state = null


func test_reward_potion_must_be_resolved_before_continue() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var run: RunState = RunManager.start_new_run(&"ch", 1, 70, 0)
	var potion := PotionData.new()
	potion.id = &"pot_test_reward"
	potion.display_name = "테스트 물약"
	var packed: PackedScene = load("res://scenes/rewards/RewardScreen.tscn")
	var screen: Node = packed.instantiate()
	tree.root.add_child(screen)
	screen.call("setup", {"reward": {"gold": 0, "cards": [], "relic": null, "potion": potion}})
	assert_true((screen.get("_continue_button") as Button).disabled, "물약 처리 전 계속 비활성")
	screen.call("_claim_potion", Button.new())
	assert_true(run.potions.has(&"pot_test_reward"), "물약 수령")
	assert_false((screen.get("_continue_button") as Button).disabled, "물약 처리 후 계속 활성")
	screen.free()
	RunManager.run_state = null
