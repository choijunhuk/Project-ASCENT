class_name MapConfig
extends Resource
## MapConfig — 맵 생성 밸런스/규칙 (data/balance/map_config.tres).

@export var id: StringName = &"map_config"

@export_group("격자")
@export var content_rows: int = 15   # 보스 제외 콘텐츠 행 수 (0 ~ content_rows-1), 보스는 content_rows 행
@export var width: int = 7           # 열 개수
@export var num_paths: int = 6       # 생성 경로 수 (많을수록 노드 조밀)

@export_group("타입 배치 규칙")
@export var elite_min_row: int = 4       # 이 행 미만에는 엘리트 금지
@export var shop_rest_min_row: int = 2   # 이 행 미만에는 상점/휴식 금지
@export var rest_before_boss: bool = true  # 보스 직전 콘텐츠 행은 전부 휴식

@export_group("중간 행 타입 가중치")
@export var weight_battle: float = 0.45
@export var weight_event: float = 0.22
@export var weight_elite: float = 0.14
@export var weight_shop: float = 0.09
@export var weight_rest: float = 0.10

@export_group("다중 적 (일반 전투)")
## 일반 전투가 여러 적 무리가 될 확률 (엘리트/보스는 항상 단일).
@export var normal_multi_enemy_chance: float = 0.35
## 무리 전투의 최대 적 수.
@export var normal_multi_enemy_max: int = 2
