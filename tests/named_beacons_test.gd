extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const FIELD := preload("res://scripts/item_field.gd")
const NAMER := preload("res://scripts/beacon_name_screen.gd")

# 6 Dec (Subnautica's beacons): a planted stake gets a name (a guess in the
# box) and a colour; the compass marks it by name at any distance; E renames,
# F pulls it up; saved, and older saves' beacons become "Beacon N", amber.
# Run with: godot --headless --path . --script res://tests/named_beacons_test.gd
var failures := 0

class FakeWorld extends Node:
	var player: Node3D
	var item_field: Node
	var opened := []
	func open_beacon_namer(i: int) -> void: opened.append(i)

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHPack.reset()
	MHItems.carried.clear()
	var world := FakeWorld.new()
	world.player = Node3D.new()
	world.add_child(world.player)
	root.add_child(world)
	var field: Node = FIELD.new().setup(world, {})
	world.item_field = field
	await process_frame

	field.plant_beacon()
	await process_frame
	_check(field.beacons.size() == 1 and str(field.beacon_names[0]) == "Beacon 1", "planted, with a guess: %s" % str(field.beacon_names))
	_check(world.opened == [0], "the name box opens for it")
	field.set_beacon(0, "  Ice by the scarp  ", "teal")
	_check(str(field.beacon_names[0]) == "Ice by the scarp" and str(field.beacon_colours[0]) == "teal", "named and coloured")
	field.set_beacon(0, "", "green")
	_check(str(field.beacon_names[0]) == "Ice by the scarp", "a blank name keeps the old one")

	# The compass: by name, its colour, at any distance.
	var far := Vector3(0, 0, 5000)
	var marks: Array = field.compass_markers(far)
	_check(marks.size() == 1 and str(marks[0].label) == "ICE BY THE SCARP" and bool(marks[0].always), "on the compass by name (%s)" % str(marks))
	_check(not marks.is_empty() and (marks[0].colour as Color).is_equal_approx(field.BEACON_COLOURS["green"]) and float(marks[0].distance) > 4900.0, "in its colour, 5 km away")
	var body: Node = field._beacon_nodes[0]
	_check(str(body.interaction_prompt().label).contains("Ice by the scarp") and str(body.interaction_prompt().primary) == "Rename it", "E on it: rename (%s)" % str(body.interaction_prompt()))

	# The name screen saves what's typed.
	var namer: Control = NAMER.new().setup(world).for_beacon(0)
	root.add_child(namer)
	await process_frame
	namer._text = "Home trail 1"
	namer._colour = "red"
	namer._save()
	_check(str(field.beacon_names[0]) == "Home trail 1" and str(field.beacon_colours[0]) == "red", "the screen saves the name and colour")

	# A second guess doesn't repeat a name; saving and loading keep them.
	field.plant_beacon()
	_check(str(field.beacon_names[1]) == "Beacon 2", "the next guess: Beacon 2 (%s)" % str(field.beacon_names))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(field.export_state()))
	var again: Node = FIELD.new().setup(world, saved)
	_check(again.beacon_names == ["Home trail 1", "Beacon 2"] and str(again.beacon_colours[0]) == "red", "saved and loaded")
	var old: Node = FIELD.new().setup(world, {"beacons": [[1, 0, 1], [5, 0, 5]]})
	_check(old.beacon_names == ["Beacon 1", "Beacon 2"] and old.beacon_colours == ["amber", "amber"], "an older save's beacons: Beacon N, amber")

	# F pulls it up: gone from the compass, the stake back in the pack.
	field.pull_up(field._beacon_nodes[0])
	_check(field.beacons.size() == 1 and field.beacon_names == ["Beacon 2"] and MHItems.carried.has("beacon"), "pulled up: its name goes with it")

	print("named_beacons_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
