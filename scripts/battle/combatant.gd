class_name Combatant
extends RefCounted
## Combatant — 전투 참가자(플레이어/적) 공통 상태: 체력/방어도/상태이상.
## 시그널은 갖지 않는다 — 상태 변화 통지는 BattleEngine 이 담당한다.

var display_name: String = ""
var max_hp: int = 1
var hp: int = 1
var block: int = 0
var statuses: Array[StatusInstance] = []


func is_dead() -> bool:
	return hp <= 0


## 방어도를 통과하는 일반 피해. {"blocked": 흡수량, "hp_lost": 체력 손실} 반환.
func take_hit(amount: int) -> Dictionary:
	if amount <= 0:
		return {"blocked": 0, "hp_lost": 0}
	var blocked: int = mini(block, amount)
	block -= blocked
	var hp_lost: int = mini(hp, amount - blocked)
	hp -= hp_lost
	return {"blocked": blocked, "hp_lost": hp_lost}


## 방어도 무시 체력 직접 상실 (맹독 틱 등). 실제 잃은 체력 반환.
func lose_hp(amount: int) -> int:
	if amount <= 0:
		return 0
	var lost: int = mini(hp, amount)
	hp -= lost
	return lost


## 실제 회복량 반환.
func heal(amount: int) -> int:
	if amount <= 0:
		return 0
	var healed: int = mini(max_hp - hp, amount)
	hp += healed
	return healed


func gain_block(amount: int) -> void:
	block += maxi(0, amount)


func reset_block() -> void:
	block = 0


# ── 상태이상 ────────────────────────────────────────────────

func get_status(status_id: StringName) -> StatusInstance:
	for status: StatusInstance in statuses:
		if status.data.id == status_id:
			return status
	return null


func get_status_stacks(status_id: StringName) -> int:
	var status: StatusInstance = get_status(status_id)
	return status.stacks if status != null else 0


## 부여/병합. 결과 StatusInstance 반환.
func apply_status(data: StatusData, stacks: int) -> StatusInstance:
	var existing: StatusInstance = get_status(data.id)
	if existing != null:
		existing.merge(stacks)
		return existing
	var created := StatusInstance.new(data, stacks)
	statuses.append(created)
	return created


func remove_status(status_id: StringName) -> bool:
	for i in statuses.size():
		if statuses[i].data.id == status_id:
			statuses.remove_at(i)
			return true
	return false


## 지정한 감소 방식의 상태이상을 1씩 감소시키고, 소멸한 id 목록을 반환.
func decay_statuses(decay_type: StatusData.Decay) -> Array[StringName]:
	var removed: Array[StringName] = []
	for i in range(statuses.size() - 1, -1, -1):
		var status: StatusInstance = statuses[i]
		if status.data.decay != decay_type:
			continue
		if status.decay_one():
			removed.append(status.data.id)
			statuses.remove_at(i)
	return removed


## 전투 종료 소멸 처리 (BATTLE_END_CLEAR 전부 제거)
func clear_battle_statuses() -> void:
	for i in range(statuses.size() - 1, -1, -1):
		if statuses[i].data.decay == StatusData.Decay.BATTLE_END_CLEAR:
			statuses.remove_at(i)
