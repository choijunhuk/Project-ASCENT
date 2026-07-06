extends Node
## EventBus — 전역 시그널 허브.
## 시스템 간 직접 참조 대신 이 허브의 시그널을 구독/발신해 결합도를 낮춘다.
## 규칙: 순수 로직 클래스(BattleEngine 등)는 EventBus에 "발신"만 하고 구독하지 않는다.
## UI는 구독만 하고 게임 상태를 직접 바꾸지 않는다.

# ── 앱/화면 흐름 ──────────────────────────────────────────────
signal screen_changed(screen_id: StringName)

# ── 런 수명 주기 ──────────────────────────────────────────────
signal run_started(character_id: StringName, run_seed: int)
signal run_ended(victory: bool)
## 런 종료 후 새로 획득한 업적 id 목록
signal achievements_earned(ids: Array)
signal gold_changed(current: int, delta: int)
signal player_hp_changed(current: int, max_hp: int, delta: int)
signal deck_changed()
signal relic_added(relic_id: StringName)
signal map_node_selected(node_id: int)
signal map_updated()

# ── 전투 수명 주기 ────────────────────────────────────────────
signal battle_started(encounter_id: StringName)
signal battle_won()
signal battle_lost()
signal turn_started(is_player_turn: bool, turn_number: int)
signal turn_ended(is_player_turn: bool, turn_number: int)

# ── 전투 중 상세 ─────────────────────────────────────────────
signal card_drawn(card: RefCounted)
signal card_played(card: RefCounted)
signal card_discarded(card: RefCounted)
signal card_exhausted(card: RefCounted)
signal piles_updated(draw_count: int, discard_count: int, exhaust_count: int)
signal hand_updated()
signal energy_changed(current: int, max_energy: int)
signal damage_dealt(source: RefCounted, target: RefCounted, amount: int)
signal block_gained(target: RefCounted, amount: int)
signal status_applied(target: RefCounted, status_id: StringName, stacks: int)
signal status_removed(target: RefCounted, status_id: StringName)
signal enemy_intent_updated(enemy: RefCounted)
signal enemy_killed(enemy: RefCounted)
signal relic_triggered(relic_id: StringName)

# ── 보상/상점/이벤트/휴식 ─────────────────────────────────────
signal reward_claimed(reward_type: StringName)
signal shop_purchase(item_id: StringName, price: int)
signal event_choice_made(event_id: StringName, choice_index: int)
signal rest_action_taken(action_id: StringName)

# ── 저장 ─────────────────────────────────────────────────────
signal save_completed()
signal load_completed()
