extends SceneTree
## 콘텐츠 생성기 — 검투사 카드 세트를 대량 생성한다 (베타 16단계).
## 각 카드는 기본판 + (지정 시) 강화판 .tres 로 저장된다. 재실행 시 덮어쓴다.
## 실행: godot --headless --path . --script res://tools/gen_cards.gd

const T := CardData.CardType
const R := CardData.Rarity
const TG := CardData.TargetType
const E := EffectData.EffectType

# 각 항목: 기본 스펙 + up(강화 시 덮어쓸 필드)
# eff: [[type, amount, status_id]] / apply: [[status_id, stacks, self?]]
var CARDS: Array = [
	# ── 공격 (단일) ──────────────────────────────────────────
	{"id": "atk_jab", "name": "잽", "cost": 0, "type": T.ATTACK, "rar": R.COMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 3, "eff": [[E.DEAL_DAMAGE, 3]], "desc": "적에게 {damage} 피해.", "up": {"dmg": 5, "eff": [[E.DEAL_DAMAGE, 5]]}},
	{"id": "atk_heavy_swing", "name": "묵직한 일격", "cost": 2, "type": T.ATTACK, "rar": R.COMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 14, "eff": [[E.DEAL_DAMAGE, 14]], "desc": "적에게 {damage} 피해.", "up": {"dmg": 18, "eff": [[E.DEAL_DAMAGE, 18]]}},
	{"id": "atk_riposte", "name": "받아치기", "cost": 1, "type": T.ATTACK, "rar": R.COMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 5, "block": 5, "eff": [[E.DEAL_DAMAGE, 5], [E.GAIN_BLOCK, 5]], "desc": "적에게 {damage} 피해. 방어도 {block}.",
		"up": {"dmg": 7, "block": 7, "eff": [[E.DEAL_DAMAGE, 7], [E.GAIN_BLOCK, 7]]}},
	{"id": "atk_sunder", "name": "가르기", "cost": 1, "type": T.ATTACK, "rar": R.UNCOMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 7, "magic": 2, "eff": [[E.DEAL_DAMAGE, 7]], "apply": [["st_expose", 2, false]],
		"desc": "적에게 {damage} 피해. 노출 {magic}.", "up": {"dmg": 9, "magic": 3, "eff": [[E.DEAL_DAMAGE, 9]], "apply": [["st_expose", 3, false]]}},
	{"id": "atk_hamstring", "name": "무릎 베기", "cost": 1, "type": T.ATTACK, "rar": R.UNCOMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 6, "magic": 2, "eff": [[E.DEAL_DAMAGE, 6]], "apply": [["st_sap", 2, false]],
		"desc": "적에게 {damage} 피해. 무기력 {magic}.", "up": {"dmg": 8, "magic": 2, "eff": [[E.DEAL_DAMAGE, 8]], "apply": [["st_sap", 2, false]]}},
	{"id": "atk_flurry", "name": "연격", "cost": 1, "type": T.ATTACK, "rar": R.UNCOMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 3, "eff": [[E.DEAL_DAMAGE, 3], [E.DEAL_DAMAGE, 3], [E.DEAL_DAMAGE, 3]], "desc": "적에게 3연속 {damage} 피해.",
		"up": {"dmg": 4, "eff": [[E.DEAL_DAMAGE, 4], [E.DEAL_DAMAGE, 4], [E.DEAL_DAMAGE, 4]]}},
	{"id": "atk_reckless", "name": "저돌", "cost": 1, "type": T.ATTACK, "rar": R.UNCOMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 12, "eff": [[E.DEAL_DAMAGE, 12], [E.DRAW_CARDS, 1]], "draw": 1, "desc": "적에게 {damage} 피해. 카드 1장 드로우. 소멸.",
		"exhaust": true, "up": {"dmg": 16, "eff": [[E.DEAL_DAMAGE, 16], [E.DRAW_CARDS, 1]]}},
	{"id": "atk_finisher", "name": "마무리 일격", "cost": 2, "type": T.ATTACK, "rar": R.RARE, "tgt": TG.SINGLE_ENEMY,
		"dmg": 10, "eff": [[E.DEAL_DAMAGE, 10], [E.GAIN_ENERGY, 1]], "desc": "적에게 {damage} 피해. 에너지 1.",
		"up": {"dmg": 14, "eff": [[E.DEAL_DAMAGE, 14], [E.GAIN_ENERGY, 1]]}},
	{"id": "atk_immolate", "name": "화형", "cost": 2, "type": T.ATTACK, "rar": R.RARE, "tgt": TG.SINGLE_ENEMY,
		"dmg": 8, "magic": 3, "eff": [[E.DEAL_DAMAGE, 8]], "apply": [["st_burn", 3, false]],
		"desc": "적에게 {damage} 피해. 화상 {magic}.", "up": {"dmg": 10, "magic": 4, "eff": [[E.DEAL_DAMAGE, 10]], "apply": [["st_burn", 4, false]]}},

	# ── 공격 (전체) ──────────────────────────────────────────
	{"id": "atk_whirlwind", "name": "회전 베기", "cost": 2, "type": T.ATTACK, "rar": R.UNCOMMON, "tgt": TG.ALL_ENEMIES,
		"dmg": 7, "eff": [[E.DEAL_DAMAGE_ALL, 7]], "tags": ["aoe"], "desc": "모든 적에게 {damage} 피해.",
		"up": {"dmg": 10, "eff": [[E.DEAL_DAMAGE_ALL, 10]]}},
	{"id": "atk_scattershot", "name": "흩뿌리기", "cost": 1, "type": T.ATTACK, "rar": R.COMMON, "tgt": TG.ALL_ENEMIES,
		"dmg": 3, "eff": [[E.DEAL_DAMAGE_ALL, 3]], "tags": ["aoe"], "desc": "모든 적에게 {damage} 피해.",
		"up": {"dmg": 5, "eff": [[E.DEAL_DAMAGE_ALL, 5]]}},
	{"id": "atk_toxic_cloud", "name": "독무", "cost": 1, "type": T.ATTACK, "rar": R.UNCOMMON, "tgt": TG.ALL_ENEMIES,
		"dmg": 0, "magic": 3, "eff": [], "apply": [["st_toxin", 3, false]], "tags": ["aoe", "poison"],
		"desc": "모든 적에게 맹독 {magic}.", "up": {"magic": 5, "apply": [["st_toxin", 5, false]]}},

	# ── 스킬 (방어) ──────────────────────────────────────────
	{"id": "skl_brace", "name": "대비", "cost": 1, "type": T.SKILL, "rar": R.COMMON, "tgt": TG.SELF,
		"block": 8, "eff": [[E.GAIN_BLOCK, 8]], "desc": "방어도 {block}.", "up": {"block": 11, "eff": [[E.GAIN_BLOCK, 11]]}},
	{"id": "skl_bulwark", "name": "철벽", "cost": 2, "type": T.SKILL, "rar": R.UNCOMMON, "tgt": TG.SELF,
		"block": 16, "eff": [[E.GAIN_BLOCK, 16]], "desc": "방어도 {block}.", "up": {"block": 20, "eff": [[E.GAIN_BLOCK, 20]]}},
	{"id": "skl_shield_draw", "name": "방패 태세", "cost": 1, "type": T.SKILL, "rar": R.COMMON, "tgt": TG.SELF,
		"block": 5, "draw": 1, "eff": [[E.GAIN_BLOCK, 5], [E.DRAW_CARDS, 1]], "desc": "방어도 {block}. 카드 {draw}장 드로우.",
		"up": {"block": 7, "draw": 2, "eff": [[E.GAIN_BLOCK, 7], [E.DRAW_CARDS, 2]]}},
	{"id": "skl_second_wind", "name": "재정비", "cost": 1, "type": T.SKILL, "rar": R.UNCOMMON, "tgt": TG.SELF,
		"eff": [[E.HEAL, 6]], "desc": "체력 6 회복.", "exhaust": true, "up": {"eff": [[E.HEAL, 10]], "desc": "체력 10 회복."}},

	# ── 스킬 (자원/유틸) ─────────────────────────────────────
	{"id": "skl_deep_breath", "name": "심호흡", "cost": 0, "type": T.SKILL, "rar": R.COMMON, "tgt": TG.NONE,
		"draw": 2, "eff": [[E.DRAW_CARDS, 2]], "desc": "카드 {draw}장 드로우.", "exhaust": true,
		"up": {"draw": 3, "eff": [[E.DRAW_CARDS, 3]]}},
	{"id": "skl_adrenaline", "name": "아드레날린", "cost": 0, "type": T.SKILL, "rar": R.RARE, "tgt": TG.NONE,
		"draw": 2, "eff": [[E.GAIN_ENERGY, 1], [E.DRAW_CARDS, 2]], "desc": "에너지 1. 카드 {draw}장 드로우. 소멸.",
		"exhaust": true, "up": {"draw": 2, "eff": [[E.GAIN_ENERGY, 2], [E.DRAW_CARDS, 2]]}},
	{"id": "skl_war_cry", "name": "전투 함성", "cost": 1, "type": T.SKILL, "rar": R.UNCOMMON, "tgt": TG.SELF,
		"magic": 2, "eff": [[E.MODIFY_STRENGTH, 2]], "desc": "완력 {magic}. 소멸.", "exhaust": true,
		"up": {"magic": 3, "eff": [[E.MODIFY_STRENGTH, 3]]}},
	{"id": "skl_nimble", "name": "날렵함", "cost": 1, "type": T.SKILL, "rar": R.UNCOMMON, "tgt": TG.SELF,
		"magic": 2, "eff": [[E.MODIFY_DEXTERITY, 2]], "desc": "민첩 {magic}. 소멸.", "exhaust": true,
		"up": {"magic": 3, "eff": [[E.MODIFY_DEXTERITY, 3]]}},
	{"id": "skl_disarm", "name": "무장 해제", "cost": 1, "type": T.SKILL, "rar": R.UNCOMMON, "tgt": TG.SINGLE_ENEMY,
		"magic": 2, "eff": [], "apply": [["st_sap", 2, false]], "desc": "적에게 무기력 {magic}.",
		"up": {"magic": 3, "apply": [["st_sap", 3, false]]}},
	{"id": "skl_intimidate", "name": "위협", "cost": 0, "type": T.SKILL, "rar": R.UNCOMMON, "tgt": TG.ALL_ENEMIES,
		"magic": 1, "eff": [], "apply": [["st_frail", 1, false]], "desc": "모든 적에게 쇠약 {magic}. 소멸.",
		"exhaust": true, "up": {"magic": 2, "apply": [["st_frail", 2, false]]}},

	# ── 파워 ────────────────────────────────────────────────
	{"id": "pow_rage", "name": "격노", "cost": 1, "type": T.POWER, "rar": R.UNCOMMON, "tgt": TG.SELF,
		"magic": 3, "eff": [[E.MODIFY_STRENGTH, 3]], "desc": "완력 {magic}을 얻는다.",
		"up": {"magic": 4, "eff": [[E.MODIFY_STRENGTH, 4]]}},
	{"id": "pow_iron_will", "name": "강철 의지", "cost": 1, "type": T.POWER, "rar": R.UNCOMMON, "tgt": TG.SELF,
		"magic": 3, "eff": [[E.MODIFY_DEXTERITY, 3]], "desc": "민첩 {magic}을 얻는다.",
		"up": {"magic": 4, "eff": [[E.MODIFY_DEXTERITY, 4]]}},
	{"id": "pow_bloodlust", "name": "피의 갈망", "cost": 2, "type": T.POWER, "rar": R.RARE, "tgt": TG.SELF,
		"magic": 2, "eff": [[E.MODIFY_STRENGTH, 2], [E.HEAL, 6]], "desc": "완력 {magic}. 체력 6 회복.",
		"up": {"magic": 3, "eff": [[E.MODIFY_STRENGTH, 3], [E.HEAL, 8]]}},

	# ── 공용 무색 (특수) ─────────────────────────────────────
	{"id": "atk_desperate_gambit", "name": "필사의 도박", "cost": -1, "type": T.ATTACK, "rar": R.RARE, "tgt": TG.SINGLE_ENEMY,
		"dmg": 5, "eff": [[E.DEAL_DAMAGE, 5]], "desc": "X비용. 소모한 에너지만큼 {damage} 피해를 반복.",
		"note": "X_scaling", "up": {"dmg": 7, "eff": [[E.DEAL_DAMAGE, 7]]}},

	# ── 확장 카드 (포스트-데모) ─────────────────────────────
	{"id": "atk_cross_slash", "name": "교차 베기", "cost": 2, "type": T.ATTACK, "rar": R.UNCOMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 8, "eff": [[E.DEAL_DAMAGE, 8], [E.DEAL_DAMAGE, 8]], "desc": "적에게 {damage} 피해를 두 번.",
		"up": {"dmg": 11, "eff": [[E.DEAL_DAMAGE, 11], [E.DEAL_DAMAGE, 11]]}},
	{"id": "atk_lacerate", "name": "난자", "cost": 1, "type": T.ATTACK, "rar": R.COMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 5, "magic": 2, "eff": [[E.DEAL_DAMAGE, 5]], "apply": [["st_toxin", 2, false]],
		"desc": "적에게 {damage} 피해. 맹독 {magic}.", "up": {"dmg": 7, "magic": 3, "eff": [[E.DEAL_DAMAGE, 7]], "apply": [["st_toxin", 3, false]]}},
	{"id": "atk_shield_bash", "name": "방패 강타", "cost": 1, "type": T.ATTACK, "rar": R.COMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 8, "magic": 1, "eff": [[E.DEAL_DAMAGE, 8]], "apply": [["st_frail", 1, false]],
		"desc": "적에게 {damage} 피해. 쇠약 {magic}.", "up": {"dmg": 10, "magic": 2, "eff": [[E.DEAL_DAMAGE, 10]], "apply": [["st_frail", 2, false]]}},
	{"id": "atk_earthshaker", "name": "대지 분쇄", "cost": 2, "type": T.ATTACK, "rar": R.RARE, "tgt": TG.ALL_ENEMIES,
		"dmg": 8, "magic": 1, "eff": [[E.DEAL_DAMAGE_ALL, 8]], "apply": [["st_frail", 1, false]], "tags": ["aoe"],
		"desc": "모든 적에게 {damage} 피해. 쇠약 {magic}.", "up": {"dmg": 11, "magic": 2, "eff": [[E.DEAL_DAMAGE_ALL, 11]], "apply": [["st_frail", 2, false]]}},
	{"id": "atk_bloodletter", "name": "방혈", "cost": 1, "type": T.ATTACK, "rar": R.UNCOMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 6, "eff": [[E.DEAL_DAMAGE, 6], [E.HEAL, 3]], "desc": "적에게 {damage} 피해. 체력 3 회복.",
		"up": {"dmg": 8, "eff": [[E.DEAL_DAMAGE, 8], [E.HEAL, 5]], "desc": "적에게 {damage} 피해. 체력 5 회복."}},
	{"id": "atk_pierce", "name": "관통", "cost": 1, "type": T.ATTACK, "rar": R.UNCOMMON, "tgt": TG.SINGLE_ENEMY,
		"dmg": 6, "magic": 1, "eff": [[E.DEAL_DAMAGE, 6]], "apply": [["st_expose", 1, false]],
		"desc": "적에게 {damage} 피해. 노출 {magic}.", "up": {"dmg": 8, "magic": 2, "eff": [[E.DEAL_DAMAGE, 8]], "apply": [["st_expose", 2, false]]}},
	{"id": "skl_iron_guard", "name": "철벽 태세", "cost": 2, "type": T.SKILL, "rar": R.UNCOMMON, "tgt": TG.SELF,
		"block": 12, "magic": 1, "eff": [[E.GAIN_BLOCK, 12], [E.MODIFY_STRENGTH, 1]], "desc": "방어도 {block}. 완력 {magic}.",
		"up": {"block": 16, "magic": 1, "eff": [[E.GAIN_BLOCK, 16], [E.MODIFY_STRENGTH, 1]]}},
	{"id": "skl_focus_mind", "name": "정신 집중", "cost": 0, "type": T.SKILL, "rar": R.COMMON, "tgt": TG.NONE,
		"draw": 1, "eff": [[E.DRAW_CARDS, 1], [E.MODIFY_DEXTERITY, 1]], "desc": "카드 {draw}장 드로우. 민첩 1. 소멸.",
		"exhaust": true, "up": {"draw": 2, "eff": [[E.DRAW_CARDS, 2], [E.MODIFY_DEXTERITY, 1]]}},
	{"id": "skl_rally", "name": "결집", "cost": 1, "type": T.SKILL, "rar": R.UNCOMMON, "tgt": TG.SELF,
		"block": 5, "magic": 2, "eff": [[E.GAIN_BLOCK, 5], [E.MODIFY_STRENGTH, 2]], "desc": "방어도 {block}. 완력 {magic}. 소멸.",
		"exhaust": true, "up": {"block": 7, "magic": 2, "eff": [[E.GAIN_BLOCK, 7], [E.MODIFY_STRENGTH, 2]]}},
	{"id": "skl_expose_weakness", "name": "약점 간파", "cost": 0, "type": T.SKILL, "rar": R.COMMON, "tgt": TG.SINGLE_ENEMY,
		"magic": 3, "eff": [], "apply": [["st_expose", 3, false]], "desc": "적에게 노출 {magic}. 소멸.",
		"exhaust": true, "up": {"magic": 4, "apply": [["st_expose", 4, false]]}},
	{"id": "pow_kindle", "name": "투지 점화", "cost": 1, "type": T.POWER, "rar": R.UNCOMMON, "tgt": TG.SELF,
		"magic": 2, "eff": [[E.MODIFY_STRENGTH, 2], [E.MODIFY_DEXTERITY, 1]], "desc": "완력 {magic}. 민첩 1.",
		"up": {"magic": 2, "eff": [[E.MODIFY_STRENGTH, 2], [E.MODIFY_DEXTERITY, 2]]}},
	{"id": "pow_flowing_blood", "name": "흐르는 피", "cost": 2, "type": T.POWER, "rar": R.RARE, "tgt": TG.SELF,
		"magic": 2, "eff": [[E.MODIFY_DEXTERITY, 2], [E.HEAL, 6]], "desc": "민첩 {magic}. 체력 6 회복.",
		"up": {"magic": 3, "eff": [[E.MODIFY_DEXTERITY, 3], [E.HEAL, 8]]}},
]


