extends SceneTree
## 적 생성기 (베타 16단계). 일반/엘리트 적을 대량 생성한다. 보스는 기존 .tres 유지.
## move: {id, name, intent, value, eff:[[type,amount,status]], apply_self?, weight, max_consec, cond}

const IT := EnemyMoveData.IntentType
const E := EffectData.EffectType
const P := AIPatternData.PatternType

var ENEMIES: Array = [
	# ── 일반 적 ─────────────────────────────────────────────
	{"id": "en_husk_crawler", "name": "허물 기는 것", "hp": [13, 17], "act": 1, "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_claw", "name": "할퀴기", "intent": IT.ATTACK, "value": 6, "eff": [[E.DEAL_DAMAGE, 6]], "weight": 2.0, "max_consec": 2},
			{"id": "mv_shell", "name": "껍질 웅크리기", "intent": IT.DEFEND, "value": 6, "eff": [[E.GAIN_BLOCK, 6]], "self": true, "weight": 1.0},
		]},
	{"id": "en_ember_moth", "name": "불나방", "hp": [11, 14], "act": 1, "pattern": P.FIXED_SEQUENCE, "seq": ["mv_singe", "mv_singe", "mv_flare"],
		"moves": [
			{"id": "mv_singe", "name": "그을리기", "intent": IT.ATTACK, "value": 4, "eff": [[E.DEAL_DAMAGE, 4], [E.APPLY_STATUS, 1, "st_burn"]]},
			{"id": "mv_flare", "name": "발화", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 3, "st_burn"]]},
		]},
	{"id": "en_bog_leech", "name": "수렁 거머리", "hp": [18, 22], "act": 2, "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_bite", "name": "흡혈", "intent": IT.ATTACK, "value": 5, "eff": [[E.DEAL_DAMAGE, 5]], "weight": 2.0},
			{"id": "mv_poison_spit", "name": "독 뱉기", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 3, "st_toxin"]], "weight": 1.0, "max_consec": 1},
		]},
	{"id": "en_shrieker", "name": "비명지르는 자", "hp": [15, 19], "act": 1, "pattern": P.CONDITIONAL,
		"moves": [
			{"id": "mv_wail", "name": "울부짖기", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 2, "st_frail"]], "cond": {"turn_eq": 1}},
			{"id": "mv_rake", "name": "긁기", "intent": IT.ATTACK, "value": 7, "eff": [[E.DEAL_DAMAGE, 7]], "weight": 2.0},
		]},
	{"id": "en_stone_sentinel", "name": "돌 파수병", "hp": [22, 26], "act": 2, "pattern": P.FIXED_SEQUENCE, "seq": ["mv_guard", "mv_slam"],
		"moves": [
			{"id": "mv_guard", "name": "방벽", "intent": IT.DEFEND, "value": 10, "eff": [[E.GAIN_BLOCK, 10]], "self": true},
			{"id": "mv_slam", "name": "짓뭉개기", "intent": IT.ATTACK, "value": 10, "eff": [[E.DEAL_DAMAGE, 10]]},
		]},
	{"id": "en_needle_swarm", "name": "바늘 무리", "hp": [12, 15], "act": 2, "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_prick", "name": "찌르기", "intent": IT.ATTACK, "value": 3, "eff": [[E.DEAL_DAMAGE, 3], [E.DEAL_DAMAGE, 3]], "weight": 2.0},
			{"id": "mv_regroup", "name": "재집결", "intent": IT.BUFF, "value": 0, "eff": [[E.APPLY_STATUS, 1, "st_might"]], "self": true, "weight": 1.0, "max_consec": 2},
		]},

	# ── 2층 일반 (신규) ─────────────────────────────────────
	{"id": "en_glass_wasp", "name": "유리 말벌", "hp": [20, 24], "act": 2, "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_dart", "name": "쏘기", "intent": IT.ATTACK, "value": 5, "eff": [[E.DEAL_DAMAGE, 5], [E.DEAL_DAMAGE, 5]], "weight": 2.0},
			{"id": "mv_hone", "name": "날 세우기", "intent": IT.BUFF, "value": 0, "eff": [[E.APPLY_STATUS, 2, "st_agility"]], "self": true, "weight": 1.0, "max_consec": 1},
		]},
	{"id": "en_rust_golem", "name": "녹슨 골렘", "hp": [30, 36], "act": 2, "pattern": P.FIXED_SEQUENCE,
		"seq": ["mv_plate", "mv_hammer", "mv_hammer"],
		"moves": [
			{"id": "mv_plate", "name": "철판 두르기", "intent": IT.DEFEND, "value": 14, "eff": [[E.GAIN_BLOCK, 14]], "self": true},
			{"id": "mv_hammer", "name": "내려치기", "intent": IT.ATTACK, "value": 13, "eff": [[E.DEAL_DAMAGE, 13]]},
		]},

	# ── 3층 일반 (신규) ─────────────────────────────────────
	{"id": "en_void_acolyte", "name": "공허 시자", "hp": [26, 30], "act": 3, "pattern": P.CONDITIONAL,
		"moves": [
			{"id": "mv_curse", "name": "저주", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 2, "st_frail"], [E.APPLY_STATUS, 2, "st_sap"]], "cond": {"turn_eq": 1}},
			{"id": "mv_hex_bolt", "name": "주술 화살", "intent": IT.ATTACK, "value": 10, "eff": [[E.DEAL_DAMAGE, 10]], "weight": 2.0},
			{"id": "mv_drain", "name": "정기 흡수", "intent": IT.ATTACK, "value": 7, "eff": [[E.DEAL_DAMAGE, 7], [E.APPLY_STATUS, 2, "st_toxin"]], "weight": 1.0, "max_consec": 1},
		]},
	{"id": "en_bone_colossus", "name": "뼈 거인", "hp": [40, 46], "act": 3, "pattern": P.FIXED_SEQUENCE,
		"seq": ["mv_wind_up", "mv_bone_crush"],
		"moves": [
			{"id": "mv_wind_up", "name": "힘 모으기", "intent": IT.BUFF, "value": 0, "eff": [[E.APPLY_STATUS, 3, "st_might"]], "self": true},
			{"id": "mv_bone_crush", "name": "분쇄", "intent": IT.ATTACK, "value": 20, "eff": [[E.DEAL_DAMAGE, 20]]},
		]},
	{"id": "en_ash_revenant", "name": "잿빛 망령", "hp": [28, 33], "act": 3, "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_cinder", "name": "불씨 흩기", "intent": IT.ATTACK, "value": 8, "eff": [[E.DEAL_DAMAGE, 8], [E.APPLY_STATUS, 2, "st_burn"]], "weight": 2.0},
			{"id": "mv_immolate", "name": "자기 연소", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 4, "st_burn"]], "weight": 1.0, "max_consec": 1},
		]},

	# ── 엘리트 ──────────────────────────────────────────────
	{"id": "en_iron_maw", "name": "강철 아가리", "hp": [45, 50], "elite": true, "act": 3, "pattern": P.PHASE,
		"phases": [{"hp_ratio_below": 0.5, "moves": ["mv_frenzy", "mv_crush"]}, {"hp_ratio_below": 1.01, "moves": ["mv_chomp", "mv_brace"]}],
		"moves": [
			{"id": "mv_chomp", "name": "깨물기", "intent": IT.ATTACK, "value": 11, "eff": [[E.DEAL_DAMAGE, 11]], "weight": 2.0},
			{"id": "mv_brace", "name": "버팀", "intent": IT.DEFEND, "value": 8, "eff": [[E.GAIN_BLOCK, 8]], "self": true, "max_consec": 1},
			{"id": "mv_frenzy", "name": "광란", "intent": IT.BUFF, "value": 0, "eff": [[E.APPLY_STATUS, 2, "st_might"]], "self": true, "max_consec": 1},
			{"id": "mv_crush", "name": "으깨기", "intent": IT.ATTACK, "value": 16, "eff": [[E.DEAL_DAMAGE, 16]], "weight": 2.0},
		]},
	{"id": "en_venom_matron", "name": "독의 여주인", "hp": [40, 46], "elite": true, "act": 2, "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_lash", "name": "채찍질", "intent": IT.ATTACK, "value": 9, "eff": [[E.DEAL_DAMAGE, 9]], "weight": 2.0},
			{"id": "mv_miasma", "name": "독무 살포", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 4, "st_toxin"]], "weight": 1.5, "max_consec": 1},
			{"id": "mv_weave", "name": "실 잣기", "intent": IT.DEFEND, "value": 9, "eff": [[E.GAIN_BLOCK, 9]], "self": true, "weight": 1.0, "max_consec": 1},
		]},
	{"id": "en_blade_dancer", "name": "칼춤꾼", "hp": [42, 48], "elite": true, "act": 1, "pattern": P.FIXED_SEQUENCE,
		"seq": ["mv_flourish", "mv_slash", "mv_slash", "mv_expose_strike"],
		"moves": [
			{"id": "mv_flourish", "name": "현란한 몸짓", "intent": IT.BUFF, "value": 0, "eff": [[E.APPLY_STATUS, 2, "st_agility"]], "self": true},
			{"id": "mv_slash", "name": "베기", "intent": IT.ATTACK, "value": 8, "eff": [[E.DEAL_DAMAGE, 8]]},
			{"id": "mv_expose_strike", "name": "허 찌르기", "intent": IT.ATTACK, "value": 6, "eff": [[E.DEAL_DAMAGE, 6], [E.APPLY_STATUS, 2, "st_expose"]]},
		]},
	{"id": "en_twin_flail", "name": "쌍철퇴 투사", "hp": [52, 58], "elite": true, "act": 2, "pattern": P.FIXED_SEQUENCE,
		"seq": ["mv_left_swing", "mv_right_swing", "mv_whirl"],
		"moves": [
			{"id": "mv_left_swing", "name": "좌측 후리기", "intent": IT.ATTACK, "value": 10, "eff": [[E.DEAL_DAMAGE, 10]]},
			{"id": "mv_right_swing", "name": "우측 후리기", "intent": IT.ATTACK, "value": 12, "eff": [[E.DEAL_DAMAGE, 12]]},
			{"id": "mv_whirl", "name": "회전 강타", "intent": IT.ATTACK, "value": 8, "eff": [[E.DEAL_DAMAGE, 8], [E.APPLY_STATUS, 2, "st_frail"]]},
		]},
	{"id": "en_dread_harbinger", "name": "공포의 전조", "hp": [64, 70], "elite": true, "act": 3, "pattern": P.PHASE,
		"phases": [{"hp_ratio_below": 0.5, "moves": ["mv_doom", "mv_reap"]}, {"hp_ratio_below": 1.01, "moves": ["mv_scythe", "mv_ward"]}],
		"moves": [
			{"id": "mv_scythe", "name": "낫질", "intent": IT.ATTACK, "value": 14, "eff": [[E.DEAL_DAMAGE, 14]], "weight": 2.0},
			{"id": "mv_ward", "name": "결계", "intent": IT.DEFEND, "value": 12, "eff": [[E.GAIN_BLOCK, 12]], "self": true, "max_consec": 1},
			{"id": "mv_doom", "name": "파멸 선고", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 3, "st_frail"], [E.APPLY_STATUS, 3, "st_sap"]], "max_consec": 1},
			{"id": "mv_reap", "name": "수확", "intent": IT.ATTACK, "value": 22, "eff": [[E.DEAL_DAMAGE, 22]], "weight": 2.0},
		]},

	# ── 4층 일반 (신규, 최상층) ─────────────────────────────
	{"id": "en_chaos_spawn", "name": "혼돈의 산물", "hp": [34, 40], "act": 4, "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_lash_out", "name": "난격", "intent": IT.ATTACK, "value": 9, "eff": [[E.DEAL_DAMAGE, 9], [E.DEAL_DAMAGE, 5]], "weight": 2.0},
			{"id": "mv_warp", "name": "일그러짐", "intent": IT.BUFF, "value": 0, "eff": [[E.APPLY_STATUS, 2, "st_might"], [E.APPLY_STATUS, 2, "st_agility"]], "self": true, "weight": 1.0, "max_consec": 1},
		]},
	{"id": "en_null_warden", "name": "공허 파수관", "hp": [44, 50], "act": 4, "pattern": P.FIXED_SEQUENCE,
		"seq": ["mv_aegis", "mv_purge", "mv_smite"],
		"moves": [
			{"id": "mv_aegis", "name": "결계 전개", "intent": IT.DEFEND, "value": 18, "eff": [[E.GAIN_BLOCK, 18]], "self": true},
			{"id": "mv_purge", "name": "정화", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 3, "st_frail"]]},
			{"id": "mv_smite", "name": "심판", "intent": IT.ATTACK, "value": 18, "eff": [[E.DEAL_DAMAGE, 18]]},
		]},

	# ── 4층 엘리트 (신규) ───────────────────────────────────
	{"id": "en_oblivion_knight", "name": "망각의 기사", "hp": [78, 86], "elite": true, "act": 4, "pattern": P.PHASE,
		"phases": [{"hp_ratio_below": 0.5, "moves": ["mv_execute", "mv_dark_ward"]}, {"hp_ratio_below": 1.01, "moves": ["mv_cleave", "mv_dark_ward"]}],
		"moves": [
			{"id": "mv_cleave", "name": "가르기", "intent": IT.ATTACK, "value": 16, "eff": [[E.DEAL_DAMAGE, 16]], "weight": 2.0},
			{"id": "mv_dark_ward", "name": "암흑 방벽", "intent": IT.DEFEND, "value": 14, "eff": [[E.GAIN_BLOCK, 14], [E.APPLY_STATUS, 1, "st_might"]], "self": true, "max_consec": 1},
			{"id": "mv_execute", "name": "처형", "intent": IT.ATTACK, "value": 26, "eff": [[E.DEAL_DAMAGE, 26]], "weight": 2.0},
		]},

	# ── 4층 최종 보스 (신규) ────────────────────────────────
	{"id": "en_first_flame", "name": "원초의 불꽃", "hp": [180, 180], "boss": true, "act": 4, "pattern": P.PHASE,
		"phases": [
			{"hp_ratio_below": 0.35, "moves": ["mv_supernova", "mv_ignite", "mv_ember_ward"]},
			{"hp_ratio_below": 0.7, "moves": ["mv_pyre_strike", "mv_ignite", "mv_ember_ward"]},
			{"hp_ratio_below": 1.01, "moves": ["mv_flare_up", "mv_pyre_strike", "mv_ember_ward"]},
		],
		"moves": [
			{"id": "mv_flare_up", "name": "점화", "intent": IT.ATTACK, "value": 14, "eff": [[E.DEAL_DAMAGE, 14], [E.APPLY_STATUS, 2, "st_burn"]], "weight": 2.0},
			{"id": "mv_pyre_strike", "name": "화장의 일격", "intent": IT.ATTACK, "value": 20, "eff": [[E.DEAL_DAMAGE, 20]], "weight": 2.0},
			{"id": "mv_ember_ward", "name": "불티 방벽", "intent": IT.DEFEND, "value": 18, "eff": [[E.GAIN_BLOCK, 18]], "self": true, "max_consec": 1},
			{"id": "mv_ignite", "name": "맹화", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 4, "st_burn"], [E.APPLY_STATUS, 2, "st_frail"]], "max_consec": 1},
			{"id": "mv_supernova", "name": "초신성", "intent": IT.ATTACK, "value": 15, "eff": [[E.DEAL_DAMAGE, 15], [E.DEAL_DAMAGE, 15]], "weight": 2.0},
		]},

	# ── 3층 보스 ────────────────────────────────────────────
	{"id": "en_ascendant_tyrant", "name": "정점의 폭군", "hp": [140, 140], "boss": true, "act": 3, "pattern": P.PHASE,
		"phases": [
			{"hp_ratio_below": 0.4, "moves": ["mv_annihilate", "mv_empower", "mv_sovereign_guard"]},
			{"hp_ratio_below": 1.01, "moves": ["mv_royal_smite", "mv_decree", "mv_sovereign_guard"]},
		],
		"moves": [
			{"id": "mv_royal_smite", "name": "왕의 강타", "intent": IT.ATTACK, "value": 16, "eff": [[E.DEAL_DAMAGE, 16]], "weight": 2.0},
			{"id": "mv_decree", "name": "칙령", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 2, "st_frail"], [E.APPLY_STATUS, 2, "st_expose"]], "max_consec": 1},
			{"id": "mv_sovereign_guard", "name": "군주의 방벽", "intent": IT.DEFEND, "value": 16, "eff": [[E.GAIN_BLOCK, 16]], "self": true, "max_consec": 1},
			{"id": "mv_empower", "name": "군림", "intent": IT.BUFF, "value": 0, "eff": [[E.APPLY_STATUS, 3, "st_might"]], "self": true, "max_consec": 1},
			{"id": "mv_annihilate", "name": "절멸", "intent": IT.ATTACK, "value": 12, "eff": [[E.DEAL_DAMAGE, 12], [E.DEAL_DAMAGE, 12]], "weight": 2.0},
		]},
]


