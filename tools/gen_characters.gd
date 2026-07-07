extends SceneTree
## 캐릭터 생성기 (포스트-데모 콘텐츠 확장).
## 기존 카드/유물 Resource 를 조합해 추가 플레이어블 캐릭터를 만든다.
## 실행: godot --headless --path . --script res://tools/gen_characters.gd

const CARD_DIR: String = "res://data/cards/%s.tres"
const RELIC_DIR: String = "res://data/relics/%s.tres"
const OUT: String = "res://data/characters/%s.tres"

# deck 은 [card_id, 장수] 리스트, pool 은 card_id 리스트.
var CHARACTERS: Array = [
	{
		# 기존 수습 검투사 — 시작 덱/유물은 유지하고 카드 풀만 확장(9종+)해
		# 보상이 63종 전체로 희석되지 않도록 한다(밸런스 튜닝).
		"id": "ch_novice_gladiator",
		"name": "수습 검투사",
		"desc": "탑 밑바닥 투기장에서 잔뼈가 굵은 신출내기. 검 한 자루와 낡은 숫돌만 들고 등반을 시작한다.",
		"style": "균형 잡힌 공격/방어의 입문형 캐릭터",
		"max_hp": 70,
		"gold": 99,
		"deck": [
			["atk_strike_basic", 5], ["def_guard_basic", 4], ["atk_venom_jab", 1],
		],
		"relics": ["rl_whetstone_old"],
		"sig": "sig_gladiator_instinct",
		"pool": [
			"atk_strike_basic", "atk_heavy_swing", "atk_cleave_all", "atk_flurry",
			"atk_sunder", "atk_finisher", "def_guard_basic", "skl_focus_draw",
			"skl_brace", "skl_war_cry", "skl_second_wind", "pow_rage",
		],
	},
	{
		"id": "ch_bulwark_warden",
		"name": "철벽 수문장",
		"desc": "탑의 관문을 지키던 노병. 방패 뒤에서 적의 공세를 흘려보내고 반격의 순간을 노린다.",
		"style": "방어도를 쌓아 버티며 반격으로 되갚는 지구전형",
		"max_hp": 84,
		"gold": 99,
		"deck": [
			["atk_strike_basic", 4], ["atk_heavy_swing", 1], ["def_guard_basic", 4], ["skl_brace", 1],
		],
		"relics": ["rl_bulwark_crest"],
		"sig": "sig_warden_vow",
		"pool": [
			"atk_strike_basic", "atk_heavy_swing", "atk_riposte", "atk_sunder",
			"atk_whirlwind", "atk_finisher", "atk_reckless",
			"def_guard_basic", "skl_brace", "skl_bulwark", "skl_shield_draw",
			"skl_second_wind", "pow_iron_will",
		],
	},
	{
		"id": "ch_venom_agent",
		"name": "독칼 밀정",
		"desc": "그림자에서 움직이는 암살자. 독과 상처를 누적시켜 강적을 서서히 무너뜨린다.",
		"style": "독·상태이상을 쌓아 지속 피해로 승부하는 소모전형",
		"max_hp": 58,
		"gold": 99,
		"deck": [
			["atk_strike_basic", 4], ["atk_venom_jab", 1], ["def_guard_basic", 4], ["skl_nimble", 1],
		],
		"relics": ["rl_traveler_flask"],
		"sig": "sig_serpent_grace",
		"pool": [
			"atk_venom_jab", "atk_toxic_cloud", "atk_hamstring", "atk_jab",
			"atk_flurry", "skl_disarm", "skl_nimble", "skl_adrenaline",
			"def_guard_basic",
		],
	},
	{
		"id": "ch_flame_duelist",
		"name": "불꽃 검객",
		"desc": "화염 검술을 익힌 결투가. 적을 불사르며 연속 검격으로 몰아붙인다.",
		"style": "화상과 연속 공격으로 화력을 쏟아붓는 공세형",
		"max_hp": 66,
		"gold": 99,
		"deck": [
			["atk_strike_basic", 4], ["def_guard_basic", 3], ["atk_immolate", 1],
			["atk_lacerate", 1], ["skl_focus_mind", 1],
		],
		"relics": ["rl_berserker_mask"],
		"sig": "sig_burning_wrath",
		"pool": [
			"atk_immolate", "atk_lacerate", "atk_cross_slash", "atk_pierce",
			"atk_heavy_swing", "atk_earthshaker", "skl_war_cry", "skl_focus_mind",
			"pow_kindle", "pow_rage", "def_guard_basic",
		],
	},
	{
		"id": "ch_blood_berserker",
		"name": "피의 광전사",
		"desc": "체력을 태워 힘을 쥐어짜는 광전사. 적을 쓰러뜨릴수록 되살아난다.",
		"style": "체력을 소모·회복하며 몰아치는 고체력 공세형",
		"max_hp": 80,
		"gold": 99,
		"deck": [
			["atk_strike_basic", 4], ["def_guard_basic", 3], ["atk_bloodletter", 2],
			["skl_rally", 1],
		],
		"relics": ["rl_vampiric_talon"],
		"sig": "sig_blood_hunger",
		"pool": [
			"atk_bloodletter", "atk_reckless", "atk_cross_slash", "atk_heavy_swing",
			"atk_finisher", "skl_rally", "skl_iron_guard", "pow_bloodlust",
			"pow_flowing_blood", "pow_kindle", "def_guard_basic",
		],
	},
]


func _initialize() -> void:
	var count: int = 0
	for spec: Dictionary in CHARACTERS:
		var ch := CharacterData.new()
		ch.id = StringName(spec["id"])
		ch.display_name = spec["name"]
		ch.description = spec["desc"]
		ch.play_style_summary = spec["style"]
		ch.max_hp = spec["max_hp"]
		ch.starting_gold = spec["gold"]

		var deck: Array[CardData] = []
		for entry: Array in spec["deck"]:
			var card := _load_card(entry[0])
			if card == null:
				continue
			for _i in range(int(entry[1])):
				deck.append(card)
		ch.starting_deck = deck

		var relics: Array[RelicData] = []
		for rid: String in spec["relics"]:
			var r := load(RELIC_DIR % rid) as RelicData
			if r != null:
				relics.append(r)
		ch.starting_relics = relics
		ch.signature_relic_id = StringName(spec.get("sig", ""))

		var pool: Array[CardData] = []
		for cid: String in spec["pool"]:
			var c := _load_card(cid)
			if c != null:
				pool.append(c)
		ch.card_pool = pool

		var err: int = ResourceSaver.save(ch, OUT % spec["id"])
		if err != OK:
			push_error("저장 실패 %s: %d" % [spec["id"], err])
			continue
		count += 1
		print("생성 캐릭터: %s (%s) 덱 %d장 / 풀 %d종" % [spec["id"], spec["name"], deck.size(), pool.size()])
	print("총 생성: ", count)
	quit(0)


func _load_card(card_id: String) -> CardData:
	var c := load(CARD_DIR % card_id) as CardData
	if c == null:
		push_error("카드 로드 실패: %s" % card_id)
	return c
