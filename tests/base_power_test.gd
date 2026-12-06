extends SceneTree

# 6 Dec, one battery per base (scripts/base_power.gd, scripts/power_bar.gd):
# the core's battery counts the base's built solar, rooms, heat and machines;
# the bar shows inside the lander, filling or draining; the slate lists it.
# Run with: godot --headless --path . --script res://tests/base_power_test.gd
const CORE := preload("res://scripts/survival_core.gd")
const BASE_POWER := preload("res://scripts/base_power.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _night(core: RefCounted, hours := 6.0) -> float:
	var before: float = core.battery_kwh
	for i in int(hours / .05): core.step(.05, -70.0, 0.0)
	return before - float(core.battery_kwh)

func _run() -> void:
	MHGame.site_id = "region_plains"; MHGame.game_mode = "survival"
	# ---- the core counts the rest of the base ----
	var bare: RefCounted = CORE.new("module"); bare.battery_cap = 100.0; bare.battery_kwh = 100.0
	var big: RefCounted = CORE.new("module"); big.battery_cap = 100.0; big.battery_kwh = 100.0
	big.extra_draw_kw = .5
	big.extra_ua = 12 * BASE_POWER.CELL_UA_KW_PER_C
	var used_bare := _night(bare)
	var used_big := _night(big)
	_check(used_big > used_bare + 3.0, "rooms and their heat drain the night faster (%.1f vs %.1f kWh)" % [used_big, used_bare])
	_check(big.temp_c > 15.0, "the heater keeps up with the bigger hull (%.0f °C)" % big.temp_c)
	var sunny: RefCounted = CORE.new("module"); sunny.battery_cap = 100.0; sunny.battery_kwh = 50.0
	var arrays: RefCounted = CORE.new("module"); arrays.battery_cap = 100.0; arrays.battery_kwh = 50.0
	arrays.extra_sun_kw = 2.0 * BASE_POWER.ARRAY_KW
	for i in 40:
		sunny.step(.05, -25.0, 1.0)
		arrays.step(.05, -25.0, 1.0)
	_check(arrays.battery_kwh > sunny.battery_kwh + 3.0, "built arrays charge it (%.1f vs %.1f)" % [arrays.battery_kwh, sunny.battery_kwh])
	_check(is_equal_approx(float(arrays.last.sun), 1.0), "the sun is kept for the readout")

	# ---- in the game: the bar in the lander, the ledger ----
	load("res://scripts/mars_world.gd").new_game_opening = 5
	MHGame.site_id = "region"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	var bar: Node = world.get_node_or_null("PowerBar")
	_check(bar != null, "the power bar is in the game")
	if bar != null:
		world.player.global_position = world.lander.global_position + Vector3(0, 1.2, 0)
		var life: Node = bar.life_here()
		if life == null:
			# Where the cabin is depends on the lander model: find a point inside.
			for dy in [.5, 1.0, 1.5, 2.0, 2.5]:
				world.player.global_position = world.lander.global_position + Vector3(0, dy, 0)
				life = bar.life_here()
				if life != null: break
		_check(life != null, "in the lander: the bar shows its battery")
		if life != null:
			bar._left = 0.0
			bar._process(.1)
			_check(bar._box.visible and bar._words.text.ends_with("%") and bar._rate.text.contains("kW"), "a % and a rate (%s %s)" % [bar._words.text, bar._rate.text])
			var p := BASE_POWER.now(life)
			_check(not (p.makers as Array).is_empty(), "something's making power (%s)" % str(p.makers))
		world.player.global_position = world.lander.global_position + Vector3(60, 2, 60)
		_check(bar.life_here() == null, "outside: hidden")
	var empty := BASE_POWER.ledger(world.builder, "w1")
	_check((empty.makers as Array).is_empty() and float(empty.ua) == 0.0, "no base yet: nothing on the ledger (%s)" % str(empty))
	print("base_power_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
