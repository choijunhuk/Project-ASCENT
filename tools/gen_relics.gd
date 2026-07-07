extends SceneTree
## 유물 생성기 (베타 16단계). 트리거형/수치보정형 유물을 추가 생성한다.
## 기존 8종은 유지하고 새 유물만 만든다.

const TT := TriggerTiming.Timing
const E := EffectData.EffectType
const RR := RelicData.RelicRarity

var RELICS: Array = [
	# 수치 보정형 (modifiers)
	{"id": "rl_bronze_scales", "name": "청동 비늘", "desc": "방어도를 얻을 때마다 추가로 2 얻는다.", "rar": RR.COMMON,
		"mods": {"block_gain_flat": 2}},
	{"id": "rl_cruel_spur", "name": "잔혹한 박차", "desc": "모든 공격 피해가 1 증가한다.", "rar": RR.COMMON,
		"mods": {"attack_damage_flat": 1}},
	# 트리거형
	{"id": "rl_warriors_totem", "name": "전사의 토템", "desc": "전투 시작 시 완력을 2 얻는다.", "rar": RR.RARE,
		"trig": {"timing": TT.ON_BATTLE_START, "eff": [[E.APPLY_STATUS, 2, "st_might", true]]}},
	{"id": "rl_meditation_beads", "name": "명상 염주", "desc": "전투 시작 시 민첩을 2 얻는다.", "rar": RR.COMMON,
		"trig": {"timing": TT.ON_BATTLE_START, "eff": [[E.APPLY_STATUS, 2, "st_agility", true]]}},
	{"id": "rl_healing_root", "name": "치유의 뿌리", "desc": "매 턴 종료 시 체력을 1 회복한다.", "rar": RR.COMMON,
		"trig": {"timing": TT.ON_TURN_END, "eff": [[E.HEAL, 1]]}},
	{"id": "rl_gilded_chalice", "name": "도금 성배", "desc": "전투에서 승리하면 골드를 15 얻는다.", "rar": RR.SHOP,
		"trig": {"timing": TT.ON_BATTLE_WON, "eff": [[E.GAIN_GOLD, 15]]}},
	{"id": "rl_ravenous_idol", "name": "탐욕의 우상", "desc": "적을 처치할 때마다 카드를 1장 뽑는다.", "rar": RR.RARE,
		"trig": {"timing": TT.ON_ENEMY_KILLED, "eff": [[E.DRAW_CARDS, 1]]}},
	{"id": "rl_bulwark_crest", "name": "방벽의 문장", "desc": "전투 시작 시 방어도를 6 얻는다.", "rar": RR.COMMON,
		"trig": {"timing": TT.ON_BATTLE_START, "eff": [[E.GAIN_BLOCK, 6, "", true]]}},
	{"id": "rl_veteran_sigil", "name": "노병의 인장", "desc": "전투의 첫 턴에 카드를 1장 더 뽑는다.", "rar": RR.RARE,
		"trig": {"timing": TT.ON_TURN_START, "eff": [[E.DRAW_CARDS, 1]], "once_battle": true}},

	# ── 확장 유물 (포스트-데모) ─────────────────────────────
	{"id": "rl_iron_heart", "name": "무쇠 심장", "desc": "전투 시작 시 체력을 3 회복한다.", "rar": RR.COMMON,
		"trig": {"timing": TT.ON_BATTLE_START, "eff": [[E.HEAL, 3]]}},
	{"id": "rl_tower_shield", "name": "탑 방패", "desc": "방어도를 얻을 때마다 추가로 3 얻는다.", "rar": RR.RARE,
		"mods": {"block_gain_flat": 3}},
	{"id": "rl_battle_standard", "name": "전투 군기", "desc": "전투 시작 시 완력과 민첩을 각각 1 얻는다.", "rar": RR.RARE,
		"trig": {"timing": TT.ON_BATTLE_START, "eff": [[E.APPLY_STATUS, 1, "st_might", true], [E.APPLY_STATUS, 1, "st_agility", true]]}},
	{"id": "rl_vampiric_talon", "name": "흡혈 발톱", "desc": "적을 처치할 때마다 체력을 3 회복한다.", "rar": RR.RARE,
		"trig": {"timing": TT.ON_ENEMY_KILLED, "eff": [[E.HEAL, 3]]}},
	{"id": "rl_second_breath", "name": "두 번째 호흡", "desc": "전투의 첫 턴에 방어도를 6 얻는다.", "rar": RR.COMMON,
		"trig": {"timing": TT.ON_TURN_START, "eff": [[E.GAIN_BLOCK, 6, "", true]], "once_battle": true}},
	{"id": "rl_glutton_pouch", "name": "포식가의 주머니", "desc": "전투에서 승리하면 골드를 20 얻는다.", "rar": RR.SHOP,
		"trig": {"timing": TT.ON_BATTLE_WON, "eff": [[E.GAIN_GOLD, 20]]}},
	{"id": "rl_berserker_mask", "name": "광전사의 가면", "desc": "전투 시작 시 완력을 3 얻는다.", "rar": RR.RARE,
		"trig": {"timing": TT.ON_BATTLE_START, "eff": [[E.APPLY_STATUS, 3, "st_might", true]]}},
	{"id": "rl_focus_lens", "name": "집중의 렌즈", "desc": "전투의 첫 턴에 카드를 2장 더 뽑는다.", "rar": RR.RARE,
		"trig": {"timing": TT.ON_TURN_START, "eff": [[E.DRAW_CARDS, 2]], "once_battle": true}},

	# ── 캐릭터 시그니처 패시브 유물 (보상 풀 제외 — sig_ 접두사) ──
	{"id": "sig_gladiator_instinct", "name": "검투사의 투지", "desc": "[패시브] 전투 시작 시 완력을 1 얻는다.", "rar": RR.BOSS,
		"trig": {"timing": TT.ON_BATTLE_START, "eff": [[E.APPLY_STATUS, 1, "st_might", true]]}},
	{"id": "sig_warden_vow", "name": "수문장의 맹세", "desc": "[패시브] 매 턴 시작 시 방어도를 3 얻는다.", "rar": RR.BOSS,
		"trig": {"timing": TT.ON_TURN_START, "eff": [[E.GAIN_BLOCK, 3, "", true]]}},
	{"id": "sig_serpent_grace", "name": "독사의 유연함", "desc": "[패시브] 전투 시작 시 민첩을 2 얻는다.", "rar": RR.BOSS,
		"trig": {"timing": TT.ON_BATTLE_START, "eff": [[E.APPLY_STATUS, 2, "st_agility", true]]}},
	{"id": "sig_burning_wrath", "name": "타오르는 분노", "desc": "[패시브] 전투 시작 시 완력을 2 얻는다.", "rar": RR.BOSS,
		"trig": {"timing": TT.ON_BATTLE_START, "eff": [[E.APPLY_STATUS, 2, "st_might", true]]}},
	{"id": "sig_blood_hunger", "name": "피의 굶주림", "desc": "[패시브] 적을 처치할 때마다 체력을 2 회복한다.", "rar": RR.BOSS,
		"trig": {"timing": TT.ON_ENEMY_KILLED, "eff": [[E.HEAL, 2]]}},
]


