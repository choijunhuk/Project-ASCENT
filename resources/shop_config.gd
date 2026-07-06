class_name ShopConfig
extends Resource
## ShopConfig — 상점 밸런스 (data/balance/shop_config.tres).
## 희귀도별 카드/유물 기본가 ± 변동, 카드 제거 서비스 가격(누적 상승).

@export var id: StringName = &"shop_config"

@export_group("상품 수")
@export var card_slots: int = 5
@export var relic_slots: int = 2

@export_group("카드 가격 (희귀도별 기본가)")
@export var card_price_common: int = 45
@export var card_price_uncommon: int = 68
@export var card_price_rare: int = 145
@export var price_variance: float = 0.1   # ±10% 랜덤 변동

@export_group("유물 가격")
@export var relic_price_common: int = 140
@export var relic_price_rare: int = 250
@export var relic_price_boss: int = 300

@export_group("카드 제거 서비스")
@export var card_removal_base: int = 60
@export var card_removal_increment: int = 15  # 사용할수록 상승


func card_base_price(rarity: CardData.Rarity) -> int:
	match rarity:
		CardData.Rarity.RARE:
			return card_price_rare
		CardData.Rarity.UNCOMMON:
			return card_price_uncommon
		_:
			return card_price_common


func relic_base_price(rarity: RelicData.RelicRarity) -> int:
	match rarity:
		RelicData.RelicRarity.RARE:
			return relic_price_rare
		RelicData.RelicRarity.BOSS:
			return relic_price_boss
		_:
			return relic_price_common
