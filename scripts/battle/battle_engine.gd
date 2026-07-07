class_name BattleEngine
extends RefCounted
## BattleEngine — 전투의 단일 진실 공급원 (순수 클래스, 씬 트리 무관).
## 로직은 즉시 계산하고 시그널로 통지한다. UI(8단계)는 시그널을 구독해 표현만 한다.
## autoload 에 의존하지 않는다 — 필요한 것(설정/RNG/상태이상 DB)은 전부 주입받는다.
##
## 상태 머신:
##   IDLE → (start_battle) → PLAYER_TURN ⇄ ENEMY_TURN → WON | LOST

enum State { IDLE, PLAYER_TURN, ENEMY_TURN, WON, LOST }

signal battle_started()
signal state_changed(state: State)
signal turn_started(is_player: bool, turn_number: int)
signal turn_ended(is_player: bool, turn_number: int)
signal card_played(card: CardInstance)
signal card_exhausted(card: CardInstance)
signal cards_drawn(cards: Array[CardInstance])
signal shuffled()
signal piles_changed()
signal energy_changed(current: int)
signal damage_dealt(attacker: Combatant, target: Combatant, blocked: int, hp_lost: int)
signal block_gained(target: Combatant, amount: int)
signal hp_changed(target: Combatant)
signal status_applied(target: Combatant, status_id: StringName, stacks: int)
signal status_removed(target: Combatant, status_id: StringName)
signal enemy_intent_updated(enemy: EnemyInstance)
signal enemy_killed(enemy: EnemyInstance)
signal battle_won()
signal battle_lost()

var config: BattleConfig
var rng: RNGService
var resolver: EffectResolver
var player: PlayerCombatant
var enemies: Array[EnemyInstance] = []
var piles: PileManager
var state: State = State.IDLE
var turn_number: int = 0
## TriggerTiming 훅 허브 — 유물(13단계)/파워가 구독한다
var trigger_hub: TriggerHub = TriggerHub.new()
## 런 스코프 효과(골드 등)용 — 옵션 주입
var run_state: RunState = null
## 수치 보정형 유물 등록 지점 (13단계 RelicManager 가 채움) — DamageCalculator 체인에 전달
var relic_modifiers: Array[Dictionary] = []

var _status_db: Dictionary = {}   # StringName -> StatusData
var _card_db: Dictionary = {}     # StringName -> CardData (임시 카드 생성/변환용)
var _selectors: Dictionary = {}   # EnemyInstance -> IntentSelector


func _init(p_config: BattleConfig, p_rng: RNGService, p_resolver: EffectResolver = null) -> void:
	config = p_config
	rng = p_rng
	resolver = p_resolver if p_resolver != null else EffectResolver.new()
	piles = PileManager.new(rng)


## 전투 구성. status_db/card_db 는 id → Resource (Database 의존을 피하기 위한 주입).
func setup(p_player: PlayerCombatant, p_enemies: Array[EnemyInstance], deck: Array[CardInstance],
		status_db: Dictionary = {}, card_db: Dictionary = {}) -> void:
	assert(p_enemies.size() >= 1 and p_enemies.size() <= config.max_enemies,
		"적은 1~%d기" % config.max_enemies)
	player = p_player
	enemies = p_enemies
	_status_db = status_db
	_card_db = card_db
	piles.setup(deck)
	_selectors.clear()
	for enemy: EnemyInstance in enemies:
		_selectors[enemy] = IntentSelector.make_for(enemy.data.ai_pattern)


func start_battle() -> void:
	assert(state == State.IDLE, "start_battle 은 IDLE 에서만")
	turn_number = 0
	_select_all_intents()
	trigger_hub.fire(TriggerTiming.Timing.ON_BATTLE_START, {"battle": self})
	battle_started.emit()
	_begin_player_turn()


# ── 플레이어 행동 ────────────────────────────────────────────

