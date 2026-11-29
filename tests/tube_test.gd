extends SceneTree

# Into the tube (docs/pit-prototype.md §9): the skylight tube exists and is
# dark past the mouth; the vein pulls the compass and can be chipped; the
# suit runs cold underground; GAR-Y loses you deep in; the choke is shut and
# raises its thought when you reach it.
# Run with: godot --headless --path . --script res://tests/tube_test.gd
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end: await physics_frame

## A point 1 m over the tube's floor, from the nearest centreline point's height.
func _in(points: PackedVector3Array, v: Vector3) -> Vector3:
	var best := points[0]
	for q in points: if Vector2(q.x, q.z).distance_to(Vector2(v.x, v.z)) < Vector2(best.x, best.z).distance_to(Vector2(v.x, v.z)): best = q
	v.y = best.y + 1.0
	var y := MHCaves.floor_at(v)
	if not is_nan(y): v.y = y + 1.0
	return v

func _initialize() -> void:
	MHGame.site_id = "region"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}; MHGame.pit_prototype = true; MHGame.landing_target = Vector2.INF
	MHGame._settings["gary_autonomy"] = false
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 20: await process_frame
	world._intro_stage = "done"
	world.day_night.time_scale = 0.0
	world.day_night.set_hour(12.0)
	var tube := {}
	for cave in MHCaves.caves(): if str(cave.id) == "skylight_tube": tube = cave
	_check(not tube.is_empty(), "the skylight tube is in the region")
	if tube.is_empty(): return quit(1)
	var points: PackedVector3Array = tube.points
	var dir := Vector2(points[points.size() - 1].x - points[0].x, points[points.size() - 1].z - points[0].z).normalized()
	print("tube: %d points, mouth %s, length %.0f, gates %d, finds %s" % [points.size(), points[0], float(tube.length), tube.gates.size(), tube.finds])
	var at := func(metres: float) -> Vector3:
		var p := Vector2(points[0].x, points[0].z) + dir * metres
		return _in(points, Vector3(p.x, 0, p.y))
	var mouth: Vector3 = at.call(1.0)
	var in30: Vector3 = at.call(30.0)
	var vein_at: Vector3 = points[clampi(int(tube.finds[0].point), 0, points.size() - 1)]
	vein_at = _in(points, vein_at)
	print("darkness mouth %.2f, 30 m %.2f; magnetism 30 m %.2f, vein %.2f" % [MHCaves.darkness(mouth), MHCaves.darkness(in30), MHCaves.magnetism(in30), MHCaves.magnetism(vein_at)])
	_check(MHCaves.darkness(mouth) < .3, "light at the mouth")
	_check(MHCaves.darkness(in30) > .95, "dark 30 m in")
	_check(MHCaves.magnetism(in30) < .05, "no pull 30 m in")
	_check(MHCaves.magnetism(vein_at) > .9, "strong pull at the vein")
	_check(MHSamples.rock_at(vein_at) == "magnetic_vein", "the vein chips as magnetic_vein (got %s)" % MHSamples.rock_at(vein_at))
	_check(tube.gates.size() == 1 and str(tube.gates[0].id) == "tube_choke" and not MHCaves.open_gates.has("tube_choke"), "the choke is there and shut")
	var vein_read: Dictionary = preload("res://scripts/lab_reads.gd").truth({"id": 1, "kind": "rock", "rock": "magnetic_vein"})
	_check(str(vein_read.get("origin", "")).contains("warm"), "the Lab reads it warm and unexplained")
	_check(not MHSamples.discovery("warm_magnetic_vein").is_empty(), "the warm vein is a discovery")
	print("static checks done, %d failures" % failures)
	# Walk in: cold, no GAR-Y, thoughts.
	var p: CharacterBody3D = world.player
	var g = world.scout_rover
	var suit = world.suit
	var notes = world.notes
	_check(not suit.cold(), "warm at noon on the surface")
	p.global_position = in30
	print("sky centre ", world.pit_site.sky_centre)
	var surface := Vector2(points[0].x, points[0].z) - dir * 25.0
	g.global_position = Vector3(surface.x, MHSiteTerrain.height(surface.x, surface.y) + .3, surface.y)
	await _wait(1.5)
	print("30 m in: underground %.2f cold %s power_rate %.2f link %s" % [suit.underground(), suit.cold(), suit.power_rate(), g.linked])
	_check(suit.cold(), "cold underground at noon")
	_check(suit.power_rate() > 1.05, "the heater draws more underground")
	_check(not g.linked, "no link to GAR-Y 30 m in")
	_check(notes.is_open("tube_dark"), "the dark raises a thought")
	p.global_position = vein_at
	await _wait(1.0)
	_check(notes.is_open("tube_compass") and notes.stage("tube_compass") == "vein", "the vein's thought (stage %s)" % notes.stage("tube_compass"))
	var choke: PackedVector2Array = tube.gates[0].points
	var mid := choke[choke.size() / 2]
	var near := Vector3(mid.x - dir.x * 5.0, 0, mid.y - dir.y * 5.0)
	near = _in(points, near)
	p.global_position = near
	await _wait(1.0)
	_check(notes.is_open("tube_choke"), "the choke raises a thought")
	# Back out to the surface: the walk settles.
	p.global_position = Vector3(g.global_position.x + 3.0, g.global_position.y + 1.0, g.global_position.z)
	await _wait(1.0)
	_check(notes.is_settled("tube_dark") and notes.is_settled("tube_choke"), "back in the light, the tube's thoughts settle")
	# The night quake (§9): the vein past the choke can't be felt through it;
	# chip the vein, go home at night, and the choke opens.
	var vein2: Vector3 = points[clampi(int(tube.finds[1].point), 0, points.size() - 1)]
	vein2 = _in(points, vein2)
	var pull_floor: Vector3 = _in(points, points[clampi(int(tube.finds[2].point), 0, points.size() - 1)])
	_check(MHCaves._walled_off(tube, near, tube.finds[1]) and MHCaves._walled_off(tube, near, tube.finds[2]), "the shut choke walls off what's past it")
	_check(not MHCaves._walled_off(tube, near, tube.finds[0]), "but not the vein before it")
	var pit = world.pit_site
	_check(not pit.quake_armed(), "no quake before the vein's chipped")
	MHSamples.store.append({"id": 990, "kind": "rock", "rock": "magnetic_vein", "unit": "", "sol": 1, "hours": 13.0, "analysed": false, "findings": []})
	_check(pit.quake_armed(), "choke seen and vein chipped: the quake is armed")
	await _wait(1.0)
	_check(not pit.quake_done, "no quake in daylight")
	world.day_night.set_hour(23.0)
	await _wait(1.5)
	_check(pit.quake_done and MHCaves.open_gates.has("tube_choke"), "the night quake opens the choke")
	_check(root.find_child("Gate_tube_choke", true, false) == null, "the choke's plug is gone")
	_check(notes.is_open("tube_quake"), "the quake raises a thought")
	_check(MHCaves.magnetism(vein2) > .9 and MHCaves.warmth(pull_floor) > .8, "past the choke: the thick vein pulls and the floor is warm")
	world.day_night.set_hour(12.0)
	p.global_position = near
	await _wait(1.0)
	_check(notes.is_open("tube_open"), "the opened choke raises a thought")
	p.global_position = pull_floor
	await _wait(1.0)
	print("warm floor: warmth %.2f cold %s power_rate %.2f underground %.2f" % [suit.warmth(), suit.cold(), suit.power_rate(), suit.underground()])
	_check(not suit.cold() and suit.power_rate() < 1.1, "the heater eases off on the warm floor")
	_check(notes.is_open("tube_deep"), "the warm floor raises a thought")
	_check(MHSamples.rock_at(vein2) == "magnetic_vein", "the second vein chips")
	# The playtest checklist ticks itself (docs/pit-prototype.md §10).
	var list = world.playtest_checklist
	_check(list != null, "the Pit prototype shows the playtest checklist")
	if list != null:
		# A core still in your case counts (29 Nov playtest: only unloaded ones did).
		MHSamples.case_items.append({"id": 991, "kind": "ice_core", "unit": "pit_ice_band", "depth_m": 10.0, "sol": 1, "hours": 13.0, "analysed": false, "findings": []})
		_check(MHSamples.sample_label(MHSamples.case_items[-1]).contains("pale band"), "the bag says which ice it is")
		await _wait(.8)
		_check(list.done.has("pit_ice"), "checklist ticks a carried ice core")
		print("checklist done: ", list.done)
		for id in ["tube_in", "vein", "choke", "quake", "deep"]: _check(list.done.has(id), "checklist ticks " + id)
		_check(not list.done.has("lab"), "but not the Lab before a read")
		_check(list.export_state().done == list.done, "the checklist saves its ticks")
	# Saved and loaded: the choke stays open.
	var state: Dictionary = pit.export_state()
	MHCaves.open_gates = []
	var again: Node = (pit.get_script() as GDScript).new()
	again.setup(world, state)
	_check(MHCaves.open_gates.has("tube_choke") and bool(again.quake_done), "a save keeps the choke open")
	again.free()
	print("tube test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
