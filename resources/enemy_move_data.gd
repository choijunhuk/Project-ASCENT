class_name EnemyMoveData
extends Resource
## EnemyMoveData — 적 행동 1종 (의도 표시 + 실행 효과 + 선정 파라미터).

enum IntentType { ATTACK, DEFEND, BUFF, DEBUFF, SPECIAL, UNKNOWN }

@export var id: StringName = &""
@export var display_name: String = ""
@export var intent_type: IntentType = IntentType.ATTACK
## 의도에 표시할 기준 수치. 실제 표기는 피해 파이프라인으로 재계산한다 (7단계).
@export var intent_value: int = 0
@export var effects: Array[EffectData] = []

@export_group("선정 파라미터")
## WeightedRandom/Conditional 패턴용 가중치
@export var weight: float = 1.0
## 같은 행동 연속 제한 (0 = 무제한)
@export var max_consecutive: int = 0
## Conditional 패턴용 조건. 알려진 키: hp_below(비율), hp_above(비율),
## turn_eq, turn_gte, player_block_gte — IntentSelector 가 해석 (7단계)
@export var conditions: Dictionary = {}
