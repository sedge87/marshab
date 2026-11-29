extends SceneTree

# The Pit prototype (docs/pit-prototype.md §2-7, built 28 Nov): the pit's
# zones and what the hammer finds; GAR-Y's Look there pins; his work reserve
# and its rescue share; rigging a rope on the west lip, riding it down and
# GAR-Y winching after you; the tube profile; who can reach you when you're
# down; what you dropped; and the new-game start, when data/pit_start.state
# has been written.
# Run with: godot --headless --path . --script res://tests/pit_prototype_test.gd
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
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

func _ground(p: Vector2, h := 0.0) -> Vector3:
	return Vector3(p.x, preload("res://scripts/pit_walls.gd").ground(p.x, p.y) + h, p.y)   # the full pit's rock where it stands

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
	var reach = world.rescue_reach
	var g = world.scout_rover
	var p: CharacterBody3D = world.player
	_check(pit != null and not is_inf(pit.centre.x), "the pit site is built")
	if pit == null: return quit(1)
	var c: Vector2 = pit.centre
	var full: bool = pit.model_mode   # the full pit model (docs/pit-prototype.md §12)
	# Spots on the pit in its own frame: (x, z) model metres on the full pit, metres from the centre on the old one.
	var at := func(full_pit: Vector2, old: Vector2) -> Vector2: return pit.to_site(full_pit) if full else c + old

	# ---------- the pit ----------
	_check(pit.rim_y - pit.floor_y > 9.0, "the pit is about 12 m deep (%.1f)" % (pit.rim_y - pit.floor_y))
	_check(pit.zone_at(c) == "floor" and pit.rock_at(at.call(Vector2(20, -19.6), Vector2(-15.5, 0))) == "solid" and pit.rock_at(at.call(Vector2(33, -18.4), Vector2(15.5, 0))) == "loose", "floor; the anchor lip rings, the east rim thuds")
	if full:
		_check(pit.zone_at(at.call(Vector2(17.6, 6.45), Vector2.ZERO)) == "ramp" and pit.zone_at(at.call(Vector2(40.72, -2.65), Vector2.ZERO)) == "ramp" and pit.has_ramp, "a ramp you can walk (and he can drive) down (%s, %s)" % [pit.zone_at(at.call(Vector2(17.6, 6.45), Vector2.ZERO)), pit.zone_at(at.call(Vector2(40.72, -2.65), Vector2.ZERO))])
		_check(pit.zone_at(at.call(Vector2(33, -16.6), Vector2.ZERO), pit.rim_y) != "overhang" and pit._slab == null, "no crumbling lip: the edge holds (29 Nov)")
		_check(pit.get_node_or_null("PitModel") != null, "the pit model is in")
	else:
		_check(pit.zone_at(c + Vector2(-3, 8)) == "ledge" and pit.zone_at(c + Vector2(0, -14)) == "slope", "the ledge to the south, the rubble slope to the north")
	_check(pit.tube_mouth() != Vector3.INF and (pit._slab != null) == pit.CRUMBLING_LIP, "the tube's mouth, and the east overhang only if the crumbling lip is on")
	_check(not is_inf(pit.sky_centre.x) and pit.sky_depth() > 5.0, "the small skylight along the tube is cut (%.1f m deep)" % pit.sky_depth())
	_check(c.distance_to(pit.sky_centre) > 150.0 and pit.rock_at(pit.sky_centre + Vector2(pit.sky_radius.x * 1.2, 0)) == "solid", "it's well off from the pit, and its lip rings")
	var sky_anchor := _ground(pit.sky_centre + Vector2(pit.sky_radius.x * 1.25, 0))
	_check(ropes.plan(sky_anchor).ok, "a rope can go down it (%s)" % str(ropes.plan(sky_anchor).why))
	_check((full or pit.get_node_or_null("RockWalls") != null) and pit.get_node_or_null("SkylightWalls") != null, "rock faces on the pit and the skylight")
	var band_spot: Vector3 = pit.band_spot()
	_check(band_spot != Vector3.INF and pit.in_band(band_spot) and pit.band_depth() > 7.0, "the pale band is in the wall, within reach of the floor (%.0f m down)" % pit.band_depth())

	# ---------- Look there ----------
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.global_position = _ground(c + Vector2(-30, 0), 1.0)
	g.global_position = _ground(c + Vector2(-27, 2), .4)
	await _wait(.6)
	_check(g.order("investigate", _ground(c)).is_empty() and g.task == "investigate", "Look there at the pit floor goes")
	if full:   # the full pit's banks: he stops up top, short of the drop
		_check(g.task_goal.y > pit.rim_y - 3.0 and pit.zone_at(Vector2(g.task_goal.x, g.task_goal.z)) != "floor", "he looks from short of the edge, not over it (%s, %.1f below the rim)" % [pit.zone_at(Vector2(g.task_goal.x, g.task_goal.z)), pit.rim_y - g.task_goal.y])
	else:
		_check(Vector2(g.task_goal.x, g.task_goal.z).distance_to(c) > pit.radius.x + 2.0, "he looks from short of the edge, not over it")
	await _wait_until(60.0, func(): return g.task.is_empty())
	var seen: Dictionary = world.known.thing("obs_%d_%d" % [roundi(c.x), roundi(c.y)])
	_check(not seen.is_empty() and str(seen.kind) == "observation" and str(seen.facts[0]).begins_with("Drop about"), "a pin with a drop, in facts (%s)" % str(seen.get("facts", [])))
	_check(g.global_position.y > pit.rim_y - 2.0, "and he's still up on the plain")
	_check(g.available_orders().has("investigate"), "Look there is in his hold-G wheel")
	# The tube from up on the plain, with no rope down: he looks from the rim
	# (the full pit has a ramp: he'd drive down, tried below).
	if not full:
		_check(g.order("investigate", pit.tube_mouth()).is_empty() and g.task == "investigate", "the tube from the rim: a look, not a run")
		await _wait_until(60.0, func(): return g.task.is_empty())
		var mouth: Vector3 = pit.tube_mouth()
		var rim_look: Dictionary = world.known.thing("obs_%d_%d" % [roundi(mouth.x), roundi(mouth.z)])
		_check(str(rim_look.get("facts", [])).contains("rope"), "and his pin says he needs a rope down (%s)" % str(rim_look.get("facts", [])))
		_check(g.global_position.y > pit.rim_y - 2.0, "still up top")

	# ---------- the reserve ----------
	var spare: float = g.reserve
	_check(g.spend("winch").is_empty() and absf(g.reserve - (spare - .2)) < .001, "a winch spends 20%")
	g.reserve = .4
	_check(not g.spend("winch").is_empty() and absf(g.reserve - .4) < .001, "but not into the rescue share")
	g.reserve = 1.0

	# ---------- a rope down the west lip ----------
	var anchor := _ground(at.call(Vector2(24, -19.4), Vector2(-16.3, 0)))
	_check(not ropes.plan(_ground(at.call(Vector2(24, -16.5), Vector2(-14.5, 0)))).ok, "no anchor on the wall face")
	_check(ropes.plan(anchor).ok, "an anchor on the lip, within reach of the edge")
	await ropes._set_anchor(anchor)
	_check(ropes.routes.is_empty(), "no line kit, no anchor")
	ropes.add_line_kit()
	var kit: Node = world.get("field_kit")
	if kit != null:   # the field kit is chapter one's (crate games); this test runs Creative
		_check(kit.has("line"), "the line kit is in your field kit (key 6)")
		kit.select(5)
		_check(kit.held == "line" and ropes._rigging(), "and in hand it rigs")
		kit.select(5)
	ropes._strike(anchor)
	_check(str(ropes.rung.get(ropes._cell(anchor), "")) == "solid", "the hammer rings on the west lip")
	await ropes._set_anchor(anchor)
	_check(ropes.routes.size() == 1 and ropes.ropes == 0 and ropes.anchors == 1, "set: a rope and an anchor used")
	var r: Dictionary = ropes.routes[0]
	var under := 0
	for q in ropes.path_of(r):
		if q.y < preload("res://scripts/pit_walls.gd").ground(q.x, q.z) - .02: under += 1
	_check(under == 0, "the rope lies on the wall, never under it (%d points under)" % under)
	p.process_mode = Node.PROCESS_MODE_INHERIT
	p.global_position = (r.top as Vector3) + Vector3(-1.5, 1.0, 0)
	g.global_position = _ground(Vector2((r.top as Vector3).x - 6, (r.top as Vector3).z + 3), .4)
	await _wait(.5)
	await ropes.clip_on(r.id, true)
	_check(ropes.on_rope() and bool(p.get_meta("on_rope")), "clipped on at the top")
	var buried := 0
	for k in 11:
		ropes._s = ropes._total * k / 10.0
		var body: Vector3 = ropes.off_face(ropes._at(ropes._s), .45, .95)
		if body.y - .95 < MHSiteTerrain.height(body.x, body.z) - .02: buried += 1
	_check(buried == 0, "riding it, you stay above the ground (%d of 11 under)" % buried)
	ropes._s = ropes._total
	ropes._step_off(false)
	_check(p.global_position.y < pit.floor_y + 2.0 and not bool(p.get_meta("on_rope")), "stepped off on the floor")
	await _wait(1.2)
	_check(g.linked, "the anchor's relay carries the link down")
	_check(not reach.check().ok, "one anchor: he couldn't bring you up")
	_check(g.order("come").is_empty() and g.task == "goto", "Come here, on another level, is a trip")
	await _wait_until(60.0, func(): return g.task.is_empty())
	_check(g.global_position.y < pit.floor_y + 2.0 and g.global_position.distance_to(p.global_position) < 6.0 and (full or absf(g.reserve - .8) < .001), "he came down to you (%.1f m off, reserve %.2f)" % [g.global_position.distance_to(p.global_position), g.reserve])

	# ---------- the tube ----------
	var before_tube: float = g.reserve
	_check(g.order("investigate", pit.tube_mouth()).is_empty() and g.task == "tube", "Look there at the mouth: the tube run")
	await _wait_until(120.0, func(): return g.task.is_empty())
	var trace: Dictionary = world.known.thing("tube_profile")
	_check(g.tube_profiled and (trace.get("points", []) as Array).size() > 5, "a tube profile on the map")
	var lead: Dictionary = world.known.thing("tube_skylight")
	_check(not lead.is_empty() and str(lead.kind) == "find" and "you" in (lead.who as Array), "and it points to where the tube opens: a lead on your map")
	_check(absf(g.reserve - (before_tube - .15)) < .001, "deep radar spent 15%")

	# ---------- down ----------
	var second := anchor + Vector3(0, 0, 1.2)
	second.y = _ground(Vector2(second.x, second.z)).y
	ropes._strike(second)
	await ropes._set_anchor(second)
	_check(ropes.rescue_rated(ropes.routes[0]) and reach.check().ok, "two anchors: rescue-rated, and he could reach you")
	g._start("survey", g.global_position + Vector3(10, 0, 0)); g._ordered = true
	_check(not reach.check().ok, "not while he's on a job")
	g._end_task()
	MHSamples.case_items = [{"id": 900, "kind": "rock"}]
	_check(not reach.leave_finds(p.global_position).is_empty() and MHSamples.case_items.is_empty(), "what you'd picked up stays where you fell")
	_check(reach.pick_up(0) and MHSamples.case_items.size() == 1, "and you can pick it up again")

	# ---------- falls ----------
	var was_health: float = world.body.health
	p._hard_fall(10.5)
	_check(world.body.health < was_health - 20.0 and world.body.health > 0.0, "an 8-10 m drop hurts (health %d)" % roundi(world.body.health))
	world.body.health = 100.0

	# ---------- saved ----------
	var state: Dictionary = world.current_state()
	_check(state.pit_prototype and state.rope_routes.routes.size() == 1 and state.gary.has("reserve") and state.gary.tube_profiled, "the prototype flag, routes, reserve and the tube are saved")
	world.queue_free()
	await process_frame

	# ---------- the new-game entry ----------
	if MHGame.pit_start_ready():
		MHSaves_dir()
		_check(MHGame.start_pit_prototype(), "the Pit prototype start loads")
		var w2 = load("res://scenes/mars_world.tscn").instantiate()
		root.add_child(w2)
		for i in 30: await process_frame
		await _wait(3.0)
		var c2: Vector2 = w2.pit_site.centre
		var you := Vector2(w2.player.global_position.x, w2.player.global_position.z)
		_check(MHGame.pit_prototype and you.distance_to(c2) > 50.0 and you.distance_to(c2) < 90.0, "you start a short walk from the pit (%.0f m)" % you.distance_to(c2))
		_check(w2.rope_routes.ropes >= 1 and w2.scout_rover.global_position.distance_to(w2.player.global_position) < 8.0, "with a line kit and GAR-Y beside you")
		_check(not MHSamples.benches(w2.builder).is_empty() and not MHChapterOne.fabricators(w2.builder).is_empty(), "the base has a Lab bench and a Print Shop")
		_check(not MHSaves_path().is_empty(), "and the first save is made")
		var kit2: Node = w2.get("field_kit")
		_check(kit2 != null and kit2.has("line"), "the line kit is a slot in your field kit (key 6)")
		if kit2 != null:
			kit2.select(5)
			_check(kit2.held == "line" and w2.rope_routes._rigging(), "and in hand, it rigs")
		_check(w2.rope_routes.can_clip("none") == false, "no clipping on to a rope that isn't there")
		await _cut_check(w2)
	else:
		print("(no data/pit_start.state: the start isn't checked; write it with MH_EXPORT_PIT_START=1 on the opening slice test)")

	if failures == 0:
		print("Pit prototype test passed: the pit's zones and rock, Look there pins from short of the edge, the reserve keeps its rescue share, a rope rigged on the west lip and ridden down, GAR-Y winching after you on Come here, the tube profile, who can reach you, what you dropped, saving, and the start.")
	quit(1 if failures > 0 else 0)

