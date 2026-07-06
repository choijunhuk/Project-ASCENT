class_name CardInstance
extends RefCounted
## CardInstance — 덱에 들어가는 카드 1장의 런타임 상태.
## 정의(CardData, 불변)와 인스턴스(강화 여부, 전투 중 임시 수정치)를 분리한다.
## 저장은 base_data.id + is_upgraded 로 직렬화한다 (수치를 굽지 않음).

const NO_COST_OVERRIDE: int = -999

## 원본 정의 (강화해도 바뀌지 않음 — 저장/식별용)
var base_data: CardData
## 현재 적용 중인 정의 (강화 시 upgraded_version 으로 교체)
var data: CardData
var is_upgraded: bool = false
## 전투 중 임시 비용 변동 (NO_COST_OVERRIDE 면 미적용). 전투 종료 시 리셋된다.
var cost_override: int = NO_COST_OVERRIDE


func _init(p_data: CardData, p_upgraded: bool = false) -> void:
	assert(p_data != null, "CardInstance: CardData 없이 생성 불가")
	base_data = p_data
	data = p_data
	if p_upgraded:
		upgrade()


func get_cost() -> int:
	if cost_override != NO_COST_OVERRIDE:
		return cost_override
	return data.cost


func is_x_cost() -> bool:
	return get_cost() == CardData.X_COST


func can_upgrade() -> bool:
	return not is_upgraded and data.can_upgrade()


## 강화: 정의를 upgraded_version 으로 교체. 성공 여부 반환.
func upgrade() -> bool:
	if not can_upgrade():
		return false
	data = data.upgraded_version
	is_upgraded = true
	return true


func get_display_name() -> String:
	return data.display_name


## 설명 렌더: 기본 수치 위에 보정치(value_overrides)를 덮어써 치환한다.
## 전투 중에는 DamageCalculator 가 계산한 실수치를 넘긴다 (6단계).
func get_description(value_overrides: Dictionary = {}) -> String:
	var values: Dictionary = data.placeholder_values()
	values.merge(value_overrides, true)
	return CardData.render_description(data.description, values)


## 세이브 직렬화용 최소 표현
func to_save_dict() -> Dictionary:
	return {"id": String(base_data.id), "upgraded": is_upgraded}
