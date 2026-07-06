extends Node
## SceneLoader — 화면 전환 + 페이드 + 씬 간 인자 전달.
## Main.tscn이 부팅 시 register_container()로 화면 장착 지점을 등록한다.
## 화면 씬 루트에 `setup(args: Dictionary)` 메서드가 있으면 장착 직후 호출된다.

const FADE_DURATION: float = 0.18

var current_screen_id: StringName = &""
var _container: Node = null
var _current_screen: Node = null
var _fade_rect: ColorRect = null
var _transitioning: bool = false


func register_container(container: Node) -> void:
	_container = container
	_ensure_fade_layer()


## 현재 장착된 화면 노드 (DebugPanel 등이 컨텍스트 파악에 사용).
func get_current_screen() -> Node:
	return _current_screen


func change_screen(screen_id: StringName, args: Dictionary = {}) -> void:
	if _transitioning:
		return
	if _container == null:
		push_error("SceneLoader: 컨테이너 미등록 상태에서 change_screen 호출")
		return
	if not Screens.SCENE_PATHS.has(screen_id):
		push_error("SceneLoader: 알 수 없는 화면 id: %s" % screen_id)
		return
	_transitioning = true
	await _fade(1.0)
	_mount_screen(screen_id, args)
	await _fade(0.0)
	_transitioning = false


## 페이드 없이 즉시 교체 (테스트/디버그용).
func change_screen_instant(screen_id: StringName, args: Dictionary = {}) -> void:
	if _container == null or not Screens.SCENE_PATHS.has(screen_id):
		push_error("SceneLoader: change_screen_instant 실패: %s" % screen_id)
		return
	_mount_screen(screen_id, args)


func _mount_screen(screen_id: StringName, args: Dictionary) -> void:
	if _current_screen != null:
		_current_screen.queue_free()
		_current_screen = null
	var packed: PackedScene = load(Screens.SCENE_PATHS[screen_id])
	var screen: Node = packed.instantiate()
	_container.add_child(screen)
	_current_screen = screen
	current_screen_id = screen_id
	if screen.has_method("setup"):
		screen.call("setup", args)
	EventBus.screen_changed.emit(screen_id)


func _ensure_fade_layer() -> void:
	if _fade_rect != null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color.BLACK
	_fade_rect.modulate.a = 0.0
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade_rect)


func _fade(target_alpha: float) -> void:
	if _fade_rect == null:
		return
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP if target_alpha > 0.0 else Control.MOUSE_FILTER_IGNORE
	var tween: Tween = create_tween()
	tween.tween_property(_fade_rect, "modulate:a", target_alpha, FADE_DURATION)
	await tween.finished
