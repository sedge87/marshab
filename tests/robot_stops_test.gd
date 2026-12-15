extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const MHFragments := preload("res://scripts/fragments.gd")
const ROBOT_STOPS := preload("res://scripts/robot_stops.gd")
const OPENING := preload("res://scripts/outposts_opening.gd")

# Slice 6 (docs/archive/design-notes/subnautica-loop-gap.md): the robots' stalled units. Reading a
# log lights the next locators; a strip gives copper once; fragments learn a
# plan at full count (a spare piece is salvage); a drive gives a cartridge;
# the state round-trips.
# Run with: godot --headless --path . --script res://tests/robot_stops_test.gd
var failures := 0

class FakePod extends Node:
	var got: Array = []
	func learn_cartridge(id: String) -> void: got.append(id)

class FakeOpening extends Node:
	var data: Dictionary = {}
	var world: Node3D
	func to_world(r: Variant) -> Vector3: return Vector3(float(r[0]) * .01, 0, float(r[1]) * .01)

class FakeWorld extends Node3D:
	var lifepod: Node
	var notes: Node = null

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHChapterOne.reset()
	MHPack.reset(); MHMaterials.reset()
	MHItems.carried.clear()
	var world := FakeWorld.new()
	world.lifepod = FakePod.new()
	world.add_child(world.lifepod)
	root.add_child(world)
	var opening := FakeOpening.new()
	opening.world = world
	opening.data = OPENING.load_data()
	world.add_child(opening)
	var stops: Node = ROBOT_STOPS.new()
	opening.add_child(stops)
	stops.setup(opening, {})
	_check(stops.list.size() == 14, "14 stops (%d)" % stops.list.size())
	var kinds := {}
	for s in stops.list: kinds[str(s.kind)] = int(kinds.get(str(s.kind), 0)) + 1
	_check(kinds.size() == 6 and kinds.values().all(func(v): return v >= 2), "six kinds, two or more of each (%s)" % str(kinds))
	# Two ping from the start; the found-by-eye ones never do.
	var pinging: Array = stops.list.filter(func(s): return stops.pinging(str(s.id))).map(func(s): return str(s.id))
	_check(pinging == ["s01", "s02"], "s01 and s02 ping at the start (%s)" % str(pinging))
	_check(not stops.nodes.s03.is_in_group("signal_source"), "a survey line has no locator")
	# The chain: s02's log lights s04, s04's lights s06 and s12.
	_check(bool(stops.nodes.s04.get_meta("signal_off")), "s04 quiet before")
	stops.use("s02")
	_check(not bool(stops.nodes.s04.get_meta("signal_off")), "reading s02 lights s04")
	stops.read_log("s04")
	_check(stops.pinging("s06") and stops.pinging("s12"), "s04 names two")
	# Drives: s02 holds the demodulator's bench file (the suit printer's cartridges were cut 6 Dec).
	_check(str(stops.prompt("s02").get("primary")) == "Pull its data drive", "a drive to pull (%s)" % str(stops.prompt("s02")))
	stops.use("s02")
	_check((world.lifepod as FakePod).got.is_empty(), "no suit-printer cartridge any more (%s)" % str((world.lifepod as FakePod).got))
	# Strip: once.
	_check(not stops.strip("s01"), "can't strip before its log's read")
	stops.read_log("s01")
	var salvage := MHMaterials.salvage_kg
	_check(stops.strip("s01"), "stripped")
	_check(MHItems.count("copper") == 2 and is_equal_approx(MHMaterials.salvage_kg - salvage, 15.0), "2 copper and 15 kg salvage (%d, %.1f)" % [MHItems.count("copper"), MHMaterials.salvage_kg - salvage])
	_check(not stops.strip("s01"), "only once")
	# Fragments: three different pieces learn the surface reactor; a fourth is salvage.
	var scanned := {}
	var ids: Array = []
	for s in stops.list:
		for p in stops.fragments_of(str(s.id)):
			if str(p) == "surface_reactor": ids.append(MHFragments.scan_id("surface_reactor", str(s.id)))
	_check(ids.size() == 3, "three surface reactor pieces out there (%d)" % ids.size())
	var r: Dictionary
	for id in ids:
		var was := MHFragments.known("surface_reactor")
		scanned[id] = 1
		r = MHFragments.scanned_piece(id, scanned, was)
	_check(bool(r.learned) and MHChapterOne.known.get("surface_reactor") == "scanned", "learned at 3 of 3 (%s)" % str(r))
	salvage = MHMaterials.salvage_kg
	scanned["frag:surface_reactor:extra"] = 1
	r = MHFragments.scanned_piece("frag:surface_reactor:extra", scanned, true)
	_check(bool(r.duplicate) and MHMaterials.salvage_kg - salvage > 0.0, "a spare piece is salvage")
	var pieces := get_nodes_in_group("scannable").filter(func(n): return str(n.get_meta("scan_id", "")).begins_with("frag:"))
	_check(pieces.size() == 11, "11 fragment pieces placed (%d)" % pieces.size())
	# Save round trip.
	var saved: Dictionary = stops.export_state()
	var again: Node = ROBOT_STOPS.new()
	opening.add_child(again)
	again.setup(opening, saved)
	_check(again.read.has("s04") and again.drives.has("s02") and again.stripped("s01") and again.pinging("s12"), "the state comes back")
	print("robot_stops_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
