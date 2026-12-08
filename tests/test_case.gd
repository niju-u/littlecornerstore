class_name TestCase
extends RefCounted
## Base class for the project's lightweight test suites (no third-party plugins).
## Any method named test_* runs as a test. Tests may use `await`.
## `runner` is the in-tree runner node: add scenes under it and await its frames.

var runner: Node
var _failures: Array[String] = []


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func get_failures() -> Array[String]:
	return _failures


func reset_failures() -> void:
	_failures.clear()


func fail(message: String) -> void:
	_failures.append(message)


func assert_true(condition: bool, message: String = "expected true") -> void:
	if not condition:
		fail(message)


func assert_false(condition: bool, message: String = "expected false") -> void:
	if condition:
		fail(message)


func assert_eq(actual: Variant, expected: Variant, message: String = "values differ") -> void:
	if not _equal(actual, expected):
		fail("%s (expected %s, got %s)" % [message, var_to_str(expected), var_to_str(actual)])


func assert_ne(actual: Variant, unexpected: Variant, message: String = "values should differ") -> void:
	if _equal(actual, unexpected):
		fail("%s (both %s)" % [message, var_to_str(actual)])


func assert_almost_eq(actual: float, expected: float, tolerance: float, message: String = "values differ") -> void:
	if absf(actual - expected) > tolerance:
		fail("%s (expected %s +/- %s, got %s)" % [message, expected, tolerance, actual])


func assert_vec_almost_eq(actual: Vector2, expected: Vector2, tolerance: float, message: String = "vectors differ") -> void:
	if actual.distance_to(expected) > tolerance:
		fail("%s (expected %s +/- %s, got %s)" % [message, expected, tolerance, actual])


# ------------------------------------------------------------------ helpers
func wait_frames(count: int = 1) -> void:
	for i in count:
		await runner.get_tree().process_frame


func wait_seconds(seconds: float) -> void:
	await runner.get_tree().create_timer(seconds).timeout


func wait_physics(count: int = 1) -> void:
	for i in count:
		await runner.get_tree().physics_frame


func add_scene(path: String) -> Node:
	var node := (load(path) as PackedScene).instantiate()
	runner.add_child(node)
	return node


func free_node(node: Node) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()
		await wait_frames(2)


func press_action(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	runner.get_viewport().push_input(event)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	runner.get_viewport().push_input(release)


## Pushes only the press of an action (pair with release_action to hold a key).
func hold_action(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	runner.get_viewport().push_input(event)


func release_action(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = false
	runner.get_viewport().push_input(event)


func release_all_actions() -> void:
	for action in ["move_up", "move_down", "move_left", "move_right", "interact", "pause"]:
		Input.action_release(action)


func use_test_save_dir() -> void:
	SaveManager.save_dir = "user://test_saves"
	SaveManager.delete_save()


func restore_save_dir() -> void:
	SaveManager.delete_save()
	SaveManager.save_dir = "user://saves"


func _equal(a: Variant, b: Variant) -> bool:
	var a_num := a is int or a is float
	var b_num := b is int or b is float
	if a_num and b_num:
		return is_equal_approx(float(a), float(b))
	if typeof(a) != typeof(b):
		return false
	return a == b
