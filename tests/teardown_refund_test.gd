extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const MHLocker := preload("res://scripts/locker.gd")

# 5 Dec (Subnautica-style teardown): a piece placed beyond the free copies takes
# its plan's named finds; taking it down gives them back. Earth's copies, and
# pieces placed before the record existed, give nothing.
# Run with: godot --headless --path . --script res://tests/teardown_refund_test.gd
var failures := 0
const ID := "oxygen_generator"   # 2 clay, 2 copper

class FakeBuilder extends RefCounted:
	var placed_interior: Array = []
	var placed_equipment: Array = []
	var zones: Array = []
	var world: Node = null

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _place(builder: FakeBuilder, n: int) -> void:
	builder.placed_interior.append({"placement_id": "p%d" % n, "id": ID, "position": Vector3(n, 0, 0)})
	MHChapterOne.settle(builder)

func _remove_last(builder: FakeBuilder) -> void:
	builder.placed_interior.pop_back()
	MHChapterOne.settle(builder)

func _initialize() -> void:
	MHGame.showcase = false
	MHGame.rules.cargo = "crates"
	MHChapterOne.reset()
	MHPack.reset(); MHMaterials.reset(); MHLocker.reset()
	MHItems.carried.clear()
	MHMaterials.metal_kg = 1000.0; MHMaterials.salvage_kg = 1000.0
	_check(MHChapterOne.on(), "crate rules on")
	var builder := FakeBuilder.new()
	MHChapterOne.stock[ID] = 1    # one came from Earth
	MHChapterOne.made[ID] = true
	MHChapterOne.known[ID] = "sent"
	# Earth's copy: nothing taken, nothing back.
	MHItems.carried.append_array(["clay", "clay", "copper", "copper"])
	MHPack.sync()
	_place(builder, 1)
	_check(MHItems.carried.size() == 4 and MHChapterOne.finds_paid.is_empty(), "Earth's copy takes no finds")
	_remove_last(builder)
	_check(MHItems.carried.size() == 4 and MHChapterOne.take_finds_back().is_empty(), "taking Earth's copy down gives none")
	# A second copy beyond the free one pays its finds, and gets them back.
	_place(builder, 1)
	_place(builder, 2)
	_check(MHItems.carried.is_empty() and int(MHChapterOne.finds_paid.get(ID, 0)) == 1, "the paid copy takes 2 clay, 2 copper (%s)" % str(MHItems.carried))
	var metal := MHMaterials.metal_kg
	_remove_last(builder)
	_check(MHItems.carried.count("clay") == 2 and MHItems.carried.count("copper") == 2, "taken down: the clay and copper back (%s)" % str(MHItems.carried))
	_check(MHMaterials.metal_kg > metal, "its iron back too")
	_check(MHChapterOne.finds_paid.is_empty(), "the record cleared")
	var note := MHChapterOne.take_finds_back()
	_check(note == "Taken down: 2 clay, 2 copper wire back.", "the notice (%s)" % note)
	_check(MHChapterOne.take_finds_back().is_empty(), "the notice is said once")
	# Short of finds: the build bar refuses, and a copy placed anyway gives nothing back.
	MHItems.carried.clear(); MHPack.sync()
	_check(MHChapterOne.item_reason(ID, builder).contains("clay"), "short of finds is refused (%s)" % MHChapterOne.item_reason(ID, builder))
	_place(builder, 2)
	_check(MHChapterOne.finds_paid.is_empty(), "nothing taken, nothing recorded")
	_remove_last(builder)
	_check(MHItems.carried.is_empty(), "nothing back")
	# Saves keep the record; a save from before it gives nothing back.
	MHItems.carried.append_array(["clay", "clay", "copper", "copper"]); MHPack.sync()
	_place(builder, 2)
	var saved := MHChapterOne.export_state()
	_check(int((saved.get("finds_paid", {}) as Dictionary).get(ID, 0)) == 1, "the record is saved")
	MHChapterOne.load_state(saved, true)
	_check(int(MHChapterOne.finds_paid.get(ID, 0)) == 1, "the record is loaded")
	saved.erase("finds_paid")
	MHChapterOne.load_state(saved, true)
	MHMaterials.metal_kg = 1000.0; MHMaterials.salvage_kg = 1000.0
	_remove_last(builder)
	_check(MHItems.carried.is_empty(), "an older save's piece gives no finds back")
	# The hydroponics room's glazing says so too.
	MHChapterOne.take_finds_back()
	MHChapterOne.glazing_paid = 1
	builder.zones = []
	MHChapterOne.settle_glazing(builder)
	_check(MHChapterOne.take_finds_back() == "Taken down: 4 silica back.", "a hydroponics room's glazing")
	print("teardown_refund_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
