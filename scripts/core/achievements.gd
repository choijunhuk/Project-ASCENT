class_name Achievements
extends RefCounted
## Achievements — 업적 정의 + 프로필 기반 평가 + 캐릭터 해금 규칙.
## 순수 로직(씬 트리 무의존). 임계값은 DEFS 데이터에 두고 평가는 kind 로 일반화한다.

## 업적 정의. kind: 평가 방식, value: 임계값.
##  - "wins": 총 승리 수 ≥ value
##  - "ascension": 아무 캐릭터의 최고 클리어 승천 ≥ value
##  - "character_count": 승리한 서로 다른 캐릭터 수 ≥ value
const DEFS: Array = [
	{"id": &"ach_first_win", "name": "첫 등정", "desc": "런을 처음으로 완주한다.", "kind": "wins", "value": 1},
	{"id": &"ach_veteran", "name": "베테랑", "desc": "런을 10회 완주한다.", "kind": "wins", "value": 10},
	{"id": &"ach_climber", "name": "높은 곳으로", "desc": "승천 5 이상에서 클리어한다.", "kind": "ascension", "value": 5},
	{"id": &"ach_summit", "name": "정점", "desc": "승천 10 이상에서 클리어한다.", "kind": "ascension", "value": 10},
	{"id": &"ach_versatile", "name": "만능 검투사", "desc": "서로 다른 캐릭터 3명으로 완주한다.", "kind": "character_count", "value": 3},
]

## 캐릭터 해금 규칙: 캐릭터 id → 필요한 업적 id. 없는 캐릭터는 기본 해금.
const CHARACTER_UNLOCKS: Dictionary = {
	&"ch_flame_duelist": &"ach_first_win",
	&"ch_blood_berserker": &"ach_climber",
}


## 프로필 상태로 조건을 만족하지만 아직 획득하지 않은 업적 id 목록을 반환.
static func newly_earned(profile: PlayerProfile) -> Array[StringName]:
	var earned: Array[StringName] = []
	for def: Dictionary in DEFS:
		var id: StringName = def["id"]
		if profile.achievements.has(id):
			continue
		if _condition_met(def, profile):
			earned.append(id)
	return earned


## 캐릭터가 해금됐는지. 해금 규칙이 없으면 항상 true.
static func is_character_unlocked(character_id: StringName, profile: PlayerProfile) -> bool:
	if not CHARACTER_UNLOCKS.has(character_id):
		return true
	return profile.achievements.has(CHARACTER_UNLOCKS[character_id])


## 캐릭터 해금에 필요한 업적 정의(없으면 빈 Dictionary).
static func unlock_requirement(character_id: StringName) -> Dictionary:
	if not CHARACTER_UNLOCKS.has(character_id):
		return {}
	return def_by_id(CHARACTER_UNLOCKS[character_id])


static func def_by_id(id: StringName) -> Dictionary:
	for def: Dictionary in DEFS:
		if def["id"] == id:
			return def
	return {}


static func _condition_met(def: Dictionary, profile: PlayerProfile) -> bool:
	match String(def["kind"]):
		"wins":
			return profile.total_wins >= int(def["value"])
		"ascension":
			return _max_best_ascension(profile) >= int(def["value"])
		"character_count":
			return profile.best_ascension.size() >= int(def["value"])
	return false


static func _max_best_ascension(profile: PlayerProfile) -> int:
	var best: int = -1
	for cid: Variant in profile.best_ascension:
		best = maxi(best, int(profile.best_ascension[cid]))
	return best