func _initialize() -> void:
	var count: int = 0
	for spec: Dictionary in RELICS:
		var rd := RelicData.new()
		rd.id = StringName(spec["id"])
		rd.display_name = spec["name"]
		rd.description = spec["desc"]
		rd.rarity = spec["rar"]
		if spec.has("mods"):
			rd.modifiers = spec["mods"]
		var triggers: Array[RelicTriggerData] = []
		if spec.has("trig"):
			triggers.append(_trigger(spec["trig"]))
		rd.triggers = triggers
		ResourceSaver.save(rd, "res://data/relics/%s.tres" % spec["id"])
		count += 1
	print("생성 유물: ", count)
	quit(0)


func _trigger(t: Dictionary) -> RelicTriggerData:
	var trg := RelicTriggerData.new()
	trg.timing = t["timing"]
	trg.once_per_battle = t.get("once_battle", false)
	var effs: Array[EffectData] = []
	for e: Array in t["eff"]:
		var ed := EffectData.new()
		ed.effect_type = e[0]
		ed.amount = e[1] if e.size() > 1 else 0
		if e.size() > 2:
			ed.status_id = StringName(e[2])
		# 자기(플레이어) 대상 부여
		if e.size() > 3 and e[3]:
			ed.params = {"target": "self"}
		effs.append(ed)
	trg.effects = effs
	return trg
