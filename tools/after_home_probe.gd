extends SceneTree

# A probe, not a test (5 Dec): plays the outposts opening to the hab being
# down, then lists what the player can build, make and do next.
# Run with: godot --headless --path . --script res://tools/after_home_probe.gd
const BUILD_RULES := preload("res://scripts/build_rules.gd")

func _initialize() -> void:
	load("res://scripts/mars_world.gd").new_game_opening = 5
	MHGame.site_id = "region"; MHGame.game_mode = "survival"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHGame.pit_prototype = false
	MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	var op = world.outposts
	var w = world.walker
	var wake = root.get_tree().get_first_node_in_group("wake_up")
	if wake != null: wake.unbuckle()
	world.first_step.done = true
	var d = op.pad_power
	op.depot.pieces.conn._finish("reseat")
	d.tick(.1)
	d.close_contactor(MHMachine.BANK_VOLTS)
	d.press()
	await create_timer(3.4).timeout
	op._walker_moment = op.WALKER_HOLD
	op._hold_on_walker(.1)
	op.choose_pad("A")
	w.global_position = w.spot + Vector3(0, 0, 2.0)
	var until := Time.get_ticks_msec() + 15000
	while str(w.state) != "parked" and Time.get_ticks_msec() < until: await process_frame
	var b = world.builder
	b.active_base = "w1"; b.kind = "general"; b.equipment_id = ""
	world.player.global_position = op.pad_spot("A") + Vector3(40, 2, 40)
	var site_cell := Vector2i(roundi(op.pad_spot("A").x / b.CELL), roundi(op.pad_spot("A").z / b.CELL))
	var cells: Array = BUILD_RULES.fixed_cells(b, "general", site_cell)
	var core := {"kind": "general", "cells": cells, "door_direction": b.airlock_direction, "cost": 0}
	BUILD_RULES.placed(b, core); b.zones.append(core); BUILD_RULES.with_airlock(b, core)
	BUILD_RULES.plan_closed(b)
	until = Time.get_ticks_msec() + 30000
	while str(w.state) != "done" and Time.get_ticks_msec() < until: await process_frame
	for id in ["spares", "rations", "kit", "workshop"]: op.crate_taken(id)
	await process_frame
	print("== HOME DOWN: ", op.home_down, " walker ", w.state, " library ", op.library)
	print("== MATERIALS: ", MHMaterials.store_line())
	print("== KNOWN PLANS: ", MHChapterOne.known.keys())
	print("== STOCK: ", MHChapterOne.stock)
	print("== KIT LEFT (B inside): ", BUILD_RULES.kit_left(b))
	for id in BUILD_RULES.kit_left(b): print("   kit ", id, " reason='", MHChapterOne.item_reason(id, b), "'")
	print("== BUILD BAR (on_build_bar): ", MHChapterOne.on_build_bar(b))
	# Rooms at the Site plan terminal: next to the core, a 2 x 2.
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for c in BUILD_RULES.module_zone(b, "w1").cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y)); hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	print("== CORE cells ", lo, "..", hi, " airlock dir ", b.airlock_direction, " zones ", b.zones.map(func(z): return [z.kind, z.cells]))
	var beside := [Vector2i(lo.x - 1, lo.y), Vector2i(lo.x - 2, lo.y), Vector2i(lo.x - 1, lo.y + 1), Vector2i(lo.x - 2, lo.y + 1)]
	print("== ROOMS (beside the core, 2x2) ==")
	for kind in b.ZONE_TYPES:
		var info: Dictionary = b.ZONE_TYPES[kind]
		b.kind = str(kind)
		var why: String = b._invalid_reason(beside)
		print("   %-20s cat=%-10s offered=%s zone_offered=%s cost=%d reason='%s'" % [kind, str(info.get("cat", "")), BUILD_RULES.offered(b, str(kind)), b.zone_offered(str(kind)), b._zone_cost(beside), why])
	print("== SURFACE (B outside) ==")
	for id in b.SURFACE_EQUIPMENT:
		print("   %-24s reason='%s'" % [id, MHChapterOne.item_reason(str(id), b)])
	print("== UPGRADES ==")
	for id in MHRoomTypes.UPGRADES: print("   %-16s fit='%s' cost=%s" % [id, MHRoomTypes.fit_reason(id, "w1"), MHRoomTypes.full_cost(id)])
	for id in ["fabricator", "regolith_intake", "ice_drill", "airlock", "solar_array", "smelter", "salvage_tub", "base_radio", "eva_station"]:
		print("   item %-16s known=%s stock=%d reason='%s'" % [id, MHChapterOne.plan_known(id), int(MHChapterOne.stock.get(id, 0)), MHChapterOne.item_reason(id, b)])
	print("== FEEDSTOCK ", MHChapterOne.feedstock_kg)
	print("== NOTES OPEN: ", world.notes.open_ids() if world.notes.has_method("open_ids") else "?")
	print("== ASK CASTLE: ", op.ask_section())
	await _chain(world, op, b, lo, hi)
	quit(0)

