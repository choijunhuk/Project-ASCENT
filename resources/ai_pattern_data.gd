class_name AIPatternData
extends Resource
## AIPatternData — 적의 행동 선정 전략 지정. IntentSelector 구현(7단계)이 이를 해석한다.

enum PatternType {
	FIXED_SEQUENCE,   # sequence 의 move id 를 순서대로 반복
	WEIGHTED_RANDOM,  # weight 비례 랜덤 + max_consecutive 제약
	CONDITIONAL,      # conditions 충족 move 우선, 없으면 가중치 랜덤
	PHASE,            # 체력 구간별 하위 패턴 (phases 참조)
	SCRIPTED,         # 보스 전용 커스텀 스크립트 (script_path)
}

@export var pattern_type: PatternType = PatternType.WEIGHTED_RANDOM
## FIXED_SEQUENCE 용: move id 순서
@export var sequence: Array[StringName] = []
## PHASE 용: [{ "hp_below": 0.5, "pattern": AIPatternData }, ...] — 세부 계약은 7단계에서 확정
@export var phases: Array[Dictionary] = []
## SCRIPTED 용: IntentSelector 를 구현한 스크립트 경로
@export var script_path: String = ""
