extends SceneTree
## 물약 생성기. 대상 선택이 필요 없는 SELF / ALL_ENEMIES 물약만 만든다.
## 실행: godot --headless --path . --script res://tools/gen_potions.gd

const E := EffectData.EffectType
const TG := CardData.TargetType
const OUT := "res://data/potions/%s.tres"

var POTIONS: Array = [
	{"id": "pot_healing", "name": "치유 물약", "desc": "체력을 12 회복한다.", "tgt": TG.SELF,
		"eff": [[E.HEAL, 12]]},
	{"id": "pot_energy", "name": "활력 물약", "desc": "에너지를 2 얻는다.", "tgt": TG.SELF,
		"eff": [[E.GAIN_ENERGY, 2]]},
	{"id": "pot_iron", "name": "강철 물약", "desc": "방어도를 12 얻는다.", "tgt": TG.SELF,
		"eff": [[E.GAIN_BLOCK, 12]]},
	{"id": "pot_strength", "name": "완력 물약", "desc": "완력을 3 얻는다.", "tgt": TG.SELF,
		"eff": [[E.MODIFY_STRENGTH, 3]]},
	{"id": "pot_fire_bomb", "name": "화염병", "desc": "모든 적에게 10 피해.", "tgt": TG.ALL_ENEMIES,
		"eff": [[E.DEAL_DAMAGE_ALL, 10]]},
	{"id": "pot_draw", "name": "지혜 물약", "desc": "카드를 3장 뽑는다.", "tgt": TG.SELF,
		"eff": [[E.DRAW_CARDS, 3]]},
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/potions")
	var count: int = 0
	for spec: Dictionary in POTIONS:
		var p := PotionData.new()
		p.id = StringName(spec["id"])
		p.display_name = spec["name"]
		p.description = spec["desc"]
		p.target_type = spec["tgt"]
		var effs: Array[EffectData] = []
		for e: Array in spec["eff"]:
			var ed := EffectData.new()
			ed.effect_type = e[0]
			ed.amount = e[1]
			effs.append(ed)
		p.effects = effs
		ResourceSaver.save(p, OUT % spec["id"])
		count += 1
	print("생성 물약: ", count)
	quit(0)
