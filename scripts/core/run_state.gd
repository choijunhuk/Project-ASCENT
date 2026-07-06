class_name RunState
extends RefCounted
## RunState — 한 번의 런에서 누적되는 모든 상태의 단일 진실 공급원.
## 순수 데이터 + 규칙 메서드. EventBus/씬에 의존하지 않는다 (시그널 발신은 RunManager 몫).

signal hp_changed(current: int, max_hp: int, delta: int)
signal gold_changed(current: int, delta: int)
signal deck_changed()

var run_seed: int = 0
var character_id: StringName = &""
var rng: RNGService

var max_hp: int = 1
var current_hp: int = 1
var gold: int = 0

## 덱: CardInstance 배열 (3단계에서 타입 확정, 지금은 duck-typed)
var deck: Array = []
## 유물: RelicInstance 배열 (13단계)
var relics: Array = []

var act: int = 1
var current_node_id: int = -1
var visited_node_ids: Array[int] = []
## 맵 구조 (11단계에서 채움)
var map_data: Variant = null

## 이벤트/진행 로그: [{type, ...}] — 결과 화면 통계와 once_per_run 판정에 사용
var event_log: Array[Dictionary] = []
## 자유 플래그 (카드 제거 서비스 사용 횟수 등 런 누적치)
var flags: Dictionary = {}

var turn_count_total: int = 0
var battles_won: int = 0


func _init(p_character_id: StringName = &"", p_max_hp: int = 1, p_gold: int = 0, p_seed: int = 0) -> void:
	character_id = p_character_id
	max_hp = maxi(1, p_max_hp)
	current_hp = max_hp
	gold = maxi(0, p_gold)
	rng = RNGService.new(p_seed)
	run_seed = rng.run_seed


func is_dead() -> bool:
	return current_hp <= 0


## 방어도 등을 이미 통과한 "실제 체력 피해". 실제 잃은 체력을 반환.
func take_damage(amount: int) -> int:
	if amount <= 0:
		return 0
	var before: int = current_hp
	current_hp = maxi(0, current_hp - amount)
	var delta: int = current_hp - before
	if delta != 0:
		hp_changed.emit(current_hp, max_hp, delta)
	return -delta


## 회복. 실제 회복량을 반환 (최대 체력 초과 불가).
func heal(amount: int) -> int:
	if amount <= 0:
		return 0
	var before: int = current_hp
	current_hp = mini(max_hp, current_hp + amount)
	var delta: int = current_hp - before
	if delta != 0:
		hp_changed.emit(current_hp, max_hp, delta)
	return delta


## 최대 체력 증감. 감소 시 현재 체력도 함께 잘린다 (최소 1).
func change_max_hp(amount: int) -> void:
	max_hp = maxi(1, max_hp + amount)
	var before: int = current_hp
	current_hp = clampi(current_hp + maxi(0, amount), 1, max_hp)
	var delta: int = current_hp - before
	hp_changed.emit(current_hp, max_hp, delta)


func gain_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	gold_changed.emit(gold, amount)


## 골드 지불 시도. 부족하면 false를 반환하고 아무 것도 바꾸지 않는다.
func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold, -amount)
	return true


func add_card(card: RefCounted) -> void:
	deck.append(card)
	deck_changed.emit()


## 덱에서 카드 1장 제거. 없으면 false.
func remove_card(card: RefCounted) -> bool:
	var idx: int = deck.find(card)
	if idx < 0:
		return false
	deck.remove_at(idx)
	deck_changed.emit()
	return true


func visit_node(node_id: int) -> void:
	current_node_id = node_id
	visited_node_ids.append(node_id)


## 현재 맵(map_data: GameMap)에서 지금 선택 가능한 노드 id 목록.
func selectable_nodes() -> Array[int]:
	if map_data == null:
		return []
	return (map_data as GameMap).selectable_from(current_node_id)


func log_event(entry: Dictionary) -> void:
	event_log.append(entry)
