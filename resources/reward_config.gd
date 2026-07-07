class_name RewardConfig
extends Resource
## RewardConfig — 보상 밸런스 수치 (data/balance/reward_config.tres).
## 전투 타입별 골드 범위, 카드 보상 수/희귀도 가중치, 희귀 카드 pity 보정.

@export var id: StringName = &"reward_config"

@export_group("골드 (min~max)")
@export var gold_normal_min: int = 10
@export var gold_normal_max: int = 20
@export var gold_elite_min: int = 25
@export var gold_elite_max: int = 35
@export var gold_boss_min: int = 40
@export var gold_boss_max: int = 60

@export_group("카드 보상")
@export var card_choice_count: int = 3
## 희귀도 가중치 (COMMON/UNCOMMON/RARE). STARTER/SPECIAL 은 보상 풀에서 제외.
@export var weight_common: float = 0.62
@export var weight_uncommon: float = 0.30
@export var weight_rare: float = 0.08
## 희귀 카드가 안 나온 보상마다 rare 가중치에 누적 가산 (pity), 나오면 리셋
@export var rare_pity_increment: float = 0.04

@export_group("물약")
## 전투 보상에 물약이 드랍될 확률.
@export var potion_drop_chance: float = 0.4


func gold_range(battle_type: StringName) -> Vector2i:
	match battle_type:
		&"elite":
			return Vector2i(gold_elite_min, gold_elite_max)
		&"boss":
			return Vector2i(gold_boss_min, gold_boss_max)
		_:
			return Vector2i(gold_normal_min, gold_normal_max)
