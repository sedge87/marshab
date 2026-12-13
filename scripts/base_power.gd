extends RefCounted

## One battery per base (6 Dec playtest: "I want to see that power is being
## used or generated"). The core's own battery (scripts/survival_core.gd) is
## the base's battery; this works out what else at the base feeds it or draws
## from it, in kW, so the core can count it and the HUD can show it:
## - makers: solar arrays you've built (peak kW, times the sun), reactors;
## - users: rooms just being there (lights and fans), heat at night for the
##   rooms beyond the core's own, machines while they work, gear on charge.
## The core's own lights, scrubber, oxygen and heater it counts itself.

const MHChapterOne_ := preload("res://scripts/chapter_one.gd")
const MHRepairKit_ := preload("res://scripts/repair_kit.gd")
const MHResources_ := preload("res://scripts/mh_resources.gd")
const CORE_AUTHORITY := preload("res://scripts/core_authority.gd")

## Peak kW of one built solar array, facing the sun.
const ARRAY_KW := 2.0
## A surface reactor, steady day and night (Kilopower-class, 10 kWe).
const REACTOR_KW := 10.0
## Each room cell's lights, fans and sensors.
const ROOM_CELL_KW := .03
## Each heated cell beyond the core's own loses this much per °C to Mars.
const CELL_UA_KW_PER_C := .0025
## A window leaks heat like this many cells of hull.
const WINDOW_CELLS := 1.5
## Machines that draw while they work: id -> [label, kW].
const WORKING := {
	"fabricator": ["Print Shop, printing", 1.5],
	"oxygen_generator": ["Oxygen generator", .8],
	"grow_tray": ["Grow lights", .2],
	"planter": ["Grow lights", .3],
}
## Gear on a charger at the base: [label, kW].
const JUMP_PACK_KW := .3
const VEHICLE_KW := 1.5

## {makers: [[label, kW, "sun" or "steady"]], users: [[label, kW]], ua: kW/°C}
## for one base. kW for sun makers is their peak; the core multiplies by the sun.
static func ledger(builder: Node, base_id: String) -> Dictionary:
	var makers: Array = []
	var users: Array = []
	if builder == null: return {"makers": makers, "users": users, "ua": 0.0, "outdoor": 0.0}
	var core_cells := 0
	var room_cells := 0
	var arrays := 0.0
	var reactors := 0
	for zone in builder.get("zones"):
		if str(zone.get("base", "w1")) != base_id: continue
		var kind := str(zone.kind)
		if kind == "solar" and builder.call("_power_source_connected", zone):
			arrays += float(builder.call("_solar_efficiency", builder.call("solar_facing", zone)))
		elif kind == "reactor" and builder.call("_power_source_connected", zone) and builder.call("_zone_running", zone):
			reactors += 1
		elif kind == "general" and bool(zone.get("carried", false)):
			core_cells += (zone.cells as Array).size()
		elif builder.call("_is_habitat_zone", zone) and not zone.has("arriving"):
			room_cells += (zone.cells as Array).size()
	if arrays > 0.0: makers.append(["Solar arrays", ARRAY_KW * arrays, "sun"])
	if reactors > 0: makers.append(["Reactor", REACTOR_KW * reactors, "steady"])
	if room_cells > 0: users.append(["Rooms (%d cells)" % room_cells, ROOM_CELL_KW * room_cells])
	var windows := 0
	for w in builder.get("hull_windows"):
		if not bool(w.get("inner", false)): windows += 1
	var ua := (float(room_cells) + windows * WINDOW_CELLS) * CELL_UA_KW_PER_C
	# Machines at work, where they stand in this base.
	var working: Dictionary = {}
	for item in builder.get("placed_interior"):
		var id := str(item.get("id", ""))
		if not WORKING.has(id): continue
		if _base_of(builder, item) != base_id: continue
		if not _is_working(id): continue
		var spec: Array = WORKING[id]
		working[spec[0]] = float(working.get(spec[0], 0.0)) + float(spec[1])
	for label in working: users.append([label, working[label]])
	# M2.2a: the old habitat sim's services that are running on this core's
	# power (water processor, regolith intake: scripts/core_authority.gd).
	# Kit outside (the intake) draws without warming the cabin: "outdoor" kW.
	var outdoor := 0.0
	var sim: Variant = builder.call("simulation") if builder.has_method("simulation") else null
	if sim != null:
		for row in (sim.get("core_charged") as Dictionary).get(base_id, []):
			users.append([str(row[0]), float(row[1])])
			if CORE_AUTHORITY.OUTDOOR.has(str(row[0])): outdoor += float(row[1])
	# Gear on charge.
	if MHRepairKit_.charging and str(builder.get("active_base")) == base_id: users.append(["Jump pack, charging", JUMP_PACK_KW])
	for v in builder.get_tree().get_nodes_in_group("vehicle"):
		if str(v.get("_charging")) == "garage" and str(builder.get("active_base")) == base_id: users.append(["%s, charging" % str(v.call("label")) if v.has_method("label") else "Vehicle, charging", VEHICLE_KW])
	return {"makers": makers, "users": users, "ua": ua, "outdoor": outdoor}

static func _base_of(builder: Node, item: Dictionary) -> String:
	var cell: Variant = item.get("zone_cell", null)
	for zone in builder.get("zones"):
		if cell != null and (zone.cells as Array).has(cell): return str(zone.get("base", "w1"))
	return str(builder.get("active_base"))

## Whether a machine is working now (those with no on/off of their own run
## whenever they're in).
static func _is_working(id: String) -> bool:
	match id:
		"fabricator":
			for key in MHChapterOne_.jobs:
				if MHChapterOne_.is_printing(str(key)): return true
			return false
	return true

static func total(rows: Array) -> float:
	var sum := 0.0
	for r in rows: sum += float(r[1])
	return sum

## What's making and using power right now at a base, for the slate's Base
## page and the power bar: {makers: [[label, kW]], users: [[label, kW]],
## net: kW, pct, hours (until flat while draining, else -1)}.
static func now(life: Node) -> Dictionary:
	var core: RefCounted = life.get("core")
	var last: Dictionary = core.get("last")
	var sun := float(last.get("sun", 0.0))
	var makers: Array = []
	var users: Array = []
	var own_solar := (float(core.call("m", "cabin_solar_kw", 1.5)) + float(core.get("pack_kw"))) * sun
	if own_solar > .005: makers.append(["Roof solar", own_solar])
	if bool(core.get("self_sufficient")): makers.append(["Power cell", MHResources_.revamp("cabin_rtg_kw", .7)])
	var ledger: Dictionary = life.get("ledger") if life.get("ledger") != null else {}
	for r in ledger.get("makers", []):
		var kw := float(r[1]) * (sun if str(r[2]) == "sun" else 1.0)
		if kw > .005: makers.append([str(r[0]), kw])
	var heater := float(last.get("heater", 0.0))
	var extra := total(ledger.get("users", []))
	var core_own := maxf(0.0, float(last.get("draw", 0.0)) - heater - extra)
	if core_own > .005: users.append(["Life support (air, lights)", core_own])
	if heater > .005: users.append(["Heating", heater])
	for r in ledger.get("users", []): users.append([str(r[0]), float(r[1])])
	var net := float(last.get("solar", 0.0)) - float(last.get("draw", 0.0))
	var kwh := float(core.get("battery_kwh"))
	return {"makers": makers, "users": users, "net": net, "pct": float(core.call("battery_pct")), "kwh": kwh, "cap": float(core.get("battery_cap")), "hours": kwh / -net if net < -.01 else -1.0}
