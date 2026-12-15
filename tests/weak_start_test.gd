extends SceneTree
const SUIT := preload("res://scripts/suit.gd")
const LIFEPOD := preload("res://scripts/lifepod.gd")

# 5 Dec, a weaker start (docs/archive/design-notes/subnautica-loop-gap.md): bare air 3 h, tanks keep
# their totals; the helmet lamp is built in (5 Dec playtest), not printed.
# Run with: godot --headless --path . --script res://tests/weak_start_test.gd
func _init() -> void:
	var failures := 0
	if not is_equal_approx(SUIT.O2_HOURS - SUIT.AIR_PACK_HOURS, 3.0): failures += 1; print("FAIL bare air is 3 h")
	if not is_equal_approx(SUIT.BIG_BOTTLE_HOURS, 8.0): failures += 1; print("FAIL the big bottle keeps 8 h")
	if LIFEPOD.RECIPES.has("headlamp"): failures += 1; print("FAIL no plain lamp to print: it's built in")
	var s: Node = SUIT.new()
	s.restore_state({"o2": 1.0, "addons": ["headlamp", "air_pack"]})
	if s.addons.has("headlamp"): failures += 1; print("FAIL an old printed lamp is dropped")
	if not s.has_lamp(): failures += 1; print("FAIL the lamp is built in")
	s.free()
	print("weak_start_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
