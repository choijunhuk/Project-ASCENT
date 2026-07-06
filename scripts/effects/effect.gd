class_name Effect
extends RefCounted
## Effect — 효과 실행기의 기반 클래스. EffectData.EffectType 1개당 서브클래스 1개.
## 새 효과 타입 추가 = 서브클래스 1개 작성 + EffectResolver 등록 (카드별 if문 금지).


## 효과 1건 실행. data 는 파라미터, ctx 는 실행 환경.
func execute(_data: EffectData, _ctx: EffectContext) -> void:
	push_error("Effect.execute 는 서브클래스에서 구현해야 한다")


## params {"target": "self"} 처리 — 자기 자신 대상 여부를 판단해 실제 대상 배열을 돌려준다.
static func resolve_targets(data: EffectData, ctx: EffectContext) -> Array[Combatant]:
	if data.params.get("target", "") == "self":
		return [ctx.user]
	return ctx.targets
