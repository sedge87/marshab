extends SceneTree

# M2.2a survival system ownership (D-124, D-129; docs/archive/game-bible/
# implementation-briefs/M2.2a_IMPLEMENTATION_BRIEF.md §1–§3).
# Run with: tools/run_tests.sh core_authority_test (isolated profile).
# The real version-5 opening to "hab down" at home site A, then:
# - power: the old sim's services run on the core's spare power (battery
#   full, sun up) and are charged once, to the core's ledger; none at night;
#   none while the core is flat; while it refills only if the night stays
#   safe (D-130, 14 Dec: three assertions changed, marked below); the old
#   battery is never touched;
# - screens: room readout, habitat temperature, air and battery agree with
#   the core and the body;
# - heaters are not charged (issue Q3 stays open for M2.2b);
# - bunks before landing: beds only (no crew, stores, water draw or
#   evacuation), sleep still works, the chapter steps keep their one-person
#   prerequisite; landed crew still count;
# - saves: the hidden-crew evacuation is repaired, repeat-safe, keeping stores;
#   it is left alone without a core or once crew have landed.
const BUILD_RULES := preload("res://scripts/build_rules.gd")
const BASE_POWER := preload("res://scripts/base_power.gd")
const HABITAT_SIM := preload("res://scripts/habitat_sim.gd")
const SAVES := preload("res://scripts/saves.gd")
const CORE_AUTH := preload("res://scripts/core_authority.gd")

## D-130 (14 Dec): services may share the sun's surplus while the battery is
## still filling if the core, run forward, keeps its night reserve. Is that
## the case for what is charged at w1 now?
func _night_ok(life: Node, sim: RefCounted) -> bool:
	var rows: Array = (sim.core_charged as Dictionary).get("w1", [])
	return CORE_AUTH.night_safe(life, CORE_AUTH.total(rows), CORE_AUTH._outdoor(rows), rows)

var failures := 0

func _check(ok: bool, what: String) -> void:
	if ok: print("ok   ", what)
	else:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	SAVES.directory_override = ProjectSettings.globalize_path("user://core_authority_saves")
	load("res://scripts/mars_world.gd").new_game_opening = 5
	_go.call_deferred()

func _world() -> Node:
	MHGame.site_id = "region"; MHGame.game_mode = "survival"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	return world

## The opening to "hab down" at a home site (as tests/outposts_opening_test.gd
## and the M2.2 probes drive it).
func _hab_down(world: Node, site: String) -> bool:
	var op = world.outposts
	var wake = root.get_tree().get_first_node_in_group("wake_up")
	if wake != null:
		wake.unbuckle(); wake.free()
	var g = op.gary_comes()
	if g != null:
		world.first_step.done = true
		g.global_position = world.player.global_position + Vector3(4, 0, 0)
		for i in 5: await process_frame
		op._end_gary_moment()
	op.depot.pieces.conn._finish("reseat")
	op.pad_power.tick(.1)
	op.pad_power.press()
	await create_timer(3.4).timeout
	op._walker_moment = op.WALKER_HOLD
	op._hold_on_walker(.1)
	if not (op.walker_called and op.send_walker(site)): return false
	var w = world.walker
	w.global_position = w.spot + Vector3(0, 0, 2.0)
	var until := Time.get_ticks_msec() + 15000
	while str(w.state) != "parked" and Time.get_ticks_msec() < until: await process_frame
	var b = world.builder
	b.active_base = "w1"; b.kind = "general"; b.equipment_id = ""; b.lesson_done["look"] = true
	var site_cell := Vector2i(roundi(op.pad_spot(site).x / b.CELL) + 2, roundi(op.pad_spot(site).z / b.CELL) - 1)
	world.player.global_position = op.pad_spot(site) + Vector3(40, 2, 40)
	var cells: Array = BUILD_RULES.fixed_cells(b, "general", site_cell)
	var core := {"kind": "general", "cells": cells, "door_direction": b.airlock_direction, "cost": 0}
	BUILD_RULES.placed(b, core)
	b.zones.append(core)
	BUILD_RULES.with_airlock(b, core)
	until = Time.get_ticks_msec() + 30000
	while str(w.state) != "done" and Time.get_ticks_msec() < until: await process_frame
	await process_frame
	return world.module_life != null

func _cells(world: Node) -> Array:
	return (BUILD_RULES.module_zone(world.builder, "w1").get("cells", []) as Array)

