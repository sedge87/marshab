extends SceneTree

# Falling into the pit never traps you (docs/archive/design-notes/pit-prototype.md §5): the north
# rubble slope can be walked out of. Profiles the pit's edge all round, then
# walks a player up the gentlest way out.
# Run with: godot --headless --path . --script res://tests/pit_escape_test.gd
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const PIT_WALLS := preload("res://scripts/pit_walls.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	MHGame.site_id = "region"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHGame._settings["gary_autonomy"] = false
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 20: await process_frame
	world._intro_stage = "done"
	world.day_night.time_scale = 0.0
	world.day_night.set_hour(12.0)
	var pit = world.pit_site
	var c: Vector2 = pit.centre
	print("pit centre %s rim %.1f floor %.1f radius %s" % [c, pit.rim_y, pit.floor_y, pit.radius])
	if pit.model_mode:
		await _walk_the_ramp(world, pit)
		print("pit escape test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
		quit(failures)
		return
	var best_a := 0.0
	var best_s := INF
	for deg in range(0, 360, 15):
		var a := deg_to_rad(float(deg))
		var u := Vector2(cos(a), sin(a))
		var worst := 0.0
		var line := ""
		for r in range(2, 26):
			var h0 := MHSiteTerrain.height(c.x + u.x * (r - 1), c.y + u.y * (r - 1))
			var h1 := MHSiteTerrain.height(c.x + u.x * r, c.y + u.y * r)
			worst = maxf(worst, rad_to_deg(atan(h1 - h0)))
			if r % 3 == 0: line += " %.1f" % h1
		var walls: Array = PIT_WALLS._cliffs(c, u)
		print("%3d°  worst %4.0f°  walls %d  heights%s" % [deg, worst, walls.size(), line])
		if worst < best_s:
			best_s = worst
			best_a = a
	print("gentlest way out: %d° at %.0f°" % [roundi(rad_to_deg(best_a)), best_s])
	# Walk it.
	var p: CharacterBody3D = world.player
	var u := Vector2(cos(best_a), sin(best_a))
	var start := c + u * 3.0
	p.global_position = Vector3(start.x, pit.floor_y + 1.0, start.y)
	p.look_at(Vector3(start.x + u.x * 10.0, p.global_position.y, start.y + u.y * 10.0))
	for i in 30: await physics_frame
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var end := Time.get_ticks_msec() + 25000
	var top := -INF
	while Time.get_ticks_msec() < end:
		await physics_frame
		top = maxf(top, p.global_position.y)
		p.look_at(Vector3(p.global_position.x + u.x * 10.0, p.global_position.y, p.global_position.z + u.y * 10.0))
	Input.action_release("move_forward")
	Input.action_release("sprint")
	var at := Vector2(p.global_position.x, p.global_position.z)
	print("after 25 s: %.1f m from centre, y %.1f (rim %.1f), highest %.1f" % [at.distance_to(c), p.global_position.y, pit.rim_y, top])
	_check(top > float(pit.rim_y) - 1.0, "walked out of the pit (highest %.1f)" % top)
	print("pit escape test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)

## The full pit (docs/archive/design-notes/pit-prototype.md §12): from the floor up its switchback
## ramp to the rim, with the real controller, along the model's own markers.
func _walk_the_ramp(world: Node, pit: Node) -> void:
	var p: CharacterBody3D = world.player
	var way := [Vector2(24.0, -10.3), Vector2(35.45, -8.8), Vector2(40.72, -2.65), Vector2(17.6, 6.45), Vector2(0.0, 0.0)]
	var start: Vector2 = pit.to_site(way[0])
	p.global_position = Vector3(start.x, pit.floor_y + 1.0, start.y)
	for i in 30: await physics_frame
	var top := -INF
	var stuck := 0
	for k in range(1, way.size()):
		var goal: Vector2 = pit.to_site(way[k])
		var end := Time.get_ticks_msec() + 20000
		Input.action_press("move_forward")
		while Time.get_ticks_msec() < end:
			await physics_frame
			top = maxf(top, p.global_position.y)
			p.look_at(Vector3(goal.x, p.global_position.y, goal.y))
			if Vector2(p.global_position.x, p.global_position.z).distance_to(goal) < 1.5: break
		Input.action_release("move_forward")
		var gap := Vector2(p.global_position.x, p.global_position.z).distance_to(goal)
		print("waypoint %d: %.1f m off, y %.1f" % [k, gap, p.global_position.y])
		if gap > 3.0: stuck += 1
	_check(stuck == 0, "walked every leg of the ramp")
	_check(top > float(pit.rim_y) - 1.0, "walked out of the pit up the ramp (highest %.1f, rim %.1f)" % [top, pit.rim_y])
