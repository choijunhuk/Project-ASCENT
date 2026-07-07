extends AscentTestCase
## 물약 시스템 테스트 — 인벤토리(슬롯 한도/저장), 전투 사용, 보상 드랍.

var _content: ContentIndex


func before_each() -> void:
	if _content != null:
		return
	_content = ContentIndex.new()
	for cat: StringName in ["cards", "enemies", "statuses", "balance", "potions", "characters"]:
		_content.load_dir(cat, "res://data/%s" % cat)


# ── 인벤토리 ─────────────────────────────────────────────────
func test_potions_load() -> void:
	assert_gt(_content.count(&"potions"), 0, "물약 콘텐츠 로드")
	assert_not_null(_content.get_entry(&"potions", &"pot_healing"), "치유 물약 존재")


func test_add_respects_slot_limit() -> void:
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 1)
	for _i in range(RunState.MAX_POTIONS):
		assert_true(run.add_potion(&"pot_healing"), "슬롯 여유 시 추가 성공")
	assert_true(run.potions_full(), "슬롯 가득 참")
	assert_false(run.add_potion(&"pot_energy"), "가득 차면 추가 실패")


func test_remove_potion() -> void:
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 1)
	run.add_potion(&"pot_iron")
	assert_true(run.remove_potion(&"pot_iron"), "보유 물약 제거 성공")
	assert_false(run.remove_potion(&"pot_iron"), "없는 물약 제거 실패")
	assert_eq(run.potions.size(), 0, "비었음")


func test_potions_persist_in_save() -> void:
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 1)
	run.add_potion(&"pot_healing")
	run.add_potion(&"pot_fire_bomb")
	var saved: Dictionary = run.to_save_dict()
	assert_eq((saved["potions"] as Array).size(), 2, "저장 dict 에 물약 2개")
	assert_true((saved["potions"] as Array).has("pot_healing"), "id 문자열로 저장")


# ── 전투 사용 ────────────────────────────────────────────────
func _battle() -> BattleEngine:
	var run := RunState.new(&"ch_novice_gladiator", 70, 99, 42)
	run.current_hp = 40
	var strike: CardData = _content.get_entry(&"cards", &"atk_strike_basic") as CardData
	for _i in range(6):
		run.deck.append(CardInstance.new(strike))
	var config: BattleConfig = _content.get_entry(&"balance", &"battle_config") as BattleConfig
	return BattleFactory.build(_content, config,
		{"enemy_ids": [&"en_gnawer_rat", &"en_gnawer_rat"], "battle_type": &"normal"}, run)


func test_use_healing_potion_restores_hp() -> void:
	var eng := _battle()
	eng.start_battle()
	var before: int = eng.player.hp
	var potion: PotionData = _content.get_entry(&"potions", &"pot_healing") as PotionData
	assert_true(eng.use_potion(potion, null), "치유 물약 사용 성공")
	assert_gt(eng.player.hp, before, "체력 회복됨")


func test_fire_bomb_hits_all_enemies() -> void:
	var eng := _battle()
	eng.start_battle()
	var before: Array = []
	for e: EnemyInstance in eng.enemies:
		before.append(e.hp)
	var bomb: PotionData = _content.get_entry(&"potions", &"pot_fire_bomb") as PotionData
	eng.use_potion(bomb, null)
	for i in eng.enemies.size():
		assert_true(eng.enemies[i].hp < before[i], "화염병이 적 %d 에게 피해" % i)


func test_single_enemy_potion_requires_live_target() -> void:
	var eng := _battle()
	eng.start_battle()
	var potion := PotionData.new()
	potion.id = &"pot_test_single"
	potion.target_type = CardData.TargetType.SINGLE_ENEMY
	var effect := EffectData.new()
	effect.effect_type = EffectData.EffectType.DEAL_DAMAGE
	effect.amount = 5
	potion.effects = [effect] as Array[EffectData]
	assert_false(eng.use_potion(potion, null), "단일 대상 물약은 대상 없이 실패")
	assert_true(eng.use_potion(potion, eng.enemies[0]), "살아있는 대상이면 성공")


# ── 보상 드랍 ────────────────────────────────────────────────
func test_reward_can_drop_potion() -> void:
	var cfg := RewardConfig.new()
	cfg.potion_drop_chance = 1.0  # 확정 드랍
	var gen := RewardGenerator.new(cfg)
	var pool: Array = _content.get_all(&"potions")
	var rng := RNGService.new(7)
	var potion: PotionData = gen.roll_potion(rng, pool)
	assert_not_null(potion, "확률 1.0 이면 물약 드랍")


func test_reward_no_potion_when_pool_empty() -> void:
	var cfg := RewardConfig.new()
	cfg.potion_drop_chance = 1.0
	var gen := RewardGenerator.new(cfg)
	assert_null(gen.roll_potion(RNGService.new(7), []), "풀 비면 null")
