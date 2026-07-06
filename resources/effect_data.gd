class_name EffectData
extends Resource
## EffectData — 효과 1개의 데이터 정의 (종류 + 파라미터).
## 카드/유물/이벤트/적 행동이 전부 이 배열을 재사용한다.
## 실행기(Effect 서브클래스 + EffectResolver)는 6단계에서 구현하며,
## EffectType 1개당 Effect 서브클래스 1개가 대응된다.

enum EffectType {
	DEAL_DAMAGE,        # amount 피해 (대상)
	DEAL_DAMAGE_ALL,    # amount 피해 (생존한 모든 적, 개별 계산)
	GAIN_BLOCK,         # amount 방어도
	DRAW_CARDS,         # amount 장 드로우
	GAIN_ENERGY,        # amount 에너지
	APPLY_STATUS,       # status_id 를 amount 스택 부여
	REMOVE_STATUS,      # status_id 제거
	EXHAUST_CARD,       # 카드 소멸 (자기 자신 또는 선택)
	ADD_TEMP_CARD,      # card_id 카드를 amount 장 임시 생성
	UPGRADE_CARD,       # 카드 강화 (런/전투 스코프는 파라미터로)
	HEAL,               # amount 회복
	MODIFY_STRENGTH,    # 힘 계열 능력치 amount 증감
	MODIFY_DEXTERITY,   # 민첩 계열 능력치 amount 증감
	DUPLICATE_CARD,     # 카드 복제
	DISCARD_CARD,       # amount 장 버림
	GAIN_GOLD,          # amount 골드 (런 스코프)
	LOSE_HP,            # amount 체력 직접 상실 (방어도 무시)
	TRANSFORM_CARD,     # 카드 변환 (랜덤/지정)
}

@export var effect_type: EffectType = EffectType.DEAL_DAMAGE
## 주 수치 (피해량/방어도/장수/스택 등). 카드 설명의 플레이스홀더와 연동된다.
@export var amount: int = 0
## APPLY_STATUS / REMOVE_STATUS 용
@export var status_id: StringName = &""
## ADD_TEMP_CARD / TRANSFORM_CARD 용
@export var card_id: StringName = &""
## 확장 파라미터 (효과별 자유 사용 — 매직 넘버를 코드에 심지 않기 위한 통로)
@export var params: Dictionary = {}
