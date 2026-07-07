class_name RNGService
extends RefCounted
## RNGService — 런 시드에서 파생된 이름 있는 난수 스트림 관리.
## 같은 시드 → 같은 런이 재현되도록, 용도별 스트림(맵/카드보상/전투/이벤트/상점)을 분리한다.
## 프로젝트 내 모든 난수는 반드시 이 클래스를 통해서만 뽑는다 (randi() 직접 호출 금지).

const STREAM_MAP := &"map"
const STREAM_CARD_REWARDS := &"card_rewards"
const STREAM_BATTLE := &"battle"
const STREAM_EVENTS := &"events"
const STREAM_SHOP := &"shop"
const STREAM_MISC := &"misc"

const DEFAULT_STREAMS: Array[StringName] = [
	STREAM_MAP, STREAM_CARD_REWARDS, STREAM_BATTLE,
	STREAM_EVENTS, STREAM_SHOP, STREAM_MISC,
]

const STABLE_HASH_MOD: int = 2147483647

var run_seed: int
var _streams: Dictionary = {}  # StringName -> RandomNumberGenerator


func _init(p_run_seed: int = 0) -> void:
	run_seed = p_run_seed if p_run_seed != 0 else _make_random_seed()
	for stream_name: StringName in DEFAULT_STREAMS:
		_create_stream(stream_name)


## 시드 미지정 시작용. 재현성과 무관한 최초 시드 1개만 시스템 난수에서 얻는다.
static func _make_random_seed() -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var s: int = int(rng.randi()) << 32 | int(rng.randi())
	return s if s != 0 else 1


static func derive_stream_seed(base_seed: int, stream_name: StringName) -> int:
	return stable_hash(str(base_seed) + "::" + String(stream_name))


static func stable_hash(text: String) -> int:
	var h: int = 5381
	for i in text.length():
		h = int((h * 33 + text.unicode_at(i)) % STABLE_HASH_MOD)
	return h if h != 0 else 1


func _create_stream(stream_name: StringName) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = derive_stream_seed(run_seed, stream_name)
	_streams[stream_name] = rng
	return rng


func get_stream(stream_name: StringName) -> RandomNumberGenerator:
	if not _streams.has(stream_name):
		return _create_stream(stream_name)
	return _streams[stream_name]


# ── 편의 메서드 ──────────────────────────────────────────────

func randi_range(stream_name: StringName, from: int, to: int) -> int:
	return get_stream(stream_name).randi_range(from, to)


func randf(stream_name: StringName) -> float:
	return get_stream(stream_name).randf()


## 확률 판정: chance(0.0~1.0) 확률로 true.
func chance(stream_name: StringName, probability: float) -> bool:
	return get_stream(stream_name).randf() < probability


## Fisher–Yates 셔플 (제자리).
func shuffle(stream_name: StringName, arr: Array) -> void:
	var rng: RandomNumberGenerator = get_stream(stream_name)
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


## 배열에서 1개 균등 추첨. 빈 배열이면 null.
func pick(stream_name: StringName, arr: Array) -> Variant:
	if arr.is_empty():
		return null
	return arr[get_stream(stream_name).randi_range(0, arr.size() - 1)]


## 가중치 추첨 — weights[i]에 비례해 인덱스 i를 반환. 전부 0 이하면 -1.
func weighted_pick(stream_name: StringName, weights: Array[float]) -> int:
	var total: float = 0.0
	for w: float in weights:
		if w > 0.0:
			total += w
	if total <= 0.0:
		return -1
	var roll: float = get_stream(stream_name).randf() * total
	var acc: float = 0.0
	for i in weights.size():
		if weights[i] <= 0.0:
			continue
		acc += weights[i]
		if roll < acc:
			return i
	return weights.size() - 1


# ── 저장/복원 (세이브 라운드트립용) ───────────────────────────

func get_state() -> Dictionary:
	var state: Dictionary = {"run_seed": run_seed, "streams": {}}
	for stream_name: StringName in _streams:
		state["streams"][String(stream_name)] = _streams[stream_name].state
	return state


func set_state(state: Dictionary) -> void:
	run_seed = int(state.get("run_seed", run_seed))
	var streams: Dictionary = state.get("streams", {})
	for key: String in streams:
		var stream_name := StringName(key)
		if not _streams.has(stream_name):
			_create_stream(stream_name)
		_streams[stream_name].state = int(streams[key])


## JSON 저장용: 64비트 상태를 문자열로 인코딩해 double 정밀도 손실을 막는다.
func get_save_state() -> Dictionary:
	var streams: Dictionary = {}
	for stream_name: StringName in _streams:
		streams[String(stream_name)] = str(_streams[stream_name].state)
	return {"run_seed": str(run_seed), "streams": streams}


func set_save_state(state: Dictionary) -> void:
	run_seed = int(str(state.get("run_seed", run_seed)))
	var streams: Dictionary = state.get("streams", {})
	for key: String in streams:
		var stream_name := StringName(key)
		if not _streams.has(stream_name):
			_create_stream(stream_name)
		_streams[stream_name].state = int(str(streams[key]))
