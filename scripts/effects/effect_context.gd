class_name EffectContext
extends RefCounted
## EffectContext — 효과 실행에 필요한 모든 참조를 담는 값 객체.

## 효과의 출처 (CardInstance / RelicData / EnemyMoveData / StatusInstance ...)
var source: Variant = null
## 효과를 발동한 주체
var user: Combatant = null
## 해석된 대상 목록
var targets: Array[Combatant] = []
## 전투 컨텍스트 (BattleEngine — 순환 타입 참조를 피하려 duck-typed)
var battle: RefCounted = null
var rng: RNGService = null
## 카드 효과일 때 사용된 카드
var card: CardInstance = null
## 런 스코프 효과(골드 등)용 — 전투 밖(이벤트)이나 RunState 주입 시에만 설정
var run_state: RunState = null
## X비용 카드가 소모한 에너지 (x_scaling 효과의 반복 횟수). 기본 1.
var x_value: int = 1


func _init(p_battle: RefCounted, p_user: Combatant, p_targets: Array[Combatant], p_rng: RNGService) -> void:
	battle = p_battle
	user = p_user
	targets = p_targets
	rng = p_rng
