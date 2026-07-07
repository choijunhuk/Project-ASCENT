class_name AscensionConfig
extends Resource
## AscensionConfig — 승천(난이도) 밸런스 수치 (data/balance/ascension_config.tres).
## 승천 레벨이 오를수록 적이 강해지고 시작 체력이 줄어든다.
## 모든 수치는 레벨당 선형 증가(매직 넘버 금지 원칙 — 로직은 이 값만 참조).

@export var id: StringName = &"ascension_config"

## 선택 가능한 최고 승천 레벨 (0 = 표준 난이도).
@export var max_level: int = 20

@export_group("적 강화")
## 레벨당 적 최대 체력 배수 증가 (0.06 = 레벨당 +6%).
@export var enemy_hp_mult_per_level: float = 0.06
## 레벨당 적 시작 완력(힘) 부여 스택. 0.5 = 2레벨마다 +1.
@export var enemy_might_per_level: float = 0.5

@export_group("플레이어 약화")
## 레벨당 최대 체력 감소량.
@export var player_hp_penalty_per_level: int = 3
## 최대 체력이 이 값 밑으로는 내려가지 않는다 (하한).
@export var player_hp_floor: int = 30

@export_group("레벨별 고유 규칙 (임계 도달 시 발동)")
## 이 레벨 이상: 시작 덱에 저주 카드가 섞인다.
@export var curse_level: int = 10
@export var curse_card_id: StringName = &"cur_dead_weight"
@export var curse_count: int = 1
## 이 레벨 이상: 모든 적이 전투 시작 시 방어도를 얻는다.
@export var enemy_start_block_level: int = 15
@export var enemy_start_block: int = 6
## 이 레벨 이상: 보스 최대 체력에 추가 배수.
@export var boss_bonus_hp_level: int = 18
@export var boss_bonus_hp_mult: float = 0.25


## 승천 레벨에서의 적 체력 배수 (1.0 = 변화 없음).
func enemy_hp_multiplier(level: int) -> float:
	return 1.0 + enemy_hp_mult_per_level * maxi(0, level)


## 승천 레벨에서 적에게 부여할 시작 완력 스택 (내림).
func enemy_starting_might(level: int) -> int:
	return int(floor(enemy_might_per_level * maxi(0, level)))


## 승천 레벨을 반영한 플레이어 시작 최대 체력 (하한 적용).
func adjusted_max_hp(base_max_hp: int, level: int) -> int:
	var penalty: int = player_hp_penalty_per_level * maxi(0, level)
	return maxi(player_hp_floor, base_max_hp - penalty)


## 유효 레벨로 정규화 (0..max_level).
func clamp_level(level: int) -> int:
	return clampi(level, 0, max_level)


# ── 레벨별 고유 규칙 판정 ────────────────────────────────────
func applies_curse(level: int) -> bool:
	return level >= curse_level and curse_count > 0


func enemy_start_block_for(level: int) -> int:
	return enemy_start_block if level >= enemy_start_block_level else 0


## 보스 체력에 곱할 추가 배수(임계 미달이면 1.0).
func boss_hp_multiplier(level: int) -> float:
	return (1.0 + boss_bonus_hp_mult) if level >= boss_bonus_hp_level else 1.0


## 주어진 레벨에서 활성화된 고유 규칙 설명 목록(캐릭터 선택 표시용).
func active_rules(level: int) -> Array[String]:
	var rules: Array[String] = []
	if applies_curse(level):
		rules.append("시작 덱에 저주 %d장" % curse_count)
	if enemy_start_block_for(level) > 0:
		rules.append("적 전투 시작 방어도 +%d" % enemy_start_block)
	if boss_hp_multiplier(level) > 1.0:
		rules.append("보스 체력 +%d%%" % int(round(boss_bonus_hp_mult * 100.0)))
	return rules