var _n := 0
func _add(b, id: String, cell: Vector2i) -> String:
	_n += 1
	var y := float(b.bases.w1.y)
	b.placed_interior.append({"placement_id": "p%d" % _n, "id": id, "position": Vector3(cell.x * 3, y, cell.y * 3), "zone_cell": cell, "state": {}})
	if MHChapterOne.stock.has(id): MHChapterOne.stock[id] = maxi(0, int(MHChapterOne.stock[id]) - 1)
	b.simulation().invalidate()
	return "p%d" % _n

func _zone(b, kind: String, cells: Array) -> String:
	b.kind = kind
	var why: String = b._invalid_reason(cells)
	if not why.is_empty(): return why
	var zone := {"kind": kind, "cells": cells, "door_direction": Vector2i(0, 1), "cost": b._zone_cost(cells), "base": "w1"}
	b.zones.append(zone)
	b._rebuild()
	return ""

func _run(b, hours: float) -> Array:
	var out: Array = []
	var done := 0.0
	while done < hours:
		b.simulation().advance(.5, fmod(MHGame.sol_hour, 24.0))
		MHGame.sol_hour = fmod(MHGame.sol_hour + .5, 24.0)
		out.append_array(MHChapterOne.tick(.5, b))
		out.append_array(MHSamples.tick(.5, b))
		done += .5
		await process_frame
	return out

