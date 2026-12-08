extends Node
## Runs every TestCase suite in tests/unit and tests/integration, prints results,
## and exits with code 0 (all passed) or 1 (any failure or engine error).
## Usage:  godot --headless --path . res://tests/test_runner.tscn
## Optional filter:  ... -- --only=test_save_manager

const SUITE_DIRS: Array[String] = ["res://tests/unit", "res://tests/integration"]


## Counts engine/script errors raised while a test runs, so a crashing test
## cannot silently pass.
class ErrorCounter:
	extends Logger
	var count: int = 0
	var _mutex := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		count += 1
		_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _errors := ErrorCounter.new()


func _ready() -> void:
	OS.add_logger(_errors)
	await get_tree().process_frame
	var failed := await run_all()
	OS.remove_logger(_errors)
	get_tree().quit(0 if failed == 0 else 1)


func run_all() -> int:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	var passed := 0
	var failed := 0
	for path in _find_suites():
		if only != "" and not path.get_file().begins_with(only):
			continue
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate():
			print("FAIL  could not load suite ", path)
			failed += 1
			continue
		var suite: TestCase = script.new()
		suite.runner = self
		print("\n", path.get_file())
		for method in _test_methods(suite):
			suite.reset_failures()
			var errors_before := _errors.count
			await suite.before_each()
			await suite.call(method)
			await suite.after_each()
			var new_errors := _errors.count - errors_before
			if new_errors > 0:
				suite.fail("%d engine/script error(s) were logged during the test" % new_errors)
			if suite.get_failures().is_empty():
				passed += 1
				print("  PASS  ", method)
			else:
				failed += 1
				print("  FAIL  ", method)
				for message in suite.get_failures():
					print("          - ", message)
	print("\n========================================")
	print("Tests passed: %d   failed: %d" % [passed, failed])
	print("RESULT: ", "ALL TESTS PASSED" if failed == 0 else "FAILURES")
	return failed


func _find_suites() -> Array[String]:
	var suites: Array[String] = []
	for dir_path in SUITE_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		for file in dir.get_files():
			if file.begins_with("test_") and file.ends_with(".gd"):
				suites.append(dir_path.path_join(file))
	suites.sort()
	return suites


func _test_methods(suite: TestCase) -> Array[String]:
	var names: Array[String] = []
	for method in suite.get_script().get_script_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_") and not names.has(method_name):
			names.append(method_name)
	return names
