extends AscentTestCase
## 시드 도전(일일/커스텀) 테스트 — 고정 시드가 런을 재현하는지.
## 캐릭터 선택 UI 는 씬 트리 의존이라, 그 아래 결정성 계약을 검증한다.

var _map_cfg: MapConfig


func before_each() -> void:
	if _map_cfg == null:
		var content := ContentIndex.new()
		content.load_dir(&"balance", "res://data/balance")
		_map_cfg = content.get_entry(&"balance", &"map_config") as MapConfig
		if _map_cfg == null:
			_map_cfg = MapConfig.new()


func _map_signature(seed: int, act: int) -> Array:
	var map := MapGenerator.generate(MapGenerator.derive_map_seed(seed, act), _map_cfg, act)
	var sig: Array = []
	for id: int in map.nodes:
		sig.append(String(map.get_node(id).type))
	return sig


func test_same_seed_reproduces_map() -> void:
	var a: Array = _map_signature(123456, 1)
	var b: Array = _map_signature(123456, 1)
	assert_eq(a, b, "같은 시드 → 동일 맵 구조")
	assert_gt(a.size(), 0, "맵에 노드 존재")


func test_different_seed_differs() -> void:
	var a: Array = _map_signature(111, 1)
	var b: Array = _map_signature(999999, 1)
	assert_ne(a, b, "다른 시드 → 다른 맵(사실상)")


func test_seed_reproduces_rng_stream() -> void:
	# 같은 시드의 RNGService 는 같은 난수열을 낸다 (전투/보상 재현의 기반).
	var r1 := RNGService.new(4242)
	var r2 := RNGService.new(4242)
	for i in range(20):
		assert_eq(
			r1.randi_range(RNGService.STREAM_BATTLE, 0, 1000),
			r2.randi_range(RNGService.STREAM_BATTLE, 0, 1000),
			"동일 시드 난수열 일치")


func test_zero_seed_is_randomized() -> void:
	# 0 은 "랜덤" 신호 — 실제 run_seed 는 0 이 아니어야 한다.
	var r := RNGService.new(0)
	assert_ne(r.run_seed, 0, "시드 0 입력 → 랜덤 시드로 대체")
