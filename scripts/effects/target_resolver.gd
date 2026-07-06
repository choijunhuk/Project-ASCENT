class_name TargetResolver
extends RefCounted
## TargetResolver — 카드의 target_type + 플레이어 선택을 실제 대상 배열로 변환.


## chosen: SINGLE_ENEMY 카드에서 플레이어가 지정한 적 (그 외 타입은 무시)
static func resolve(card: CardData, chosen: Combatant, battle: RefCounted) -> Array[Combatant]:
	match card.target_type:
		CardData.TargetType.SINGLE_ENEMY:
			if chosen != null and not chosen.is_dead():
				return [chosen]
			return []
		CardData.TargetType.ALL_ENEMIES:
			return battle.alive_enemies()
		CardData.TargetType.SELF:
			return [battle.player]
		CardData.TargetType.NONE:
			return []
		CardData.TargetType.RANDOM_ENEMY:
			var alive: Array[Combatant] = battle.alive_enemies()
			if alive.is_empty():
				return []
			var picked: Variant = battle.rng.pick(RNGService.STREAM_BATTLE, alive)
			return [picked]
	return []


## 카드 사용 전 대상 유효성 검사
static func is_valid_play(card: CardData, chosen: Combatant, battle: RefCounted) -> bool:
	match card.target_type:
		CardData.TargetType.SINGLE_ENEMY:
			return chosen != null and not chosen.is_dead()
		CardData.TargetType.ALL_ENEMIES, CardData.TargetType.RANDOM_ENEMY:
			return not battle.alive_enemies().is_empty()
		_:
			return true