func _inside(world: Node) -> void:
	var b = world.builder
	var z: Dictionary = BUILD_RULES.module_zone(b, "w1")
	var c: Vector2i = (z.get("cells", [Vector2i.ZERO]) as Array)[0]
	world.player.global_position = Vector3(c.x * b.CELL, float(z.get("y", b.habitat_base_y)) + 1.0, c.y * b.CELL)

var hour := 12.0
## Game time the way the day/night clock runs it (site_day_night.gd), you inside.
func _run(world: Node, hours: float, watch := {}) -> void:
	var b = world.builder
	var dt := .1
	var t := 0.0
	while t < hours - .0001:
		MHGame.sol_hour = hour
		b.advance_simulation(dt, hour)
		get_root().get_tree().call_group("survival_core", "advance", dt, hour)
		MHChapterOne.tick(dt, b)
		if watch.has("legacy_battery"): watch.legacy_battery = maxf(float(watch.legacy_battery), absf(float(b.simulation().battery_kwh) - float(watch.legacy_start)))
		if watch.has("night_charged") and MHGame.solar_irradiance(hour) < .01 and not (b.simulation().core_charged as Dictionary).is_empty(): watch.night_charged = true
		hour = wrapf(hour + dt, 0.0, 24.0)
		t += dt

func _run_to(world: Node, target: float, watch := {}) -> void:
	_run(world, wrapf(target - hour, 0.0, 24.0), watch)

func _rows(rows: Array) -> Dictionary:
	var out := {}
	for r in rows: out[str(r[0])] = float(out.get(str(r[0]), 0.0)) + float(r[1])
	return out