func _chain(world, op, b, lo: Vector2i, hi: Vector2i) -> void:
	print("== CHAIN ==")
	print("   stock after crates: ", MHChapterOne.stock, " feedstock ", MHChapterOne.feedstock_kg)
	print("   Print Shop item_reason='", MHChapterOne.item_reason("fabricator", b), "'")
	var shop := _add(b, "fabricator", lo)
	print("   placed Print Shop ", shop)
	# Regolith intake outside, two cells off the core's far side.
	var intake_cells := [Vector2i(lo.x - 3, lo.y)]
	print("   intake zone: '", _zone(b, "regolith_intake", intake_cells), "'")
	var msgs: Array = await _run(b, 4.0)
	var inv: Dictionary = b.simulation().inventory()
	print("   intakes=", inv.get("intakes"), " solar=", inv.get("solar"), " tiers=", b.simulation().last.get("tiers"), " gen_kw=", b.simulation().last.get("generation_kw"), " battery=", b.simulation().battery_kwh)
	print("   after 4 h: steps=", MHChapterOne.steps.keys(), " feedstock=", MHChapterOne.feedstock_kg, " msgs=", msgs.map(func(m): return m.get("title", "")))
	print("   print ice_drill: '", MHChapterOne.start_job("ice_drill", b, shop), "'")
	msgs = await _run(b, 14.0)
	print("   after 14 h: stock ice_drill=", MHChapterOne.stock.get("ice_drill", 0), " feedstock=", MHChapterOne.feedstock_kg, " msgs=", msgs.map(func(m): return m.get("title", "")))
	print("   print solar_array: '", MHChapterOne.start_job("solar_array", b, shop), "' plan=", MHChapterOne.plan_cost("solar_array"))
	msgs = await _run(b, 24.0)
	print("   after 24 h: stock solar=", MHChapterOne.stock.get("solar_array", 0), " msgs=", msgs.map(func(m): return m.get("title", "")))
	print("   solar zone: '", _zone(b, "solar", [Vector2i(lo.x - 5, lo.y)]), "'")
	msgs = await _run(b, 24.0)
	inv = b.simulation().inventory()
	print("   with solar, 24 h: intakes=", inv.get("intakes"), " solar=", inv.get("solar").size(), " tiers=", b.simulation().last.get("tiers"), " feedstock=", MHChapterOne.feedstock_kg, " steps=", MHChapterOne.steps.keys(), " msgs=", msgs.map(func(m): return m.get("title", "")))
	print("   ice step before core: ", MHChapterOne.steps.has("ice"), " extractor reason now='", _zone(b, "ice_extractor", [Vector2i(lo.x - 3, lo.y + 3)]) if false else "", "'")
	MHChapterOne.ice_found(b.simulation().hours_run)
	print("   extractor zone: '", _zone(b, "ice_extractor", [Vector2i(lo.x - 3, lo.y + 2)]), "'")
	msgs = await _run(b, 30.0)
	print("   after 30 h: known water_reclaimer=", MHChapterOne.known.has("water_reclaimer"), " steps=", MHChapterOne.steps.keys(), " msgs=", msgs.map(func(m): return m.get("title", "")))
	print("   == LAB ==")
	print("   lab_services fit: '", MHRoomTypes.fit_reason("lab_services", "w1"), "' -> ", MHRoomTypes.fit("lab_services", "w1"))
	print("   materials now: ", MHMaterials.store_line(), " feedstock ", MHChapterOne.feedstock_kg)
	var lab_cells := [Vector2i(lo.x, lo.y - 1), Vector2i(lo.x + 1, lo.y - 1), Vector2i(lo.x, lo.y - 2), Vector2i(lo.x + 1, lo.y - 2)]
	print("   science room: '", _zone(b, "science", lab_cells), "' cost ", b._zone_cost(lab_cells))
	print("   workbench reason='", MHChapterOne.item_reason("science_workbench", b), "' rock_saw='", MHChapterOne.item_reason("rock_saw", b), "' known lab plans=", ["science_workbench", "rock_saw", "microscope_station", "spectrometer"].map(func(i): return MHChapterOne.plan_known(i)))
	print("   science_open=", MHSamples.science_open)
	print("   print workbench: '", MHChapterOne.start_job("science_workbench", b, shop), "'")
	msgs = await _run(b, 24.0)
	print("   print rock_saw: '", MHChapterOne.start_job("rock_saw", b, shop), "'")
	msgs.append_array(await _run(b, 24.0))
	print("   after: stock bench=", MHChapterOne.stock.get("science_workbench", 0), " saw=", MHChapterOne.stock.get("rock_saw", 0), " msgs=", msgs.map(func(m): return m.get("title", "")))
	var lab: Vector2i = lab_cells[0]
	var bench: String = _add(b, "science_workbench", lab)
	_add(b, "rock_saw", lab_cells[1])
	print("   bench stations: ", MHSamples.bench_stations(b, bench), " science_open=", MHSamples.science_open)
	MHSamples.take("rock", Vector2(100.0, 0.0), 1.0, {"rock": "hematite"})
	MHSamples.unload()
	print("   waiting samples: ", MHSamples.waiting().size())
	if not MHSamples.waiting().is_empty():
		var rock := int(MHSamples.waiting()[0].id)
		print("   start_hand: '", MHSamples.start_hand(bench, rock), "'")
		var have: Array = MHSamples.bench_stations(b, bench)
		var res: Array = MHSamples.do_step("rock_saw", have)
		print("   saw step -> ", res.map(func(m): return m.get("title", m.get("id", ""))))
		for st in ["oven", "microscope_station", "spectrometer"]: print("   step ", st, " action='", MHSamples.step_action(st), "'")
	print("   known after: smelter=", MHChapterOne.plan_known("smelter"), " microscope=", MHChapterOne.plan_known("microscope_station"))
