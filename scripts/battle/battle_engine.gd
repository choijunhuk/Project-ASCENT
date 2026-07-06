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

var _status_db: Dictionary = {}   # StringName -> StatusData
var _selectors: Dictionary = {}   # EnemyInstance -> IntentSelector


func _init(p_config: BattleConfig, p_rng: RNGService, p_resolver: EffectResolver = null) -> void:
	config = p_config
	rng = p_rng
	resolver = p_resolver if p_resolver != null else EffectResolver.new()
	piles = PileManager.new(rng)


## 전투 구성. status_db 는 id → StatusData (Database 의존을 피하기 위한 주입).
func setup(p_player: PlayerCombatant, p_enemies: Array[EnemyInstance], deck: Array[CardInstance], status_db: Dictionary = {}) -> void:
	assert(p_enemies.size() >= 1 and p_enemies.size() <= config.max_enemies,
		"적은 1~%d기" % config.max_enemies)
	player = p_player
	enemies = p_enemies
	_status_db = status_db
	piles.setup(deck)
	_selectors.clear()
	for enemy: EnemyInstance in enemies:
		_selectors[enemy] = IntentSelector.make_for(enemy.data.ai_pattern)


func start_battle() -> void:
	assert(state == State.IDLE, "start_battle 은 IDLE 에서만")
	turn_number = 0
	_select_all_intents()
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
	var ctx := EffectContext.new(self, player, targets, rng)
	ctx.card = card
	ctx.source = card
	resolver.execute_effects(card.data.effects, ctx)
	_apply_card_statuses(card, targets)

	# 사용한 카드 이동: exhaust 속성이면 소멸 더미로
	if card.data.exhaust:
		piles.exhaust_from_hand(card)
	else:
		piles.discard_from_hand(card)
	card_played.emit(card)
	piles_changed.emit()
	_check_battle_end()
	return true


func end_player_turn() -> void:
	if state != State.PLAYER_TURN:
		return
	var cleanup: Dictionary = piles.end_turn_cleanup()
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
		var ctx := EffectContext.new(self, enemy, [player as Combatant], rng)
		ctx.source = enemy.intent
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
		if effects.is_empty():
			continue
		var ctx := EffectContext.new(self, owner, [owner], rng)
		ctx.source = status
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
	if not drawn.is_empty():
		cards_drawn.emit(drawn)
	piles_changed.emit()
	return drawn


func gain_energy(n: int) -> void:
	player.energy += maxi(0, n)
	energy_changed.emit(player.energy)


## 피해 계산 진입점. 5단계는 기본 피해 그대로 —
## TODO(6단계): DamageCalculator 파이프라인(힘/약화/취약/유물 보정)으로 교체
func calculate_damage(_attacker: Combatant, _target: Combatant, base_damage: int) -> int:
	return base_damage


## 방어 획득 계산 진입점. TODO(6단계): 민첩/쇠약 보정
func calculate_block(_target: Combatant, base_block: int) -> int:
	return base_block


func get_status_data(status_id: StringName) -> StatusData:
	return _status_db.get(status_id, null)


func on_damage_applied(attacker: Combatant, target: Combatant, result: Dictionary) -> void:
	damage_dealt.emit(attacker, target, result["blocked"], result["hp_lost"])
	hp_changed.emit(target)
	if target.is_dead() and target is EnemyInstance:
		enemy_killed.emit(target as EnemyInstance)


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
	battle_won.emit()


func _set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	state_changed.emit(state)