## 카드 사용. 실패(에너지 부족/대상 없음/상태 오류) 시 false, 상태 변화 없음.
func play_card(card: CardInstance, target: Combatant = null) -> bool:
	if state != State.PLAYER_TURN:
		return false
	if not piles.hand.has(card):
		return false
	var cost: int = player.energy if card.is_x_cost() else card.get_cost()
	if player.energy < cost:
		return false
	if not TargetResolver.is_valid_play(card.data, target, self):
		return false

	player.energy -= cost
	energy_changed.emit(player.energy)

	var targets: Array[Combatant] = TargetResolver.resolve(card.data, target, self)
	trigger_hub.fire(TriggerTiming.Timing.BEFORE_CARD_PLAYED, {"battle": self, "card": card})
	var ctx := _make_ctx(player, targets, card)
	ctx.card = card
	# X비용 카드: 소모한 에너지를 x_value 로 전달 (반복 효과용)
	ctx.x_value = cost if card.is_x_cost() else 1
	resolver.execute_effects(card.data.effects, ctx)
	_apply_card_statuses(card, targets)

	# 사용한 카드 이동: exhaust 속성이면 소멸 더미로
	if card.data.exhaust:
		if piles.exhaust_from_hand(card):
			card_exhausted.emit(card)
			trigger_hub.fire(TriggerTiming.Timing.ON_CARD_EXHAUSTED, {"battle": self, "card": card})
	else:
		piles.discard_from_hand(card)
	card_played.emit(card)
	trigger_hub.fire(TriggerTiming.Timing.AFTER_CARD_PLAYED, {"battle": self, "card": card})
	piles_changed.emit()
	_check_battle_end()
	return true


## 물약 사용 — 에너지 소모 없이 즉시 효과 발동. target 은 SINGLE_ENEMY 물약에만 필요.
## 성공 시 true. (인벤토리에서 제거는 호출측/UI가 run_state 로 처리)
func use_potion(potion: PotionData, target: Combatant = null) -> bool:
	if state != State.PLAYER_TURN or potion == null:
		return false
	var targets: Array[Combatant] = _potion_targets(potion, target)
	if _potion_requires_targets(potion) and targets.is_empty():
		return false
	var ctx := _make_ctx(player, targets, potion)
	resolver.execute_effects(potion.effects, ctx)
	piles_changed.emit()
	_check_battle_end()
	return true


func _potion_targets(potion: PotionData, target: Combatant) -> Array[Combatant]:
	match potion.target_type:
		CardData.TargetType.ALL_ENEMIES:
			return alive_enemies()
		CardData.TargetType.SINGLE_ENEMY:
			var out: Array[Combatant] = []
			if target != null and not target.is_dead():
				out.append(target)
			return out
		_:
			return [player] as Array[Combatant]


func _potion_requires_targets(potion: PotionData) -> bool:
	return potion.target_type in [
		CardData.TargetType.SINGLE_ENEMY,
		CardData.TargetType.ALL_ENEMIES,
	]


func end_player_turn() -> void:
	if state != State.PLAYER_TURN:
		return
	trigger_hub.fire(TriggerTiming.Timing.ON_TURN_END, {"battle": self, "turn": turn_number})
	var cleanup: Dictionary = piles.end_turn_cleanup()
	for exhausted: CardInstance in cleanup["exhausted"]:
		card_exhausted.emit(exhausted)
		trigger_hub.fire(TriggerTiming.Timing.ON_CARD_EXHAUSTED, {"battle": self, "card": exhausted})
	if not cleanup["discarded"].is_empty() or not cleanup["exhausted"].is_empty():
		piles_changed.emit()
	_tick_statuses(player, false)
	turn_ended.emit(true, turn_number)
	if _check_battle_end():
		return
	_run_enemy_turn()


# ── 내부 진행 ────────────────────────────────────────────────

func _begin_player_turn() -> void:
	turn_number += 1
	_set_state(State.PLAYER_TURN)
	player.reset_block()
	player.energy = config.base_energy
	energy_changed.emit(player.energy)
	_tick_statuses(player, true)  # 턴 시작 지속 피해(맹독 등) 처리
	if _check_battle_end():
		return
	trigger_hub.fire(TriggerTiming.Timing.ON_TURN_START, {"battle": self, "turn": turn_number})
	draw_cards(config.draw_per_turn)
	turn_started.emit(true, turn_number)


func _run_enemy_turn() -> void:
	_set_state(State.ENEMY_TURN)
	turn_started.emit(false, turn_number)
	for enemy: EnemyInstance in enemies:
		if enemy.is_dead():
			continue
		enemy.reset_block()
		_tick_statuses(enemy, true)
		if _check_battle_end():
			return
		if enemy.is_dead() or enemy.intent == null:
			continue
		var ctx := _make_ctx(enemy, [player as Combatant], enemy.intent)
		resolver.execute_effects(enemy.intent.effects, ctx)
		enemy.record_move(enemy.intent.id)
		if _check_battle_end():
			return
		_tick_statuses(enemy, false)
	turn_ended.emit(false, turn_number)
	_select_all_intents()
	_begin_player_turn()


