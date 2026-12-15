extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const MHLocker := preload("res://scripts/locker.gd")
const MHFinds := preload("res://scripts/finds.gd")

# Loop slice 5 (docs/archive/design-notes/subnautica-loop-gap.md): base recipes by item. A plan's
# named finds come from the pack and lockers near the Print Shop; a job takes
# them, a cancel gives them back; the hydroponics room's silica glazing.
# Run with: godot --headless --path . --script res://tests/base_finds_test.gd
var failures := 0

class FakeBuilder extends RefCounted:
	var placed_interior: Array = []
	var zones: Array = []
	var world: Node = null

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	MHChapterOne.reset()
	MHPack.reset(); MHMaterials.reset(); MHLocker.reset()
	MHItems.carried.clear()
	var builder := FakeBuilder.new()
	builder.placed_interior = [
		{"placement_id": "ps1", "id": "fabricator", "position": Vector3(0, 0, 0)},
		{"placement_id": "near", "id": "stores_locker", "position": Vector3(5, 0, 0)},
		{"placement_id": "far", "id": "stores_locker", "position": Vector3(60, 0, 0)}]
	MHLocker.ensure("near", "stores_locker")
	MHLocker.ensure("far", "stores_locker")
	# The plans carry their finds.
	var cost := MHChapterOne.plan_cost("oxygen_generator")
	_check(int(cost.items.get("clay", 0)) == 2 and int(cost.items.get("copper", 0)) == 2, "the oxygen generator needs 2 clay and 2 copper (%s)" % str(cost.get("items")))
	_check((MHChapterOne.plan_cost("solar_array").get("items", {}) as Dictionary).is_empty(), "the solar array stays kg-only")
	# Counting: the pack and the near locker, not the far one.
	MHItems.carried.append_array(["clay", "copper"])
	MHPack.sync()
	MHLocker.from_pack("near", MHPack.items().filter(func(i): return str(i.kind) == "clay")[0].key, Vector2i(0, 0), false)
	MHItems.carried.append("clay")
	MHPack.sync()
	MHLocker.from_pack("far", MHPack.items().filter(func(i): return str(i.kind) == "clay")[0].key, Vector2i(0, 0), false)
	var at := MHChapterOne.printer_at(builder, "")
	_check(MHFinds.have("clay", builder, at) == 1 and MHFinds.have("copper", builder, at) == 1, "one clay in reach (the far locker's doesn't count), one copper in the pack")
	_check(MHChapterOne.finds_short(cost, builder).contains("1 clay") and MHChapterOne.finds_short(cost, builder).contains("1 copper"), "short: 1 clay, 1 copper (%s)" % MHChapterOne.finds_short(cost, builder))
	MHItems.carried.append_array(["clay", "copper"])
	MHPack.sync()
	_check(MHChapterOne.finds_short(cost, builder).is_empty(), "enough now")
	_check(MHFinds.take(cost.items, builder, at), "taken")
	_check(MHItems.carried.is_empty() and MHLocker.items("near").is_empty() and MHLocker.items("far").size() == 1, "the pack first, then the near locker; the far one untouched")
	MHFinds.give_back(cost.items)
	_check(MHItems.carried.count("clay") == 2 and MHItems.carried.count("copper") == 2, "a cancel gives them back to the pack")
	# The hydroponics room's glazing.
	MHChapterOne.glazing_paid = 0
	builder.zones = [{"kind": "hydroponics", "cells": [Vector2i(0, 0)]}]
	MHItems.carried.clear()
	for i in 4: MHItems.carried.append("silica")
	MHPack.sync()
	MHChapterOne.settle_glazing(builder)
	_check(MHChapterOne.glazing_paid == 1 and MHItems.carried.count("silica") == 0, "a hydroponics room takes 4 silica")
	_check(MHChapterOne.zone_reason("hydroponics", builder).contains("silica"), "another needs 4 more (%s)" % MHChapterOne.zone_reason("hydroponics", builder))
	builder.zones = []
	MHChapterOne.settle_glazing(builder)
	_check(MHChapterOne.glazing_paid == 0 and MHItems.carried.count("silica") == 4, "taken down: the silica back")
	print("base_finds_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
