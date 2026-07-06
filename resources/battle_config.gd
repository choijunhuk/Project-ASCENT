class_name BattleConfig
extends Resource
## BattleConfig — 전투 밸런스 수치의 단일 출처 (data/balance/battle_config.tres).
## 로직에 매직 넘버를 심지 않기 위해 전투 규칙 수치는 전부 여기서 온다.

@export var id: StringName = &"battle_config"
@export var base_energy: int = 3
@export var draw_per_turn: int = 5
@export var max_hand_size: int = 10
@export var max_enemies: int = 5
