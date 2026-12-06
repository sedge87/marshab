extends SceneTree

# 6 Dec, the playtest QA panel (F6): it's in a new survival game, every check
# reads without error, the live lines, compact text and copy report build,
# F6 cycles off → compact → full → off, a check ticks when its state comes
# true and the tick is kept.
# Run with: godot --headless --path . --script res://tests/qa_panel_test.gd
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _key() -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_F6
	e.pressed = true
	return e

func _run() -> void:
	load("res://scripts/mars_world.gd").new_game_opening = 5
	MHGame.site_id = "region"; MHGame.game_mode = "survival"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	var qa: Node = world.get_node_or_null("QAPanel")
	_check(qa != null, "the QA panel is in the game")
	if qa == null:
		print("qa_panel_test: %d FAILED" % failures); quit(failures); return
	qa.ticks.clear()
	qa.refresh()
	_check(qa._values.size() == qa.checks.size() and qa.checks.size() >= 35, "every check reads (%d of %d)" % [qa._values.size(), qa.checks.size()])
	_check(qa.live_lines().size() >= 4, "the live lines build")
	_check(qa.compact_text().contains("QA "), "the compact text builds")
	var report: String = qa.report()
	_check(report.split("\n").size() > qa.checks.size(), "the copy report lists every check")
	_check(qa.mode == 0, "off to start")
	qa._unhandled_input(_key()); _check(qa.mode == 1 and qa._compact.visible, "F6: compact")
	qa._unhandled_input(_key()); _check(qa.mode == 2 and qa._full.visible, "F6 again: the full list")
	qa._process(1.0)
	_check(qa._list.get_child_count() > qa.checks.size(), "the full list shows every check")
	qa._unhandled_input(_key()); _check(qa.mode == 0 and not qa._full.visible, "F6 again: off")
	# A tick when its state comes true.
	_check(not qa.ticks.has("sig_demod"), "demodulator not yet ticked")
	world.slate_lens.demod = true
	qa.refresh()
	_check(qa.ticks.has("sig_demod"), "made the demodulator: ticked")
	world.slate_lens.demod = false
	qa.refresh()
	_check(qa.ticks.has("sig_demod"), "the tick stays")
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://qa_ticks.json"))
	_check(kept is Dictionary and (kept as Dictionary).has("sig_demod"), "the tick is saved")
	qa.ticks.clear(); qa._save_ticks()
	print("qa_panel_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
