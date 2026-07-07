class_name PlayerProfile
extends RefCounted
## PlayerProfile — 런 사이에 유지되는 영구 메타 진행/통계 (user://save/profile.json).
## 순수 데이터 + 규칙. 지속화는 SaveManager 가 담당한다.

const HISTORY_CAP: int = 30

var total_runs: int = 0
var total_wins: int = 0
## character_id(String) -> 클리어한 최고 승천 레벨
var best_ascension: Dictionary = {}
## 최근 런 기록 (최신 우선): [{character, ascension, act, won, turns}]
var history: Array = []
## 획득한 업적 id 목록
var achievements: Array[StringName] = []


func has_achievement(id: StringName) -> bool:
	return achievements.has(id)


## 한 런 종료를 기록. entry: {character, ascension, act, won, turns}
func record(entry: Dictionary) -> void:
	total_runs += 1
	var won: bool = bool(entry.get("won", false))
	if won:
		total_wins += 1
		var cid: String = String(entry.get("character", ""))
		var asc: int = int(entry.get("ascension", 0))
		if asc > int(best_ascension.get(cid, -1)):
			best_ascension[cid] = asc
	history.push_front({
		"character": String(entry.get("character", "")),
		"ascension": int(entry.get("ascension", 0)),
		"act": int(entry.get("act", 1)),
		"won": won,
		"turns": int(entry.get("turns", 0)),
	})
	while history.size() > HISTORY_CAP:
		history.pop_back()


func best_ascension_for(character_id: StringName) -> int:
	return int(best_ascension.get(String(character_id), -1))


func win_rate() -> float:
	if total_runs <= 0:
		return 0.0
	return float(total_wins) / float(total_runs)


func to_dict() -> Dictionary:
	var ach: Array = []
	for a: StringName in achievements:
		ach.append(String(a))
	return {
		"total_runs": total_runs,
		"total_wins": total_wins,
		"best_ascension": best_ascension.duplicate(),
		"history": history.duplicate(true),
		"achievements": ach,
	}


static func from_dict(d: Dictionary) -> PlayerProfile:
	var p := PlayerProfile.new()
	p.total_runs = int(d.get("total_runs", 0))
	p.total_wins = int(d.get("total_wins", 0))
	var best: Dictionary = d.get("best_ascension", {})
	for k: Variant in best:
		p.best_ascension[String(k)] = int(best[k])
	for e: Variant in d.get("history", []):
		if e is Dictionary:
			p.history.append({
				"character": String(e.get("character", "")),
				"ascension": int(e.get("ascension", 0)),
				"act": int(e.get("act", 1)),
				"won": bool(e.get("won", false)),
				"turns": int(e.get("turns", 0)),
			})
	for a: Variant in d.get("achievements", []):
		p.achievements.append(StringName(a))
	return p
