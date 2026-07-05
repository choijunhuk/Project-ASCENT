extends SceneTree
## 자체 경량 테스트 러너.
## 실행: godot --headless --path . --script res://tests/test_runner.gd
## tests/unit/ 의 test_*.gd 를 전부 실행하고, 실패가 있으면 종료 코드 1.

const TEST_DIR: String = "res://tests/unit"


func _initialize() -> void:
	var exit_code: int = _run()
	quit(exit_code)


func _run() -> int:
	var script_paths: PackedStringArray = _discover_tests()
	if script_paths.is_empty():
		print("테스트 없음: %s" % TEST_DIR)
		return 1

	var total_tests: int = 0
	var total_asserts: int = 0
	var all_failures: PackedStringArray = []

	print("=== Project ASCENT 테스트 러너 ===")
	for path: String in script_paths:
		var script: GDScript = load(path)
		if script == null:
			all_failures.append("[%s] 스크립트 로드 실패" % path)
			continue
		var case: Object = script.new()
		if not case.has_method("run_all"):
			all_failures.append("[%s] AscentTestCase 상속 아님" % path)
			continue
		var result: Dictionary = case.call("run_all")
		total_tests += int(result["tests"])
		total_asserts += int(result["asserts"])
		var failures: PackedStringArray = result["failures"]
		var status: String = "OK" if failures.is_empty() else "FAIL"
		print("%-55s %s (테스트 %d / 검증 %d)" % [path.get_file(), status, int(result["tests"]), int(result["asserts"])])
		for failure: String in failures:
			all_failures.append("%s :: %s" % [path.get_file(), failure])

	print("---")
	if all_failures.is_empty():
		print("전체 통과: 테스트 %d개, 검증 %d개" % [total_tests, total_asserts])
		return 0
	print("실패 %d건 / 테스트 %d개, 검증 %d개" % [all_failures.size(), total_tests, total_asserts])
	for failure: String in all_failures:
		printerr("  ✗ " + failure)
	return 1


func _discover_tests() -> PackedStringArray:
	var paths: PackedStringArray = []
	var dir: DirAccess = DirAccess.open(TEST_DIR)
	if dir == null:
		return paths
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			var base: String = file_name.trim_suffix(".remap")
			if base.begins_with("test_") and base.ends_with(".gd"):
				paths.append(TEST_DIR.path_join(base))
		file_name = dir.get_next()
	dir.list_dir_end()
	paths.sort()
	return paths
