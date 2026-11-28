extends SceneTree

# GAR-Y 2.0: the new model's parts, the torch, moods, ping and spin, a survey
# that flags buried ice, carrying an odds-and-ends item to a legal new spot,
# nudging the plush, napping and docking on a charger, the autonomy switch
# and saving its flags.
# Run with: godot --headless --path . --script res://tests/gar_y_test.gd
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end: await physics_frame

func _initialize() -> void:
	MHGame.site_id = "plains"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHGame._settings["gary_autonomy"] = true
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 20: await process_frame
	world._intro_stage = "done"
	world.day_night.time_scale = 0.0
	world.day_night.set_hour(12.0)
	var b: BuildController = world.builder
	var g = world.scout_rover
	_check(g != null and g is MHCompanionRover, "GAR-Y is in the world")
	_check(g._wheels.size() == 6 and g._arm.size() == 3 and g._eyes.size() == 2 and g._grip != null and g._head != null, "the new model: six wheels, arm, eyes, head, grip")
	_check(bool(g._lamp.get_meta("budget_exempt", false)) and not g._lamp.shadow_enabled, "the torch skips the light cap and casts no shadows")
	await _wait(.5)
	_check(g._lamp.light_energy < .05, "no torch in daylight")

	# Ping, then three quick pings for a spin.
	g.interact()
	_check(g.mood == "happy" or g._mood_override == "happy", "a ping makes it happy")
	g.interact(); g.interact()
	_check(g._pings.is_empty(), "three pings: a spin")

	# Survey on buried ice.
	var spot := Vector2.ZERO
	for x in range(-60, 61, 3):
		for z in range(-60, 61, 3):
			if b._ice_richness_at_point(Vector2(x, z)) > b._ice_richness_at_point(spot): spot = Vector2(x, z)
	world.player.process_mode = Node.PROCESS_MODE_DISABLED
	world.player.global_position = Vector3(spot.x + 1.5, b._terrain_height(Vector3(spot.x, 0, spot.y)) + 1.0, spot.y + 1.5)
	g.global_position = Vector3(spot.x, b._terrain_height(Vector3(spot.x, 0, spot.y)) + .3, spot.y)
	g._start("survey", g.global_position)
	await _wait(5.0)
	_check(g.ice_found == 1 and g.flags.size() == 1, "a survey on ice plants a flag (richness %.2f, flags %d)" % [b._ice_richness_at_point(spot), g.flags.size()])
	var saved: Dictionary = g.export_state()
	_check((saved.flags as Array).size() == 1 and int(saved.ice_found) == 1, "flags and tallies are saved")

	# 28 Nov step 0: the player's gravity, and where it is, staying and an order survive a load.
	_check(is_equal_approx(g.GRAVITY, 5.5), "GAR-Y falls at the player's 5.5, not Earth's 9.8")
	var here: Vector3 = g.global_position
	g.staying = true; g._stay_point = here
	g._start("goto", here + Vector3(5, 0, 0)); g._ordered = true
	var placed: Dictionary = g.export_state()
	g._end_task(); g.staying = false; g._stay_point = Vector3.INF
	g.global_position = here + Vector3(12, 0, 0)
	g.restore_state(placed)
	_check(g.global_position.distance_to(here) < .2, "its position comes back on load")
	_check(g.staying and g._stay_point.distance_to(here) < .01, "Stay comes back on load")
	_check(g.task == "goto" and g._ordered and g.task_goal.distance_to(here + Vector3(5, 0, 0)) < .01, "a go-there order picks up again on load")
	g._end_task(); g.staying = false; g._stay_point = Vector3.INF
	var before_old: Vector3 = g.global_position
	g.restore_state({"flags": placed.flags})
	_check(g.global_position.distance_to(before_old) < .01 and g.task.is_empty(), "an older save without a position leaves it where it is")

	# Indoors: a living room with a mug on the floor and the plush.
	var cells := []
	for x in range(20, 24):
		for z in range(20, 23): cells.append(Vector2i(x, z))
	b.zones = [{"kind": "living", "cells": cells, "door_direction": Vector2i(0, -1), "cost": 600}]
	b._rebuild()
	var y := b.habitat_base_y
	var mug_at := Vector3(63.0, y, 63.0)
	b.place_free_interior_equipment("crew_mug", mug_at, 0.0, Vector2i(21, 21), b.free_interior_visual("crew_mug", mug_at, 0.0))
	world.player.global_position = Vector3(66.0, y + .2, 64.0)
	g.global_position = Vector3(65.0, y + .2, 62.0)
	g.velocity = Vector3.ZERO
	await _wait(.3)
	_check(g._clutter_candidates().size() == 1, "the mug on the floor is fair game")
	_check(g.start_fetch(), "GAR-Y sets off for the mug")
	await _wait(12.0)
	var mug: Dictionary = b.placed_interior[0]
	_check(g.task.is_empty() and g._carried == null, "the errand finishes (task '%s')" % g.task)
	_check((mug.position as Vector3).distance_to(mug_at) > 1.0 and b.free_interior_move_reason(str(mug.placement_id), mug.position, float(mug.rotation_y)) == "", "the mug ends up somewhere new and legal (%s)" % [mug.position])
	var visual: Node3D = g._item_visual(str(mug.placement_id))
	_check(visual != null and visual.get_parent() == b.furnishing and visual.global_position.distance_to(mug.position) < .05, "its model is back in the room at the new spot")

	# The plush.
	var plush_at := Vector3(60.5, y, 61.0)
	b.place_free_interior_equipment("zero_g_plush", plush_at, 0.0, Vector2i(20, 20), b.free_interior_visual("zero_g_plush", plush_at, 0.0))
	_check(g.start_plush(), "GAR-Y heads for the plush")
	await _wait(8.0)
	_check(g.task.is_empty(), "and gives it a nudge")

	# Night: docks on a rover charger in its room, or naps.
	g._nap()
	_check(g.napping and g.status_text() == "napping", "naps")
	g.interact()
	_check(not g.napping, "a ping wakes it")

	# Docking: a GAR-Y dock in its room; it reverses on and the plug goes in.
	var dock_at := Vector3(67.5, y, 61.5)
	b.place_free_interior_equipment("rover_charger", dock_at, PI, Vector2i(22, 20), b.free_interior_visual("rover_charger", dock_at, PI))
	var dock_visual: Node3D = g._item_visual(str(b.placed_interior[-1].placement_id))
	var dock_rig: Node = dock_visual.get_node("Model")
	_check(not dock_visual.find_children("*", "CollisionShape3D", true, false).is_empty() and dock_visual.get_node_or_null("InteriorCollision") != null and (dock_visual.get_node("InteriorCollision") as Node).get_child_count() == 0, "the dock's collision is its pylon only, so GAR-Y can drive onto the pad")
	world.player.global_position = Vector3(59.5, y + .2, 66.5)
	g.global_position = Vector3(65.0, y + .2, 64.0)
	g.velocity = Vector3.ZERO
	_check(g._start_charge(), "GAR-Y heads for its dock")
	await _wait(9.0)
	var dock_spot: Vector3 = Transform3D(Basis(Vector3.UP, PI), dock_at) * g.DOCK_SPOT
	_check(g.docked and g.napping, "it docks and naps")
	_check(Vector2(g.global_position.x, g.global_position.z).distance_to(Vector2(dock_spot.x, dock_spot.z)) < .15 and absf(wrapf(g.rotation.y - PI, -PI, PI)) < .1, "on the pad, facing out (%s)" % [g.global_position])
	_check(bool(dock_rig._state.get("plug", false)), "the charging plug slides into its bumper")
	_check(g.status_text().begins_with("charging"), "its prompt says it's charging")
	g._wake()
	_check(not bool(dock_rig._state.get("plug", false)) and not g.docked, "waking up unplugs it")

	# Autonomy off: no errands start on their own.
	MHGame._settings["gary_autonomy"] = false
	g._mischief_timer = 0.0; g._plush_timer = 0.0; g._survey_timer = 0.0
	await _wait(1.0)
	_check(g.task.is_empty(), "with autonomy off it stays put")
	MHGame._settings["gary_autonomy"] = true

	# Restore flags.
	g.flags = []
	g.restore_state(saved)
	_check(g.flags.size() == 1 and g.ice_found == 1, "flags come back on load")
	if failures == 0:
		print("GAR-Y test passed: model, torch, ping, survey flags, carrying clutter, plush, docking, naps, autonomy switch and saving.")
	quit(1 if failures > 0 else 0)
