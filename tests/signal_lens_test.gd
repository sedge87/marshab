extends SceneTree
const LENS := preload("res://scripts/slate_lens.gd")
const BENCH := preload("res://scripts/equipment_bench.gd")
const MHItems := preload("res://scripts/items.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

# 6 Dec, the Signal lens as a "what next" hint: it hears robots, lost units
# and machines lying out (radio only, no caves), only ever the 3 loudest; says whether the peak
# you face is above or below; with the demodulator, each peak's shape, the
# names it learns as you stand on them, and the wheel's bands. Plus the
# Spectrum lens's fill ring. On the real region.
# Run with: godot --headless --path . --script res://tests/signal_lens_test.gd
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

func _source(id: String, at: Vector3, shape: String, sort: String, power := -38.0) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.global_position = at
	n.add_to_group("signal_source")
	n.set_meta("signal_id", id)
	n.set_meta("signal_name", id)
	n.set_meta("signal_power", power)
	n.set_meta("signal_range", 2200.0)
	n.set_meta("signal_shape", shape)
	n.set_meta("signal_sub", sort)
	return n

func _run() -> void:
	MHGame.site_id = "region_plains"
	MHGame.game_mode = "survival"
	var world := FakeWorld.new()
	root.add_child(world)
	var player := FakePlayer.new()
	world.add_child(player)
	world.player = player
	# Somewhere on the plain, away from any cave.
	var you := Vector3(0, 0, 0)
	player.global_position = you
	var lens: Node = LENS.new().setup(world, {})
	world.add_child(lens)

	# ---- only the 3 loudest ----
	var near_stop := _source("stop:a", you + Vector3(0, 40, -200), "steady", "stop")       # north, well above
	_source("stop:b", you + Vector3(300, 0, 0), "steady", "stop")
	_source("wreck:c", you + Vector3(0, -12, 400), "blip", "wreck")
	_source("stop:d", you + Vector3(-1500, 0, 0), "steady", "stop")
	_source("stop:e", you + Vector3(-1800, 0, 0), "steady", "stop")
	var heard: Array = lens.heard_now(you)
	_check(heard.size() == 3, "the lens hears 3 at most (%d)" % heard.size())
	_check(str(heard[0].id) == "stop:a" and not heard.any(func(s): return str(s.id) in ["stop:d", "stop:e"]), "the 3 loudest, loudest first (%s)" % str(heard.map(func(s): return s.id)))

	# ---- above or below, from the peak you face ----
	var north: Dictionary = lens.sig_facing(you, 0.0)
	_check(not north.is_empty() and str(north.height_words) == "WELL ABOVE YOU", "facing north: well above you (%s)" % str(north))
	_check(str(north.get("words", "x")) == "", "no shape words before the demodulator")
	var south: Dictionary = lens.sig_facing(you, 180.0)
	_check(str(south.get("height_words", "")) == "BELOW YOU", "facing south: below you (%s)" % str(south))
	_check(lens.sig_facing(you, 225.0).is_empty(), "facing nothing: no reading")
	_check(LENS.height_words(-40.0) == "DEEP BELOW" and LENS.height_words(2.0) == "LEVEL", "the height bands")

	# ---- the demodulator: shapes, then names ----
	lens.demod = true
	_check(str(lens.sig_facing(you, 0.0).words) == "STEADY", "with the demodulator: the shape")
	lens._learn_source({"shape": "steady", "sort": "stop"})
	_check(str(lens.sig_facing(you, 0.0).words).contains("A WORKING MACHINE"), "stood on one: the shape's named (%s)" % str(lens.sig_facing(you, 0.0).words))
	lens._learn_source({"shape": "steady", "sort": "stop"})
	_check(str(lens.sig_facing(you, 0.0).words).contains("A ROBOT STOP"), "stood on two: the sort's named")
	near_stop.set_meta("signal_sub", "stop_hatch")
	_check(str(lens.sig_facing(you, 0.0).words) == "STEADY · A WORKING MACHINE", "a sort not learned yet falls back to the shape")
	near_stop.set_meta("signal_sub", "stop")

	# ---- bands ----
	_check(lens.bands() == ["all", "steady"], "bands: all, and the shapes you've learned (%s)" % str(lens.bands()))
	lens._learn_source({"shape": "blip", "sort": "wreck"})
	lens.tune(1)
	_check(str(lens.band) == "steady", "the wheel tunes to steady")
	_check(lens.heard_now(you).all(func(s): return str(s.shape) == "steady"), "tuned: only steady ones")
	lens.tune(1)
	_check(str(lens.band) == "blip" and lens.heard_now(you).size() == 1, "then blip: only the wreck")
	lens.tune(1)
	_check(str(lens.band) == "all", "and round to all")

	# ---- done ones go quiet ----
	near_stop.set_meta("signal_off", true)
	_check(not lens.heard_now(you).any(func(s): return str(s.id) == "stop:a"), "a stop with nothing left goes quiet")

	# ---- machines lying out: faint, close only, gone once scanned ----
	var kit := Node3D.new()
	root.add_child(kit)
	kit.global_position = you + Vector3(60, 0, 0)
	kit.add_to_group("scannable")
	kit.set_meta("scan_id", "kit_line_kit")
	var all: Array = lens._sources_in_range(you)
	_check(all.any(func(s): return str(s.sort) == "kit"), "a machine lying out calls")
	_check(not lens._sources_in_range(you + Vector3(-200, 0, 0)).any(func(s): return str(s.sort) == "kit"), "but only close")
	lens.scanned["kit_line_kit"] = 1
	_check(not lens._sources_in_range(you).any(func(s): return str(s.sort) == "kit"), "scanned: quiet")

	# ---- caves aren't radio ----
	_check(not lens._sources_in_range(you).any(func(s): return str(s.id).begins_with("cave:")), "no caves on the radio")

	# ---- saved ----
	var state: Dictionary = lens.export_state()
	var again: Node = LENS.new().setup(world, state)
	_check(bool(again.demod) and again.shapes_known.has("blip") and int(again.subs_found.get("stop", 0)) == 2, "saved: demodulator, shapes, sorts")
	again.free()

	# ---- the demodulator's file and recipe ----
	_check(BENCH.UPGRADES.has("slate_demod") and BENCH.SELF.has("slate_demod") and MHItems.KINDS.has("gear:slate_demod"), "the demodulator's a bench self-upgrade")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/outposts.json"))
	var s02 := {}
	for s in data.stops.list:
		if str(s.id) == "s02": s02 = s
	_check((s02.get("holds", []) as Array).has("drive:slate_demod"), "its file is on s02's drive")

	# ---- the Spectrum ring ----
	lens.spec_looks = LENS.SPEC_LOOKS / 2
	_check(is_equal_approx(lens.spec_progress(), .5), "the ring's half full halfway")
	lens.spec_done = true
	_check(lens.spec_progress() == 1.0, "and whole when read")

	print("signal_lens_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
