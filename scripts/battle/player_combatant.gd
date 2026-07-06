class_name PlayerCombatant
extends Combatant
## PlayerCombatant — 전투 중 플레이어 상태. 에너지를 추가로 가진다.
## 런 체력과의 동기화(전투 결과 반영)는 전투 종료 시 호출자가 수행한다.

var energy: int = 0


func _init(p_max_hp: int, p_hp: int, p_name: String = "플레이어") -> void:
	display_name = p_name
	max_hp = maxi(1, p_max_hp)
	hp = clampi(p_hp, 0, max_hp)
