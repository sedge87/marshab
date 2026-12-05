extends SceneTree
const SUIT := preload("res://scripts/suit.gd")
const MHItems := preload("res://scripts/items.gd")
const LIFEPOD := preload("res://scripts/lifepod.gd")

# 5 Dec, a weaker start (docs/subnautica-loop-gap.md): the bare suit holds 3 h
# of air, the spare takes it to 8 h and the big bottle to 11 h; no lamp until
# one's printed (copper + basalt); older saves keep a plain lamp.
# Run with: godot --headless --path . --script res://tests/weak_start_test.gd
func _initialize() -> void:
	var failures := 0
	var bare: float = SUIT.O2_HOURS - SUIT.AIR_PACK_HOURS
	if not is_equal_approx(bare, 3.0): failures += 1; print("FAIL bare air 3 h (%.1f)" % bare)
	if not is_equal_approx(SUIT.O2_HOURS, 8.0) or not is_equal_approx(bare + SUIT.BIG_BOTTLE_HOURS, 11.0): failures += 1; print("FAIL the tanks keep their totals")
	if MHItems.slot_of("headlamp") != "lamp": failures += 1; print("FAIL the plain lamp wears in the lamp slot")
	if LIFEPOD.RECIPES.get("headlamp", {}) != {"copper": 1, "basalt": 1}: failures += 1; print("FAIL the plain lamp prints from copper + basalt")
	var s: Node = SUIT.new()
	s.restore_state({"o2": 1.0, "addons": ["air_pack"]})
	if not s.addons.has("headlamp"): failures += 1; print("FAIL an older save keeps a lamp")
	var t: Node = SUIT.new()
	t.restore_state({"o2": 1.0, "addons": [], "weak_start": true})
	if t.addons.has("headlamp"): failures += 1; print("FAIL a new save starts without one")
	s.free(); t.free()
	print("weak_start_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
