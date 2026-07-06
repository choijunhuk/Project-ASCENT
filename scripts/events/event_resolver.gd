class_name EventResolver
extends RefCounted
## EventResolver — 이벤트 선택지 조건 평가 + 결과 적용 (순수 로직).
## content 는 get_entry 를 가진 무엇이든 (Database/ContentIndex).


## 선택지 조건 충족 여부. {met: bool, reason: String}
static func evaluate_conditions(conditions: Dictionary, run: RunState) -> Dictionary:
	for key: String in conditions:
		var value: Variant = conditions[key]
		match key:
			"min_gold":
				if run.gold < int(value):
					return {"met": false, "reason": "골드 %d 필요" % int(value)}
			"min_hp":
				if run.current_hp < int(value):
					return {"met": false, "reason": "체력 %d 필요" % int(value)}
			"min_hp_ratio":
				if float(run.current_hp) / float(maxi(1, run.max_hp)) < float(value):
					return {"met": false, "reason": "체력 %d%% 필요" % int(float(value) * 100)}
			"has_relic":
				if not _run_has_relic(run, StringName(value)):
					return {"met": false, "reason": "특정 유물 필요"}
			"has_card":
				if not _run_has_card(run, StringName(value)):
					return {"met": false, "reason": "특정 카드 필요"}
			_:
				push_warning("EventResolver: 알 수 없는 조건 %s" % key)
	return {"met": true, "reason": ""}


## 확률 분기 선택. outcomes 가 1개면 그대로, 여러 개면 weight 비례 추첨.
static func pick_outcome(rng: RNGService, choice: EventChoiceData) -> EventOutcomeData:
	if choice.outcomes.is_empty():
		return null
	if choice.outcomes.size() == 1:
		return choice.outcomes[0]
	var weights: Array[float] = []
	for outcome: EventOutcomeData in choice.outcomes:
		weights.append(maxf(0.0, outcome.weight))
	var idx: int = rng.weighted_pick(RNGService.STREAM_EVENTS, weights)
	return choice.outcomes[idx if idx >= 0 else 0]


## 결과를 RunState 에 적용. 반환: {text, transition, enemies, battle_type}
static func apply_outcome(outcome: EventOutcomeData, run: RunState, content: Object) -> Dictionary:
	if outcome.max_hp_delta != 0:
		run.change_max_hp(outcome.max_hp_delta)
	if outcome.hp_delta > 0:
		run.heal(outcome.hp_delta)
	elif outcome.hp_delta < 0:
		run.take_damage(-outcome.hp_delta)
	if outcome.gold_delta > 0:
		run.gain_gold(outcome.gold_delta)
	elif outcome.gold_delta < 0:
		run.spend_gold(mini(run.gold, -outcome.gold_delta))

	for card_id: StringName in outcome.add_card_ids:
		var card_data: CardData = content.get_entry(&"cards", card_id) as CardData
		if card_data != null:
			run.add_card(CardInstance.new(card_data))
	for i in outcome.remove_random_cards:
		_remove_random_card(run)
	if outcome.add_relic_id != &"":
		var relic: RelicData = content.get_entry(&"relics", outcome.add_relic_id) as RelicData
		if relic != null and not _run_has_relic(run, relic.id):
			run.relics.append(RelicInstance.new(relic))

	run.log_event({"type": &"event_outcome", "text": outcome.result_text})
	return {
		"text": outcome.result_text,
		"transition": outcome.transition,
		"enemies": outcome.battle_enemies,
		"battle_type": outcome.battle_type,
	}


# ── 내부 ─────────────────────────────────────────────────────

static func _run_has_relic(run: RunState, relic_id: StringName) -> bool:
	for relic: Variant in run.relics:
		var rid: StringName = relic.data.id if relic is RelicInstance else relic
		if rid == relic_id:
			return true
	return false


static func _run_has_card(run: RunState, card_id: StringName) -> bool:
	for card: Variant in run.deck:
		if (card as CardInstance).base_data.id == card_id:
			return true
	return false


static func _remove_random_card(run: RunState) -> void:
	if run.deck.is_empty():
		return
	var idx: int = run.rng.randi_range(RNGService.STREAM_EVENTS, 0, run.deck.size() - 1)
	run.deck.remove_at(idx)
	run.deck_changed.emit()