## 소유자 턴 경계의 상태이상 처리: 틱 효과 실행 → 감소형 스택 감소.
func _tick_statuses(owner: Combatant, is_turn_start: bool) -> void:
	for status: StatusInstance in owner.statuses.duplicate():
		var effects: Array[EffectData] = status.data.turn_start_effects if is_turn_start else status.data.turn_end_effects
		if not effects.is_empty():
			var ctx := _make_ctx(owner, [owner], status)
			resolver.execute_effects(effects, ctx)
	var decay_type: StatusData.Decay = StatusData.Decay.TURN_START_DECREASE if is_turn_start else StatusData.Decay.TURN_END_DECREASE
	for removed_id: StringName in owner.decay_statuses(decay_type):
		status_removed.emit(owner, removed_id)


func _select_all_intents() -> void:
	for enemy: EnemyInstance in enemies:
		if enemy.is_dead():
			continue
		var selector: IntentSelector = _selectors[enemy]
		enemy.intent = selector.select_move(enemy, self)
		enemy_intent_updated.emit(enemy)


func _apply_card_statuses(card: CardInstance, targets: Array[Combatant]) -> void:
	for app: StatusApplication in card.data.status_effects:
		var status_data: StatusData = get_status_data(app.status_id)
		if status_data == null:
			push_warning("BattleEngine: 미정의 상태이상 %s (%s)" % [app.status_id, card.data.id])
			continue
		var receivers: Array[Combatant] = [player as Combatant] if app.apply_target == StatusApplication.ApplyTarget.SELF else targets
		for receiver: Combatant in receivers:
			if receiver.is_dead():
				continue
			receiver.apply_status(status_data, app.stacks)
			status_applied.emit(receiver, status_data.id, app.stacks)


# ── 효과 실행기가 쓰는 공개 API ──────────────────────────────

func alive_enemies() -> Array[Combatant]:
	var result: Array[Combatant] = []
	for enemy: EnemyInstance in enemies:
		if not enemy.is_dead():
			result.append(enemy)
	return result


func draw_cards(n: int) -> Array[CardInstance]:
	var drawn: Array[CardInstance] = piles.draw(n, config.max_hand_size)
	if piles.shuffled_this_draw:
		shuffled.emit()
		trigger_hub.fire(TriggerTiming.Timing.ON_SHUFFLE, {"battle": self})
	if not drawn.is_empty():
		cards_drawn.emit(drawn)
		for card: CardInstance in drawn:
			trigger_hub.fire(TriggerTiming.Timing.ON_CARD_DRAWN, {"battle": self, "card": card})
	piles_changed.emit()
	return drawn


func gain_energy(n: int) -> void:
	player.energy += maxi(0, n)
	energy_changed.emit(player.energy)


## 피해 계산: DamageCalculator 파이프라인 (힘/약화/취약 + 유물 보정 체인).
## 유물 보정은 플레이어가 공격자일 때만 적용한다 (적 피해에 새어들지 않도록).
func calculate_damage(attacker: Combatant, target: Combatant, base_damage: int) -> int:
	var mods: Array[Dictionary] = relic_modifiers if attacker == player else ([] as Array[Dictionary])
	return DamageCalculator.attack_damage(attacker, target, base_damage, mods)


## 방어 획득 계산: 민첩/쇠약 + 유물 보정 체인 (플레이어 방어에만 유물 보정).
func calculate_block(target: Combatant, base_block: int) -> int:
	var mods: Array[Dictionary] = relic_modifiers if target == player else ([] as Array[Dictionary])
	return DamageCalculator.block_gain(target, base_block, mods)


## 적 의도의 예상 피해 — 실제 피해와 동일한 파이프라인으로 계산 (UI 표시용, 8단계).
## 약화가 걸리면 표시 수치도 함께 줄어든다.
func get_intent_preview(enemy: EnemyInstance) -> int:
	if enemy.intent == null:
		return 0
	var total: int = 0
	for effect: EffectData in enemy.intent.effects:
		match effect.effect_type:
			EffectData.EffectType.DEAL_DAMAGE, EffectData.EffectType.DEAL_DAMAGE_ALL:
				total += calculate_damage(enemy, player, effect.amount)
	return total


func get_status_data(status_id: StringName) -> StatusData:
	return _status_db.get(status_id, null)


func get_card_data(card_id: StringName) -> CardData:
	return _card_db.get(card_id, null)


## 변환용 무작위 카드 — 강화판 제외 풀에서 추첨
func random_pool_card(p_rng: RNGService) -> CardData:
	var pool: Array = []
	for id: StringName in _card_db:
		var card: CardData = _card_db[id]
		if not card.is_upgrade_variant:
			pool.append(card)
	return p_rng.pick(RNGService.STREAM_BATTLE, pool)


