class_name BasicEffects
extends RefCounted
## 5단계 기본 효과 실행기 모음. 파일 1개당 클래스 1개가 원칙이나,
## 소형 실행기가 많아 응집도를 위해 내부 클래스로 묶는다 (개별 파일 분리는 언제든 가능).
## 피해 보정 파이프라인(힘/약화/취약/유물)은 6단계 DamageCalculator 에서 이 위에 얹는다.


class DealDamageEffect:
	extends Effect

	func execute(data: EffectData, ctx: EffectContext) -> void:
		for target: Combatant in Effect.resolve_targets(data, ctx):
			if target.is_dead():
				continue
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
