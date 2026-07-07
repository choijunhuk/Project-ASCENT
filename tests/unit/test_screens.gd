extends AscentTestCase
## 1단계 DoD: 화면 레지스트리의 모든 씬이 존재하고 인스턴스화 가능해야 한다.
## (씬 트리에 추가하지 않고 인스턴스화만 검증 — _ready의 autoload 접근은 통합 데모에서 확인)


func test_all_screens_exist_and_instantiate() -> void:
	assert_gt(Screens.SCENE_PATHS.size(), 0, "화면 레지스트리가 비어 있음")
	for screen_id: StringName in Screens.SCENE_PATHS:
		var path: String = Screens.SCENE_PATHS[screen_id]
		assert_true(ResourceLoader.exists(path), "씬 파일 없음: %s (%s)" % [path, screen_id])
		var packed: PackedScene = load(path)
		assert_not_null(packed, "씬 로드 실패: %s" % path)
		if packed == null:
			continue
		var instance: Node = packed.instantiate()
		assert_not_null(instance, "인스턴스화 실패: %s" % path)
		if instance != null:
			assert_true(instance is Control, "화면 루트는 Control이어야 함: %s" % path)
			instance.free()


func test_main_scene_exists() -> void:
	assert_true(ResourceLoader.exists("res://scenes/main/Main.tscn"), "Main.tscn 없음")
	var packed: PackedScene = load("res://scenes/main/Main.tscn")
	var instance: Node = packed.instantiate()
	assert_not_null(instance.get_node_or_null("ScreenContainer"), "Main에 ScreenContainer 없음")
	instance.free()


func test_result_screen_is_real_summary_screen() -> void:
	var packed: PackedScene = load(Screens.SCENE_PATHS[Screens.RESULT])
	var instance: Node = packed.instantiate()
	assert_true(instance.has_method("setup"), "결과 화면 setup 필요")
	assert_eq(instance.get_script().resource_path, "res://scripts/ui/result_screen.gd", "placeholder 금지")
	instance.free()


## 1단계 DoD 통합 검증: 실제 SceneLoader autoload로 전 화면을 순회 장착.
func test_scene_loader_switches_all_screens() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var scene_loader: Node = tree.root.get_node_or_null("SceneLoader")
	assert_not_null(scene_loader, "SceneLoader autoload 없음")
	if scene_loader == null:
		return
	var container := Control.new()
	tree.root.add_child(container)
	scene_loader.call("register_container", container)
	for screen_id: StringName in Screens.SCENE_PATHS:
		scene_loader.call("change_screen_instant", screen_id)
		assert_eq(scene_loader.get("current_screen_id"), screen_id,
			"전환 후 current_screen_id 불일치: %s" % screen_id)
		var mounted: Node = container.get_child(container.get_child_count() - 1)
		assert_eq(mounted.scene_file_path, Screens.SCENE_PATHS[screen_id],
			"장착된 씬 경로 불일치: %s" % screen_id)
	container.free()


func test_autoload_scripts_exist() -> void:
	var autoload_paths: PackedStringArray = [
		"res://autoload/event_bus.gd",
		"res://autoload/database.gd",
		"res://autoload/game_manager.gd",
		"res://autoload/run_manager.gd",
		"res://autoload/scene_loader.gd",
		"res://autoload/audio_manager.gd",
		"res://autoload/save_manager.gd",
	]
	for path: String in autoload_paths:
		assert_true(ResourceLoader.exists(path), "autoload 스크립트 없음: %s" % path)
		var script: GDScript = load(path)
		assert_not_null(script, "autoload 스크립트 로드 실패: %s" % path)
