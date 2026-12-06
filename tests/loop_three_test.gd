extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const MHLocker := preload("res://scripts/locker.gd")
const ROVER := preload("res://scripts/crew_rover.gd")
const BENCH := preload("res://scripts/equipment_bench.gd")
const TIERS := preload("res://scripts/machine_tiers.gd")
const SURVEY := preload("res://scripts/survey_console.gd")
const SIM := preload("res://scripts/habitat_sim.gd")
const MHResources := preload("res://scripts/mh_resources.gd")

# 6 Dec, three loop pieces:
#  - the HabRover: scan its wreck, make named parts at the equipment bench, fit
#    them from the pack and the trike's rack;
#  - Mk II machines: scanned far out, upgraded in place with the extra parts;
#  - the Survey room: a sweep puts every outcrop of a kind in range on the map.
# Run with: godot --headless --path . --script res://tests/loop_three_test.gd
var failures := 0

class FakeLens extends Node:
	var scanned := {}

class FakeBuilder extends Node:
	var zones: Array = []
	var placed_interior: Array = []
	var placed_surface: Array = []
	func interior_state(pid: String) -> Dictionary:
		for list in [placed_interior, placed_surface, zones]:
			for item in list:
				if str(item.get("placement_id", "")) == pid: return (item.get("state", {}) as Dictionary).duplicate()
		return {}
	func set_interior_state(pid: String, key: String, value: Variant) -> void:
		for list in [placed_interior, placed_surface, zones]:
			for item in list:
				if str(item.get("placement_id", "")) == pid:
					var st: Dictionary = item.get("state", {})
					st[key] = value
					item["state"] = st
	func _zone_at_point(_p: Vector2) -> Dictionary: return {}

class FakeKnown extends Node:
	var things := {}
	var origin := Vector2(100, 200)
	func learn(id: String, kind: String, at: Vector2, n: String, _who := "you", _source := "") -> bool:
		things[id] = {"kind": kind, "at": at, "name": n}
		return true
	func set_down(_id: String, _n: String, _at: Vector3, _kind := "left") -> void: pass

class FakeOutcrops extends Node:
	const KINDS := {"gypsum": {"name": "Gypsum-veined slab"}, "clay": {"name": "Clay mound"}}
	var spots := [
		{"id": "oc_gypsum_0", "kind": "gypsum", "at": Vector3(100, 0, 0)},
		{"id": "oc_gypsum_1", "kind": "gypsum", "at": Vector3(900, 0, 0)},
		{"id": "oc_gypsum_2", "kind": "gypsum", "at": Vector3(0, 0, 300)},
		{"id": "oc_clay_0", "kind": "clay", "at": Vector3(50, 0, 0)}]
	var used := {"oc_gypsum_2": true}
	func _ready() -> void: add_to_group("outcrops")
	func spent(id: String) -> bool: return used.has(id)
	func label(kind: String) -> String: return str(KINDS[kind].name)

