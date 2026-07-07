class_name RunState
extends RefCounted
## RunState — 한 번의 런에서 누적되는 모든 상태의 단일 진실 공급원.
## 순수 데이터 + 규칙 메서드. EventBus/씬에 의존하지 않는다 (시그널 발신은 RunManager 몫).

signal hp_changed(current: int, max_hp: int, delta: int)
signal gold_changed(current: int, delta: int)
signal deck_changed()

## 탑의 마지막 층. 이 층의 보스를 처치하면 런 승리.
const FINAL_ACT: int = 4
## 동시에 소지 가능한 물약 슬롯 수.
const MAX_POTIONS: int = 3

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
## 물약 인벤토리: PotionData id 배열 (최대 MAX_POTIONS 슬롯)
var potions: Array[StringName] = []

var act: int = 1
## 승천(난이도) 레벨. 0 = 표준. 런 내내 고정, 저장에 포함.
var ascension: int = 0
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
	if not visited_node_ids.has(node_id):
		visited_node_ids.append(node_id)


## 현재 맵(map_data: GameMap)에서 지금 선택 가능한 노드 id 목록.
func selectable_nodes() -> Array[int]:
	if map_data == null:
		return []
	return (map_data as GameMap).selectable_from(current_node_id)


## 현재 층이 마지막 층인지 (여기서 보스 처치 시 런 승리).
func is_final_act() -> bool:
	return act >= FINAL_ACT


## 현재 맵의 보스 노드를 이미 방문했는지 = 이 층을 클리어했는지.
func is_act_cleared() -> bool:
	if map_data == null:
		return false
	var map := map_data as GameMap
	for id: int in map.nodes:
		var node: MapNode = map.get_node(id)
		if node.type == &"boss" and visited_node_ids.has(id):
			return true
	return false


## 다음 층으로 진입. 층을 올리고 맵/노드 진행 상태를 초기화한다.
## (맵은 (run_seed, act) 로 재생성되므로 map_data 만 비우면 된다.)
func advance_act() -> void:
	act += 1
	map_data = null
	current_node_id = -1
	visited_node_ids.clear()


## 물약 슬롯이 가득 찼는지.
func potions_full() -> bool:
	return potions.size() >= MAX_POTIONS


## 물약 획득. 슬롯이 차 있으면 false.
func add_potion(potion_id: StringName) -> bool:
	if potions_full():
		return false
	potions.append(potion_id)
	return true


## 물약 1개 사용/제거(첫 일치 항목). 제거 성공 시 true.
func remove_potion(potion_id: StringName) -> bool:
	var idx: int = potions.find(potion_id)
	if idx < 0:
		return false
	potions.remove_at(idx)
	return true


func log_event(entry: Dictionary) -> void:
	event_log.append(entry)


# ── 저장/복원 ────────────────────────────────────────────────
## 맵은 (run_seed, act) 로 재생성 가능하므로 저장하지 않는다 (SaveManager 가 로드 시 재생성).
## 모든 콘텐츠는 id 로 저장하고 로드 시 Database 로 재해석한다 (수치를 굽지 않음).

func to_save_dict() -> Dictionary:
	var deck_data: Array = []
	for card: Variant in deck:
		deck_data.append((card as CardInstance).to_save_dict())
	var relic_data: Array = []
	for relic: Variant in relics:
		relic_data.append((relic as RelicInstance).to_save_dict())
	return {
		"run_seed": str(run_seed),
		"character_id": String(character_id),
		"max_hp": max_hp,
		"current_hp": current_hp,
		"gold": gold,
		"act": act,
		"ascension": ascension,
		"potions": _potions_as_strings(),
		"current_node_id": current_node_id,
		"visited_node_ids": visited_node_ids.duplicate(),
		"deck": deck_data,
		"relics": relic_data,
		"event_log": event_log.duplicate(true),
		"flags": _json_safe_flags(),
		"rng": rng.get_save_state(),
	}


## JSON 직렬화 불가능한 flags 항목(상점 재고 등 Resource 참조)을 제외한다.
func _potions_as_strings() -> Array:
	var out: Array = []
	for pid: StringName in potions:
		out.append(String(pid))
	return out


func _json_safe_flags() -> Dictionary:
	var safe: Dictionary = {}
	for key: String in flags:
		if _is_json_safe(flags[key]):
			safe[key] = flags[key]
	return safe


static func _is_json_safe(value: Variant) -> bool:
	match typeof(value):
		TYPE_INT, TYPE_FLOAT, TYPE_BOOL, TYPE_STRING, TYPE_STRING_NAME:
			return true
		TYPE_ARRAY:
			for item: Variant in value:
				if not _is_json_safe(item):
					return false
			return true
		TYPE_DICTIONARY:
			for k: Variant in value:
				if not _is_json_safe(value[k]):
					return false
			return true
		_:
			return false
