extends SceneTree

# Run with: tools/run_tests.sh opening_save_roundtrip_test
# M2.1, issue S4: a live version 5 opening saved to a named save FILE and
# loaded back at three points, with the game's in-memory stores wiped in
# between so only what's in the file can bring them back:
#   1. after the first print (stakes), before the pad is repaired
#   2. Walker 1 called and sent to home site A, before the hab is placed
#   3. the hab set down at site A with its life support, terminal and Print Shop
# At each point the opening's progress and the resources (feedstock, known
# plans, stock, pack, materials, rations, rooms and furniture) must match.
# Saves go to this run's own folder, never the real saves.
const SAVES := preload("res://scripts/saves.gd")
const BUILD_RULES := preload("res://scripts/build_rules.gd")
const ITEMS := preload("res://scripts/items.gd")

var failures := 0

func _check(ok: bool, what: String) -> void:
	if ok: print("ok: ", what)
	else:
		failures += 1
		print("FAIL: ", what)

func _world(saved := {}) -> Node:
	MHGame.site_id = "region"; MHGame.game_mode = "survival"; MHGame.pending_save_state = saved; MHGame.landing_target = Vector2.INF
	if saved.is_empty(): MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	return world

## What must survive a save and load at every point.
func _snapshot(world: Node) -> Dictionary:
	var op = world.outposts
	var known: Array = MHChapterOne.known.keys()
	known.sort()
	var carried: Array = ITEMS.carried.duplicate()
	carried.sort()
	var materials := {}
	for k in MHMaterials.carried: materials[k] = snappedf(float(MHMaterials.carried[k]), .01)
	var furniture := {}
	for item in world.builder.placed_interior: furniture[str(item.id)] = int(furniture.get(str(item.id), 0)) + 1
	var hab: Dictionary = BUILD_RULES.module_zone(world.builder, "w1")
	var cells: Array = (hab.get("cells", []) as Array).map(func(c): return str(c))
	cells.sort()
	return {
		"opening_version": int(world.opening_version),
		"first_printed": bool(op.first_printed), "pad_ran": bool(op.pad_ran), "library": bool(op.library),
		"walker_called": bool(op.walker_called), "home_site": str(op.pad), "home_down": bool(op.home_down),
		"pad_joint": str(op.pad_power.state_of("conn")),
		"feedstock_kg": snappedf(float(MHChapterOne.feedstock_kg), .01), "known_plans": known,
		"stock": MHChapterOne.stock.duplicate(true), "pack": carried, "materials_kg": materials,
		"rations": int(world.lifepod.rations), "rooms": world.builder.zones.size(), "hab_cells": cells,
		"furniture": furniture, "life_support": world.module_life != null,
	}

## Saves to a named file, wipes the in-memory stores, loads the file into a
## new world and compares. Returns the new world (the old one is freed).
func _round_trip(world: Node, label: String) -> Node:
	var before := _snapshot(world)
	var state: Dictionary = world.current_state()
	SAVES.current_path = ""
	var path := SAVES.save_current(state)
	_check(not path.is_empty() and FileAccess.file_exists(path), "%s: saved to a named file (%s)" % [label, path.get_file()])
	var read := SAVES.read_state(path)
	_check(SAVES.state_fingerprint(read) == SAVES.state_fingerprint(state), "%s: the file reads back exactly as written" % label)
	_check(int(SAVES.read_header(path).get("version", 0)) == SAVES.VERSION and int((read.get("opening_days", {}) as Dictionary).get("version", 0)) == 5, "%s: save format %d, opening version 5" % [label, SAVES.VERSION])
	world.queue_free()
	for i in 5: await process_frame
	# Wipe what lives outside the world, so only the file can bring it back.
	MHChapterOne.reset()
	MHChapterOne.feedstock_kg = -1.0
	ITEMS.carried.clear()
	MHMaterials.carried.clear()
	var file_hash := FileAccess.get_sha256(path)
	var again = await _world(read)
	for i in 10: await process_frame
	var after := _snapshot(again)
	for key in before:
		_check(str(after.get(key)) == str(before[key]), "%s: %s kept (%s)" % [label, key, str(after.get(key)) if str(after.get(key)) == str(before[key]) else "was %s, now %s" % [str(before[key]), str(after.get(key))]])
	_check(FileAccess.get_sha256(path) == file_hash, "%s: loading left the file as it was" % label)
	return again

