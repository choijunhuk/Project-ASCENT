class_name BasicEffects
extends RefCounted
## 5단계 기본 효과 실행기 모음. 파일 1개당 클래스 1개가 원칙이나,
## 소형 실행기가 많아 응집도를 위해 내부 클래스로 묶는다 (개별 파일 분리는 언제든 가능).
## 피해 보정 파이프라인(힘/약화/취약/유물)은 6단계 DamageCalculator 에서 이 위에 얹는다.


class DealDamageEffect:
	extends Effect

	func execute(data: EffectData, ctx: EffectContext) -> void:
		# x_scaling 카드는 소모 에너지(x_value)만큼 타격을 반복한다
		var hits: int = ctx.x_value if data.params.get("x_scaling", false) else 1
		for target: Combatant in Effect.resolve_targets(data, ctx):
			if target.is_dead():
				continue
			for h in hits:
				if target.is_dead():
					break
				var amount: int = ctx.battle.calculate_damage(ctx.user, target, data.amount)
				var result: Dictionary = target.take_hit(amount)
				ctx.battle.on_damage_applied(ctx.user, target, result)


class DealDamageToAllEffect:
	extends Effect

	func execute(data: EffectData, ctx: EffectContext) -> void:
		# 전체 공격: 생존한 모든 적에게 개별 피해 계산
		for target: Combatant in ctx.battle.alive_enemies():
			var amount: int = ctx.battle.calculate_damage(ctx.user, target, data.amount)
			var result: Dictionary = target.take_hit(amount)
			ctx.battle.on_damage_applied(ctx.user, target, result)


class GainBlockEffect:
	extends Effect

	func execute(data: EffectData, ctx: EffectContext) -> void:
		var targets: Array[Combatant] = Effect.resolve_targets(data, ctx)
		if targets.is_empty():
			targets = [ctx.user]
		for target: Combatant in targets:
			var amount: int = ctx.battle.calculate_block(target, data.amount)
			target.gain_block(amount)
			ctx.battle.on_block_gained(target, amount)


class DrawCardsEffect:
	extends Effect

	func execute(data: EffectData, ctx: EffectContext) -> void:
		ctx.battle.draw_cards(data.amount)


class GainEnergyEffect:
	extends Effect

	func execute(data: EffectData, ctx: EffectContext) -> void:
		ctx.battle.gain_energy(data.amount)


class ApplyStatusEffect:
	extends Effect

	func execute(data: EffectData, ctx: EffectContext) -> void:
		var status_data: StatusData = ctx.battle.get_status_data(data.status_id)
		if status_data == null:
			push_warning("ApplyStatusEffect: 미정의 상태이상 %s" % data.status_id)
			return
		for target: Combatant in Effect.resolve_targets(data, ctx):
			if target.is_dead():
				continue
			target.apply_status(status_data, data.amount)
			ctx.battle.on_status_applied(target, status_data.id, data.amount)


class RemoveStatusEffect:
	extends Effect

	func execute(data: EffectData, ctx: EffectContext) -> void:
		for target: Combatant in Effect.resolve_targets(data, ctx):
			if target.remove_status(data.status_id):
				ctx.battle.on_status_removed(target, data.status_id)


class HealEffect:
	extends Effect

	func execute(data: EffectData, ctx: EffectContext) -> void:
		var targets: Array[Combatant] = Effect.resolve_targets(data, ctx)
		if targets.is_empty():
			targets = [ctx.user]
		for target: Combatant in targets:
			target.heal(data.amount)
			ctx.battle.on_hp_changed(target)


class LoseHpEffect:
	extends Effect

	func execute(data: EffectData, ctx: EffectContext) -> void:
		# params {"scale": "stacks"} 이면 amount 대신 출처 상태이상의 스택 수치를 쓴다 (맹독 틱)
		var amount: int = data.amount
		if data.params.get("scale", "") == "stacks" and ctx.source is StatusInstance:
			amount = (ctx.source as StatusInstance).stacks
		for target: Combatant in Effect.resolve_targets(data, ctx):
			if target.is_dead():
				continue
			var lost: int = target.lose_hp(amount)
			ctx.battle.on_damage_applied(null, target, {"blocked": 0, "hp_lost": lost})


class ExhaustCardEffect:
	extends Effect
	## 손패에서 amount 장을 무작위로 소멸시킨다 (사용한 카드 자신의 소멸은 exhaust 속성으로 처리).

	func execute(data: EffectData, ctx: EffectContext) -> void:
		for i in maxi(1, data.amount):
			var hand: Array[CardInstance] = ctx.battle.piles.hand
			var candidates: Array[CardInstance] = hand.filter(func(c: CardInstance) -> bool: return c != ctx.card)
			if candidates.is_empty():
				return
			var picked: CardInstance = ctx.rng.pick(RNGService.STREAM_BATTLE, candidates)
			ctx.battle.exhaust_card(picked)


class DiscardCardEffect:
	extends Effect
	## 손패에서 amount 장을 무작위로 버린다. (선택형 버림 UI 는 후속 과제)

	func execute(data: EffectData, ctx: EffectContext) -> void:
		for i in maxi(1, data.amount):
			var hand: Array[CardInstance] = ctx.battle.piles.hand
			var candidates: Array[CardInstance] = hand.filter(func(c: CardInstance) -> bool: return c != ctx.card)
			if candidates.is_empty():
				return
			var picked: CardInstance = ctx.rng.pick(RNGService.STREAM_BATTLE, candidates)
			ctx.battle.discard_card(picked)


