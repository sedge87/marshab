extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const BENCH := preload("res://scripts/equipment_bench.gd")
const SUIT := preload("res://scripts/suit.gd")
const VISOR := preload("res://scripts/suit_visor.gd")
const LIFEPOD := preload("res://scripts/lifepod.gd")

# Slice 8 (docs/archive/design-notes/subnautica-loop-gap.md, 6 Dec): the Workshop's equipment bench.
# Its plan from scanning W-2's field bench; upgrades by the material rule or
# from data drives; a job into the pack; one per slot; the lamp heads' beams;
# the visor slot; the mineral visor's read; the lander printer handing over.
# Run with: godot --headless --path . --script res://tests/equipment_bench_test.gd
var failures := 0

class FakePlayer extends Node3D:
	var flashlight := SpotLight3D.new()
	func _init() -> void:
		flashlight.spot_range = 20.0
		flashlight.spot_angle = 30.0
		flashlight.light_energy = 2.0
		add_child(flashlight)

class FakePod extends Node:
	var held := {}

class FakeWorld extends Node:
	var lifepod: Node
	var suit: Node
	var player: Node3D
	var equipment_bench: Node
	var builder: Node
	func open_equipment_bench() -> void: pass

class FakeRock extends Node3D:
	var outcrops := true
	var kind := "gypsum"

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHChapterOne.reset()
	MHGame.game_mode = "survival"
	MHPack.reset(); MHMaterials.reset()
	MHItems.carried.clear()
	var world := FakeWorld.new()
	world.lifepod = FakePod.new()
	world.add_child(world.lifepod)
	world.player = FakePlayer.new()
	world.add_child(world.player)
	var suit: Node = SUIT.new()
	suit.world = world
	world.suit = suit
	# Not in the tree: its own clock wants the real world; wear() and the lamp don't.
	var bench: Node = BENCH.new().setup(world)
	world.equipment_bench = bench
	world.add_child(bench)
	root.add_child(world)
	await process_frame
	var rules := MHChapterOne.on()
	print("new rules on: ", rules)

	# The data: W-2's bench at s04, three drives, the visor slot.
	var outposts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/outposts.json"))
	var finds: Array = (outposts.kit_finds.list as Array).map(func(f): return str(f.scan))
	_check(finds.has("kit_equipment_bench"), "W-2's field bench stands out there to scan")
	var drives := []
	for s in outposts.stops.list:
		for h in s.holds: if str(h).begins_with("drive:"): drives.append(str(h).substr(6))
	for id in ["lamp_long", "lamp_uv", "visor_mineral"]: _check(drives.has(id), "a drive at a stop holds the %s" % id)
	_check(MHItems.SLOTS.has("visor") and MHItems.slot_of("visor_range") == "visor" and MHItems.slot_of("lamp_uv") == "lamp", "a visor slot; heads go in the lamp slot")
	_check(int(SUIT.SLOTS) == MHItems.SLOTS.size(), "the suit has a slot for each")
	for id in ["lamp", "big_bottle", "scrubber", "cape"]: _check(LIFEPOD.AT_BENCH.has(id), "the lander printer hands %s to the bench" % id)

	if rules:
		# Before the scan: no bench.
		_check(not bench.bench_known(), "no bench plan on day one")
		MHChapterOne.learn_after("scan:kit_equipment_bench")
		_check(bench.bench_known(), "scanning W-2's bench teaches it")
		# The material rule: copper and silica held → the wide and red heads, the rangefinder.
		world.lifepod.held = {"copper": true, "silica": true}
		var ids: Array = bench.rows().map(func(r): return str(r.id))
		_check(ids.has("lamp_wide") and ids.has("lamp_red") and ids.has("visor_range"), "copper and silica held: wide, red, rangefinder (%s)" % str(ids))
		_check(not ids.has("lamp_amber"), "no amber head before iron and gypsum")
		_check(not ids.has("lamp_long") and not ids.has("visor_mineral"), "found ones wait for their drives")
		_check(int(bench.still_out_there()) == 8, "eight print files out there (three suit pieces, the 8 x 6 frame, the big jump pack, the line launcher, the demodulator, the thermal core) (%d)" % int(bench.still_out_there()))
		world.lifepod.held["ore"] = true
		bench.learn("lamp_long")
		ids = bench.rows().map(func(r): return str(r.id))
		_check(ids.has("lamp_long"), "its drive pulled: the long-throw head")

	# A job: the pack's copper and silica go, the head comes out in the pack.
	for k in ["copper", "silica", "silica"]: MHItems.carried.append(k)
	_check(bench.start("lamp_wide"), "the bench takes the job")
	_check(MHItems.count("copper") == 0 and MHItems.count("silica") == 0, "it took the materials")
	_check(not bench.start("lamp_red"), "one job at a time")
	bench.finish()
	_check(MHItems.carried.has("gear:lamp_wide"), "the wide head is in the pack")
	_check(str(bench.rows().filter(func(r): return str(r.id) == "lamp_wide")[0].state) == "have", "and the bench says you have one")

	# 7 Dec: the lander printer's everyday gear and kit, made at a base too.
	world.lifepod.held = {"ore": true, "copper": true, "basalt": true, "silica": true}
	var gear_ids: Array = bench.rows().map(func(r): return str(r.id))
	_check(gear_ids.has("air_pack") and gear_ids.has("boots"), "iron, copper, basalt held: the air bottle and lope boots (%s)" % str(gear_ids))
	var kit_ids: Array = bench.kit_rows().map(func(r): return str(r.id))
	_check(kit_ids.has("beacon") and not kit_ids.has("fertiliser"), "beacon stakes, not fertiliser before gypsum (%s)" % str(kit_ids))
	for k in ["basalt", "copper"]: MHItems.carried.append(k)
	_check(bench.start("beacon"), "the bench takes a stake job")
	bench.finish()
	_check(MHItems.count("beacon") == 2, "two beacon stakes in the pack (%d)" % MHItems.count("beacon"))
	MHItems.carried.append("copper")
	MHMaterials.carried["hematite"] = 10.0   # iron rides as rock weight
	var air_row: Array = bench.rows().filter(func(r): return str(r.id) == "air_pack")
	_check(bench.start("air_pack"), "and a spare air bottle (%s, short %s)" % [str(air_row[0].state) if not air_row.is_empty() else "none", str(MHItems.short_of(bench.recipe("air_pack")))])
	bench.finish()
	_check(MHItems.carried.has("gear:air_pack"), "the air bottle is in the pack")

	# Worn: one head at a time; each shapes the beam; off, the bare lamp's back.
	var lamp: SpotLight3D = (world.player as FakePlayer).flashlight
	_check(suit.wear("lamp_long"), "wear the long-throw head")
	_check(is_equal_approx(lamp.spot_range, 60.0), "its beam reaches 60 m (%.1f)" % lamp.spot_range)
	_check(not suit.wear("lamp_wide"), "no second head in the lamp slot")
	suit.unwear("lamp_long")
	_check(is_equal_approx(lamp.spot_range, 20.0) and is_equal_approx(lamp.light_energy, 2.0), "off: the bare lamp again")
	suit.wear("lamp_red")
	_check(lamp.light_color.r > .9 and lamp.light_color.g < .3 and lamp.light_energy < 1.0, "the red head: dim and red")
	suit.unwear("lamp_red")
	_check(lamp.light_color == Color.WHITE, "off: white again")
	_check(suit.wear("visor_mineral") and str(suit.visor()) == "visor_mineral", "a visor goes on beside the lamp")

	# The mineral visor names an outcrop.
	var visor: Node = VISOR.new().setup(world)
	world.add_child(visor)
	var rock := FakeRock.new()
	world.add_child(rock)
	_check(str(visor.mineral_of(rock, Vector3.ZERO)).contains("gypsum"), "the mineral visor names gypsum (%s)" % str(visor.mineral_of(rock, Vector3.ZERO)))

	# Saved and loaded.
	var saved: Dictionary = bench.export_state()
	var again: Node = BENCH.new().setup(world)
	again.load_state(saved)
	_check((again.learned as Dictionary).has("lamp_long") == (bench.learned as Dictionary).has("lamp_long"), "what you learned is saved")

	print("equipment_bench_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
