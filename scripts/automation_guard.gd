extends Node

## Automation guard (M2.1, issue S2). An autoload that does nothing in
## normal play. When the game is started for an automated test
## (godot --script res://tests/<name>.gd), it runs before the test's first line:
##
## 1. Fail closed: the run must have its own throwaway user data folder. The
##    runner (tools/run_tests.sh) sets OUTPOST_ONE_TEST_ROOT and points APPDATA
##    inside it. If user:// is not inside that folder, the run crashes out at once
##    (non-zero exit), before any menu, world, autosave or migration code can run.
## 2. Named saves go to user://automated_run_saves, never to
##    Documents/Outpost One/Saves, and the one-time migration is switched off
##    (scripts/saves.gd automated_run).
## 3. A failed assert() ends the run with exit 1 and a "FAIL (assert)" line,
##    instead of leaving the process idle until it is killed.
## 4. A watchdog ends a run that stalls: "FAIL (stalled after script error)"
##    (exit 1) if a script error came first, otherwise "TIMEOUT" (exit 124).

const SAVES := preload("res://scripts/saves.gd")
const ROOT_VARIABLE := "OUTPOST_ONE_TEST_ROOT"
const TIMEOUT_VARIABLE := "OUTPOST_ONE_TEST_TIMEOUT"
const DEFAULT_TIMEOUT := 900.0

static var active := false
static var logger: FailureLogger

class FailureLogger extends Logger:
	var last_script_error := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_SCRIPT: return
		var text := code if rationale.is_empty() else "%s (%s)" % [code, rationale]
		if text.begins_with("Assertion failed"):
			printerr("FAIL (assert): %s at %s:%d in %s()" % [text, file, line, function])
			var tree := Engine.get_main_loop() as SceneTree
			if tree != null: tree.call_deferred("quit", 1)
		else:
			# Recorded, not fatal: game code can log a script error while a test carries on.
			last_script_error = "%s at %s:%d" % [text, file, line]

	func _log_message(_message: String, _error: bool) -> void:
		pass

## True when this process was started to run a test in tests/.
static func is_test_run() -> bool:
	return SAVES.is_test_process()

## True when user:// is inside the throwaway folder the runner made.
static func user_data_isolated() -> bool:
	var root := OS.get_environment(ROOT_VARIABLE).replace("\\", "/").trim_suffix("/").to_lower()
	if root.is_empty(): return false
	return OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(root + "/")

func _init() -> void:
	if not is_test_run(): return
	if not user_data_isolated():
		printerr("ISOLATION FAILED: this test run's user data folder (%s) is not inside a throwaway folder named by %s. Run tests with tools/run_tests.sh. Stopping before any game code runs." % [OS.get_user_data_dir(), ROOT_VARIABLE])
		OS.crash("ISOLATION FAILED: test run stopped before any game code ran")
		return
	active = true
	SAVES.automated_run = true
	if SAVES.directory_override.is_empty():
		SAVES.directory_override = ProjectSettings.globalize_path("user://automated_run_saves")
	logger = FailureLogger.new()
	OS.add_logger(logger)
	print("AUTOMATION GUARD: user data %s, named saves %s" % [OS.get_user_data_dir(), SAVES.directory()])

func _ready() -> void:
	if not active: return
	var limit := float(OS.get_environment(TIMEOUT_VARIABLE)) if not OS.get_environment(TIMEOUT_VARIABLE).is_empty() else DEFAULT_TIMEOUT
	get_tree().create_timer(limit, true, false, true).timeout.connect(_on_watchdog.bind(limit))

func _on_watchdog(limit: float) -> void:
	var last_script_error := logger.last_script_error if logger != null else ""
	if not last_script_error.is_empty():
		printerr("FAIL (stalled after script error): still running after %d s; last script error: %s" % [int(limit), last_script_error])
		get_tree().quit(1)
	else:
		printerr("TIMEOUT: still running after %d s with no failure reported" % int(limit))
		get_tree().quit(124)
