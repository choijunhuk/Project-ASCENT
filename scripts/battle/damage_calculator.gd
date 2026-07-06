class_name DamageCalculator
extends RefCounted
## DamageCalculator — 피해/방어 계산 파이프라인의 단일 고정 지점.
## 순서(설계 문서 8번): 기본 피해 → 능력치 평면 보정(힘 등, 스택 비례)
##   → 공격자 디버프 배율(무기력 등) → 방어자 디버프 배율(노출 등)
##   → 유물 보정(평면 후 배율) → 내림 → 0 미만 방지.
## 방어도 차감/체력 차감은 Combatant.take_hit 이 수행한다.
##
## 보정 키(StatusData.modifiers / 유물 modifiers 공유):
##   attack_damage_flat  — 스택당 피해 +N (공격자)
##   damage_dealt_mult   — 주는 피해 배율 (공격자, 스택 무관)
##   damage_taken_mult   — 받는 피해 배율 (방어자, 스택 무관)
##   block_gain_flat     — 스택당 방어 획득 +N
##   block_gain_mult     — 방어 획득 배율


## extra_modifiers: 유물 등 외부 보정 목록 (스택 개념 없음, 각 1회 적용)
static func attack_damage(attacker: Combatant, target: Combatant, base_damage: int,
		extra_modifiers: Array[Dictionary] = []) -> int:
	var damage: float = float(base_damage)

	# 1) 능력치 평면 보정 (힘 계열 — 스택 비례)
	for status: StatusInstance in attacker.statuses:
		damage += float(status.data.modifiers.get("attack_damage_flat", 0)) * status.stacks

	# 2) 공격자 디버프/버프 배율
	for status: StatusInstance in attacker.statuses:
		damage *= float(status.data.modifiers.get("damage_dealt_mult", 1.0))

	# 3) 방어자 디버프/버프 배율
	if target != null:
		for status: StatusInstance in target.statuses:
			damage *= float(status.data.modifiers.get("damage_taken_mult", 1.0))

	# 4) 유물 보정 (평면 → 배율)
	for mods: Dictionary in extra_modifiers:
		damage += float(mods.get("attack_damage_flat", 0))
	for mods: Dictionary in extra_modifiers:
		damage *= float(mods.get("damage_dealt_mult", 1.0))

	return maxi(0, int(floor(damage)))


static func block_gain(owner: Combatant, base_block: int,
		extra_modifiers: Array[Dictionary] = []) -> int:
	var block: float = float(base_block)
	for status: StatusInstance in owner.statuses:
		block += float(status.data.modifiers.get("block_gain_flat", 0)) * status.stacks
	for status: StatusInstance in owner.statuses:
		block *= float(status.data.modifiers.get("block_gain_mult", 1.0))
	for mods: Dictionary in extra_modifiers:
		block += float(mods.get("block_gain_flat", 0))
	for mods: Dictionary in extra_modifiers:
		block *= float(mods.get("block_gain_mult", 1.0))
	return maxi(0, int(floor(block)))
