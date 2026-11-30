extends SceneTree

# The rope as a real rope (docs/pit-prototype.md §13, built 30 Nov): rigged on
# the full pit's west lip, it hangs from the anchor, lies on the rock and never
# through it, reaches the foot and coils the rest; you go down it hanging, push
# off the wall with Space and swing back to rest against it; the rope stays out
# of the rock all the way; and a step of it is cheap.
# Run with: godot --headless --path . --script res://tests/rope_sim_test.gd
const PIT_WALLS := preload("res://scripts/pit_walls.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end: await physics_frame

func _under(sim) -> int:
	var n := 0
	for i in sim.point_count():
		var q: Vector3 = sim.point(i)
		if q.y < PIT_WALLS.ground(q.x, q.z) - .02: n += 1
	return n

func _initialize() -> void:
	MHGame.site_id = "region"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}; MHGame.pit_prototype = true; MHGame.landing_target = Vector2.INF
	MHGame._settings["gary_autonomy"] = false
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 20: await process_frame
	world._intro_stage = "done"
	world.day_night.time_scale = 0.0
	world.day_night.set_hour(12.0)
	var pit = world.pit_site
	var ropes = world.rope_routes
	var p: CharacterBody3D = world.player
	if pit == null or not pit.model_mode:
		print("FAIL the full pit is not in")
		return quit(1)
	var spot: Vector2 = pit.to_site(Vector2(24, -19.4))
	var anchor := Vector3(spot.x, PIT_WALLS.ground(spot.x, spot.y), spot.y)
	ropes.add_line_kit()
	ropes._strike(anchor)
	var kit: Node = world.get("field_kit")
	if kit != null: kit.select(5)
	await ropes._set_anchor(anchor)
	_check(ropes.routes.size() == 1, "a route rigged on the west lip")
	if ropes.routes.is_empty(): return quit(1)
	var r: Dictionary = ropes.routes[0]
	var sim = ropes._sims.get(str(r.id))
	_check(sim != null, "it has a simulated rope")
	if sim == null: return quit(1)

	# ---------- hanging ----------
	_check(sim.point(0).distance_to((r.top as Vector3) + Vector3.UP * .08) < .01, "it hangs from the anchor")
	_check(_under(sim) == 0, "it lies on the rock, never in it (%d points under)" % _under(sim))
	var end: Vector3 = sim.point(sim.point_count() - 1)
	_check(Vector2(end.x - (r.bottom as Vector3).x, end.z - (r.bottom as Vector3).z).length() < 3.0 and end.y < (r.bottom as Vector3).y + 1.0, "and reaches the foot (%s vs %s)" % [end, r.bottom])
	var heap := sim.get_node_or_null("Coil") as MeshInstance3D
	_check(heap != null and heap.mesh != null, "the rest of the 40 m coiled there (%.1f m hanging)" % sim.length)
	var t0 := Time.get_ticks_usec()
	for i in 10: sim._step(1.0 / 60.0, true, null)
	var per_step := (Time.get_ticks_usec() - t0) / 10000.0
	_check(per_step < 3.0, "a step of it is cheap (%.2f ms)" % per_step)
	print("rope step %.2f ms, %d points" % [per_step, sim.point_count()])

	# ---------- down it ----------
	p.process_mode = Node.PROCESS_MODE_INHERIT
	p.global_position = (r.top as Vector3) + Vector3(-1.5, 1.0, 0) - ropes._inward_of(r) * .5
	await _wait(.4)
	await ropes.clip_on(r.id, true)
	_check(ropes.on_rope(), "clipped on at the top")
	var head := p.get_node("Head") as Node3D
	head.rotation.x = deg_to_rad(-60.0)   # looking down the rope: W goes down
	Input.action_press("move_forward")
	var hung := false
	var buried := 0
	var rope_in := 0
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 30000 and ropes.on_rope():
		await physics_frame
		if ropes.hanging: hung = true
		if p.global_position.y - ropes.BODY_ABOVE < PIT_WALLS.ground(p.global_position.x, p.global_position.z) - .05: buried += 1
		if _under(sim) > 0: rope_in += 1
		if hung and ropes._s > ropes._total * .45: break
	_check(hung, "on the wall you hang from it")
	Input.action_release("move_forward")
	await _wait(3.0)
	var pivot: Vector3 = ropes._path[ropes._segment(ropes._s)]
	var reach: float = pivot.distance_to(ropes.off_face(ropes._at(ropes._s), .6, ropes.BODY_ABOVE))
	_check(absf(p.global_position.distance_to(pivot) - reach) < .3, "at rest the rope above you is taut (%.2f of %.2f m)" % [p.global_position.distance_to(pivot), reach])
	var out: Vector3 = ropes._inward_of(r)
	var rest: Vector3 = p.global_position
	Input.action_press("jump")
	await _wait(.2)
	Input.action_release("jump")
	var furthest := 0.0
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 1500:
		await physics_frame
		furthest = maxf(furthest, (p.global_position - rest).dot(out))
	_check(furthest > .35, "Space pushes you off the wall (%.2f m out)" % furthest)
	await _wait(6.0)
	_check(p.global_position.distance_to(rest) < .35, "and you swing back to rest against it (%.2f m from where you were)" % p.global_position.distance_to(rest))
	Input.action_press("move_forward")
	start = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 40000 and ropes.on_rope():
		await physics_frame
		if p.global_position.y - ropes.BODY_ABOVE < PIT_WALLS.ground(p.global_position.x, p.global_position.z) - .05: buried += 1
		if _under(sim) > 0: rope_in += 1
	Input.action_release("move_forward")
	_check(not ropes.on_rope() and p.global_position.y < pit.floor_y + 3.0, "down to the foot and off (%.1f, floor %.1f)" % [p.global_position.y, pit.floor_y])
	_check(buried == 0, "never in the rock on the way (%d frames)" % buried)
	_check(rope_in == 0, "nor the rope (%d frames)" % rope_in)
	await _wait(.5)
	_check(sim._load < 0, "and off it, the rope's unloaded")

	if failures == 0:
		print("Rope sim test passed: hangs from the anchor, on the rock not in it, reaches the foot and coils, cheap; down it hanging, push off and swing back, never in the rock.")
	quit(1 if failures > 0 else 0)
