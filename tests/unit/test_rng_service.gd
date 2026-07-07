extends AscentTestCase
## RNGService — 시드 재현성, 스트림 분리, 유틸, 상태 저장/복원.


func test_same_seed_same_sequence() -> void:
	var a := RNGService.new(12345)
	var b := RNGService.new(12345)
	for i in 20:
		assert_eq(
			a.randi_range(RNGService.STREAM_BATTLE, 0, 999),
			b.randi_range(RNGService.STREAM_BATTLE, 0, 999),
			"같은 시드는 같은 수열이어야 함 (i=%d)" % i)


func test_different_seed_different_sequence() -> void:
	var a := RNGService.new(1)
	var b := RNGService.new(2)
	var same_count: int = 0
	for i in 20:
		if a.randi_range(RNGService.STREAM_MAP, 0, 99999) == b.randi_range(RNGService.STREAM_MAP, 0, 99999):
			same_count += 1
	assert_true(same_count < 20, "다른 시드가 완전히 같은 수열을 냄")


func test_streams_are_independent() -> void:
	# 스트림 A를 소비해도 스트림 B의 수열은 변하지 않아야 한다.
	var a := RNGService.new(777)
	var b := RNGService.new(777)
	for i in 50:
		a.randi_range(RNGService.STREAM_MAP, 0, 100)  # a의 map 스트림만 소비
	for i in 10:
		assert_eq(
			a.randi_range(RNGService.STREAM_EVENTS, 0, 999),
			b.randi_range(RNGService.STREAM_EVENTS, 0, 999),
			"map 소비가 events 스트림에 영향을 줌 (i=%d)" % i)


func test_stable_hash_has_fixed_value() -> void:
	assert_eq(RNGService.stable_hash("123::map"), 949289087, "안정 해시 기준값")
	assert_eq(RNGService.derive_stream_seed(123, RNGService.STREAM_MAP), 949289087, "스트림 시드 안정 파생")
	assert_eq(MapGenerator.derive_map_seed(123456, 1), 1974147915, "맵 시드 안정 파생")


func test_zero_seed_gets_randomized() -> void:
	var a := RNGService.new(0)
	assert_ne(a.run_seed, 0, "시드 0은 무작위 시드로 대체되어야 함")


func test_shuffle_is_permutation_and_deterministic() -> void:
	var arr_a: Array = range(30)
	var arr_b: Array = range(30)
	RNGService.new(42).shuffle(RNGService.STREAM_BATTLE, arr_a)
	RNGService.new(42).shuffle(RNGService.STREAM_BATTLE, arr_b)
	assert_eq(arr_a, arr_b, "같은 시드 셔플은 같은 결과여야 함")
	var sorted: Array = arr_a.duplicate()
	sorted.sort()
	assert_eq(sorted, range(30), "셔플 결과는 원소 보존 순열이어야 함")


func test_weighted_pick() -> void:
	var rng := RNGService.new(9)
	var only_second: Array[float] = [0.0, 5.0, 0.0]
	for i in 20:
		assert_eq(rng.weighted_pick(RNGService.STREAM_SHOP, only_second), 1, "가중치 0 항목이 뽑힘")
	var all_zero: Array[float] = [0.0, 0.0]
	assert_eq(rng.weighted_pick(RNGService.STREAM_SHOP, all_zero), -1, "전부 0이면 -1")
	var mixed: Array[float] = [1.0, 2.0, 3.0]
	for i in 100:
		assert_between(rng.weighted_pick(RNGService.STREAM_SHOP, mixed), 0, 2, "인덱스 범위 밖")


func test_pick_and_chance() -> void:
	var rng := RNGService.new(5)
	assert_null(rng.pick(RNGService.STREAM_MISC, []), "빈 배열 pick은 null")
	var arr: Array = [&"a", &"b", &"c"]
	for i in 30:
		assert_true(arr.has(rng.pick(RNGService.STREAM_MISC, arr)), "pick 결과가 배열 밖")
	assert_true(rng.chance(RNGService.STREAM_MISC, 1.1), "확률 1 초과는 항상 true")
	assert_false(rng.chance(RNGService.STREAM_MISC, 0.0), "확률 0은 항상 false")


func test_state_roundtrip() -> void:
	var a := RNGService.new(2026)
	for i in 13:
		a.randi_range(RNGService.STREAM_CARD_REWARDS, 0, 1000)
	var saved: Dictionary = a.get_state()

	var b := RNGService.new(1)  # 다른 시드로 시작해도
	b.set_state(saved)          # 상태 복원 후에는
	for i in 10:
		assert_eq(
			a.randi_range(RNGService.STREAM_CARD_REWARDS, 0, 1000),
			b.randi_range(RNGService.STREAM_CARD_REWARDS, 0, 1000),
			"상태 복원 후 수열이 이어져야 함 (i=%d)" % i)
	assert_eq(b.run_seed, 2026, "run_seed도 복원되어야 함")
