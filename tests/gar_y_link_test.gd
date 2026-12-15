extends SceneTree

# GAR-Y's radio link (docs/archive/design-notes/pit-prototype.md §1, built 28 Nov): line of sight
# over the ground between his mast and your suit, broken from the Collapse
# pit's floor; orders need the link; out of it he finishes his errand, drives
# back to where he last had a link (a Go there doesn't leave him waiting out
# of touch) and hands over the reports he held once he's back in touch; and
# where he last had a link is saved.
# Run with: godot --headless --path . --script res://tests/gar_y_link_test.gd
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const GARY := preload("res://scripts/companion_rover.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end: await physics_frame

func _wait_until(seconds: float, done: Callable) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not done.call(): await physics_frame

func _up(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x, MHSiteTerrain.height(p.x, p.y) + h, p.y)

func _initialize() -> void:
	# ---------- line of sight on the real pit ----------
	MHGame.site_id = "region"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	var zone: Dictionary = MHSiteTerrain.region_zone()
	_check(not zone.is_empty(), "the region terrain loads")
	if not zone.is_empty():
		var pit := Vector2(-1050.0 - float(zone.centre[0]), 1340.0 - float(zone.centre[1]))
		var floor_mast := _up(pit + Vector2(2, 0), GARY.MAST_HEIGHT)
		_check(not GARY.line_of_sight(floor_mast, _up(pit + Vector2(-40, -20), 1.6)), "from the pit floor, no line to you 40 m off")
		_check(GARY.line_of_sight(_up(pit + Vector2(-10, 0), 1.6), _up(pit + Vector2(10, 0), 1.6)), "rim to rim, across the pit, there is")
		_check(GARY.line_of_sight(_up(pit + Vector2(-5, 0), 1.6), floor_mast), "and standing at the lip you can see him down there")

	# ---------- in the world ----------
	MHGame.site_id = "plains"
	MHGame._settings["gary_autonomy"] = false
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 20: await process_frame
	world._intro_stage = "done"
	world.day_night.time_scale = 0.0
	world.day_night.set_hour(12.0)
	var b: BuildController = world.builder
	var g = world.scout_rover
	var p: CharacterBody3D = world.player
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var ground := func(x: float, z: float) -> float: return b._terrain_height(Vector3(x, 0, z))
	p.global_position = Vector3(40.0, ground.call(40.0, 40.0) + 1.0, 40.0)
	g.global_position = Vector3(44.0, ground.call(44.0, 42.0) + .3, 42.0)
	g.velocity = Vector3.ZERO
	await _wait(1.0)
	_check(g.linked and g._last_link != Vector3.INF, "on open ground beside you: in link")

	# Out of link, orders don't reach him.
	g.force_link = false
	await _wait(.6)
	_check(not g.linked and g.status_text().begins_with("out of link"), "out of link, and his status says so (%s)" % g.status_text())
	var spot := Vector3(56.0, 0.0, 42.0)
	spot.y = ground.call(spot.x, spot.z)
	_check(g.order("survey", spot).contains("No link") and g.task.is_empty(), "an order out of link: refused, with why")

	# An errand that goes out of link: finished, then back into touch, then the report.
	g.force_link = true
	await _wait(.6)
	_check(g.order("survey", spot).is_empty() and g.task == "survey", "in link, a survey order goes")
	var linked_at: Vector3 = g._last_link
	g.force_link = false
	await _wait(.6)
	await _wait_until(30.0, func(): return g.task.is_empty())
	_check(g.task.is_empty() and g.surveys_ordered == 1, "out of link he still finishes the survey")
	_check(g.returning and not g._held.is_empty(), "then heads back, holding his report (%d held)" % g._held.size())
	_check(g._last_link.distance_to(linked_at) < 4.0, "for the last spot he had a link")
	await _wait_until(20.0, func(): return Vector2(g.global_position.x - g._last_link.x, g.global_position.z - g._last_link.z).length() < 2.0)
	_check(Vector2(g.global_position.x - g._last_link.x, g.global_position.z - g._last_link.z).length() < 2.0, "and gets there (%s, aiming %s)" % [g.global_position, g._last_link])
	g.force_link = true
	await _wait(.6)
	_check(not g.returning and g._held.is_empty(), "back in touch: the return ends and the report comes through")
	_check(g.export_state().has("last_link"), "where he last had a link is saved")

	# A Go there out of link: no waiting out there, out of touch.
	var far := Vector3(30.0, 0.0, 52.0)
	far.y = ground.call(far.x, far.z)
	g._start("goto", far); g._ordered = true
	g.force_link = false
	await _wait_until(30.0, func(): return g.task.is_empty())
	_check(not g.staying and g.returning, "a Go there out of link: he comes back rather than staying put")
	g.force_link = null
	await _wait(.6)
	_check(g.linked and not g.returning, "the real check: flat ground, in link again")

	if failures == 0:
		print("GAR-Y link test passed: line of sight over the pit, orders need the link, out of it he finishes, comes back and reports, Go there doesn't strand him, saved.")
	quit(1 if failures > 0 else 0)