## Cutting ice by hand (scripts/ice_cut.gd): four clean strikes and a prise.
func _cut_check(w: Node) -> void:
	var tools: Node = w.get("sample_tools")
	_check(tools != null and tools.get("ice_cut") != null, "the ice cut is there")
	if tools == null or tools.get("ice_cut") == null: return
	var cut: Node = tools.ice_cut
	var pit = w.pit_site
	MHSamples.case_items.clear()
	var spot: Vector3 = pit.band_spot()
	cut._rock = {"point": spot, "key": "pit_band:test", "cave": {}, "band": true}
	cut._centre = spot; cut._normal = Vector3(0, 0, -1); cut._right = Vector3.RIGHT; cut._up = Vector3.UP
	cut._cut.clear(); cut.active = true; cut._build()
	for side in ["top", "right", "bottom", "left"]:
		cut._beat = .8
		cut._strike(side)
	_check(cut._cut.size() == 4 and cut._cracks() == 0, "four clean strikes score the block")
	cut._free()
	await _wait(.3)
	_check(MHSamples.case_items.size() == 1 and bool(MHSamples.case_items[0].get("intact", false)) and str(MHSamples.case_items[0].get("unit", "")) == "pit_ice_band", "prised out: an intact band sample in the case (%s)" % str(MHSamples.case_items))
	MHSamples.case_items.clear()

# Saves from this test go to a scratch folder, not your own.
func MHSaves_dir() -> void:
	var saves := preload("res://scripts/saves.gd")
	MHGame.save_directory = "user://test_saves_pit"
	DirAccess.make_dir_recursive_absolute(MHGame.save_directory)
	saves.current_path = ""

func MHSaves_path() -> String:
	return preload("res://scripts/saves.gd").current_path
