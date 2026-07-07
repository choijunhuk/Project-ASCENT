extends Node
## RunManager — 현재 런(RunState)의 보유·수명 관리.
## RunState는 순수 클래스이므로, 전역 시그널(EventBus) 중계는 여기서 담당한다.

var run_state: RunState = null
var relic_manager: RelicManager = null


func has_active_run() -> bool:
	return run_state != null and not run_state.is_dead()


## 새 런 시작 (기본 수치). 테스트/디버그용.
func start_new_run(character_id: StringName, run_seed: int = 0, max_hp: int = 70, gold: int = 99) -> RunState:
	run_state = RunState.new(character_id, max_hp, gold, run_seed)
	_connect_relays(run_state)
	GameManager.app_mode = GameManager.AppMode.IN_RUN
	EventBus.run_started.emit(character_id, run_state.run_seed)
	return run_state


## CharacterData 로 런 초기화: 시작 체력/골드/덱(CardInstance)/유물(RelicInstance)을 채운다.
## ascension_level: 승천(난이도). 시작 최대 체력이 승천에 따라 감소한다.
func start_run_from_character(character: CharacterData, run_seed: int = 0, ascension_level: int = 0) -> RunState:
	var asc_config: AscensionConfig = Database.get_entry(&"balance", &"ascension_config") as AscensionConfig
	var ascension: int = asc_config.clamp_level(ascension_level) if asc_config != null else maxi(0, ascension_level)
	var start_max_hp: int = character.max_hp
	if asc_config != null:
		start_max_hp = asc_config.adjusted_max_hp(character.max_hp, ascension)
	run_state = RunState.new(character.id, start_max_hp, character.starting_gold, run_seed)
	run_state.ascension = ascension
	for card_data: CardData in character.starting_deck:
		run_state.deck.append(CardInstance.new(card_data))
	for relic_data: RelicData in character.starting_relics:
		run_state.relics.append(RelicInstance.new(relic_data))
	# 캐릭터 시그니처 패시브 유물 자동 부여
	if character.signature_relic_id != &"":
		var sig: RelicData = Database.get_entry(&"relics", character.signature_relic_id) as RelicData
		if sig != null:
			run_state.relics.append(RelicInstance.new(sig))
	# 승천 레벨별 고유 규칙: 시작 저주
	if asc_config != null and asc_config.applies_curse(ascension):
		var curse: CardData = Database.get_entry(&"cards", asc_config.curse_card_id) as CardData
		if curse != null:
			for _i in range(asc_config.curse_count):
				run_state.deck.append(CardInstance.new(curse))
	relic_manager = RelicManager.new(run_state)
	_connect_relays(run_state)
	GameManager.app_mode = GameManager.AppMode.IN_RUN
	EventBus.run_started.emit(character.id, run_state.run_seed)
	return run_state


## 유물 추가 (보상/상점/이벤트 공용). 중복은 무시.
func add_relic(relic_data: RelicData) -> void:
	if run_state == null or relic_data == null:
		return
	if owned_relic_ids().has(relic_data.id):
		return
	run_state.relics.append(RelicInstance.new(relic_data))
	EventBus.relic_added.emit(relic_data.id)


## 현재 캐릭터의 보상/상점 카드 풀. 전용 풀이 있으면 항상 그것을 사용한다.
## 전용 풀이 비어 있을 때만 하위 호환 fallback 으로 전체 보상 적격 카드를 쓴다.
func character_card_pool() -> Array:
	var character: CharacterData = Database.get_entry(&"characters", run_state.character_id) as CharacterData
	if character != null and not character.card_pool.is_empty():
		return character.card_pool
	var pool: Array = []
	for res: Resource in Database.get_all(&"cards"):
		var c := res as CardData
		if c.is_upgrade_variant:
			continue
		if c.rarity == CardData.Rarity.STARTER or c.rarity == CardData.Rarity.SPECIAL:
			continue
		if c.card_type == CardData.CardType.CURSE or c.card_type == CardData.CardType.STATUS:
			continue
		pool.append(c)
	return pool


## 보유 유물 id 목록 (보상 추첨의 중복 제외용).
func owned_relic_ids() -> Array:
	if run_state == null:
		return []
	var ids: Array = []
	for relic: Variant in run_state.relics:
		ids.append(relic.data.id if relic is RelicInstance else relic)
	return ids


## 로드된 RunState 를 현재 런으로 채택: 유물 관리자·맵 재생성·시그널 연결.
func adopt_loaded_run(loaded: RunState) -> void:
	run_state = loaded
	relic_manager = RelicManager.new(run_state)
	_regenerate_map()
	_connect_relays(run_state)
	GameManager.app_mode = GameManager.AppMode.IN_RUN


## (run_seed, act) 로 맵 재생성 — 저장에는 맵 구조가 없다.
func _regenerate_map() -> void:
	var config: MapConfig = Database.get_entry(&"balance", &"map_config") as MapConfig
	if config == null:
		config = MapConfig.new()
	var seed: int = MapGenerator.derive_map_seed(run_state.run_seed, run_state.act)
	run_state.map_data = MapGenerator.generate(seed, config, run_state.act)


func end_run(victory: bool) -> void:
	GameManager.app_mode = GameManager.AppMode.RESULT
	EventBus.run_ended.emit(victory)
	run_state = null
	relic_manager = null
	SaveManager.delete_run_save()


## 프로필 기록과 런 정리를 한 경로로 묶는다. result_entry 는 PlayerProfile.record 형식.
func finish_run(result_entry: Dictionary) -> PlayerProfile:
	var profile: PlayerProfile = SaveManager.record_run_result(result_entry)
	end_run(bool(result_entry.get("won", false)))
	return profile


func _connect_relays(state: RunState) -> void:
	state.hp_changed.connect(func(current: int, max_hp: int, delta: int) -> void:
		EventBus.player_hp_changed.emit(current, max_hp, delta))
	state.gold_changed.connect(func(current: int, delta: int) -> void:
		EventBus.gold_changed.emit(current, delta))
	state.deck_changed.connect(func() -> void:
		EventBus.deck_changed.emit())
