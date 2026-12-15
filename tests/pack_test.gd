extends SceneTree
const MHPack := preload("res://scripts/pack.gd")

# The suit pack (scripts/pack.gd, docs/archive/design-notes/inventory.md step 1): shapes on a
# grid, first fit, room checks for samples, parts and rock, moving and
# turning, leaving things behind, loose things from an old save, and the
# layout surviving a save.
# Run with: godot --headless --path . --script res://tests/pack_test.gd
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	MHChapterOne.reset()
	MHSamples.reset(); MHPack.reset(); MHRepairKit.reset(); MHMaterials.reset()
	_check(MHPack.size == Vector2i(6, 4) and MHPack.items().is_empty(), "an empty 6 × 4 pack")
	var m := MHSamples.take("regolith", Vector2(1, 2), 1.0)
	_check(m.has("sample") and MHPack.placed.size() == 1, "a sample goes in")
	MHSamples.take("ice_core", Vector2(1, 2), 1.0, {"depth_m": 1.2})
	var core_key := "s:%d" % int(MHSamples.case_items[1].id)
	_check(MHPack.placed.has(core_key) and MHPack.taken().size() == 4, "an ice core takes three cells (%d taken)" % MHPack.taken().size())
	MHRepairKit.add_part("relay")
	MHRepairKit.add_part("relay")
	_check(MHPack.items().filter(func(i): return str(i.source) == "part").size() == 2 and MHPack.taken().size() == 6, "two relays, a cell each")
	MHMaterials.carried["hematite"] = 20.0
	MHPack.sync()
	_check(MHPack.items().filter(func(i): return str(i.source) == "ore").size() == 2 and MHPack.taken().size() == 14, "20 kg of rock: two 2 × 2 lumps (%d taken)" % MHPack.taken().size())
	# Turning and moving.
	var spot: Dictionary = MHPack.placed[core_key]
	var turned_ok := MHPack.move(core_key, Vector2i(int(spot.x), int(spot.y)), not bool(spot.turned))
	_check(turned_ok or not MHPack.fits_at(Vector2i(1, 3), Vector2i(int(spot.x), int(spot.y)), not bool(spot.turned), core_key), "R turns it where there's room")
	_check(not MHPack.move(core_key, Vector2i(5, 3), false), "it won't hang off the edge")
	# Fill it: no room says so, and the thing isn't taken.
	var guard := 0
	while MHPack.room_for("regolith") and guard < 40:
		MHSamples.take("regolith", Vector2(3, 3), 1.0)
		guard += 1
	_check(MHPack.taken().size() == 24, "packed full (%d cells)" % MHPack.taken().size())
	var before := MHSamples.case_items.size()
	var full := MHSamples.take("regolith", Vector2(3, 3), 1.0)
	_check(str(full.id) == "pack_full" and MHSamples.case_items.size() == before, "full: no room, nothing taken")
	_check(not MHMaterials.pull_reason("hematite", "k").is_empty() or not MHMaterials.known_rock("hematite"), "no room for another lump")
	# Leave one behind.
	var ore_key := "r:hematite#1"
	var dropped := MHPack.drop(ore_key)
	_check(str(dropped.title).begins_with("Put down") and is_equal_approx(float(MHMaterials.carried.get("hematite", 0.0)), 10.0), "Q: a lump left behind, 10 kg still carried")
	_check(MHPack.room_for("ore"), "and there's room for one again")
	# Home: unloading frees the space.
	MHSamples.unload()
	_check(MHPack.items().filter(func(i): return str(i.source) == "sample").is_empty() and not MHPack.placed.has(core_key), "unloaded: the samples' space is free")
	# The layout survives a save; an old save's overfull load goes loose.
	var saved := MHPack.export_state()
	var key_now: String = MHPack.placed.keys()[0]
	var at_now: Dictionary = MHPack.placed[key_now].duplicate()
	MHPack.load_state(saved)
	MHPack.sync()
	_check(MHPack.placed.has(key_now) and int(MHPack.placed[key_now].x) == int(at_now.x) and int(MHPack.placed[key_now].y) == int(at_now.y), "the layout comes back as packed")
	MHPack.reset()
	for i in 9: MHSamples.case_items.append({"id": 900 + i, "kind": "ice_core", "depth_m": 1.0, "analysed": false})
	MHPack.sync()
	_check(not MHPack.unplaced().is_empty() and MHPack.line().contains("loose"), "an old save's overfull case: what won't fit is loose (%s)" % MHPack.line())
	_check(not MHPack.room_for("part"), "and nothing more goes in until you make room")
	print("pack_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
