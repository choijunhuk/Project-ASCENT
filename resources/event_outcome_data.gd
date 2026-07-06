class_name EventOutcomeData
extends Resource
## EventOutcomeData — 이벤트 선택지의 결과 1건 (런 스코프).
## 여러 개를 두면 weight 비례 확률 분기가 된다 (70% 좋음 / 30% 나쁨 등).
## 전투 효과(EffectData)는 대부분 전투 컨텍스트가 필요하므로, 런 스코프 결과는
## 명시 필드로 표현한다 (DESIGN 변경 기록 #3 참조).

@export var weight: float = 1.0
@export_multiline var result_text: String = ""

@export_group("자원")
@export var hp_delta: int = 0        # + 회복 / - 체력 상실 (방어도 무시)
@export var max_hp_delta: int = 0
@export var gold_delta: int = 0      # + 획득 / - 소모(부족분은 0까지만)

@export_group("덱/유물")
@export var add_card_ids: Array[StringName] = []
@export var remove_random_cards: int = 0
@export var add_relic_id: StringName = &""

@export_group("전환")
## &"" 없음 / &"battle" 전투 시작 / &"shop" 상점
@export var transition: StringName = &""
@export var battle_enemies: Array[StringName] = []
@export var battle_type: StringName = &"normal"
