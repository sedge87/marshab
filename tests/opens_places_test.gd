extends SceneTree
const MHItems := preload("res://scripts/items.gd")
const MHPack := preload("res://scripts/pack.gd")
const BENCH := preload("res://scripts/equipment_bench.gd")
const ROPES := preload("res://scripts/rope_routes.gd")
const FIELD := preload("res://scripts/item_field.gd")
const ROVER := preload("res://scripts/crew_rover.gd")
const GROUND := preload("res://scripts/ground.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

# 6 Dec, gear that opens places: line kits made at the bench (scanned at s03),
# ropes on any rock edge (not only the pit), the line launcher up a mesa's
# face, relay stakes carrying the link down the lava tube, and sand tyres on
# the buggy for the dune sea. On the real region.
# Run with: godot --headless --path . --script res://tests/opens_places_test.gd
var failures := 0

class FakeBuilder extends Node:
	var placed_interior: Array = []
	func is_inside(_p: Vector3) -> bool: return false

class FakeKnown extends Node:
	signal changed
	var things := {}
	var origin := Vector2.ZERO
	func learn(id: String, kind: String, at: Vector2, n: String, _who := "you", _source := "") -> bool:
		things[id] = {"kind": kind, "at": at, "name": n}
		return true

class FakePlayer extends Node3D:
	func _any_build_mode_active() -> bool: return false

class FakeWorld extends Node:
	var opening_version := 3
	var explore_hud: Node
	var player: Node3D
	var builder: Node
	var known: Node
	var lifepod: Node
	var suit: Node
	var said: Array = []
	func show_chapter_messages(m: Array) -> void: said.append_array(m)

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHGame.site_id = "region_plains"
	MHGame.game_mode = "survival"
	MHChapterOne.reset()
	MHPack.reset(); MHMaterials.reset(); MHItems.carried.clear()
	var zone := MHSiteTerrain.region_zone()
	var origin := Vector2(float(zone.centre[0]), float(zone.centre[1]))
	var world := FakeWorld.new()
	root.add_child(world)
	world.builder = FakeBuilder.new(); world.add_child(world.builder)
	world.known = FakeKnown.new(); world.known.origin = origin; world.add_child(world.known)
	world.player = FakePlayer.new(); world.add_child(world.player)
	var bench: Node = BENCH.new().setup(world)
	world.add_child(bench)
	var ropes: Node = ROPES.new()
	ropes.setup(world, {})
	world.add_child(ropes)
	await process_frame
	print("new rules on: ", MHChapterOne.on())

	# ---- line kits ----
	_check(bench.kit_rows().is_empty(), "no line kits before the surveyors' kit is scanned")
	bench.learn_kit("line_kit")
	MHItems.carried.append_array(["basalt", "basalt", "basalt"])
	MHMaterials.carried["hematite"] = 10.0
	_check(bench.start("line_kit"), "the bench makes a line kit")
	bench.finish()
	_check(MHItems.carried.has("line_kit") and MHPack.shape_of("line_kit") == Vector2i(1, 3), "a line kit in the pack (1 x 3)")
	_check(not MHChapterOne.fabricable().has(MHChapterOne.LINE_KIT), "the Print Shop doesn't print them under the new rules")
	_check(ropes.unpack_kit() and int(ropes.ropes) == 1 and int(ropes.anchors) == 2 and not MHItems.carried.has("line_kit"), "unpacked onto the belt: a rope and two anchors")

	# ---- the small mesa: rope down from the top, launch up from the foot ----
	var mesa := Vector2(-1950.0, 380.0) - origin
	var top_y := MHSiteTerrain.height(mesa.x, mesa.y)
	var lip := Vector2.INF
	var foot := Vector2.INF
	var r := 0.0
	while r < 220.0:
		r += 1.0
		var q := mesa + Vector2(r, 0)
		var y := MHSiteTerrain.height(q.x, q.y)
		if is_inf(lip.x) and top_y - y > 3.0: lip = mesa + Vector2(r - 2.0, 0)
		if not is_inf(lip.x) and is_inf(foot.x) and absf(MHSiteTerrain.height(q.x + 1.0, q.y) - y) < .15 and top_y - y > 20.0: foot = q + Vector2(3, 0)
	print("mesa top %.1f, lip at %s, foot at %s (%.1f)" % [top_y, str(lip), str(foot), MHSiteTerrain.height(foot.x, foot.y) if not is_inf(foot.x) else NAN])
	_check(not is_inf(lip.x) and not is_inf(foot.x), "found the small mesa's lip and foot")
	if not is_inf(lip.x) and not is_inf(foot.x):
		var at := Vector3(lip.x - .6, 0, lip.y)
		at.y = MHSiteTerrain.height(at.x, at.z)
		_check(ropes.rock_here(at) == "solid", "the mesa's caprock rings (%s)" % ropes.rock_here(at))
		var down: Dictionary = ropes.plan(at)
		_check(down.ok, "a rope from the top reaches down (%s, %.0f m)" % [str(down.why), float(down.get("drop", 0.0))])
		var from := Vector3(foot.x, MHSiteTerrain.height(foot.x, foot.y), foot.y)
		var face := Vector3(lip.x + 4.0, 0, lip.y)
		face.y = MHSiteTerrain.height(face.x, face.z)
		var up: Dictionary = ropes.launch_plan(face, from)
		_check(up.ok, "the launcher from the foot: an anchor up top and a rope down to you (%s)" % str(up.get("why", "")))
		if up.ok: _check(float(up.drop) > 15.0 and absf(float((up.bottom as Vector3).y) - from.y) < 4.0, "it's a real climb (%.0f m), ending by you" % float(up.drop))
	_check(ropes.rock_here(Vector3(-650.0 - origin.x, 0, -1640.0 - origin.y)) == "loose", "dune sand thuds: no anchor")

	# ---- relay stakes down the lava tube ----
	var field: Node = FIELD.new()
	field.world = world
	world.add_child(field)
	var tube := {}
	for c in MHCaves.caves():
		if str(c.kind) == "lava_tube" or str(c.id) == "lava_tube": tube = c
	_check(not tube.is_empty(), "the lava tube's there")
	if not tube.is_empty():
		var pts: PackedVector3Array = tube.points
		var deep := Vector3.INF
		var run := 0.0
		var stakes: Array = []
		var next_at := 0.0
		for i in pts.size() - 1:
			var seg := pts[i].distance_to(pts[i + 1])
			while next_at <= run + seg:
				stakes.append(pts[i].lerp(pts[i + 1], (next_at - run) / maxf(seg, .001)))
				next_at += 25.0
			run += seg
			if run > 120.0 and MHCaves.darkness(pts[i + 1] + Vector3.UP) > .9:
				deep = pts[i + 1] + Vector3.UP
				break
		_check(deep != Vector3.INF and not MHCaves.cave_at(deep).is_empty(), "a dark spot well inside")
		if deep != Vector3.INF:
			_check(not field.cave_linked(deep), "no relays: no link down there")
			field.relays = stakes.slice(0, stakes.size() - 2)
			_check(not field.cave_linked(deep), "the chain stops short: still no link")
			field.relays = stakes
			_check(field.cave_linked(deep), "a stake every 25 m from the mouth: linked (%d stakes)" % stakes.size())
			field._mark_relays()
			_check(world.known.things.has("relay:0") and str(world.known.things["relay:0"].kind) == "relay", "the chain's on the map")

	# ---- sand tyres ----
	var buggy: CharacterBody3D = ROVER.new()
	buggy.setup(null, "buggy")
	world.add_child(buggy)
	await process_frame
	var sea := Vector2(-650.0, -1640.0) - origin
	var spot := Vector3.INF
	for k in 40:
		var q := sea + Vector2(k * 7.0, k * 3.0)
		if GROUND.kind_at(q.x, q.y) == "sand":
			spot = Vector3(q.x, MHSiteTerrain.height(q.x, q.y), q.y)
			break
	_check(spot != Vector3.INF, "dune sand in the dune sea")
	if spot != Vector3.INF:
		buggy.global_position = spot
		buggy.speed = 6.0
		for i in 200: buggy._terrain_effects(.1, .6)
		_check(buggy.bogged, "the buggy bogs on dune sand now")
		buggy.bogged = false
		buggy.slip = 0.0
		buggy.addons.append("sand_tyres")
		buggy.speed = 6.0
		for i in 200: buggy._terrain_effects(.1, .6)
		_check(not buggy.bogged, "on sand tyres it doesn't")
	_check(ROVER.ADDONS.sand_tyres.kinds.has("buggy") and ROVER.ADDONS.sand_tyres.kinds.has("trike"), "sand tyres fit the buggy and the trike")

	# ---- the stops ----
	var stops: Dictionary = {}
	for s in JSON.parse_string(FileAccess.get_file_as_string("res://data/outposts.json")).stops.list: stops[str(s.id)] = s
	_check((stops.s03.holds as Array).has("scan:line_kit"), "s03: the surveyors' line kit to scan")
	_check((stops.s07.holds as Array).has("drive:sand_tyres"), "s07: the sand tyres' file")
	_check((stops.s11.hatch.holds as Array).has("drive:line_launcher") and int(stops.s11.hatch.cost) == 2, "s11's 2-charge hatch: the launcher's file")
	_check((stops.s13.holds as Array).has("drive:relay_stake") and (stops.s05.next as Array).has("s13"), "s13 by the tube's mouth: the relay stakes (named in s05's log)")
	_check((stops.s14.holds as Array).has("drive:pack_frame_8x6") and (stops.s11.next as Array).has("s14"), "s14 on the small mesa: the 8 x 6 frame (named in s11's log)")
	var s14 := Vector2(float(stops.s14.at[0]), float(stops.s14.at[1])) - origin
	_check(MHSiteTerrain.height(s14.x, s14.y) > MHSiteTerrain.height(s14.x + 160.0, s14.y) + 20.0, "s14 stands on the mesa's top, well above the plain")

	print("opens_places_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
