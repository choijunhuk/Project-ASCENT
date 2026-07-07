class_name CharacterData
extends Resource
## CharacterData — 플레이어블 캐릭터 정의.
## CharacterSelect 는 Database 의 characters 카테고리를 순회해 표시한다 (하드코딩 금지).
## 두 번째 캐릭터 추가 = .tres 추가 + 카드 데이터 추가 만으로 가능해야 한다.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var play_style_summary: String = ""
@export var max_hp: int = 70
@export var starting_gold: int = 99
@export var starting_deck: Array[CardData] = []
@export var starting_relics: Array[RelicData] = []
## 캐릭터 고유 패시브 (옵션, null 허용)
@export var passive: EffectData = null
## 캐릭터 시그니처 패시브 유물 id (런 시작 시 자동 부여, 보상 풀에서는 제외).
## 비어 있으면 패시브 없음.
@export var signature_relic_id: StringName = &""
## 캐릭터 전용 카드 풀 (공용/무색 풀은 Database 차원에서 별도 관리)
@export var card_pool: Array[CardData] = []
@export var ui_theme: Theme = null