func _initialize() -> void:
	var count: int = 0
	for spec: Dictionary in CARDS:
		var up_id: StringName = &""
		if spec.has("up"):
			up_id = StringName(spec["id"] + "_up")
			var up_card := _build(spec, spec["up"], up_id, true)
			ResourceSaver.save(up_card, "res://data/cards/%s.tres" % up_id)
			count += 1
		var base_card := _build(spec, {}, StringName(spec["id"]), false)
		if up_id != &"":
			base_card.upgraded_version = load("res://data/cards/%s.tres" % up_id)
		ResourceSaver.save(base_card, "res://data/cards/%s.tres" % spec["id"])
		count += 1
	print("생성 카드 리소스: ", count)
	quit(0)


func _build(spec: Dictionary, ov: Dictionary, id: StringName, is_up: bool) -> CardData:
	var card := CardData.new()
	card.id = id
	card.display_name = spec["name"] + ("+" if is_up else "")
	card.description = ov.get("desc", spec.get("desc", ""))
	card.cost = spec["cost"]
	card.card_type = spec["type"]
	card.rarity = spec["rar"]
	card.target_type = spec["tgt"]
	card.is_upgrade_variant = is_up
	card.exhaust = spec.get("exhaust", false)
	card.damage = ov.get("dmg", spec.get("dmg", 0))
	card.block = ov.get("block", spec.get("block", 0))
	card.magic_number = ov.get("magic", spec.get("magic", 0))
	card.draw_amount = ov.get("draw", spec.get("draw", 0))
	var tags: Array[StringName] = []
	for t: String in spec.get("tags", []):
		tags.append(StringName(t))
	card.tags = tags
	# 효과
	var effs: Array[EffectData] = []
	for e: Array in ov.get("eff", spec.get("eff", [])):
		var ed := EffectData.new()
		ed.effect_type = e[0]
		ed.amount = e[1] if e.size() > 1 else 0
		if spec.has("note") and spec["note"] == "X_scaling" and e[0] == E.DEAL_DAMAGE:
			ed.params = {"x_scaling": true}
		effs.append(ed)
	card.effects = effs
	# 상태 부여
	var apps: Array[StatusApplication] = []
	for a: Array in ov.get("apply", spec.get("apply", [])):
		var sa := StatusApplication.new()
		sa.status_id = StringName(a[0])
		sa.stacks = a[1]
		sa.apply_target = StatusApplication.ApplyTarget.SELF if (a.size() > 2 and a[2]) else StatusApplication.ApplyTarget.CARD_TARGET
		apps.append(sa)
	card.status_effects = apps
	card.sound_key = &"sfx_card"
	return card
