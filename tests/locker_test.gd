extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHLocker := preload("res://scripts/locker.gd")

# The base's lockers (scripts/locker.gd, docs/archive/design-notes/inventory.md step 2): sizes,
# moving things between the pack and a locker (and where they land), Stow
# all, a crate's part going to a locker when the pack is full, the Lab and
# the hopper reaching lockers nearby, and a locker surviving a save.
# Run with: godot --headless --path . --script res://tests/locker_test.gd
var failures := 0

class FakeBuilder extends RefCounted:
	var placed_interior: Array = []

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	MHChapterOne.reset()
	MHSamples.reset(); MHPack.reset(); MHRepairKit.reset(); MHMaterials.reset(); MHLocker.reset()
	var builder := FakeBuilder.new()
	builder.placed_interior = [
		{"placement_id": "suit_1", "id": "suit_locker", "position": Vector3(0, 0, 0)},
		{"placement_id": "stores_1", "id": "stores_locker", "position": Vector3(40, 0, 0)}]
	MHLocker.ensure("suit_1", "suit_locker")
	MHLocker.ensure("stores_1", "stores_locker")
	_check(MHLocker.size_of("suit_1") == Vector2i(8, 6) and MHLocker.size_of("stores_1") == Vector2i(10, 6), "suit 8 × 6, stores 10 × 6")
	# Into the locker and back, landing where dropped.
	MHSamples.take("ice_core", Vector2(1, 2), 1.0, {"depth_m": 1.2})
	var core_key := "s:%d" % int(MHSamples.case_items[0].id)
	_check(not MHLocker.from_pack("suit_1", core_key, Vector2i(7, 4), false), "an ice core won't hang off the locker's edge")
	_check(MHLocker.from_pack("suit_1", core_key, Vector2i(7, 3), false), "an ice core into the locker")
	_check(MHSamples.case_items.is_empty() and MHPack.items().is_empty() and MHLocker.items("suit_1").size() == 1, "gone from the pack, in the locker")
	var lkey: String = MHLocker.items("suit_1")[0].key
	_check(int(MHLocker.placed("suit_1")[lkey].x) == 7 and int(MHLocker.placed("suit_1")[lkey].y) == 3, "where it was dropped")
	_check(MHLocker.to_pack("suit_1", lkey, Vector2i(2, 0), true), "back into the pack, turned")
	_check(MHSamples.case_items.size() == 1 and int(MHPack.placed[core_key].x) == 2 and bool(MHPack.placed[core_key].turned), "the pack has it where it was dropped (%s)" % str(MHPack.placed))
	# Parts and rock across.
	MHRepairKit.add_part("relay")
	MHMaterials.carried["hematite"] = 20.0
	MHPack.sync()
	_check(MHLocker.from_pack("stores_1", "r:hematite#1", Vector2i(0, 0), false), "a lump of rock into the stores locker")
	_check(is_equal_approx(MHMaterials.carried_kg(), 10.0), "10 kg left carried")
	# Stow all: samples and rock to the stores, parts into the locker.
	var notes := MHLocker.stow_all("suit_1")
	_check(MHPack.items().is_empty(), "stowed: the pack's empty")
	_check(MHSamples.store.size() == 1 and is_equal_approx(MHMaterials.ore_kg(), 10.0), "the sample and the rock in the base's stores")
	_check(MHLocker.items("suit_1").filter(func(i): return str(i.source) == "part").size() == 1 and not notes.is_empty(), "the relay in the locker")
	# A crate's part: pack first, then a locker.
	_check(MHLocker.add_part(builder, "fuse") == "pack", "a part goes to the pack when it fits")
	var guard := 0
	while MHPack.room_for("part") and guard < 40:
		MHRepairKit.add_part("seal_ring")
		guard += 1
	_check(MHLocker.add_part(builder, "fuse") == "locker", "pack full: the part goes to a locker")
	# The Lab and the hopper reach lockers nearby (16 m), not far ones.
	MHSamples.unload()
	MHSamples.take("regolith", Vector2(1, 1), 1.0)
	MHPack.sync()
	MHPack.drop(MHPack.items().filter(func(i): return str(i.source) == "part")[0].key)
	MHSamples.take("regolith", Vector2(1, 1), 1.0)
	var s_key := "s:%d" % int(MHSamples.case_items[0].id)
	MHLocker.from_pack("stores_1", s_key, MHLocker.first_fit("stores_1", Vector2i.ONE).x * Vector2i(1, 0) + MHLocker.first_fit("stores_1", Vector2i.ONE).y * Vector2i(0, 1), false)
	_check(MHLocker.samples_near(builder, Vector3(2, 0, 0)) == 0 and MHLocker.samples_near(builder, Vector3(38, 0, 0)) == 1, "the Lab sees samples in a locker nearby only")
	var store_before := MHSamples.store.size()
	_check(MHLocker.samples_to_store(builder, Vector3(38, 0, 0)) == 1 and MHSamples.store.size() == store_before + 1, "and takes them into the store")
	_check(is_equal_approx(MHLocker.rock_near(builder, Vector3(38, 0, 0)), 10.0), "the hopper sees the stores locker's rock")
	var ore_before := MHMaterials.ore_kg()
	MHLocker.rock_to_store(builder, Vector3(38, 0, 0))
	_check(is_equal_approx(MHMaterials.ore_kg(), ore_before + 10.0) and is_equal_approx(MHLocker.rock_near(builder, Vector3(38, 0, 0)), 0.0), "and takes it to the ore store")
	# A save: through JSON, like the real one.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(MHLocker.export_state()))
	var count := MHLocker.items("suit_1").size()
	var first: String = MHLocker.placed("suit_1").keys()[0]
	var at: Dictionary = MHLocker.placed("suit_1")[first].duplicate()
	MHLocker.load_state(saved)
	_check(MHLocker.items("suit_1").size() == count and int(MHLocker.placed("suit_1")[first].x) == int(at.x), "a locker comes back as packed")
	_check(MHLocker.to_pack("suit_1", first, MHPack.first_fit(Vector2i.ONE).get("x", 0) * Vector2i(1, 0) + MHPack.first_fit(Vector2i.ONE).get("y", 0) * Vector2i(0, 1), false) or not MHPack.room_for("part"), "and its things still come out")
	print("locker_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)
