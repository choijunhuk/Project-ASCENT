class_name ShopGenerator
extends RefCounted
## ShopGenerator — 상점 재고/가격 생성 (순수 로직). 난수는 shop 스트림.
## 가격 계산에 modifier 훅(할인)을 둔다: price_multiplier 인자.

var config: ShopConfig


func _init(p_config: ShopConfig) -> void:
	config = p_config


## 상점 재고 생성. 반환: {cards: [{card, price}], relics: [{relic, price}], removal_price}
func generate(rng: RNGService, card_pool: Array, relic_pool: Array,
		owned_relic_ids: Array, removal_uses: int, price_multiplier: float = 1.0) -> Dictionary:
	return {
		"cards": _stock_cards(rng, card_pool, price_multiplier),
		"relics": _stock_relics(rng, relic_pool, owned_relic_ids, price_multiplier),
		"removal_price": removal_price(removal_uses, price_multiplier),
	}


func removal_price(removal_uses: int, price_multiplier: float = 1.0) -> int:
	var base: int = config.card_removal_base + config.card_removal_increment * removal_uses
	return int(round(base * price_multiplier))


func _stock_cards(rng: RNGService, card_pool: Array, price_multiplier: float) -> Array:
	var candidates: Array = []
	for card: CardData in card_pool:
		if card.is_upgrade_variant:
			continue
		if card.rarity == CardData.Rarity.STARTER or card.rarity == CardData.Rarity.SPECIAL:
			continue
		candidates.append(card)
	rng.shuffle(RNGService.STREAM_SHOP, candidates)
	var stock: Array = []
	for i in mini(config.card_slots, candidates.size()):
		var card: CardData = candidates[i]
		stock.append({"card": card, "price": _priced(rng, config.card_base_price(card.rarity), price_multiplier)})
	return stock


func _stock_relics(rng: RNGService, relic_pool: Array, owned_relic_ids: Array, price_multiplier: float) -> Array:
	var available: Array = []
	for relic: RelicData in relic_pool:
		if not owned_relic_ids.has(relic.id):
			available.append(relic)
	rng.shuffle(RNGService.STREAM_SHOP, available)
	var stock: Array = []
	for i in mini(config.relic_slots, available.size()):
		var relic: RelicData = available[i]
		stock.append({"relic": relic, "price": _priced(rng, config.relic_base_price(relic.rarity), price_multiplier)})
	return stock


func _priced(rng: RNGService, base: int, price_multiplier: float) -> int:
	var variance: float = 1.0 + rng.get_stream(RNGService.STREAM_SHOP).randf_range(-config.price_variance, config.price_variance)
	return maxi(1, int(round(base * variance * price_multiplier)))
