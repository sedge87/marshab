extends "res://tests/core_authority_test.gd"

# M2.2a corrective package (D-130, D-131; 14 Dec). Run with:
# tools/run_tests.sh intake_power_test (isolated profile). Reuses the
# core-authority test's opening to "hab down" at home site A, then, on the
# walker's six-cell base:
# - the intake runs on the sun's surplus while the night stays safe, not only
#   with a nearly full battery; it never makes regolith at night; the core
#   stays powered and warm through the night; what it makes equals the store's
#   rise and the slate's "made today", which starts again at midnight;
# - a second array lets it run longer; a full store pauses it (nothing
#   charged); a low battery pauses it with a reason; the screens say why;
# - the first-production notice waits for real regolith;
# - two bases: one base's flat core doesn't stop the other base's intake, and
#   isn't charged for it;
# - the made-today totals survive save and load.

const MHResources2 := preload("res://scripts/mh_resources.gd")

func _go() -> void:
	var world = await _world()
	var b = world.builder
	var sim = b.simulation()
	var down: bool = await _hab_down(world, "A")
	_check(down, "Walker 1 sets the hab down at site A")
	if not down:
		print("intake_power_test: %d FAILED" % failures); quit(failures); return
	var life: Node = world.module_life
	var core: RefCounted = life.core
	_inside(world)
	hour = float(world.day_night.hour)
	var cells := _cells(world)
	var c0: Vector2i = cells[0]
	var intake := {"kind": "regolith_intake", "cells": [c0 + Vector2i(-4, 2)], "base": "w1", "state": {"intake": false}}
	b.zones.append(intake)
	sim.invalidate()
	MHChapterOne.steps.erase("feedstock")
	MHChapterOne.feedstock_kg = 0.0   # room in the store for four sols of output
	# ---- the first notice waits for real regolith ----
	# Placed but switched off through the afternoon: power is made (which set
	# the notice off before D-131) but no regolith, so no notice.
	_run_to(world, 15.0)
	_check(float(sim.last.get("generation_kw", 0.0)) > 0.0 and not MHChapterOne.steps.has("feedstock"), "power made with the intake switched off sets off no notice")
	_check(str((sim.intake_status.get("w1", {}) as Dictionary).get("state", "")) == "off", "and the intake says it's switched off (%s)" % str(sim.intake_status))
	_run_to(world, 22.0)
	intake.state.intake = true   # switched on after dark
	sim.invalidate()
	_run_to(world, 1.0)
	_run(world, .3)
	_check(not MHChapterOne.steps.has("feedstock") and float(sim.last.get("regolith_in", -1.0)) == 0.0, "at night no regolith comes in and the first-production notice waits (in %s kg/sol, notice %s)" % [str(sim.last.get("regolith_in", -1.0)), str(MHChapterOne.steps.get("feedstock", "not yet"))])
	_check(str((sim.intake_status.get("w1", {}) as Dictionary).get("state", "")) == "paused" and str(sim.intake_words()).contains("night"), "the intake says it is paused for the night (%s)" % sim.intake_words())
	# ---- two sols, the walker's six cells and the intake alone ----
	var stats := await _sols(world, 2.0)
	print("six cells, intake, no extra array: ", stats)
	_check(float(stats.made) > 0.0, "the intake made regolith on spare daytime power (%.1f kg in two sols)" % float(stats.made))
	_check(MHChapterOne.steps.has("feedstock"), "and the first-production notice came once it did")
	_check(float(stats.night_made) == 0.0, "nothing was made in the dark")
	_check(int(stats.unpowered) == 0 and float(stats.min_temp) >= 12.0, "the core stayed powered and warm all through (min %.1f °C, min battery %.1f kWh)" % [float(stats.min_temp), float(stats.min_bat)])
	_check(absf(float(stats.made) - float(stats.store_rise)) < .01, "what the intake made is exactly the store's rise (%.2f vs %.2f kg)" % [float(stats.made), float(stats.store_rise)])
	_check(int(stats.status_mismatch) == 0, "the intake's status said running exactly when it made something (%d mismatches)" % int(stats.status_mismatch))
	_check(int(stats.midnights) >= 1 and int(stats.counter_mismatch) == 0, "made today starts again at midnight and matches each sol's output (%d midnights)" % int(stats.midnights))
	_check(int(stats.charge_mismatch) == 0, "the core was charged for the intake exactly when it ran (%d mismatches)" % int(stats.charge_mismatch))
	var one_array := float(stats.made)
	# ---- a second array ----
	var array := {"kind": "solar", "cells": [c0 + Vector2i(-4, 0)], "base": "w1"}
	b.zones.append(array)
	sim.invalidate()
	var stats2 := await _sols(world, 2.0)
	print("six cells, intake, with an array: ", stats2)
	_check(float(stats2.made) > one_array, "with an array the intake runs longer (%.1f vs %.1f kg)" % [float(stats2.made), one_array])
	_check(int(stats2.unpowered) == 0 and float(stats2.min_temp) >= 12.0, "and the night stays safe (min %.1f °C, min battery %.1f kWh)" % [float(stats2.min_temp), float(stats2.min_bat)])
	# ---- low battery late in the day ----
	# A morning battery the sun will still fill is no reason to wait; one that
	# can't carry the night by sunset is.
	_run_to(world, 16.0)
	core.battery_kwh = 3.0
	_run(world, .3)
	var low: Dictionary = sim.intake_status.get("w1", {})
	_check(str(low.get("state", "")) == "paused" and not ((sim.core_charged as Dictionary).get("w1", []) as Array).any(func(r): return str(r[0]) == "Regolith intake"), "with too little in the battery for the night the intake waits and isn't charged (%s)" % str(low))
	_check(str(low.get("why", "")) != "", "and says why (%s)" % str(low.get("why", "")))
	# ---- full store ----
	_run_to(world, 13.0)
	core.battery_kwh = core.battery_cap
	var before := MHChapterOne.feedstock_kg
	MHChapterOne.feedstock_kg = MHStores.cap("regolith")
	_run(world, .5)
	_check(str((sim.intake_status.get("w1", {}) as Dictionary).get("state", "")) == "full" and not ((sim.core_charged as Dictionary).get("w1", []) as Array).any(func(r): return str(r[0]) == "Regolith intake"), "a full store pauses the intake and it draws nothing (%s)" % str(sim.intake_status))
	_check(is_equal_approx(MHChapterOne.feedstock_kg, MHStores.cap("regolith")), "and the store stays at its cap")
	MHChapterOne.feedstock_kg = before
	_run(world, .5)
	# ---- the slate's words ----
	var words := ""
	for n in root.find_children("*", "", true, false):
		if n.has_method("_feedstock_words"):
			words = str(n._feedstock_words(sim))
			break
	if words != "":
		_check(words.contains("Made today") and words.contains("Up to 150 kg a sol"), "the slate keeps what was made apart from what an intake can make (%s)" % words.replace("\n", " | "))
	# ---- save and load keep the totals ----
	sim.intake_today_kg = 12.5
	sim.intake_yesterday_kg = 40.25
	var saved: Dictionary = sim.save()
	var other: RefCounted = HABITAT_SIM.new(null)
	other.load(saved)
	_check(is_equal_approx(float(other.intake_today_kg), 12.5) and is_equal_approx(float(other.intake_yesterday_kg), 40.25), "made today and yesterday survive save and load")
	var old: RefCounted = HABITAT_SIM.new(null)
	old.load({"water_l": 1.0})
	_check(float(old.intake_today_kg) == 0.0, "an older save starts with nothing counted")
	# ---- two bases: no unintended supply or restriction ----
	var w2 := _fake_life("w2", core)
	w2.core.battery_kwh = 0.0
	w2.core.call("step", .05, -60.0, 0.0)   # flat: unpowered
	core.battery_kwh = core.battery_cap
	var loads := {"w1": {4: [["Regolith intake", 1.5]]}, "w2": {4: [["Regolith intake", 1.5]]}}
	MHGame.sol_hour = 12.0
	var shared: Dictionary = CORE_AUTH.allocate({"w1": life, "w2": w2}, loads, {"w1": (sim.core_charged as Dictionary).get("w1", [])}, false)
	print("two bases: ", shared.base_tiers, " charged ", shared.charged, " why ", shared.why)
	_check(bool(shared.base_tiers.w1[4]) and (shared.charged.get("w1", []) as Array).size() == 1, "a flat core at base 2 doesn't stop base 1's intake")
	_check(not bool(shared.base_tiers.w2[4]) and not shared.charged.has("w2") and str(shared.why.get("w2", "")) == "flat", "and base 2's intake waits, uncharged, saying why")
	w2.free()
	world.queue_free()
	for i in 10: await process_frame
	print("intake_power_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)

## A stand-in base core for the two-base check: a copy of w1's core.
func _fake_life(id: String, model: RefCounted) -> Node:
	var script := GDScript.new()
	script.source_code = "extends Node\nvar core\nvar base_id := \"\"\n"
	script.reload()
	var n := Node.new()
	n.set_script(script)
	n.set("base_id", id)
	var copy: RefCounted = model.get_script().new(str(model.get("prefix")))
	copy.call("load_state", model.call("export_state"))
	n.set("core", copy)
	return n

## Run `sols` sols watching the intake, the core and the counters.
func _sols(world: Node, sols: float) -> Dictionary:
	var b = world.builder
	var sim = b.simulation()
	var core: RefCounted = world.module_life.core
	var out := {"made": 0.0, "night_made": 0.0, "store_rise": 0.0, "min_temp": 99.0, "min_bat": 99.0, "unpowered": 0, "status_mismatch": 0, "midnights": 0, "counter_mismatch": 0, "charge_mismatch": 0, "running_h": 0.0}
	var store0 := MHStores.amount("regolith")
	var sol_made := float(sim.intake_today_kg)
	var dt := .1
	var t := 0.0
	while t < sols * 24.0 - .0001:
		var before_hour := hour
		_run(world, dt)
		var kg := float(sim.last.get("regolith_in", 0.0)) * dt / 24.0
		out.made += kg
		if MHGame.solar_irradiance(before_hour) <= 0.0: out.night_made += kg
		if hour < before_hour:
			# Midnight: the sol just ended is "yesterday", this step starts "today".
			out.midnights += 1
			if absf(float(sim.intake_yesterday_kg) - sol_made) > .05 or absf(float(sim.intake_today_kg) - kg) > .05: out.counter_mismatch += 1
			sol_made = kg
		else:
			sol_made += kg
			if absf(float(sim.intake_today_kg) - sol_made) > .05: out.counter_mismatch += 1
		var running := str((sim.intake_status.get("w1", {}) as Dictionary).get("state", "")) == "running"
		if running != (kg > 0.0) and not MHStores.is_full("regolith"): out.status_mismatch += 1
		var charged := ((sim.core_charged as Dictionary).get("w1", []) as Array).any(func(r): return str(r[0]) == "Regolith intake")
		if charged != (kg > 0.0): out.charge_mismatch += 1
		if running: out.running_h += dt
		out.min_temp = minf(float(out.min_temp), float(core.temp_c))
		out.min_bat = minf(float(out.min_bat), float(core.battery_kwh))
		if not bool(core.powered()): out.unpowered += 1
		t += dt
	out.store_rise = MHStores.amount("regolith") - store0
	return out