func _go() -> void:
	var world = await _world()
	var b = world.builder
	var sim = b.simulation()
	# ---- before any core: the old count is untouched ----
	_check(not sim.core_mode(), "before hab down no base core runs (lander and non-core paths unchanged)")
	_check(MHChapterOne.on() and MHCrewPlan.solo, "a new game plays chapter rules alone")
	_check(sim.crew_count_for({"berths": 1}) == 1, "without a core a bunk still counts you, as before M2.2a")
	# ---- hab down ----
	var down: bool = await _hab_down(world, "A")
	_check(down, "Walker 1 sets the hab down at site A")
	if not down:
		print("core_authority_test: %d FAILED" % failures); quit(failures); return
	var life: Node = world.module_life
	var core: RefCounted = life.core
	_inside(world)
	hour = float(world.day_night.hour)
	_check(sim.core_mode(), "with the walker core running, the core owns the habitat")
	_check(sim.crew_count() == 0, "no bunk, nobody in the old sim")

	# ---- power: one supply, charged once ----
	var cells := _cells(world)
	var c0: Vector2i = cells[0]
	b.zones.append({"kind": "solar", "cells": [c0 + Vector2i(-4, 0)], "base": "w1"})
	b.zones.append({"kind": "regolith_intake", "cells": [c0 + Vector2i(-4, 2)], "base": "w1", "state": {"intake": true}})
	var cell1: Vector2i = cells[1]
	b.placed_interior.append({"id": "water_reclaimer", "zone_cell": cell1, "position": Vector3(cell1.x * b.CELL, 0, cell1.y * b.CELL), "state": {}, "placement_id": "test_processor"})
	sim.invalidate()
	var watch := {"legacy_start": float(sim.battery_kwh), "legacy_battery": 0.0, "night_charged": false}
	_run_to(world, 12.0, watch)
	_run(world, .3, watch)
	var tiers: Dictionary = sim.last.get("tiers", {})
	var charged := _rows((sim.core_charged as Dictionary).get("w1", []))
	var ledger := _rows(life.ledger.users)
	print("noon: core solar %.2f kW, draw %.2f kW, battery %.1f/%.1f; tiers %s; charged %s; ledger users %s" % [float(core.last.solar), float(core.last.draw), float(core.battery_kwh), float(core.battery_cap), str(tiers), str(charged), str(ledger)])
	_check(bool(sim.last.get("core", false)), "the old sim reports it is following the core")
	_check(absf(float(sim.last.generation_kw) - float(core.last.solar)) < .01, "power made is the core's own figure (%.2f vs %.2f kW)" % [float(sim.last.generation_kw), float(core.last.solar)])
	# D-130 assertion change: was "by noon the core's battery is full". The
	# services no longer wait for a full battery; they run while the night stays safe.
	_check(float(core.battery_kwh) >= float(core.battery_cap) - 1.0 or _night_ok(life, sim), "by noon the core's battery is full or keeps its night reserve with the services on (%.1f/%.1f kWh)" % [float(core.battery_kwh), float(core.battery_cap)])
	_check(bool(tiers.get(4, false)) and bool(tiers.get(1, false)), "so the sun's spare power runs the processor and the intake")
	_check(is_equal_approx(float(charged.get("Regolith intake", 0.0)), MHResources_.item_value("regolith_intake", "power_kw", 1.5)), "the intake is charged at its nominal kW (%s)" % str(charged))
	_check(float(charged.get("Water processor", 0.0)) > 0.0, "the water processor is charged too (%s)" % str(charged))
	_check(is_equal_approx(float(ledger.get("Regolith intake", 0.0)), float(charged.get("Regolith intake", -1.0))), "the core's ledger carries exactly that charge once")
	_check(is_equal_approx(float(core.extra_draw_kw) + float(core.extra_outdoor_kw), BASE_POWER.total(life.ledger.users)), "the core draws its ledger (%.2f kW indoors + %.2f kW outdoors)" % [float(core.extra_draw_kw), float(core.extra_outdoor_kw)])
	_check(is_equal_approx(float(core.extra_outdoor_kw), float(charged.get("Regolith intake", -1.0))), "the intake, outside, is paid for without warming the cabin")
	var reg0 := MHStores.amount("regolith")
	_run_to(world, 2.0, watch)
	var reg_day := MHStores.amount("regolith")
	_check(reg_day > reg0, "the intake fed the store through the afternoon (%.1f -> %.1f kg)" % [reg0, reg_day])
	_run(world, 2.0, watch)
	_check(not bool((sim.last.tiers as Dictionary).get(4, true)) and (sim.core_charged as Dictionary).is_empty(), "at night nothing is charged and the services rest (tiers %s)" % str(sim.last.tiers))
	_check(is_equal_approx(MHStores.amount("regolith"), reg_day) or MHStores.amount("regolith") >= reg_day, "no intake output from nothing at night")
	_check(not bool(watch.night_charged), "no service was ever charged in the dark")
	_check(float(watch.legacy_battery) < .001, "the old battery is never charged or drawn (moved %.3f kWh)" % float(watch.legacy_battery))
	# Flat core: everything off, printers included; then it recovers.
	core.battery_kwh = 0.0
	_run(world, .3)
	_check(not bool(core.powered()), "a flat core is unpowered")
	_check(not MHChapterOne.cores_powered(b), "so the Print Shop has no power either")
	var flat_tiers: Dictionary = sim.last.get("tiers", {})
	_check(not bool(flat_tiers.get(1, true)) and not bool(flat_tiers.get(4, true)), "and no old-sim service runs (tiers %s)" % str(flat_tiers))
	_run_to(world, 12.0)
	_run(world, .3)
	_check(bool(core.powered()), "by noon the sun brings the core back (battery %.1f kWh)" % float(core.battery_kwh))
	# D-130 assertion change: was "full, or the services rest"; now also "or the night stays safe with them".
	_check(float(core.battery_kwh) >= float(core.battery_cap) - 1.0 or not bool((sim.last.tiers as Dictionary).get(4, true)) or _night_ok(life, sim), "while the battery refills, the services leave it the sun unless the night stays safe (tiers %s)" % str(sim.last.tiers))
	# Sols later, with the battery full again in the sun, they run again.
	var resumed := false
	for i in 30:
		_run(world, 4.0)
		if bool((sim.last.tiers as Dictionary).get(4, false)) and MHGame.solar_irradiance(hour) > .3: resumed = true; break
	# D-130 assertion change: was "once the battery is full again"; now "once it is full or the night is safe".
	_check(resumed and (float(core.battery_kwh) >= float(core.battery_cap) - 1.0 or _night_ok(life, sim)), "once the battery is full again, or holds the night's reserve, the services run again in the sun (battery %.1f/%.1f kWh)" % [float(core.battery_kwh), float(core.battery_cap)])

	# ---- screens agree with the core ----
	var climate: Dictionary = b.climate_at(world.player.global_position)
	var body: Dictionary = world.body.surroundings() if world.get("body") != null else {}
	var snap: Dictionary = sim.snapshot(hour)
	print("climate %s; body %s; core %.2f C; snapshot battery %.1f%% o2 %.2f co2 %.2f" % [str(climate), str(body), float(core.temp_c), float(snap.battery_pct), float(snap.o2_pct), float(snap.co2_pct)])
	_check(absf(float(climate.temperature) - float(core.temp_c)) < .6, "the HUD room readout shows the core's temperature (%.1f vs %.1f °C)" % [float(climate.temperature), float(core.temp_c)])
	_check(body.is_empty() or absf(float(body.get("temp_c", 0.0)) - float(climate.temperature)) < .6, "the body and the HUD agree")
	_check(absf(float(sim.habitat_temp) - float(core.temp_c)) < .6, "the monitor's habitat temperature is the core's")
	_check(absf(float(snap.battery_pct) - float(core.battery_pct())) < .5, "the monitor's battery is the core's (%.1f vs %.1f %%)" % [float(snap.battery_pct), float(core.battery_pct())])
	_check(absf(float(snap.o2_pct) - float(core.o2_pct())) < .05, "the old air reading is the core's O₂")
	_check((sim.cold_spots as Array).is_empty(), "no per-room cold spots are claimed")
	var rows_bank: Dictionary = sim.battery_view()
	_check(absf(float(rows_bank.kwh) - float(core.battery_kwh)) < .01 and float(rows_bank.cap) > 0.0, "the slate's battery row reads the core's bank")

	# ---- heaters: not charged, no effect (Q3 open) ----
	var lv: Dictionary = EquipmentCatalog.levels("portable_utility_heater")
	var cellh: Vector2i = cells[1]
	var heater := {"id": "portable_utility_heater", "zone_cell": cellh, "position": Vector3(cellh.x * b.CELL, 0, cellh.y * b.CELL), "state": {str(lv.get("key", "level")): 2}, "placement_id": "test_heater"}
	var draw_before := BASE_POWER.total(life.ledger.users)
	b.placed_interior.append(heater)
	sim.invalidate()
	_run(world, .5)
	var labels := _rows(life.ledger.users).keys()
	_check(not labels.any(func(l): return str(l).to_lower().contains("heat")), "a heater on High adds no charge to the core (ledger %s)" % str(labels))
	_check(absf(BASE_POWER.total(life.ledger.users) - draw_before) < .01, "and the core's draw is unchanged (%.2f vs %.2f kW)" % [BASE_POWER.total(life.ledger.users), draw_before])
	b.placed_interior.erase(heater)
	sim.invalidate()

	# ---- bunks before landing: beds ----
	var w0 := float(sim.water_l)
	var f0 := float(sim.food_kg)
	var o0 := float(sim.o2_reserve_kg)
	var z: Dictionary = BUILD_RULES.module_zone(b, "w1")
	var y := float(z.get("y", b.habitat_base_y))
	var cellb: Vector2i = cells[2]
	var spot := Vector3(cellb.x * b.CELL, y, cellb.y * b.CELL)
	b.place_free_interior_equipment("crew_bunk", spot, 0.0, cellb, b.free_interior_visual("crew_bunk", spot, 0.0))
	await process_frame
	sim.invalidate()
	_check(int(sim.inventory().capacity.berths) >= 1, "the bunk is a berth")
	_check(sim.crew_count() == 0, "a bunk makes nobody a crew member before landing")
	_check(not MHChapterOne.stores_landed and absf(float(sim.water_l) - w0) < .5 and is_equal_approx(float(sim.food_kg), f0) and is_equal_approx(float(sim.o2_reserve_kg), o0), "and lands no stores (tank %.1f -> %.1f L, food %.1f -> %.1f, O₂ %.1f -> %.1f)" % [w0, float(sim.water_l), f0, float(sim.food_kg), o0, float(sim.o2_reserve_kg)])
	var rig: Node = null
	for node in world.find_children("*", "", true, false):
		if node.has_method("interact_sleep") and node.has_method("interaction_prompt") and str(node.interaction_prompt().get("sleep", "")) == "Sleep": rig = node
	_check(rig != null, "the bunk still offers Z Sleep")
	_inside(world)
	_check(world.sleep.blocked_reason().is_empty(), "and you can sleep in the hab (%s)" % world.sleep.blocked_reason())
	_run(world, 48.0)
	_check(not sim.crew_evacuated and (sim.health_causes as Array).is_empty(), "two sols later nobody froze or was evacuated (%s)" % str(sim.health_causes))
	_check(float(sim.last.get("water_out", 0.0)) < .01, "no crew water is drawn (%.2f L/sol)" % float(sim.last.get("water_out", 0.0)))
	_check(int(sim.last.get("step_crew", -1)) == 1, "the chapter steps still measure for one person once there's a bunk")
	# A second bunk, then the first taken away.
	var cellb2: Vector2i = cells[3] if cells.size() > 3 else cells[0]
	var spot2 := Vector3(cellb2.x * b.CELL, y, cellb2.y * b.CELL)
	b.place_free_interior_equipment("crew_bunk", spot2, 0.0, cellb2, b.free_interior_visual("crew_bunk", spot2, 0.0))
	await process_frame
	sim.invalidate()
	_check(sim.crew_count() == 0 and not MHChapterOne.stores_landed, "a second bunk: still nobody, still no stores")
	var first_bunk: Variant = null
	for item in b.placed_interior:
		if str(item.get("id", "")) == "crew_bunk": first_bunk = item; break
	b.placed_interior.erase(first_bunk)
	sim.invalidate()
	_run(world, .3)
	_check(sim.crew_count() == 0 and not MHChapterOne.stores_landed and int(sim.last.get("step_crew", -1)) == 1, "one taken away: the same")
	# The soft net (D-125): pre-landing at a core it was out of reach before
	# M2.2a too (the hidden crew member was evacuated within two sols); it
	# stays as it was, unchanged for landed crew.
	var keep_water := float(sim.water_l)
	sim.water_l = 0.0
	var msgs: Array = MHChapterOne._check_stores(sim, sim.crew_count(), float(sim.hours_run))
	_check(msgs.is_empty() and not MHChapterOne.reserve_used, "no contingency reserve before landing (%s)" % str(msgs))
	sim.water_l = keep_water
	# Earth's crew landed: they count, bunks or not, as before.
	MHCrewPlan.roster.append({"name": "Test crew", "landed": true})
	_check(sim.crew_count() == 1 + 1, "once a crew member lands, you and they are aboard (%d)" % sim.crew_count())
	_check(not sim.solo_before_landing(), "the pre-landing rule ends at landing")
	MHCrewPlan.roster.pop_back()
	_check(sim.crew_count() == 0, "back to nobody when the test crew member is removed")

	# ---- saves: the hidden-crew evacuation repaired, repeat-safe ----
	MHChapterOne.stores_landed = true
	sim.water_l = 900.0; sim.food_kg = 162.0; sim.o2_reserve_kg = 75.6
	sim.crew_evacuated = true; sim.crew_health = 0.0
	var state: Dictionary = sim.save()
	var chapter: Dictionary = MHChapterOne.export_state()
	for round in 2:
		sim.load(state)
		MHChapterOne.load_state(chapter, true)
		_run(world, .3)
		_check(not sim.crew_evacuated and is_equal_approx(float(sim.crew_health), 100.0), "load %d: the hidden evacuation is undone" % (round + 1))
		_check(MHChapterOne.stores_landed and float(sim.water_l) > 890.0 and is_equal_approx(float(sim.food_kg), 162.0) and is_equal_approx(float(sim.o2_reserve_kg), 75.6), "load %d: stores and the landed flag are kept (tank %.1f L)" % [round + 1, float(sim.water_l)])
		_check(sim.crew_count() == 0, "load %d: and no crew appears" % (round + 1))
		state = sim.save()
		chapter = MHChapterOne.export_state()
	# Not repaired when it could be real: crew landed.
	MHCrewPlan.roster.append({"name": "Test crew", "landed": true})
	sim.crew_evacuated = true
	_run(world, .3)
	_check(sim.crew_evacuated, "with landed crew an evacuation is kept")
	MHCrewPlan.roster.pop_back()
	sim.crew_evacuated = false
	# Not repaired without a core (older non-core saves keep their record).
	var bare: RefCounted = HABITAT_SIM.new(null)
	bare.crew_evacuated = true
	_check(not bare._repair_hidden_crew() and bare.crew_evacuated, "without a running core the old record is left alone")
	world.queue_free()
	for i in 10: await process_frame
	print("core_authority_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)

const MHResources_ := preload("res://scripts/mh_resources.gd")