func _initialize() -> void:
	var count: int = 0
	for spec: Dictionary in ENEMIES:
		var ed := EnemyData.new()
		ed.id = StringName(spec["id"])
		ed.display_name = spec["name"]
		ed.min_hp = spec["hp"][0]
		ed.max_hp = spec["hp"][1]
		ed.is_elite = spec.get("elite", false)
		ed.is_boss = spec.get("boss", false)
		var act: int = spec.get("act", 1)
		ed.min_act = act
		ed.max_act = act
		var moves: Array[EnemyMoveData] = []
		for m: Dictionary in spec["moves"]:
			moves.append(_move(m))
		ed.moves = moves
		ed.ai_pattern = _pattern(spec)
		ResourceSaver.save(ed, "res://data/enemies/%s.tres" % spec["id"])
		count += 1
	print("생성 적: ", count)
	quit(0)


func _move(m: Dictionary) -> EnemyMoveData:
	var mv := EnemyMoveData.new()
	mv.id = StringName(m["id"])
	mv.display_name = m["name"]
	mv.intent_type = m["intent"]
	mv.intent_value = m.get("value", 0)
	mv.weight = m.get("weight", 1.0)
	mv.max_consecutive = m.get("max_consec", 0)
	mv.conditions = m.get("cond", {})
	var effs: Array[EffectData] = []
	for e: Array in m["eff"]:
		var ed := EffectData.new()
		ed.effect_type = e[0]
		ed.amount = e[1] if e.size() > 1 else 0
		if e.size() > 2:
			ed.status_id = StringName(e[2])
		if m.get("self", false) and e[0] in [E.GAIN_BLOCK, E.APPLY_STATUS, E.MODIFY_STRENGTH]:
			ed.params = {"target": "self"}
		effs.append(ed)
	mv.effects = effs
	return mv


func _pattern(spec: Dictionary) -> AIPatternData:
	var pat := AIPatternData.new()
	pat.pattern_type = spec["pattern"]
	if spec.has("seq"):
		var s: Array[StringName] = []
		for x: String in spec["seq"]:
			s.append(StringName(x))
		pat.sequence = s
	if spec.has("phases"):
		var phases: Array[Dictionary] = []
		for ph: Dictionary in spec["phases"]:
			phases.append(ph)
		pat.phases = phases
	return pat
