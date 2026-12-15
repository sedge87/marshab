extends SceneTree

# The water loop (6 Dec playtest, docs/archive/design-notes/water-loop.md), phase by phase.
# W1: the lander's tank starts full, drains as you drink and doesn't refill
# itself; melted ice tops it up; Freedom keeps the old recycler.
# Run with: godot --headless --path . --script res://tests/water_loop_test.gd
const CORE := preload("res://scripts/survival_core.gd")
const BW := preload("res://scripts/base_water.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _sol(core: RefCounted) -> void:
	for i in int(24.0 / .05): core.step(.05, -40.0, .5)

func _run() -> void:
	# ---- W1: the lander ----
	MHGame.site_id = "region_plains"; MHGame.set_mode("survival"); MHChapterOne.older_rules = false
	_check(CORE.water_loop(), "survival, new rules: the water loop is on")
	var cabin: RefCounted = CORE.new("cabin")
	_check(is_equal_approx(float(cabin.water_l), float(cabin.water_cap)) and float(cabin.water_cap) >= 12.0, "the tank starts full (%.1f of %.1f L)" % [cabin.water_l, cabin.water_cap])
	var before: float = cabin.water_l
	_sol(cabin)
	var used := before - float(cabin.water_l)
	_check(used > 2.5 and used < 3.5, "a sol's drinking comes out of it (%.2f L)" % used)
	_sol(cabin); _sol(cabin)
	_check(float(cabin.water_l) < before * .4, "and nothing puts it back (%.1f L after 3 sols)" % cabin.water_l)
	var got: float = cabin.add_water(8.0 * .9)
	_check(got > 7.0, "melted ice tops it up (%.1f L)" % got)
	cabin.recovers = .4
	var with_filter: float = cabin.water_l
	_sol(cabin)
	_check(with_filter - float(cabin.water_l) < used * .7, "the water filter cuts the loss (%.2f L)" % (with_filter - float(cabin.water_l)))
	MHGame.set_mode("freedom")
	var free: RefCounted = CORE.new("cabin")
	free.water_l = 2.0
	_sol(free)
	_check(float(free.water_l) > 2.0, "Freedom: the old recycler still refills it")
	MHGame.set_mode("survival")

	# ---- W2: the base tank, the dispenser ----
	load("res://scripts/mars_world.gd").new_game_opening = 5
	MHGame.site_id = "region"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHChapterOne.reset(); MHChapterOne.older_rules = false
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	_check(BW.on(), "in the game: the water loop is on")
	var sim: Object = world.builder.simulation()
	sim.water_l = 0.0
	BW.starter(world)
	_check(is_equal_approx(BW.tank(world), BW.STARTER_L), "Walker 1's jerrycan starts the base tank (%.1f L)" % BW.tank(world))
	var grey_before := float(sim.stores.get("grey_l", 0.0))
	BW.drink(world, 24.0)
	_check(absf(BW.tank(world) - (BW.STARTER_L - 3.0)) < .05, "a sol inside a base drinks 3 L of it (%.1f L left)" % BW.tank(world))
	_check(float(sim.stores.get("grey_l", 0.0)) > grey_before + 2.9, "what you drink goes to the grey tank")
	var suit: Node = world.suit
	suit.drink_l = 0.0
	var filled := BW.fill_bag(world, suit)
	_check(is_equal_approx(filled, 1.0) and is_equal_approx(float(suit.drink_l), 1.0), "the dispenser fills the bag from the base tank (%.1f L)" % filled)
	_check(BW.melt(world, 10.0) > 8.9, "carried ice melts into the base tank")
	_check(not BW.has_dispenser(world), "no dispenser to start: it's printed")
	_check(MHChapterOne.plan_known(BW.DISPENSER) and MHChapterOne.plan_known("water_reclaimer"), "the dispenser and the water processor are known plans")
	sim.water_l = 0.0
	BW.dry_hours = 0.0
	BW.drink(world, 13.0)
	suit.where = "habitat"
	_check(suit.thirsty(), "inside a dry base long enough, you're thirsty")
	BW.melt(world, 5.0); BW.drink(world, 1.0)
	_check(not suit.thirsty(), "and water puts it right")
	# The lander doesn't pay for what you drink in a base.
	var cabin_core: RefCounted = world.cabin_life.core
	var lander_before: float = cabin_core.water_l
	world.player.global_position = world.lander.global_position + Vector3(80, 2, 80)
	world.cabin_life.advance(6.0, 10.0)
	_check(absf(float(cabin_core.water_l) - lander_before) < .01, "in a base, the lander's tank isn't drunk (%.2f → %.2f)" % [lander_before, cabin_core.water_l])

	# ---- W3: you find ice yourself ----
	var corer: Node = world.hand_corer
	_check(corer != null and not corer._surveyed(world.player.global_position), "GAR-Y's survey doesn't open ground to the corer")
	if world.scout_rover != null:
		var orders: Array = world.scout_rover.available_orders()
		_check(not orders.has("survey") and not orders.has("find_ice") and not orders.has("core"), "GAR-Y has no ice-survey orders (%s)" % str(orders))
	var spot: Vector3 = world.lander.global_position + Vector3(40, 0, -30)
	corer._take_core({"x": spot.x, "z": spot.z, "purity": .55, "dry": false, "depth_m": 1.2, "good": true})
	var pin: Dictionary = world.known.thing("ice_%d_%d" % [roundi(spot.x), roundi(spot.z)])
	_check(str(pin.get("name", "")).begins_with("Ice · 55%"), "a good core puts the ice on your map (%s)" % str(pin))

	# ---- W4: the Rodwell ----
	var RW := preload("res://scripts/rodwell.gd")
	var cored := Vector2(spot.x, spot.z)
	_check(is_equal_approx(RW.purity_at(cored + Vector2(3, 0)), .55), "a Rodwell 3 m from the good core gets its purity")
	_check(not RW.reason(cored + Vector2(9, 0)).is_empty() and RW.reason(cored + Vector2(2, 0)).is_empty(), "it only goes within 5 m of a good core")
	_check(world.builder._extractor_ice_reason(cored + Vector2(2, 0)).is_empty(), "the site plan's ghost uses the same rule")
	_check(MHChapterOne.label("ice_drill") == "Rodwell" and not MHChapterOne.plan_known("ice_drill"), "the Rodwell's plan isn't known at the start (%s)" % MHChapterOne.label("ice_drill"))
	var far := {"kind": "ice_extractor", "at": cored + Vector2(2, 0), "cells": [Vector2i(roundi((cored.x + 2) / 3.0), roundi(cored.y / 3.0))], "state": {}}
	world.builder.zones.append(far)
	_check(not RW.hosed(world.builder, far), "with no rooms near, no hose: its own tank")
	RW.tick(world.builder, sim, 24.0)
	_check(absf(RW.tank_l(far) - 22.0) < .1, "a sol fills 40 L × 55%% into its tank (%.1f L)" % RW.tank_l(far))
	world.builder.zones.erase(far)
	# 7 Dec: within reach of the base the hose is laid by hand, for iron.
	var near_cell := Vector2i(roundi((cored.x + 2) / BuildController.CELL) + 10, roundi(cored.y / BuildController.CELL))
	var room := {"kind": "general", "cells": [near_cell]}
	var well := {"kind": "ice_extractor", "placement_id": "rw_test", "at": cored + Vector2(2, 0), "cells": [Vector2i(roundi((cored.x + 2) / BuildController.CELL), roundi(cored.y / BuildController.CELL))], "state": {}}
	world.builder.zones.append(room)
	world.builder.zones.append(well)
	_check(not RW.hosed(world.builder, well) and RW.hose_length(world.builder, well) > 0.0, "a Rodwell near the base isn't hosed until you lay it (%.0f m)" % RW.hose_length(world.builder, well))
	MHMaterials.metal_kg = 0.0
	_check(not RW.lay_hose(world.builder, well).begins_with("Hose laid") or not MHMaterials.on(), "no iron, no hose")
	MHMaterials.metal_kg = 50.0
	_check(RW.lay_hose(world.builder, well).begins_with("Hose laid") and RW.hosed(world.builder, well), "laid: hosed to the base")
	_check(not MHMaterials.on() or MHMaterials.metal_kg < 50.0, "the hose took iron (%.0f kg left)" % MHMaterials.metal_kg)
	world.builder.zones.erase(well)
	world.builder.zones.erase(room)

	# ---- W5b: carrying water and food ----
	var CF := preload("res://scripts/carry_food.gd")
	var ITEMS := preload("res://scripts/items.gd")
	ITEMS.carried.clear()
	cabin_core.water_l = 10.0
	CF.fill_pouch(world, "cabin")
	_check(ITEMS.count("water_pouch") == 1 and absf(float(cabin_core.water_l) - 9.0) < .01, "a pouch filled at the lander takes a litre from its tank")
	suit.where = "outside"
	suit.drink_l = .2
	_check(CF.use(world, "water_pouch").begins_with("Pouch clipped") and is_equal_approx(float(suit.drink_l), 1.0) and ITEMS.count("water_pouch") == 0, "outside, a pouch tops up the drink bag")
	world.lifepod.rations = 3
	CF.pack_ration(world)
	_check(ITEMS.count("ration") == 1 and int(world.lifepod.rations) == 2, "a ration packed from the crate")
	_check(CF.use(world, "ration").begins_with("Eat inside") and ITEMS.count("ration") == 1, "outside, the helmet stays on")
	suit.where = "lander"
	_check(CF.use(world, "ration") == "Ate a ration" and ITEMS.count("ration") == 0, "inside, you eat it")

	print("water_loop_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
