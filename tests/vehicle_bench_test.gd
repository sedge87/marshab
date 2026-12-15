extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const MHLocker := preload("res://scripts/locker.gd")
const ROVER := preload("res://scripts/crew_rover.gd")
const BENCH := preload("res://scripts/vehicle_bench.gd")

# Loop slice 4 (docs/archive/design-notes/subnautica-loop-gap.md): the buggy wreck scanned, then
# stripped for magnetite; the Garage plan from the scan; the cargo trike and
# its rack; the Garage's vehicle bench building from the pack.
# Run with: godot --headless --path . --script res://tests/vehicle_bench_test.gd
var failures := 0

class BayTrike extends "res://scripts/crew_rover.gd":
	func _in_bay() -> bool: return true

class FakeLens extends Node:
	var scanned := {}

class FakeWorld extends Node:
	var slate_lens: Node
	var trike: Node
	var buggy: Node
	var outposts: Node
	var player: Node
	var built := []
	func build_vehicle(kind: String, at: Vector3, yaw: float) -> Node:
		built.append([kind, at, yaw])
		var n := Node3D.new()
		set(kind, n)
		add_child(n)
		return n
	func open_vehicle_bench() -> void: pass

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHChapterOne.reset()
	MHPack.reset(); MHMaterials.reset(); MHLocker.reset()
	MHItems.carried.clear()
	var world := FakeWorld.new()
	world.add_to_group("habitat_world")
	world.slate_lens = FakeLens.new()
	world.add_child(world.slate_lens)
	root.add_child(world)
	await process_frame
	# The wreck: scannable, not strippable until scanned.
	var wreck: CharacterBody3D = ROVER.new()
	wreck.setup(null, "buggy")
	world.add_child(wreck)
	await process_frame
	wreck.make_wreck()
	_check(wreck.is_in_group("scannable") and str(wreck.get_meta("scan_id")) == "buggy_wreck", "the buggy wreck is scannable")
	_check(str(wreck.interaction_prompt().get("primary", "")).contains("Strip"), "its prompt: strip its motors (%s)" % str(wreck.interaction_prompt()))
	_check(not wreck.interact() and str(wreck.repair) == "part", "not before it's scanned")
	# 6 Dec: the Garage's dock is scanned by hauler s01 (docs/archive/design-notes/timed-plans-pass.md), not a gift once the base runs.
	_check(MHChapterOne.learn_after("loop_free").is_empty(), "the Garage dock is not sent")
	var dock: Array = MHChapterOne.learn_after("scan:kit_rover_charger")
	_check(dock.has("rover_charger") and int(MHChapterOne.stock.get("rover_charger", 0)) == 0, "scanning the haulers' dock teaches it, with no free copy (%s)" % str(dock))
	world.slate_lens.scanned["buggy_wreck"] = 1
	_check(wreck.interact() and MHItems.carried.count("magnetite") == 2 and str(wreck.repair) == "stripped", "stripped: two magnetite in the pack")
	_check(not wreck.is_in_group("scannable") and not wreck.interaction_prompt().has("primary"), "a hulk now, nothing more to do")
	var saved: Dictionary = wreck.export_state()
	_check(str(saved.repair) == "stripped", "the strip is saved")
	# The Vehicle Yard's buggy: parked flat, its locator on the Signal lens.
	var yard_buggy: CharacterBody3D = ROVER.new()
	yard_buggy.setup(null, "buggy")
	world.add_child(yard_buggy)
	await process_frame
	yard_buggy.park_flat()
	_check(yard_buggy.is_in_group("signal_source") and str(yard_buggy.get_meta("signal_id")) == "yard_buggy" and not yard_buggy.is_in_group("scannable"), "the yard's buggy: a locator on the Signal lens")
	_check(str(yard_buggy.interaction_prompt().label).contains("parked") and str(yard_buggy.interaction_prompt().get("primary", "")).contains("Bridge"), "parked, flat: bridge it from your suit (%s)" % str(yard_buggy.interaction_prompt()))
	_check(yard_buggy.interact() and not yard_buggy.wrecked and not yard_buggy.is_in_group("signal_source"), "bridged: it wakes, and its locator goes quiet")
	yard_buggy.queue_free()
	# The trike: open, with a rack.
	var trike: CharacterBody3D = ROVER.new()
	trike.setup(null, "trike")
	world.add_child(trike)
	_check(not trike.sealed() and trike.label() == "Cargo trike", "the cargo trike: open")
	_check(bool(trike._field) and (trike._wheels.has("fr") or trike._wheels.has("fl")) and trike._wheels.has("rl") and trike._wheels.has("rr") and trike._yoke != null and trike._boards.size() == 2, "its model: three wheels, the bars, the footboards (%s)" % str(trike._wheels.keys()))
	_check(str(trike.interaction_prompt().get("secondary", "")).contains("rack"), "beside it: open the cargo rack")
	MHLocker.ensure(ROVER.RACK_ID, ROVER.RACK_ID)
	_check(MHLocker.size_of(ROVER.RACK_ID) == Vector2i(6, 4) and MHLocker.label_of(ROVER.RACK_ID).contains("RACK"), "its rack: 6 × 4")
	trike.queue_free()
	# The bench.
	var bench: Node = BENCH.new().setup(world)
	world.add_child(bench)
	var rows: Array = bench.rows()
	_check(rows.size() == 1 and str(rows[0].state) == "short", "the bench: the trike only (the buggy's found at the Vehicle Yard), short of parts (%s)" % str(rows.map(func(r): return r.state)))
	MHItems.carried.clear()
	for k in ["basalt", "basalt", "basalt", "copper", "copper", "copper", "copper", "salt"]: MHItems.carried.append(k)
	MHMaterials.carried["hematite"] = 30.0
	MHPack.sync()
	_check(str(bench.rows()[0].state) == "ready", "parts in the pack: the trike's ready (%s)" % str(bench.rows()[0]))
	_check(bench.start("trike") and str(bench.building) == "trike" and MHItems.carried.is_empty(), "building, the parts used")
	bench._process(61.0)
	_check(world.built.size() == 1 and str(world.built[0][0]) == "trike" and str(bench.building) == "", "a minute later it rolls out")
	_check(str(bench.rows()[0].state) == "have", "one trike at a time")
	# Slice 6: add-ons, their plans from fragments, fitted at the bench.
	var bay: CharacterBody3D = BayTrike.new()
	bay.setup(null, "trike")
	world.add_child(bay)
	await process_frame
	var fits: Array = bench.addon_rows().filter(func(r): return r.vehicle == bay)
	# Sand tyres joined the trike's add-ons on 6 Dec (11308d0, gear that opens places): four now.
	var fit_ids: Array = fits.map(func(r): return str(r.id))
	fit_ids.sort()
	_check(fit_ids == ["rack_extension", "range_pack", "sand_tyres", "solar_wing"] and fits.all(func(r): return str(r.state) == "locked"), "a parked trike: four add-ons, no plans yet (%s)" % str(fits.map(func(r): return [r.id, r.state])))
	MHChapterOne.known["range_pack"] = "scanned"
	MHChapterOne.known["rack_extension"] = "scanned"
	_check(not bay.fit_addon("range_pack"), "short of finds")
	var drain: float = bay._drain_per_m()
	for k in ["copper", "copper", "magnetite", "copper"]: MHItems.carried.append(k)
	MHPack.sync()
	_check(bay.fit_addon("range_pack") and bay.has_addon("range_pack") and MHItems.count("magnetite") == 0, "the range pack fitted, its finds taken")
	_check(is_equal_approx(drain / bay._drain_per_m(), ROVER.RANGE_PACK), "40%% further on a charge (%.3f)" % (drain / bay._drain_per_m()))
	_check(bay.fit_addon("rack_extension") and MHLocker.size_of(ROVER.RACK_ID) == Vector2i(8, 5), "the rack extension: 8 × 5 (%s)" % str(MHLocker.size_of(ROVER.RACK_ID)))
	_check(not bay.fit_addon("dune_wheels"), "dune wheels are the HabRover's")
	print("vehicle_bench_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
