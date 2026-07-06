class_name PileManager
extends RefCounted
## PileManager — 전투 중 카드 더미 4곳(뽑기/손패/버림/소멸)의 이동 규칙.
## 셔플은 반드시 주입된 RNGService 의 battle 스트림을 쓴다.

var draw_pile: Array[CardInstance] = []
var hand: Array[CardInstance] = []
var discard_pile: Array[CardInstance] = []
var exhaust_pile: Array[CardInstance] = []

var _rng: RNGService
## 버림 더미를 뽑기 더미로 되섞을 때마다 true 로 표시 (ON_SHUFFLE 훅용)
var shuffled_this_draw: bool = false


func _init(p_rng: RNGService) -> void:
	_rng = p_rng


## 전투 시작: 덱 전체를 뽑기 더미로 넣고 셔플.
func setup(deck: Array[CardInstance]) -> void:
	draw_pile.clear()
	hand.clear()
	discard_pile.clear()
	exhaust_pile.clear()
	for card: CardInstance in deck:
		draw_pile.append(card)
	_rng.shuffle(RNGService.STREAM_BATTLE, draw_pile)


## n 장 드로우해 손패에 추가. 실제로 뽑은 카드 배열 반환.
## 뽑기 더미가 비면 버림 더미를 셔플해 충당한다. 손패 상한 초과분은 버림 더미로.
func draw(n: int, max_hand_size: int) -> Array[CardInstance]:
	shuffled_this_draw = false
	var drawn: Array[CardInstance] = []
	for i in n:
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break  # 더 뽑을 카드가 없음
			_reshuffle_discard_into_draw()
		var card: CardInstance = draw_pile.pop_back()
		if hand.size() >= max_hand_size:
			discard_pile.append(card)  # 손패 초과분은 버림
		else:
			hand.append(card)
			drawn.append(card)
	return drawn


func _reshuffle_discard_into_draw() -> void:
	for card: CardInstance in discard_pile:
		draw_pile.append(card)
	discard_pile.clear()
	_rng.shuffle(RNGService.STREAM_BATTLE, draw_pile)
	shuffled_this_draw = true


func discard_from_hand(card: CardInstance) -> bool:
	var idx: int = hand.find(card)
	if idx < 0:
		return false
	hand.remove_at(idx)
	discard_pile.append(card)
	return true


func exhaust_from_hand(card: CardInstance) -> bool:
	var idx: int = hand.find(card)
	if idx < 0:
		return false
	hand.remove_at(idx)
	exhaust_pile.append(card)
	return true


## 턴 종료: retain 아닌 카드 버림, ethereal 카드 소멸.
## {"discarded": [...], "exhausted": [...]} 반환.
func end_turn_cleanup() -> Dictionary:
	var discarded: Array[CardInstance] = []
	var exhausted: Array[CardInstance] = []
	for i in range(hand.size() - 1, -1, -1):
		var card: CardInstance = hand[i]
		if card.data.retain:
			continue
		hand.remove_at(i)
		if card.data.ethereal:
			exhaust_pile.append(card)
			exhausted.append(card)
		else:
			discard_pile.append(card)
			discarded.append(card)
	return {"discarded": discarded, "exhausted": exhausted}


func counts() -> Dictionary:
	return {
		"draw": draw_pile.size(),
		"hand": hand.size(),
		"discard": discard_pile.size(),
		"exhaust": exhaust_pile.size(),
	}
