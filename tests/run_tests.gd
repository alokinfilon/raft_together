extends SceneTree
## godot --headless --path . --script res://tests/run_tests.gd -- <result file>
## Writes the result file last, so a crash can never read as a pass.

const TestCase := preload("test_case.gd")
const FOLDERS := ["res://tests/unit", "res://tests/play"]
const TEST_LIMIT_MSEC := 15000


class ErrorCatcher extends Logger:
	var errors := PackedStringArray()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != Logger.ERROR_TYPE_WARNING:
			errors.append("%s:%d %s %s %s" % [file, line, function, code, rationale])


class Finished extends RefCounted:
	var done := false


func _initialize() -> void:
	_run_all()


func _run_all() -> void:
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var report := PackedStringArray()
	var total := 0
	var failed := 0
	var started := Time.get_ticks_msec()
	await process_frame
	var paths := PackedStringArray()
	for folder: String in FOLDERS:
		for file in DirAccess.get_files_at(folder):
			if file.begins_with("test_") and file.ends_with(".gd"):
				paths.append(folder.path_join(file))
	for path in paths:
		var file := path.get_file()
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate():
			total += 1
			failed += 1
			report.append("FAIL %s: does not compile" % file)
			continue
		for method in script.get_script_method_list():
			var name: String = method.name
			if not name.begins_with("test_"):
				continue
			total += 1
			var test: TestCase = script.new()
			test.tree = self
			var before := catcher.errors.size()
			var finished := Finished.new()
			_run_one(test, name, finished)
			var deadline := Time.get_ticks_msec() + TEST_LIMIT_MSEC
			while not finished.done and Time.get_ticks_msec() < deadline:
				await process_frame
			if not finished.done:
				test.failures.append("did not finish")
			for node in test.spawned:
				if is_instance_valid(node):
					node.queue_free()
			await process_frame
			await process_frame
			var raised := catcher.errors.size() - before
			if raised != test.expected_errors:
				test.failures.append("expected %d engine errors, got %d: %s"
					% [test.expected_errors, raised, ", ".join(catcher.errors.slice(before))])
			if not test.failures.is_empty():
				failed += 1
				report.append("FAIL %s %s: %s" % [file, name, "; ".join(test.failures)])
	OS.remove_logger(catcher)

	var passed := failed == 0 and total > 0
	var summary := "result=%s total=%d failed=%d milliseconds=%d" \
		% ["passed" if passed else "failed", total, failed, Time.get_ticks_msec() - started]
	for line in report:
		print(line)
	print(summary)
	var arguments := OS.get_cmdline_user_args()
	if not arguments.is_empty():
		var out := FileAccess.open(arguments[0], FileAccess.WRITE)
		if out != null:
			out.store_string("\n".join(report) + "\n" + summary + "\n")
	quit(0 if passed else 1)


func _run_one(test: TestCase, method: String, finished: Finished) -> void:
	await test.call(method)
	finished.done = true
