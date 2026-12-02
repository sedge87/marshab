extends SceneTree

# Footprints (scripts/footprints.gd): walking on open ground lays boot prints,
# a dust devil's path wipes them, they fade with time, and they're saved.
# Run with: godot --headless --path . --script res://tests/footprints_test.gd
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _world(saved := {}) -> Node:
	MHGame.site_id = "region"; MHGame.game_mode = "survival"; MHGame.pending_save_state = saved; MHGame.landing_target = Vector2.INF
	MHGame.pit_prototype = false
	if saved.is_empty(): MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	return world

func _initialize() -> void:
	load("res://scripts/mars_world.gd").new_game_opening = 5
	var world = await _world()
	var fp = world.footprints
	_check(fp != null, "the world has footprints")
	if fp == null:
		quit(1)
		return
	var wake = root.get_tree().get_first_node_in_group("wake_up")
	if wake != null: wake.unbuckle()
	# Walk 20 m in a straight line over open ground, away from the lander.
	var p: CharacterBody3D = world.player
	var start: Vector3 = world.lander.global_position + Vector3(25, 0, 25)
	var before: int = fp.count("boot")
	for i in 60:
		var at := start + Vector3(i * .35, 0, 0)
		at.y = load("res://scripts/site_terrain.gd").height(at.x, at.z) + .05
		p.global_position = at
		p.velocity = Vector3.ZERO
		await physics_frame
		await process_frame
	var laid: int = fp.count("boot") - before
	_check(laid >= 15 and laid <= 40, "a 20 m walk lays a trail of prints (%d)" % laid)
	# They point the way you face: that walk went east (+x) facing north
	# (rotation 0), as if side-stepping; the prints face north.
	var last_i: int = (int(fp._head["boot"]) - 1 + int(fp.MAX["boot"])) % int(fp.MAX["boot"])
	_check(absf(wrapf(float(fp._yaw["boot"][last_i]) - p.global_rotation.y, -PI, PI)) < .05, "prints face the way you face, not the way you moved (%.2f vs %.2f)" % [float(fp._yaw["boot"][last_i]), p.global_rotation.y])
	# Loping: bounds through the air, a landing every 1.6 m or so.
	p.rotation.y = -PI * .5   # facing east, the way you bound
	var lope_from: Vector3 = start + Vector3(25, 0, 0)
	var before_lope: int = fp.count("boot")
	var H = load("res://scripts/site_terrain.gd")
	for bound in 8:
		for k in 8:   # up and over
			var at := lope_from + Vector3(bound * 1.6 + k * .2, 0, 0)
			at.y = H.height(at.x, at.z) + .05 + sin(k / 8.0 * PI) * .45
			p.global_position = at
			p.velocity = Vector3.ZERO
			await physics_frame
			await process_frame
		var down := lope_from + Vector3(bound * 1.6 + 1.6, 0, 0)
		down.y = H.height(down.x, down.z) + .03
		p.global_position = down
		p.landed.emit()   # what the player's lope does as a bound comes down
		await physics_frame
		await process_frame
	var lope_prints: int = fp.count("boot") - before_lope
	_check(lope_prints >= 12, "loping leaves a pair of prints at each landing (%d over 8 bounds)" % lope_prints)
	# Saved and loaded.
	var saved: Dictionary = fp.export_state()
	_check((saved.get("boot", []) as Array).size() == fp.count("boot") * 5, "the prints are in the save")
	# A dust devil across the trail sweeps it.
	var mid := Vector2(start.x + 10.0, start.z)
	fp.wipe(mid + Vector2(0, -10), mid + Vector2(0, 10), 3.0)
	var i_mid := -1
	var gone := 0
	for k in fp.count("boot"):
		var i: int = fp._slot("boot", k)
		var q: Vector3 = fp._pos["boot"][i]
		if absf(q.x - mid.x) < 2.0 and fp._colour("boot", fp._age["boot"][i]).a < .01: gone += 1
	_check(gone > 0, "the devil's path is wiped (%d)" % gone)
	# Time takes them back.
	_check(fp._colour("boot", 0.0).a > .7 and fp._colour("boot", 24.0 * 9.0).a < .01, "prints fade within the sols")
	var state: Dictionary = world.current_state() if world.has_method("current_state") else {}
	_check(state.has("footprints"), "the world saves them")
	world.queue_free()
	await process_frame
	if not state.is_empty():
		var again = await _world(state)
		_check(again.footprints != null and int(again.footprints.count("boot")) > 0, "loaded back (%d)" % (again.footprints.count("boot") if again.footprints != null else -1))
	print("footprints_test: ", "PASS" if failures == 0 else "%d FAIL" % failures)
	quit(failures)
