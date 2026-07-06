class_name CardData
extends Resource
## CardData — 카드 1종의 불변 정의. 런타임 상태는 CardInstance가 가진다.
## 새 카드 추가 = data/cards/ 에 .tres 추가 (코드 수정 없음).

enum CardType { ATTACK, SKILL, POWER, STATUS, CURSE }
enum Rarity { STARTER, COMMON, UNCOMMON, RARE, SPECIAL }
enum TargetType { SINGLE_ENEMY, ALL_ENEMIES, SELF, NONE, RANDOM_ENEMY }

## cost 가 이 값이면 X비용 (현재 에너지 전부 사용)
const X_COST: int = -1

@export var id: StringName = &""
@export var display_name: String = ""
## {damage}, {block}, {magic}, {draw} 플레이스홀더 지원
@export_multiline var description: String = ""
@export var cost: int = 1
@export var card_type: CardType = CardType.ATTACK
@export var rarity: Rarity = Rarity.COMMON
@export var target_type: TargetType = TargetType.SINGLE_ENEMY
@export var effects: Array[EffectData] = []
## null 이면 강화 불가. 강화판 CardData 를 가리킨다.
@export var upgraded_version: CardData = null
## 강화판 전용 정의 여부 — 보상/상점 추첨 풀에서 제외하기 위한 표식
@export var is_upgrade_variant: bool = false

@export_group("전투 속성")
@export var exhaust: bool = false
@export var ethereal: bool = false
@export var retain: bool = false

@export_group("표시 수치")
@export var damage: int = 0
@export var block: int = 0
@export var magic_number: int = 0
@export var draw_amount: int = 0

@export_group("부가")
@export var status_effects: Array[StatusApplication] = []
@export var tags: Array[StringName] = []
@export var art_path: String = ""
@export var sound_key: StringName = &""


func is_x_cost() -> bool:
	return cost == X_COST


func can_upgrade() -> bool:
	return upgraded_version != null


## 설명 플레이스홀더에 넣을 기본값. 전투 중 보정은 이 사전을 덮어써서 렌더한다.
func placeholder_values() -> Dictionary:
	return {
		"damage": damage,
		"block": block,
		"magic": magic_number,
		"draw": draw_amount,
	}


## 템플릿의 {key} 를 values 값으로 치환. 미지의 키는 그대로 남겨 눈에 띄게 한다.
static func render_description(template: String, values: Dictionary) -> String:
	var out: String = template
	for key: Variant in values:
		out = out.replace("{%s}" % key, str(values[key]))
	return out
