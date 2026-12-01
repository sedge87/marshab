extends SceneTree

# A new game, land then free (1 Dec; the old scripted opening is gone, tag
# v0.4-old-opening): you start in the lander with no story beats, GAR-Y is
# met and beside the ramp, Walker 1 stands ready nearby, your field kit has
# the corer, hammer, survey stakes and a line kit, the hatch opens and you
# step out free; the survey line reads the real pit as hollow; and it saves.
# Run with: godot --headless --path . --script res://tests/new_game_test.gd
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	MHGame.site_id = "region"; MHGame.game_mode = "survival"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHGame.pit_prototype = false
	MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	_check(world.opening_version == world.NO_OPENING and world.opening_days == null, "no scripted opening (version %d)" % world.opening_version)
	_check(world.get("storm_drop") == null and world.get("drop_field") == null, "no storm pallets to hunt")
	var g = world.scout_rover
	_check(world.gary_met and g != null, "GAR-Y's met and here")
	if g != null: _check(g.global_position.distance_to(world.lander.global_position) < 20.0, "beside the lander (%.1f m)" % g.global_position.distance_to(world.lander.global_position))
	var w = world.walker
	_check(w != null and str(w.state) == "ready" and bool(w.calibrated), "Walker 1 stands ready (%s)" % (str(w.state) if w != null else "none"))
	if w != null:
		var off: float = Vector2(w.global_position.x - world.lander.global_position.x, w.global_position.z - world.lander.global_position.z).length()
		_check(off > 8.0 and off < 30.0, "near the lander, off the ramp (%.1f m)" % off)
	var kit = world.get("field_kit")
	if kit != null:
		_check(kit.has("corer") and kit.has("hammer") and kit.has("stakes") and kit.has("line"), "the field kit: corer, hammer, stakes, line kit")
		_check(not kit.has("logger"), "no wind logger")
	_check(world.rope_routes.ropes == 1 and world.rope_routes.anchors == 2, "one line kit (%d ropes, %d anchors)" % [world.rope_routes.ropes, world.rope_routes.anchors])
	var line = world._survey
	_check(line != null and line.has_method("void_at"), "survey lines are there")
	if line != null and world.pit_site != null and not is_inf(world.pit_site.centre.x):
		var c: Vector2 = world.pit_site.centre
		_check(line.void_at(c + Vector2(4, 0)) > .8 and line.void_at(c + Vector2(300, 300)) < .2, "the ground reads hollow by the pit, solid far off (%.2f, %.2f)" % [line.void_at(c + Vector2(4, 0)), line.void_at(c + Vector2(300, 300))])
	# Out of the hatch, free.
	world.lander.set_hatch(true, false)
	for i in 10: await process_frame
	world.player.global_position = world.lander.ramp_foot(6.0) + Vector3.UP
	for i in 30: await physics_frame
	_check(world._intro_stage == "done", "out of the lander, the intro's done (%s)" % world._intro_stage)
	var state: Dictionary = world.current_state()
	_check(int(state.opening_days.get("version", 0)) == world.NO_OPENING and state.walker.get("state") == "ready" and state.has("survey_line"), "saved: no opening, Walker 1 ready, the survey lines")
	if failures == 0: print("New game test passed: no scripted opening; GAR-Y and Walker 1 ready by the lander; the field kit and a line kit; the pit reads hollow; out of the hatch free; saved.")
	quit(1 if failures > 0 else 0)