## 손패의 카드를 소멸 더미로 (효과에 의한 소멸)
func exhaust_card(card: CardInstance) -> bool:
	if not piles.exhaust_from_hand(card):
		return false
	card_exhausted.emit(card)
	trigger_hub.fire(TriggerTiming.Timing.ON_CARD_EXHAUSTED, {"battle": self, "card": card})
	piles_changed.emit()
	return true


## 손패의 카드를 버림 더미로 (효과에 의한 버림)
func discard_card(card: CardInstance) -> bool:
	if not piles.discard_from_hand(card):
		return false
	piles_changed.emit()
	return true


## 생성 카드 투입 (임시 카드/복제). destination: "hand" | "discard" | "draw"
func add_card(card: CardInstance, destination: String = "hand") -> void:
	match destination:
		"hand":
			if piles.hand.size() >= config.max_hand_size:
				piles.discard_pile.append(card)  # 손패 초과분은 버림
			else:
				piles.hand.append(card)
		"discard":
			piles.discard_pile.append(card)
		"draw":
			piles.draw_pile.append(card)
		_:
			push_warning("BattleEngine.add_card: 알 수 없는 목적지 %s" % destination)
			piles.discard_pile.append(card)
	piles_changed.emit()


func notify_piles_changed() -> void:
	piles_changed.emit()


func on_damage_applied(attacker: Combatant, target: Combatant, result: Dictionary) -> void:
	damage_dealt.emit(attacker, target, result["blocked"], result["hp_lost"])
	hp_changed.emit(target)
	if attacker != null:
		trigger_hub.fire(TriggerTiming.Timing.AFTER_DAMAGE_DEALT,
			{"battle": self, "attacker": attacker, "target": target, "result": result})
	if target == player:
		trigger_hub.fire(TriggerTiming.Timing.AFTER_DAMAGE_TAKEN,
			{"battle": self, "attacker": attacker, "target": target, "result": result})
	if target.is_dead() and target is EnemyInstance:
		enemy_killed.emit(target as EnemyInstance)
		trigger_hub.fire(TriggerTiming.Timing.ON_ENEMY_KILLED, {"battle": self, "enemy": target})


func on_block_gained(target: Combatant, amount: int) -> void:
	block_gained.emit(target, amount)


func on_status_applied(target: Combatant, status_id: StringName, stacks: int) -> void:
	status_applied.emit(target, status_id, stacks)


func on_status_removed(target: Combatant, status_id: StringName) -> void:
	status_removed.emit(target, status_id)


func on_hp_changed(target: Combatant) -> void:
	hp_changed.emit(target)


# ── 승패 판정 ────────────────────────────────────────────────

## 종료됐으면 true. 승리: 모든 적 사망 / 패배: 플레이어 사망.
func _check_battle_end() -> bool:
	if state == State.WON or state == State.LOST:
		return true
	if player.is_dead():
		_set_state(State.LOST)
		battle_lost.emit()
		return true
	if alive_enemies().is_empty():
		_end_with_victory()
		return true
	return false


func _end_with_victory() -> void:
	player.clear_battle_statuses()
	_set_state(State.WON)
	trigger_hub.fire(TriggerTiming.Timing.ON_BATTLE_WON, {"battle": self})
	battle_won.emit()


## 컨텍스트 생성 헬퍼 — run_state 를 일괄 주입
func _make_ctx(user: Combatant, targets: Array[Combatant], source: Variant) -> EffectContext:
	var ctx := EffectContext.new(self, user, targets, rng)
	ctx.source = source
	ctx.run_state = run_state
	return ctx


func _set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	state_changed.emit(state)


# ── 디버그 도구 (DebugPanel 전용) ────────────────────────────

func debug_set_enemy_hp(enemy: EnemyInstance, hp: int) -> void:
	enemy.hp = clampi(hp, 0, enemy.max_hp)
	hp_changed.emit(enemy)
	if enemy.is_dead():
		_check_battle_end()


## 모든 적을 즉사시켜 즉시 승리 처리.
func debug_win() -> void:
	if state != State.PLAYER_TURN and state != State.ENEMY_TURN:
		return
	for enemy: EnemyInstance in enemies:
		if not enemy.is_dead():
			enemy.hp = 0
			hp_changed.emit(enemy)
			enemy_killed.emit(enemy)
	_check_battle_end()


func debug_set_energy(n: int) -> void:
	player.energy = maxi(0, n)
	energy_changed.emit(player.energy)


func debug_heal_full() -> void:
	player.hp = player.max_hp
	hp_changed.emit(player)
