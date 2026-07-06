extends SceneTree
## 적 생성기 (베타 16단계). 일반/엘리트 적을 대량 생성한다. 보스는 기존 .tres 유지.
## move: {id, name, intent, value, eff:[[type,amount,status]], apply_self?, weight, max_consec, cond}

const IT := EnemyMoveData.IntentType
const E := EffectData.EffectType
const P := AIPatternData.PatternType

var ENEMIES: Array = [
	# ── 일반 적 ─────────────────────────────────────────────
	{"id": "en_husk_crawler", "name": "허물 기는 것", "hp": [13, 17], "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_claw", "name": "할퀴기", "intent": IT.ATTACK, "value": 6, "eff": [[E.DEAL_DAMAGE, 6]], "weight": 2.0, "max_consec": 2},
			{"id": "mv_shell", "name": "껍질 웅크리기", "intent": IT.DEFEND, "value": 6, "eff": [[E.GAIN_BLOCK, 6]], "self": true, "weight": 1.0},
		]},
	{"id": "en_ember_moth", "name": "불나방", "hp": [11, 14], "pattern": P.FIXED_SEQUENCE, "seq": ["mv_singe", "mv_singe", "mv_flare"],
		"moves": [
			{"id": "mv_singe", "name": "그을리기", "intent": IT.ATTACK, "value": 4, "eff": [[E.DEAL_DAMAGE, 4], [E.APPLY_STATUS, 1, "st_burn"]]},
			{"id": "mv_flare", "name": "발화", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 3, "st_burn"]]},
		]},
	{"id": "en_bog_leech", "name": "수렁 거머리", "hp": [18, 22], "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_bite", "name": "흡혈", "intent": IT.ATTACK, "value": 5, "eff": [[E.DEAL_DAMAGE, 5]], "weight": 2.0},
			{"id": "mv_poison_spit", "name": "독 뱉기", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 3, "st_toxin"]], "weight": 1.0, "max_consec": 1},
		]},
	{"id": "en_shrieker", "name": "비명지르는 자", "hp": [15, 19], "pattern": P.CONDITIONAL,
		"moves": [
			{"id": "mv_wail", "name": "울부짖기", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 2, "st_frail"]], "cond": {"turn_eq": 1}},
			{"id": "mv_rake", "name": "긁기", "intent": IT.ATTACK, "value": 7, "eff": [[E.DEAL_DAMAGE, 7]], "weight": 2.0},
		]},
	{"id": "en_stone_sentinel", "name": "돌 파수병", "hp": [22, 26], "pattern": P.FIXED_SEQUENCE, "seq": ["mv_guard", "mv_slam"],
		"moves": [
			{"id": "mv_guard", "name": "방벽", "intent": IT.DEFEND, "value": 10, "eff": [[E.GAIN_BLOCK, 10]], "self": true},
			{"id": "mv_slam", "name": "짓뭉개기", "intent": IT.ATTACK, "value": 10, "eff": [[E.DEAL_DAMAGE, 10]]},
		]},
	{"id": "en_needle_swarm", "name": "바늘 무리", "hp": [12, 15], "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_prick", "name": "찌르기", "intent": IT.ATTACK, "value": 3, "eff": [[E.DEAL_DAMAGE, 3], [E.DEAL_DAMAGE, 3]], "weight": 2.0},
			{"id": "mv_regroup", "name": "재집결", "intent": IT.BUFF, "value": 0, "eff": [[E.APPLY_STATUS, 1, "st_might"]], "self": true, "weight": 1.0, "max_consec": 2},
		]},

	# ── 엘리트 ──────────────────────────────────────────────
	{"id": "en_iron_maw", "name": "강철 아가리", "hp": [45, 50], "elite": true, "pattern": P.PHASE,
		"phases": [{"hp_ratio_below": 0.5, "moves": ["mv_frenzy", "mv_crush"]}, {"hp_ratio_below": 1.01, "moves": ["mv_chomp", "mv_brace"]}],
		"moves": [
			{"id": "mv_chomp", "name": "깨물기", "intent": IT.ATTACK, "value": 11, "eff": [[E.DEAL_DAMAGE, 11]], "weight": 2.0},
			{"id": "mv_brace", "name": "버팀", "intent": IT.DEFEND, "value": 8, "eff": [[E.GAIN_BLOCK, 8]], "self": true, "max_consec": 1},
			{"id": "mv_frenzy", "name": "광란", "intent": IT.BUFF, "value": 0, "eff": [[E.APPLY_STATUS, 2, "st_might"]], "self": true, "max_consec": 1},
			{"id": "mv_crush", "name": "으깨기", "intent": IT.ATTACK, "value": 16, "eff": [[E.DEAL_DAMAGE, 16]], "weight": 2.0},
		]},
	{"id": "en_venom_matron", "name": "독의 여주인", "hp": [40, 46], "elite": true, "pattern": P.WEIGHTED_RANDOM,
		"moves": [
			{"id": "mv_lash", "name": "채찍질", "intent": IT.ATTACK, "value": 9, "eff": [[E.DEAL_DAMAGE, 9]], "weight": 2.0},
			{"id": "mv_miasma", "name": "독무 살포", "intent": IT.DEBUFF, "value": 0, "eff": [[E.APPLY_STATUS, 4, "st_toxin"]], "weight": 1.5, "max_consec": 1},
			{"id": "mv_weave", "name": "실 잣기", "intent": IT.DEFEND, "value": 9, "eff": [[E.GAIN_BLOCK, 9]], "self": true, "weight": 1.0, "max_consec": 1},
		]},
	{"id": "en_blade_dancer", "name": "칼춤꾼", "hp": [42, 48], "elite": true, "pattern": P.FIXED_SEQUENCE,
		"seq": ["mv_flourish", "mv_slash", "mv_slash", "mv_expose_strike"],
		"moves": [
			{"id": "mv_flourish", "name": "현란한 몸짓", "intent": IT.BUFF, "value": 0, "eff": [[E.APPLY_STATUS, 2, "st_agility"]], "self": true},
			{"id": "mv_slash", "name": "베기", "intent": IT.ATTACK, "value": 8, "eff": [[E.DEAL_DAMAGE, 8]]},
			{"id": "mv_expose_strike", "name": "허 찌르기", "intent": IT.ATTACK, "value": 6, "eff": [[E.DEAL_DAMAGE, 6], [E.APPLY_STATUS, 2, "st_expose"]]},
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
