extends SceneTree

# 6 Dec playtest: machines (solar arrays, the intake...) are placed outside in
# first person from the B wheel, anywhere at any angle; the site plan keeps
# only the hab's shape (Rooms, Structure).
# Run with: godot --headless --path . --script res://tests/machine_placement_test.gd
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	load("res://scripts/mars_world.gd").new_game_opening = 5
	MHGame.site_id = "region"; MHGame.game_mode = "survival"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	var b: BuildController = world.builder
	var tabs: Array = b.CATEGORIES.map(func(c): return str(c[0]))
	_check(tabs == ["rooms", "structure"], "the site plan has only Rooms and Structure (%s)" % str(tabs))
	_check(b.CELL_SITE_KINDS.is_empty(), "no machine snaps to cells")
	MHChapterOne.stock["solar_array"] = 1
	MHChapterOne.stock["regolith_intake"] = 1
	MHChapterOne.made["solar_array"] = true
	MHChapterOne.made["regolith_intake"] = true
	# Find open ground near the lander that takes a machine.
	var spot := Vector2.INF
	var why := ""
	for r in [14.0, 20.0, 28.0, 36.0]:
		for k in 12:
			var p: Vector3 = world.lander.global_position + Vector3(cos(TAU * k / 12.0) * r, 0, sin(TAU * k / 12.0) * r)
			why = b.machine_reason("solar", Vector2(p.x, p.z), .7)
			if why.is_empty(): spot = Vector2(p.x, p.z); break
		if spot != Vector2.INF: break
	_check(spot != Vector2.INF, "somewhere near the lander takes a solar array (last: %s)" % why)
	if spot == Vector2.INF:
		print("machine_placement_test: %d FAILED" % failures)
		quit(failures); return
	_check(b.machine_readout("solar", spot, .7).begins_with("SOLAR"), "the ghost reads its noon output")
	_check(b.machine_visual("solar", .7).get_child_count() > 0, "a ghost of the real model")
	_check(b.place_machine("solar", spot, .7), "placed")
	var zone := b.machine_at(spot + Vector2(.4, 0))
	_check(not zone.is_empty() and str(zone.kind) == "solar", "found at the spot")
	_check(is_equal_approx(float(zone.get("yaw", 0.0)), .7) and (zone.get("at", Vector2.INF) as Vector2).distance_to(spot) < .01, "kept at its own angle and spot, not snapped (%s)" % str(zone))
	_check(MHChapterOne.available("solar_array", b) == 0, "the printed copy is used")
	_check(not b.machine_reason("regolith_intake", spot, 0.0).is_empty(), "nothing else on top of it")
	_check(b.remove_machine(zone), "taken down")
	_check(b.machine_at(spot).is_empty() and MHChapterOne.available("solar_array", b) == 1, "gone, its copy back on the wheel")
	# A room, a ladder up its wall from outside, and solar on its roof.
	var c := Vector2i(roundi(spot.x / b.CELL), roundi(spot.y / b.CELL))
	var cells := [c, c + Vector2i(1, 0), c + Vector2i(0, 1), c + Vector2i(1, 1)]
	b.habitat_base_y = b._terrain_height(Vector3(spot.x, 0, spot.y)) + .35
	b.zones.append({"kind": "living", "cells": cells, "door_direction": Vector2i(0, 1), "cost": 0})
	b._rebuild()
	var wall := Vector3((c.x - .5) * b.CELL - .1, b.habitat_base_y + 1.0, (c.y + .5) * b.CELL)
	var target := b.ladder_target_at(wall)
	_check(not target.is_empty(), "aiming at the outside wall finds a bay")
	MHChapterOne.feedstock_kg = 5000.0
	MHChapterOne.settle_regolith(b)
	var store := MHChapterOne.feedstock_kg
	_check(b.ladder_reason(target).is_empty(), "a ladder fits there (%s)" % b.ladder_reason(target))
	_check(b.place_ladder_at(target), "ladder up")
	_check(MHChapterOne.feedstock_kg < store, "it took its regolith (%s of %s)" % [MHChapterOne.feedstock_kg, store])
	var roof := Vector3((c.x + .5) * b.CELL, b.habitat_base_y + b.ROOF_TOP, (c.y + .5) * b.CELL)
	_check(b.roof_at(roof) and not b.roof_at(Vector3(roof.x, b.habitat_base_y, roof.z)), "the roof is told from the floor")
	_check(b.machine_reason("regolith_intake", Vector2(roof.x, roof.z), 0.0, true) != "", "only solar on a roof")
	_check(b.machine_readout("solar", Vector2(roof.x, roof.z), PI, true).begins_with("ON THE ROOF"), "the ghost says it's on the roof")
	_check(b.place_machine("solar", Vector2(roof.x, roof.z), PI, true), "solar on the roof (%s)" % b.machine_reason("solar", Vector2(roof.x, roof.z), PI, true))
	var up := b.machine_at(Vector2(roof.x, roof.z), true)
	_check(not up.is_empty() and bool(up.get("roof", false)), "it's a roof array")
	_check(b.remove_machine(up), "and comes down from up there")
	var on_ladder := Vector3(target.mid.x, b.habitat_base_y + 1.0, target.mid.y)
	var li := b.ladder_index_at(on_ladder)
	_check(li >= 0, "the ladder's found by aiming at it")
	b.remove_ladder(li)
	MHChapterOne.settle_regolith(b)
	_check(b.ladder_index_at(on_ladder) < 0 and is_equal_approx(MHChapterOne.feedstock_kg, store), "ladder down, its regolith back (%s)" % MHChapterOne.feedstock_kg)
	print("machine_placement_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
