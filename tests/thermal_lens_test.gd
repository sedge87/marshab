extends SceneTree
const LENS := preload("res://scripts/slate_lens.gd")
const THERMAL := preload("res://scripts/thermal.gd")
const BENCH := preload("res://scripts/equipment_bench.gd")
const MHItems := preload("res://scripts/items.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

# 6 Dec, the Thermal lens (docs/archive/design-notes/thermal-lens.md): rock holds the day's heat
# and dust loses it (and the two cross, flat, mid-morning and late afternoon);
# ice-cold ground in the afternoon; cave openings warm at night and cool by
# day, seen from far off; the heart's faint warm cracks; the wheel's fifth
# lens; the bench part and its file at s05. On the real region.
# Run with: godot --headless --path . --script res://tests/thermal_lens_test.gd
var failures := 0

class FakePlayer extends Node3D:
	pass

class FakeWorld extends Node:
	var player: Node3D

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHGame.site_id = "region_plains"
	MHGame.game_mode = "survival"

	# ---- the rules ----
	_check(THERMAL.curve("rock", 2.0) > THERMAL.curve("dust", 2.0) + 10.0, "night: rock warmer than dust")
	_check(THERMAL.curve("rock", 13.0) < THERMAL.curve("dust", 13.0) - 10.0, "noon: rock cooler than dust")
	var morning := -1.0
	var evening := -1.0
	for i in 48:
		var h := i * .5
		if THERMAL.flat(h):
			if h < 12.0 and morning < 0.0: morning = h
			if h >= 12.0 and evening < 0.0: evening = h
	_check(morning >= 7.0 and morning <= 11.0 and evening >= 15.0 and evening <= 19.5, "flat at mid-morning and late afternoon (%.1f, %.1f)" % [morning, evening])
	_check(not THERMAL.flat(2.0) and not THERMAL.flat(13.0), "not flat at night or noon")
	_check(THERMAL.flat_words(17.0).contains("DUSK"), "late afternoon: wait for dusk")
	_check(THERMAL.curve("ice", 15.0) < THERMAL.curve("mixed", 15.0) - 15.0, "afternoon: ice-cold ground")
	var tube := {}
	for c in MHCaves.caves():
		if str(c.kind) == "lava_tube": tube = c
	_check(not tube.is_empty(), "the lava tube's there")
	var mouth: Vector3 = (tube.points as PackedVector3Array)[0] if not tube.is_empty() else Vector3.ZERO
	_check(THERMAL.opening_contrast(mouth, 2.0) > 8.0 and THERMAL.opening_contrast(mouth, 13.0) < -8.0, "a hole: warm at night, cool by day (%.0f, %.0f)" % [THERMAL.opening_contrast(mouth, 2.0), THERMAL.opening_contrast(mouth, 13.0)])

	# ---- the heart's cracks ----
	_check(not is_inf(THERMAL.heart_at().x), "the heart's under the deep")
	var cracks: Array = THERMAL.cracks()
	_check(cracks.size() == 6, "six cracks (%d)" % cracks.size())
	if not cracks.is_empty():
		var q: Vector3 = (cracks[0] as PackedVector3Array)[10]
		_check(THERMAL.crack_heat(q) > 4.0 and THERMAL.crack_heat(q + Vector3(12, 0, 12)) == 0.0, "a few degrees on the crack, nothing 17 m off")
		var r := Vector2(q.x - THERMAL.heart_at().x, q.z - THERMAL.heart_at().z).length()
		_check(r > 200.0 and r < 1500.0, "out from the heart (%.0f m)" % r)

	# ---- the lens ----
	var world := FakeWorld.new()
	root.add_child(world)
	var player := FakePlayer.new()
	world.add_child(player)
	world.player = player
	var lens: Node = LENS.new().setup(world, {})
	world.add_child(lens)
	lens.unlock("thermal")
	_check(lens.has_lens("thermal"), "made: on the wheel")
	lens.wheel_pick = Vector2.from_angle(-PI / 2.0 + 4.0 * TAU / 5.0) * 100.0
	_check(lens.wheel_hover() == "thermal", "the wheel's fifth slot (%s)" % lens.wheel_hover())
	lens.wheel_pick = Vector2(0, -100)
	_check(lens.wheel_hover() == "photo", "photo still up top")
	if not tube.is_empty():
		var back := Vector3(mouth.x + 300.0, 0, mouth.z)
		back.y = MHSiteTerrain.height(back.x, back.z) + 1.0
		var heading := wrapf(rad_to_deg(atan2(mouth.x - back.x, -(mouth.z - back.z))), 0.0, 360.0)
		MHGame.sol_hour = 2.0
		lens.th_look(back, heading)
		var hole: Array = lens.th_features.filter(func(f): return str(f.id) == "cave:%s:mouth" % tube.id)
		_check(not hole.is_empty() and float(hole[0].d) > 8.0, "night, 300 m off: the tube's mouth stands out warm (%s)" % str(hole))
		_check(lens.th_samples.size() == 10 * 8, "the ground ahead sampled (%d)" % lens.th_samples.size())
		var facing: Dictionary = lens.th_facing(back, heading)
		_check(not facing.is_empty() and str(facing.height_words) != "", "facing it: a warm spot, above or below (%s)" % str(facing.get("height_words", "")))
		MHGame.sol_hour = 13.0
		lens.th_look(back, heading)
		hole = lens.th_features.filter(func(f): return str(f.id) == "cave:%s:mouth" % tube.id)
		_check(not hole.is_empty() and float(hole[0].d) < -8.0, "noon: cool (%s)" % str(hole))
	lens.thermal_mark = 123.0
	var state: Dictionary = lens.export_state()
	_check(float(state.thermal_mark) == 123.0 and lens.compass_markers(Vector3.ZERO).any(func(m): return str(m.label) == "IR"), "the IR mark's on the compass and saved")

	# ---- the bench part ----
	_check(BENCH.UPGRADES.has("slate_thermal") and BENCH.SELF.has("slate_thermal") and MHItems.KINDS.has("gear:slate_thermal"), "the thermal core's a bench self-upgrade")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/outposts.json"))
	var s05 := {}
	for s in data.stops.list:
		if str(s.id) == "s05": s05 = s
	_check((s05.get("holds", []) as Array).has("drive:slate_thermal"), "its file is on s05's drive")

	print("thermal_lens_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