class AddTemporaryCardEffect:
	extends Effect
	## card_id 카드를 amount 장 생성해 손패(기본)/버림/뽑기 더미에 넣는다.
	## 전투 덱은 런 덱의 사본 목록이므로 전투 종료와 함께 자연 소멸한다.

	func execute(data: EffectData, ctx: EffectContext) -> void:
		var card_data: CardData = ctx.battle.get_card_data(data.card_id)
		if card_data == null:
			push_warning("AddTemporaryCardEffect: 미정의 카드 %s" % data.card_id)
			return
		var destination: String = data.params.get("to", "hand")
		for i in maxi(1, data.amount):
			ctx.battle.add_card(CardInstance.new(card_data), destination)


class DuplicateCardEffect:
	extends Effect
	## 사용한 카드를 amount 장 복제한다 (기본: 버림 더미로).

	func execute(data: EffectData, ctx: EffectContext) -> void:
		if ctx.card == null:
			return
		var destination: String = data.params.get("to", "discard")
		for i in maxi(1, data.amount):
			ctx.battle.add_card(CardInstance.new(ctx.card.base_data, ctx.card.is_upgraded), destination)


class UpgradeCardEffect:
	extends Effect
	## 카드 강화. params {"which": "self"} 면 사용한 카드, 아니면 손패의 무작위 강화 가능 카드.
	## 주의: CardInstance 는 런 덱과 공유되므로 강화는 런 전체에 지속된다.
	## (전투 한정 임시 강화는 후속 과제 — 필요 시 params 로 분기)

	func execute(data: EffectData, ctx: EffectContext) -> void:
		if data.params.get("which", "") == "self":
			if ctx.card != null:
				ctx.card.upgrade()
			return
		var candidates: Array[CardInstance] = ctx.battle.piles.hand.filter(
			func(c: CardInstance) -> bool: return c.can_upgrade())
		if candidates.is_empty():
			return
		var picked: CardInstance = ctx.rng.pick(RNGService.STREAM_BATTLE, candidates)
		picked.upgrade()


class TransformCardEffect:
	extends Effect
	## 손패의 무작위 카드 1장을 card_id 카드로 변환한다 (card_id 비면 카드 DB 무작위).

	func execute(data: EffectData, ctx: EffectContext) -> void:
		var hand: Array[CardInstance] = ctx.battle.piles.hand
		var candidates: Array[CardInstance] = hand.filter(func(c: CardInstance) -> bool: return c != ctx.card)
		if candidates.is_empty():
			return
		var victim: CardInstance = ctx.rng.pick(RNGService.STREAM_BATTLE, candidates)
		var new_data: CardData = null
		if data.card_id != &"":
			new_data = ctx.battle.get_card_data(data.card_id)
		else:
			new_data = ctx.battle.random_pool_card(ctx.rng)
		if new_data == null:
			push_warning("TransformCardEffect: 변환 대상 카드 없음 (%s)" % data.card_id)
			return
		var idx: int = hand.find(victim)
		hand[idx] = CardInstance.new(new_data)
		ctx.battle.notify_piles_changed()


class ModifyStrengthEffect:
	extends Effect
	## 힘 계열 능력치 증감 — status_id 미지정 시 기본 힘 상태이상(st_might)에 위임.

	const DEFAULT_STATUS: StringName = &"st_might"

	func execute(data: EffectData, ctx: EffectContext) -> void:
		_apply_stat(data, ctx, DEFAULT_STATUS)

	static func _apply_stat(data: EffectData, ctx: EffectContext, default_id: StringName) -> void:
		var status_id: StringName = data.status_id if data.status_id != &"" else default_id
		var status_data: StatusData = ctx.battle.get_status_data(status_id)
		if status_data == null:
			push_warning("ModifyStat: 미정의 상태이상 %s" % status_id)
			return
		var targets: Array[Combatant] = Effect.resolve_targets(data, ctx)
		if targets.is_empty():
			targets = [ctx.user]
		for target: Combatant in targets:
			if target.is_dead():
				continue
			target.apply_status(status_data, data.amount)
			ctx.battle.on_status_applied(target, status_id, data.amount)


class ModifyDexterityEffect:
	extends Effect
	## 민첩 계열 능력치 증감 — 기본 민첩 상태이상(st_agility)에 위임.

	const DEFAULT_STATUS: StringName = &"st_agility"

	func execute(data: EffectData, ctx: EffectContext) -> void:
		ModifyStrengthEffect._apply_stat(data, ctx, DEFAULT_STATUS)


class GainGoldEffect:
	extends Effect
	## 런 스코프 골드 획득 — RunState 가 주입된 경우에만 동작 (이벤트/유물용).

	func execute(data: EffectData, ctx: EffectContext) -> void:
		if ctx.run_state == null:
			push_warning("GainGoldEffect: RunState 미주입 — 무시")
			return
		ctx.run_state.gain_gold(data.amount)
