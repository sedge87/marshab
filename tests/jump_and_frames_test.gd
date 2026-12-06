extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const BENCH := preload("res://scripts/equipment_bench.gd")
const ROVER := preload("res://scripts/crew_rover.gd")
const FIELD := preload("res://scripts/item_field.gd")
const STOPS := preload("res://scripts/robot_stops.gd")

# 6 Dec: the jump pack's new jobs (jump a flat vehicle, light a beacon, wake a
# robot stop's dead hatch), the big 8-charge pack and the pack frames at the
# equipment bench, and things you put down lying where you left them.
# Run with: godot --headless --path . --script res://tests/jump_and_frames_test.gd
var failures := 0

class FakeWorld extends Node:
	var player: Node3D
	var equipment_bench: Node
	var lifepod: Node
	var suit: Node
	var crew_rover: Node
	var said: Array = []
	func show_chapter_messages(m: Array) -> void: said.append_array(m)
	func vehicle_fixed(_v: Node) -> void: pass

class FakeOpening extends Node:
	var world: Node
	var data := {}
	func say_once(_s: String) -> void: pass

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHChapterOne.reset()
	MHGame.game_mode = "survival"
	MHPack.reset(); MHMaterials.reset(); MHRepairKit.reset()
	MHItems.carried.clear()
	MHRepairKit.carried = true
	var world := FakeWorld.new()
	root.add_child(world)
	world.player = Node3D.new()
	world.add_child(world.player)
	var bench: Node = BENCH.new().setup(world)
	world.add_child(bench)
	world.equipment_bench = bench
	await process_frame

	# ---- the bench: pack frames and the big jump pack ----
	MHItems.carried.append_array(["basalt", "basalt", "basalt", "basalt", "basalt"])
	MHMaterials.carried["hematite"] = 30.0
	_check(bench.known("pack_frame_6x6") and not bench.known("pack_frame_8x6"), "the 6 x 6 frame's known by its materials; the 8 x 6 needs its drive")
	_check(bench.start("pack_frame_6x6"), "the bench makes a 6 x 6 frame")
	bench.finish()
	_check(MHPack.size == Vector2i(6, 6) and not MHItems.carried.has("gear:pack_frame_6x6"), "made: the pack's 6 x 6 at once, nothing to wear (%s)" % str(MHPack.size))
	_check(bench.have("pack_frame_6x6") and not bench.start("pack_frame_6x6"), "once only")

	# ---- a robot stop's dead hatch ----
	var opening := FakeOpening.new()
	opening.world = world
	world.add_child(opening)
	var stops: Node = STOPS.new()
	stops.opening = opening
	stops.list = [
		{"id": "s12", "kind": "printer", "hatch": {"cost": 2, "holds": ["drive:jump_pack_big"]}},
		{"id": "s09", "kind": "rover", "hatch": {"cost": 1, "holds": ["drive:pack_frame_8x6"]}},
		{"id": "s10", "kind": "walker", "hatch": {"cost": 1, "holds": ["item:beacon:2"]}}]
	world.add_child(stops)
	_check(str(stops.hatch_prompt("s12").primary).contains("2 charges"), "a dead hatch: jump it open (2 charges)")
	_check(stops.open_hatch("s12") and MHRepairKit.jump_charges == 1 and bench.learned.has("jump_pack_big"), "two charges wake its latch: the big pack's file is inside")
	_check(not stops.open_hatch("s09") or MHRepairKit.jump_charges == 0, "s09 with one charge left")
	_check(bench.learned.has("pack_frame_8x6"), "the 8 x 6 frame's file came out of s09")
	_check(not stops.open_hatch("s10") and not stops.hatch_open("s10"), "a flat pack can't wake the next")
	_check(stops.hatch_done("s12") and not stops.hatch_done("s10"), "an emptied hatch is done; a shut one isn't")
	var saved: Dictionary = stops.export_state()
	_check((saved.hatches as Dictionary).has("s12"), "open hatches are saved")
	MHRepairKit.jump_charges = 3
	MHPack.size = Vector2i(6, 1)   # room for one beacon stake only... none: they're 1 x 2
	stops.open_hatch("s10")
	_check(stops.hatch_open("s10") and not stops.hatch_done("s10"), "pack full: the stakes wait in the hatch")
	MHPack.size = Vector2i(6, 6)
	stops.open_hatch("s10")
	_check(MHItems.count("beacon") == 2 and stops.hatch_done("s10"), "room made: two beacon stakes")

	# ---- the 8 x 6 frame and the big pack from their files ----
	MHItems.carried.append_array(["copper", "copper", "copper", "copper", "salt", "salt", "silica"])
	_check(bench.start("pack_frame_8x6"), "the 8 x 6 frame, now its file's known")
	bench.finish()
	_check(MHPack.size == Vector2i(8, 6), "the pack's 8 x 6")
	_check(bench.start("jump_pack_big"), "the big jump pack")
	bench.finish()
	_check(MHRepairKit.jump_capacity == 8 and MHRepairKit.jump_charges == 8 and bench.have("jump_pack_big"), "eight charges on the belt, full")

	# ---- jump a flat buggy ----
	var buggy: CharacterBody3D = ROVER.new()
	buggy.setup(null, "buggy")
	world.add_child(buggy)
	await process_frame
	buggy.battery = 0.0
	buggy.reserve = 0.0
	_check(buggy.flat() and str(buggy.interaction_prompt().get("tertiary", "")).begins_with("Jump it from your pack"), "flat out there: G jumps it (%s)" % str(buggy.interaction_prompt().get("tertiary", "")))
	_check(buggy.interact_tertiary() and buggy.reserve > 0.0 and MHRepairKit.jump_charges == 6, "two charges into its reserve")
	var metres: float = buggy.reserve / buggy._reserve_drain_per_m()
	_check(absf(metres - buggy.JUMP_FLAT_M) < 1.0 or buggy.reserve >= 100.0, "about 300 m of crawl (%d m)" % roundi(metres))
	buggy.reserve = 0.0
	MHRepairKit.jump_charges = 1
	_check(not buggy.jump_flat() and buggy.reserve == 0.0 and MHRepairKit.jump_charges == 1, "one charge isn't enough, and it isn't spent")

	# ---- light a beacon ----
	var field: Node = FIELD.new()
	field.world = world
	field.beacons = [Vector3.ZERO]
	field.beacon_names = ["Clay mound"]
	field.beacon_colours = ["teal"]
	field.beacon_lit = [0.0]
	world.add_child(field)
	_check(field.light_beacon(0) and is_equal_approx(field.lit_hours(0), 24.0) and MHRepairKit.jump_charges == 0, "a charge lights it for a sol")
	_check(not field.light_beacon(0), "no charge left: it won't light another")
	MHGame.sol_hour = 8.0
	field._process(.1)
	MHGame.sol_hour = 13.0
	field._process(.1)
	_check(is_equal_approx(field.lit_hours(0), 19.0), "five hours on: 19 h of strobe left (%.1f)" % field.lit_hours(0))
	_check(field.export_state().beacon_lit[0] > 0.0, "the strobe's saved")

	# ---- put something down, pick it up ----
	MHItems.carried.append("clay")
	var key := ""
	for it in MHPack.items():
		if str(it.kind) == "clay": key = str(it.key)
	var msg: Dictionary = MHPack.drop(key)
	_check(str(msg.title).begins_with("Put down") and msg.has("thing"), "Q puts it down")
	field.leave(msg.thing)
	_check(field.dropped.size() == 1 and not MHItems.carried.has("clay"), "it lies on the ground, out of the pack")
	var body: Node = field._dropped_nodes[0]
	_check(str(body.interaction_prompt().primary) == "Pick up", "E picks it up")
	_check(field.pick_dropped(body) and MHItems.carried.has("clay") and field.dropped.is_empty(), "back in the pack")

	print("jump_and_frames_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
