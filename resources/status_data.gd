class_name StatusData
extends Resource
## StatusData — 상태이상 1종의 정의. 런타임 스택은 StatusInstance(5~6단계)가 가진다.
## 새 버프/디버프 추가 = .tres 추가 (modifiers/tick 효과 조합만으로 구성).

enum StackBehavior {
	INTENSITY,  # 강도 누적 (스택 수치가 효과 크기)
	DURATION,   # 지속시간 누적 (스택 = 남은 턴)
	SINGLE,     # 단일 (재부여 시 갱신만)
}

enum Decay {
	TURN_END_DECREASE,    # 턴 종료 시 1 감소
	TURN_START_DECREASE,  # 턴 시작 틱 후 1 감소 (지속 피해형)
	BATTLE_END_CLEAR,     # 전투 종료 시 소멸 (전투 중에는 유지)
	PERMANENT,            # 영구 (런 스코프)
}

@export var id: StringName = &""
@export var display_name: String = ""
## {stacks} 플레이스홀더 지원
@export_multiline var description: String = ""
@export var icon_path: String = ""
@export var is_debuff: bool = false
@export var stack_behavior: StackBehavior = StackBehavior.INTENSITY
@export var decay: Decay = Decay.TURN_END_DECREASE

## 수치 보정 (DamageCalculator 체인이 해석, 6단계).
## 알려진 키: attack_damage_flat(스택당 피해 +N), block_gain_flat(스택당 방어 +N),
## damage_dealt_mult(주는 피해 배율), damage_taken_mult(받는 피해 배율),
## block_gain_mult(방어 획득 배율)
@export var modifiers: Dictionary = {}

## 턴 시작/종료에 실행할 효과. params 에 {"scale": "stacks"} 가 있으면
## EffectResolver 가 amount 대신 현재 스택 수치를 사용한다 (6단계).
@export var turn_start_effects: Array[EffectData] = []
@export var turn_end_effects: Array[EffectData] = []
