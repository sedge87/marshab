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
##
## The guard depends on no other script and no global class name, so it still
## compiles in a fresh checkout before Godot has built its class cache. It loads
## scripts/saves.gd only after the isolation check, and stops the run if that
## script can't be loaded (M2.1 evidence completion: on a fresh checkout saves.gd
## failed to compile, the guard with it, and the run carried on unguarded).

const SAVES_PATH := "res://scripts/saves.gd"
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
## (scripts/saves.gd has the same check, so saves stay out of Documents even
## if this guard were ever missing.)
static func is_test_run() -> bool:
	var args := OS.get_cmdline_args()
	for i in args.size() - 1:
		if (args[i] == "--script" or args[i] == "-s") and str(args[i + 1]).replace("\\", "/").trim_prefix("res://").begins_with("tests/"):
			return true
	return false

func _stop(message: String) -> void:
	printerr(message)
	OS.crash(message)

## True when user:// is inside the throwaway folder the runner made.
static func user_data_isolated() -> bool:
	var root := OS.get_environment(ROOT_VARIABLE).replace("\\", "/").trim_suffix("/").to_lower()
	if root.is_empty(): return false
	return OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(root + "/")

func _init() -> void:
	if not is_test_run(): return
	if not user_data_isolated():
		_stop("ISOLATION FAILED: this test run's user data folder (%s) is not inside a throwaway folder named by %s. Run tests with tools/run_tests.sh. Stopping before any game code runs." % [OS.get_user_data_dir(), ROOT_VARIABLE])
		return
	var saves = load(SAVES_PATH)
	if saves == null or not (saves as Script).can_instantiate():
		_stop("ISOLATION FAILED: %s did not compile, so saves can't be redirected (a fresh checkout needs its class cache: tools/run_tests.sh imports the project first). Stopping before any game code runs." % SAVES_PATH)
		return
	active = true
	saves.automated_run = true
	if str(saves.directory_override).is_empty():
		saves.directory_override = ProjectSettings.globalize_path("user://automated_run_saves")
	logger = FailureLogger.new()
	OS.add_logger(logger)
	print("AUTOMATION GUARD: user data %s, named saves %s" % [OS.get_user_data_dir(), saves.directory()])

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
