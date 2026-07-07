extends SceneTree
## 예시 모드 생성기 — res://mods_examples/example_ember_pack/ 에 카드 1종 + 유물 1종.
## 이 폴더는 자동 로드되지 않는 "템플릿"이다. 활성화하려면 user://mods/ 로 복사한다.
## (base 게임을 깨끗이 유지하면서 모드 제작 예시를 제공)
## 실행: godot --headless --path . --script res://tools/gen_example_mod.gd

const MOD_DIR: String = "res://mods_examples/example_ember_pack"

const T := CardData.CardType
const R := CardData.Rarity
const TG := CardData.TargetType
const E := EffectData.EffectType
const TT := TriggerTiming.Timing
const RR := RelicData.RelicRarity


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(MOD_DIR.path_join("cards"))
	DirAccess.make_dir_recursive_absolute(MOD_DIR.path_join("relics"))

	_save_card()
	_save_relic()
	_save_manifest()

	print("예시 모드 생성 완료: ", MOD_DIR)
	quit(0)


func _save_card() -> void:
	var card := CardData.new()
	card.id = &"mod_ember_dagger"
	card.display_name = "잉걸 단검"
	card.description = "적에게 6 피해. 화상 2. (예시 모드)"
	card.cost = 1
	card.card_type = T.ATTACK
	card.rarity = R.UNCOMMON
	card.target_type = TG.SINGLE_ENEMY
	card.damage = 6
	card.magic_number = 2
	var dmg := EffectData.new()
	dmg.effect_type = E.DEAL_DAMAGE
	dmg.amount = 6
	var burn := EffectData.new()
	burn.effect_type = E.APPLY_STATUS
	burn.amount = 2
	burn.status_id = &"st_burn"
	var effs: Array[EffectData] = [dmg, burn]
	card.effects = effs
	card.tags = [&"mod"] as Array[StringName]
	ResourceSaver.save(card, MOD_DIR.path_join("cards/mod_ember_dagger.tres"))


func _save_relic() -> void:
	var relic := RelicData.new()
	relic.id = &"mod_phoenix_feather"
	relic.display_name = "불사조 깃털"
	relic.description = "전투 시작 시 체력을 5 회복한다. (예시 모드)"
	relic.rarity = RR.RARE
	var trg := RelicTriggerData.new()
	trg.timing = TT.ON_BATTLE_START
	var heal := EffectData.new()
	heal.effect_type = E.HEAL
	heal.amount = 5
	var effs: Array[EffectData] = [heal]
	trg.effects = effs
	var trigs: Array[RelicTriggerData] = [trg]
	relic.triggers = trigs
	ResourceSaver.save(relic, MOD_DIR.path_join("relics/mod_phoenix_feather.tres"))


## 모드 메타데이터(로더는 무시하지만 제작 규약 문서화용).
func _save_manifest() -> void:
	var manifest: Dictionary = {
		"name": "Example Ember Pack",
		"version": "1.0.0",
		"author": "Project ASCENT",
		"description": "모드 시스템 데모 — 카드 1종 + 유물 1종.",
	}
	var file: FileAccess = FileAccess.open(MOD_DIR.path_join("mod.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(manifest, "\t"))
		file.close()
