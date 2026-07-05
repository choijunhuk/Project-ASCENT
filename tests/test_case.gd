class_name AscentTestCase
extends RefCounted
## 테스트 베이스 클래스 — assert 헬퍼와 실패 수집.
## 규약: tests/unit/ 아래 test_*.gd 가 이 클래스를 상속하고,
## `test_` 로 시작하는 인자 없는 메서드가 각각 1개의 테스트가 된다.

var failures: PackedStringArray = []
var assert_count: int = 0
var _current_test: String = ""


func _record(passed: bool, message: String) -> void:
	assert_count += 1
	if not passed:
		failures.append("[%s] %s" % [_current_test, message])


func fail_test(message: String) -> void:
	_record(false, message)


func assert_true(condition: bool, message: String = "assert_true 실패") -> void:
	_record(condition, message)


func assert_false(condition: bool, message: String = "assert_false 실패") -> void:
	_record(not condition, message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	var passed: bool = is_same(actual, expected) or actual == expected
	_record(passed, "%s — 기대: %s, 실제: %s" % [message if message else "assert_eq 실패", expected, actual])


func assert_ne(actual: Variant, not_expected: Variant, message: String = "") -> void:
	var passed: bool = not (is_same(actual, not_expected) or actual == not_expected)
	_record(passed, "%s — 달라야 함: %s" % [message if message else "assert_ne 실패", not_expected])


func assert_null(value: Variant, message: String = "assert_null 실패") -> void:
	_record(value == null, message)


func assert_not_null(value: Variant, message: String = "assert_not_null 실패") -> void:
	_record(value != null, message)


func assert_gt(a: Variant, b: Variant, message: String = "") -> void:
	_record(a > b, "%s — %s > %s 여야 함" % [message if message else "assert_gt 실패", a, b])


func assert_between(value: Variant, low: Variant, high: Variant, message: String = "") -> void:
	_record(value >= low and value <= high,
		"%s — %s 는 [%s, %s] 범위여야 함" % [message if message else "assert_between 실패", value, low, high])


## 러너가 호출: 이 케이스의 모든 test_* 메서드를 실행하고 (통과 수, 전체 수)를 반환.
func run_all() -> Dictionary:
	var test_names: Array[String] = []
	for method: Dictionary in get_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_") and method["args"].is_empty():
			test_names.append(method_name)
	test_names.sort()
	for test_name: String in test_names:
		_current_test = test_name
		if has_method("before_each"):
			call("before_each")
		call(test_name)
	return {"tests": test_names.size(), "asserts": assert_count, "failures": failures}
