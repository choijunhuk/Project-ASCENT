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
		"id": "ch_bulwark_warden",
		"name": "철벽 수문장",
		"desc": "탑의 관문을 지키던 노병. 방패 뒤에서 적의 공세를 흘려보내고 반격의 순간을 노린다.",
		"style": "방어도를 쌓아 버티며 반격으로 되갚는 지구전형",
		"max_hp": 84,
		"gold": 99,
		"deck": [
			["atk_strike_basic", 4], ["def_guard_basic", 5], ["skl_brace", 1],
		],
		"relics": ["rl_bulwark_crest"],
		"pool": [
			"atk_strike_basic", "atk_heavy_swing", "atk_riposte", "atk_sunder",
			"def_guard_basic", "skl_brace", "skl_bulwark", "skl_shield_draw",
			"skl_second_wind", "pow_iron_will",
		],
	},
	{
		"id": "ch_venom_agent",
		"name": "독칼 밀정",
		"desc": "그림자에서 움직이는 암살자. 독과 상처를 누적시켜 강적을 서서히 무너뜨린다.",
		"style": "독·상태이상을 쌓아 지속 피해로 승부하는 소모전형",
		"max_hp": 64,
		"gold": 99,
		"deck": [
			["atk_strike_basic", 4], ["atk_venom_jab", 2], ["def_guard_basic", 3], ["skl_nimble", 1],
		],
		"relics": ["rl_cruel_spur"],
		"pool": [
			"atk_venom_jab", "atk_toxic_cloud", "atk_hamstring", "atk_jab",
			"atk_flurry", "skl_disarm", "skl_nimble", "skl_adrenaline",
			"atk_immolate", "pow_bloodlust", "def_guard_basic",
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