func _initialize() -> void:
	var dir := ProjectSettings.globalize_path("user://opening_roundtrip_saves")
	SAVES.directory_override = dir
	load("res://scripts/mars_world.gd").new_game_opening = 5
	var world = await _world()
	var op = world.outposts
	_check(world.opening_version == 5 and op != null, "a new game plays the version 5 opening")
	if op == null:
		quit(1)
		return
	var wake = root.get_tree().get_first_node_in_group("wake_up")
	if wake != null:
		wake.unbuckle()
		wake.free()
	var g = op.gary_comes()
	if g != null:
		world.first_step.done = true
		g.global_position = world.player.global_position + Vector3(4, 0, 0)
		for i in 5: await process_frame
		op._end_gary_moment()

	# 1. The first print: copper and basalt by the hatch, two beacon stakes.
	var field: Node = world.get("item_field")
	var home_at: Vector3 = world.lander.global_position
	var picked := {}
	for i in (field.spots as Array).size():
		var s: Dictionary = field.spots[i]
		if str(s.kind) in ["copper", "basalt"] and Vector2(s.at.x - home_at.x, s.at.z - home_at.z).length() < 40.0 and not picked.has(str(s.kind)): picked[str(s.kind)] = i
	for k in picked: field.pick_up(int(picked[k]))
	world.lifepod.far_walked = true   # as in outposts_opening_test: stakes wait for the first long walk (T1)
	_check(bool(world.lifepod.print_plan("beacon")), "beacon stakes print")
	world.lifepod._printed()
	_check(op.first_printed and ITEMS.carried.count("beacon") == 2, "the first print: two stakes")
	world = await _round_trip(world, "after the first print")
	op = world.outposts
	_check(op.pad_power.state_of("conn") == "loose" and not op.pad_power.running, "after the first print: the pad's joint still loose, the pad still off")
	_check(str(world.walker.state) == "stalled", "after the first print: Walker 1 still frozen (%s)" % str(world.walker.state))

	# 2. The pad lit, Walker 1 called and sent to site A.
	op.depot.pieces.conn._finish("reseat")
	op.pad_power.tick(.1)
	op.pad_power.press()
	await create_timer(3.4).timeout
	op._walker_moment = op.WALKER_HOLD
	op._hold_on_walker(.1)
	_check(op.walker_called and op.send_walker("A") and op.pad == "A", "the beacon lit, Walker 1 sent to site A (%s)" % str(world.walker.state))
	world = await _round_trip(world, "Walker 1 heading for site A")
	op = world.outposts
	_check(str(world.walker.state) == "heading" and op.pad == "A", "Walker 1 heading for site A: still on its way after loading (%s)" % str(world.walker.state))

	# 3. The hab down at site A.
	var w = world.walker
	w.global_position = w.spot + Vector3(0, 0, 2.0)
	var until := Time.get_ticks_msec() + 15000
	while str(w.state) != "parked" and Time.get_ticks_msec() < until:
		await process_frame
	var b = world.builder
	b.active_base = "w1"
	b.kind = "general"
	b.equipment_id = ""
	b.lesson_done["look"] = true
	var site_cell := Vector2i(roundi(op.pad_spot("A").x / b.CELL) + 2, roundi(op.pad_spot("A").z / b.CELL) - 1)
	world.player.global_position = op.pad_spot("A") + Vector3(40, 2, 40)
	var cells: Array = BUILD_RULES.fixed_cells(b, "general", site_cell)
	var core := {"kind": "general", "cells": cells, "door_direction": b.airlock_direction, "cost": 0}
	BUILD_RULES.placed(b, core)
	b.zones.append(core)
	BUILD_RULES.with_airlock(b, core)
	until = Time.get_ticks_msec() + 30000
	while str(w.state) != "done" and Time.get_ticks_msec() < until:
		await process_frame
	await process_frame
	_check(op.home_down and world.module_life != null, "the hab's down with its life support (%s)" % str(w.state))
	_check(MHChapterOne.placed_count("site_plan_terminal", world.builder) == 1 and MHChapterOne.placed_count("fabricator", world.builder) == 1, "the terminal and the Print Shop stand in the hab")
	world = await _round_trip(world, "the hab down")
	_check(BUILD_RULES.module_zone(world.builder, "w1").size() > 0 and world.outposts.home_down, "the hab down: still down after loading")

	world.queue_free()
	for i in 5: await process_frame
	if failures == 0:
		print("Opening save round trip test passed: after the first print, with Walker 1 heading for its site, and with the hab down, a named save file brings back the opening's progress and every resource.")
	quit(1 if failures > 0 else 0)