class FakeWorld extends Node:
	var slate_lens: Node
	var builder: Node
	var known: Node
	var crew_rover: Node
	var lifepod: Node
	var suit: Node
	var player: Node
	func vehicle_fixed(_v: Node) -> void: pass
	func open_survey() -> void: pass

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHChapterOne.reset()
	MHGame.game_mode = "survival"
	MHPack.reset(); MHMaterials.reset(); MHLocker.reset()
	MHItems.carried.clear()
	var world := FakeWorld.new()
	world.add_to_group("habitat_world")
	world.slate_lens = FakeLens.new(); world.add_child(world.slate_lens)
	world.builder = FakeBuilder.new(); world.add_child(world.builder)
	world.known = FakeKnown.new(); world.add_child(world.known)
	root.add_child(world)
	await process_frame
	print("new rules on: ", MHChapterOne.on())

	# ---- The HabRover ----
	var rover: CharacterBody3D = ROVER.new()
	rover.setup(null, "rover")
	world.add_child(rover)
	world.crew_rover = rover
	await process_frame
	rover.make_wreck()
	_check(rover.is_in_group("scannable") and str(rover.get_meta("scan_id")) == "habrover_wreck", "the HabRover's wreck is scannable")
	_check(str(rover.interaction_prompt().label).contains("scan it"), "before the scan it says to scan it (%s)" % str(rover.interaction_prompt().label))
	world.slate_lens.scanned["habrover_wreck"] = true
	var bench: Node = BENCH.new().setup(world)
	world.add_child(bench)
	bench.learn_parts()
	_check(bench.part_rows().size() == 3, "the bench lists its three parts")
	for k in ["ore", "basalt"]: pass
	MHMaterials.carried["hematite"] = 20.0
	MHItems.carried.append("basalt")
	_check(bench.start("rover_hub"), "the bench makes a wheel hub")
	bench.finish()
	_check(MHItems.carried.has("rover_hub"), "the hub's in the pack")
	_check(str(rover.interaction_prompt().label).contains("needs"), "the wreck says what it still needs (%s)" % str(rover.interaction_prompt().label))
	# The rest: one more hub, the battery, two seals; one hub rides on a trike's rack.
	MHItems.carried.append_array(["rover_battery", "rover_seal", "rover_seal"])
	var trike: CharacterBody3D = ROVER.new()
	trike.setup(null, "trike")
	world.add_child(trike)
	await process_frame
	trike.global_position = rover.global_position + Vector3(6, 0, 0)
	MHLocker.ensure(str(trike.RACK_ID), str(trike.RACK_ID))
	MHLocker._put(str(trike.RACK_ID), {"kind": "rover_hub", "label": "Wheel hub", "source": "item", "ref": ""})
	_check(rover.parts_short().is_empty(), "with the trike's rack beside it, nothing's short (%s)" % str(rover.parts_short()))
	_check(rover._work_on_wreck() and not rover.wrecked, "fitted: it drives again")
	_check(not MHItems.carried.has("rover_hub") and MHLocker.items(str(trike.RACK_ID)).is_empty(), "the parts came from the pack and the rack")

	# ---- Mk II ----
	var tiers: Node = TIERS.new().setup(world)
	world.add_child(tiers)
	world.builder.placed_interior.append({"placement_id": "gen1", "id": "oxygen_generator", "position": Vector3.ZERO, "state": {}})
	var gen := Node3D.new()
	gen.set_meta("interior_placement_id", "gen1")
	gen.set_meta("equipment_id", "oxygen_generator")
	world.add_child(gen)
	MHItems.carried.append_array(["clay", "clay", "copper", "copper"])
	_check(tiers.claim_label(gen) == "", "unknown Mk II: E stays the machine's own")
	tiers.learn("oxygen_generator")
	_check(tiers.claim_label(gen).begins_with("Upgrade to Mk II"), "known and the parts on hand: E upgrades (%s)" % tiers.claim_label(gen))
	_check(tiers.claim(gen, "interact") and bool(world.builder.interior_state("gen1").get("mk2", false)), "upgraded in place")
	_check(MHItems.count("clay") == 0 and tiers.claim_label(gen) == "", "it took the parts, and won't upgrade twice")
	var sim: Object = SIM.new()
	var basic: Dictionary = sim._item_record("oxygen_generator", MHResources.item("oxygen_generator"), {}, 0)
	var better: Dictionary = sim._item_record("oxygen_generator", MHResources.item("oxygen_generator"), {"mk2": true}, 0)
	_check(is_equal_approx(float(better.o2), float(basic.o2) * 2.0) and is_equal_approx(float(better.power), float(basic.power)), "Mk II: twice the oxygen, same power (%.1f vs %.1f)" % [float(better.o2), float(basic.o2)])
	world.builder.placed_interior.append({"placement_id": "fab1", "id": "fabricator", "position": Vector3.ZERO, "state": {"mk2": true}})
	_check(is_equal_approx(MHChapterOne.fabricator_speed(world.builder, "fab1"), 2.0), "a Print Shop Mk II prints twice as fast")
	var saved: Dictionary = TIERS.export_state()
	TIERS.reset()
	TIERS.load_state(saved)
	_check(TIERS.known.has("oxygen_generator"), "what you know of Mk IIs is saved")
	var scans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scannables.json")).objects
	var outposts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/outposts.json"))
	var finds: Array = (outposts.kit_finds.list as Array).map(func(f): return str(f.scan))
	for m in TIERS.MK2:
		var scan := "kit_mk2_" + str(m)
		_check(finds.has(scan) and str(scans.get(scan, {}).get("mk2", "")) == str(m), "a robot's %s Mk II stands out there to scan" % str(m))

	# ---- The Survey room ----
	var oc := FakeOutcrops.new()
	world.add_child(oc)
	var survey: Node = SURVEY.new().setup(world)
	world.add_child(survey)
	await process_frame
	var found: Array = survey.sweep("gypsum", Vector3.ZERO)
	_check(found.size() == 1 and str(found[0].id) == "oc_gypsum_0", "500 m: one gypsum slab (the far one's out of range, the spent one's skipped) (%s)" % str(found.map(func(s): return s.id)))
	_check(world.known.things.has("survey:oc_gypsum_0") and str(world.known.things["survey:oc_gypsum_0"].name).contains("survey"), "it's on the map")
	world.builder.placed_surface.append({"placement_id": "m1", "id": "survey_mast", "position": Vector3(20, 0, 0)})
	found = survey.sweep("gypsum", Vector3.ZERO)
	_check(found.size() == 2, "a survey mast beside it: 1.5 km, both slabs")
	survey.sweep("clay", Vector3.ZERO)
	_check(not world.known.things.has("survey:oc_gypsum_0") and world.known.things.has("survey:oc_clay_0"), "a new sweep replaces the last one's marks")
	_check(MHRoomTypes.ROOMS.has("survey") and str(MHRoomTypes.ROOMS.survey.key) == "survey_console", "the Survey room's key is the console")

	print("loop_three_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
