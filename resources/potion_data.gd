class_name PotionData
extends Resource
## PotionData — 물약(1회성 소모품) 정의. 전투 중 에너지 소모 없이 즉시 효과 발동.
## 효과는 카드/적/유물과 동일한 EffectData 를 재사용한다.
## 데모 물약은 대상 선택 UI를 피하려 SELF / ALL_ENEMIES 만 사용한다.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## 대상: SELF / ALL_ENEMIES / SINGLE_ENEMY (CardData.TargetType 재사용)
@export var target_type: CardData.TargetType = CardData.TargetType.SELF
@export var effects: Array[EffectData] = []
@export var art_path: String = ""
