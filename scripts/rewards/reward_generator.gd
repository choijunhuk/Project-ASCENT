class_name RewardGenerator
extends RefCounted
## RewardGenerator — 전투 승리 보상을 굴린다 (순수 로직, 씬 트리 무의존).
## 모든 난수는 주입된 RNGService(card_rewards 스트림)를 통한다.
## 결과는 데이터 사전으로 반환하고, 실제 RunState 반영은 RewardScreen 이 수행한다.

const REWARD_RARITIES: Array = [CardData.Rarity.COMMON, CardData.Rarity.UNCOMMON, CardData.Rarity.RARE]

var config: RewardConfig


func _init(p_config: RewardConfig) -> void:
	config = p_config


## 전투 보상 일체. battle_type: &"normal" | &"elite" | &"boss".
## card_pool: 캐릭터 카드 풀(CardData), relic_pool: 후보 유물(RelicData), owned_relic_ids: 보유 유물.
func generate(rng: RNGService, battle_type: StringName, card_pool: Array,
		relic_pool: Array, owned_relic_ids: Array, run_state: RunState = null,
		potion_pool: Array = []) -> Dictionary:
	return {
		"gold": roll_gold(rng, battle_type),
		"cards": roll_card_choices(rng, card_pool, run_state),
		"relic": roll_relic(rng, battle_type, relic_pool, owned_relic_ids),
		"potion": roll_potion(rng, potion_pool),
	}


## 물약 드랍(확률). potion_pool 이 비었거나 확률 미달이면 null.
func roll_potion(rng: RNGService, potion_pool: Array) -> PotionData:
	if potion_pool.is_empty():
		return null
	if not rng.chance(RNGService.STREAM_CARD_REWARDS, config.potion_drop_chance):
		return null
	return rng.pick(RNGService.STREAM_CARD_REWARDS, potion_pool) as PotionData


func roll_gold(rng: RNGService, battle_type: StringName) -> int:
	var range_v: Vector2i = config.gold_range(battle_type)
	return rng.randi_range(RNGService.STREAM_CARD_REWARDS, range_v.x, range_v.y)


## 보상 후보 카드 3장(중복 없음). 희귀도 가중 + rare pity 보정.
func roll_card_choices(rng: RNGService, card_pool: Array, run_state: RunState = null) -> Array[CardData]:
	var candidates: Array[CardData] = _reward_candidates(card_pool)
	var choices: Array[CardData] = []
	if candidates.is_empty():
		return choices
	var pity: float = 0.0
	if run_state != null:
		pity = float(run_state.flags.get("rare_pity", 0.0))
	var got_rare: bool = false
	var count: int = mini(config.card_choice_count, candidates.size())
	for i in count:
		var rarity: CardData.Rarity = _roll_rarity(rng, pity)
		var card: CardData = _pick_of_rarity(rng, candidates, rarity, choices)
		if card == null:
			card = _pick_excluding(rng, candidates, choices)
		if card == null:
			break
		choices.append(card)
		if card.rarity == CardData.Rarity.RARE:
			got_rare = true
	if run_state != null:
		run_state.flags["rare_pity"] = 0.0 if got_rare else pity + config.rare_pity_increment
	return choices


## 엘리트/보스만 유물 1개. 보유하지 않은 후보에서 균등 추첨. 없으면 null.
func roll_relic(rng: RNGService, battle_type: StringName, relic_pool: Array, owned_relic_ids: Array) -> RelicData:
	if battle_type != &"elite" and battle_type != &"boss":
		return null
	var available: Array = []
	for relic: RelicData in relic_pool:
		if not owned_relic_ids.has(relic.id):
			available.append(relic)
	if available.is_empty():
		return null
	return rng.pick(RNGService.STREAM_CARD_REWARDS, available) as RelicData


# ── 내부 ─────────────────────────────────────────────────────

func _reward_candidates(card_pool: Array) -> Array[CardData]:
	var out: Array[CardData] = []
	for card: CardData in card_pool:
		if card.is_upgrade_variant:
			continue
		if card.rarity == CardData.Rarity.STARTER or card.rarity == CardData.Rarity.SPECIAL:
			continue
		if card.card_type == CardData.CardType.STATUS or card.card_type == CardData.CardType.CURSE:
			continue
		out.append(card)
	return out


func _roll_rarity(rng: RNGService, pity: float) -> CardData.Rarity:
	var weights: Array[float] = [
		config.weight_common,
		config.weight_uncommon,
		config.weight_rare + pity,
	]
	var idx: int = rng.weighted_pick(RNGService.STREAM_CARD_REWARDS, weights)
	if idx < 0:
		return CardData.Rarity.COMMON
	return REWARD_RARITIES[idx]


func _pick_of_rarity(rng: RNGService, candidates: Array[CardData], rarity: CardData.Rarity,
		exclude: Array[CardData]) -> CardData:
	var matching: Array[CardData] = []
	for card: CardData in candidates:
		if card.rarity == rarity and not exclude.has(card):
			matching.append(card)
	if matching.is_empty():
		return null
	return rng.pick(RNGService.STREAM_CARD_REWARDS, matching) as CardData


func _pick_excluding(rng: RNGService, candidates: Array[CardData], exclude: Array[CardData]) -> CardData:
	var remaining: Array[CardData] = candidates.filter(func(c: CardData) -> bool: return not exclude.has(c))
	if remaining.is_empty():
		return null
	return rng.pick(RNGService.STREAM_CARD_REWARDS, remaining) as CardData
