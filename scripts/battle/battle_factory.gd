class_name BattleFactory
extends RefCounted
## BattleFactory — 콘텐츠(Database/ContentIndex)와 인카운터 정의로 BattleEngine 을 조립한다.
## UI(BattleController)와 테스트가 공유하는 순수 조립 로직 — 씬 트리에 의존하지 않는다.
## content 인자는 get_entry/get_ids 를 가진 무엇이든 된다 (Database autoload 또는 ContentIndex).


static func status_db(content: Object) -> Dictionary:
	var db: Dictionary = {}
	for id: StringName in content.get_ids(&"statuses"):
		db[id] = content.get_entry(&"statuses", id)
	return db


static func card_db(content: Object) -> Dictionary:
	var db: Dictionary = {}
	for id: StringName in content.get_ids(&"cards"):
		db[id] = content.get_entry(&"cards", id)
	return db


static func make_enemies(content: Object, enemy_ids: Array, rng: RNGService) -> Array[EnemyInstance]:
	var enemies: Array[EnemyInstance] = []
	for eid: StringName in enemy_ids:
		var data: EnemyData = content.get_entry(&"enemies", eid) as EnemyData
		if data == null:
			push_warning("BattleFactory: 미정의 적 %s" % eid)
			continue
		enemies.append(EnemyInstance.new(data, rng))
	return enemies


## CardData 배열 → 새 CardInstance 덱 (디버그/미리보기용, 런 덱과 분리)
static func fresh_deck(card_datas: Array) -> Array[CardInstance]:
	var deck: Array[CardInstance] = []
	for cd: CardData in card_datas:
		deck.append(CardInstance.new(cd))
	return deck


## 완전 조립된 BattleEngine 반환.
## run_state 가 있으면 그 덱/체력/RNG 를 쓰고, 없으면 캐릭터 시작 구성으로 디버그 전투를 만든다.
static func build(content: Object, config: BattleConfig, encounter: Dictionary,
		run_state: RunState = null) -> BattleEngine:
	var rng: RNGService = run_state.rng if run_state != null else RNGService.new(int(encounter.get("seed", 0)))
	var engine := BattleEngine.new(config, rng)
	engine.run_state = run_state

	var enemy_ids: Array = encounter.get("enemy_ids", [&"en_gnawer_rat"])
	var enemies: Array[EnemyInstance] = make_enemies(content, enemy_ids, rng)

	# 승천(난이도): 적 체력 배수(+보스 추가 체력). 시작 완력/방어는 setup 이후.
	var ascension: int = run_state.ascension if run_state != null else 0
	var asc_config: AscensionConfig = content.get_entry(&"balance", &"ascension_config") as AscensionConfig
	if asc_config != null and ascension > 0:
		var hp_mult: float = asc_config.enemy_hp_multiplier(ascension)
		var boss_mult: float = asc_config.boss_hp_multiplier(ascension)
		for enemy: EnemyInstance in enemies:
			var mult: float = hp_mult * (boss_mult if enemy.data.is_boss else 1.0)
			enemy.max_hp = maxi(1, int(round(enemy.max_hp * mult)))
			enemy.hp = enemy.max_hp

	var player: PlayerCombatant
	var deck: Array[CardInstance]
	if run_state != null:
		player = PlayerCombatant.new(run_state.max_hp, run_state.current_hp)
		deck = []
		for card: Variant in run_state.deck:
			deck.append(card)  # 런 덱의 CardInstance 를 그대로 사용 (강화 지속)
	else:
		var character: CharacterData = content.get_entry(&"characters", encounter.get("character_id", &"ch_novice_gladiator")) as CharacterData
		assert(character != null, "BattleFactory: 캐릭터 정의 없음")
		player = PlayerCombatant.new(character.max_hp, character.max_hp)
		deck = fresh_deck(character.starting_deck)

	var statuses: Dictionary = status_db(content)
	engine.setup(player, enemies, deck, statuses, card_db(content))

	# 승천 시작 완력/방어를 적에게 부여 (상태 시스템/방어도 재사용).
	if asc_config != null and ascension > 0:
		var might_stacks: int = asc_config.enemy_starting_might(ascension)
		var might_data: StatusData = statuses.get(&"st_might", null) as StatusData
		var start_block: int = asc_config.enemy_start_block_for(ascension)
		for enemy: EnemyInstance in enemies:
			if might_stacks > 0 and might_data != null:
				enemy.apply_status(might_data, might_stacks)
			if start_block > 0:
				enemy.block += start_block

	return engine
