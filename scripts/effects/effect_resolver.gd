class_name EffectResolver
extends RefCounted
## EffectResolver — 효과 큐를 순차 실행하는 실행기.
## 효과 실행이 새 효과를 낳으면 큐 뒤에 추가한다 (재귀 대신 큐).
## TriggerTiming 훅 발화는 6단계에서 이 실행 전후에 얹는다.

var _handlers: Dictionary = {}  # EffectData.EffectType -> Effect
## 실행 중 파생된 효과 대기열: [{effect, ctx}]
var _pending: Array[Dictionary] = []
var _running: bool = false


func _init() -> void:
	register(EffectData.EffectType.DEAL_DAMAGE, BasicEffects.DealDamageEffect.new())
	register(EffectData.EffectType.DEAL_DAMAGE_ALL, BasicEffects.DealDamageToAllEffect.new())
	register(EffectData.EffectType.GAIN_BLOCK, BasicEffects.GainBlockEffect.new())
	register(EffectData.EffectType.DRAW_CARDS, BasicEffects.DrawCardsEffect.new())
	register(EffectData.EffectType.GAIN_ENERGY, BasicEffects.GainEnergyEffect.new())
	register(EffectData.EffectType.APPLY_STATUS, BasicEffects.ApplyStatusEffect.new())
	register(EffectData.EffectType.REMOVE_STATUS, BasicEffects.RemoveStatusEffect.new())
	register(EffectData.EffectType.HEAL, BasicEffects.HealEffect.new())
	register(EffectData.EffectType.LOSE_HP, BasicEffects.LoseHpEffect.new())
	register(EffectData.EffectType.EXHAUST_CARD, BasicEffects.ExhaustCardEffect.new())
	register(EffectData.EffectType.DISCARD_CARD, BasicEffects.DiscardCardEffect.new())
	register(EffectData.EffectType.ADD_TEMP_CARD, BasicEffects.AddTemporaryCardEffect.new())
	register(EffectData.EffectType.DUPLICATE_CARD, BasicEffects.DuplicateCardEffect.new())
	register(EffectData.EffectType.UPGRADE_CARD, BasicEffects.UpgradeCardEffect.new())
	register(EffectData.EffectType.TRANSFORM_CARD, BasicEffects.TransformCardEffect.new())
	register(EffectData.EffectType.MODIFY_STRENGTH, BasicEffects.ModifyStrengthEffect.new())
	register(EffectData.EffectType.MODIFY_DEXTERITY, BasicEffects.ModifyDexterityEffect.new())
	register(EffectData.EffectType.GAIN_GOLD, BasicEffects.GainGoldEffect.new())


func register(effect_type: EffectData.EffectType, handler: Effect) -> void:
	_handlers[effect_type] = handler


func has_handler(effect_type: EffectData.EffectType) -> bool:
	return _handlers.has(effect_type)


## 효과 배열을 큐로 실행. 실행 중 enqueue 된 파생 효과도 이어서 처리한다.
func execute_effects(effects: Array[EffectData], ctx: EffectContext) -> void:
	for effect: EffectData in effects:
		_pending.append({"effect": effect, "ctx": ctx})
	if _running:
		return  # 바깥 루프가 이어서 처리
	_running = true
	while not _pending.is_empty():
		var entry: Dictionary = _pending.pop_front()
		var effect: EffectData = entry["effect"]
		var handler: Effect = _handlers.get(effect.effect_type)
		if handler == null:
			push_warning("EffectResolver: 미등록 효과 타입 %d — 건너뜀" % effect.effect_type)
			continue
		handler.execute(effect, entry["ctx"])
	_running = false


## 실행 중 파생 효과 추가 (큐 뒤에 붙는다)
func enqueue(effect: EffectData, ctx: EffectContext) -> void:
	_pending.append({"effect": effect, "ctx": ctx})
