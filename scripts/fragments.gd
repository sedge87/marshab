extends RefCounted

# Loaded with preload() (const MHFragments), like scripts/finds.gd.

## Slice 6 (docs/archive/design-notes/subnautica-loop-gap.md): plans found in the world. Broken
## pieces lie by the robots' stalled units (scripts/robot_stops.gd); each scan
## with the slate's Scan lens is one piece of a plan (scan id
## "frag:<plan>:<stop>"). Enough different pieces (data/fragments.json "need")
## learn the plan; a piece of a plan you already know is only salvage.
## The count comes from the lens's own scanned record, so nothing new is saved.
const PATH := "res://data/fragments.json"

static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary: _data = d
	return _data

static func plans() -> Dictionary:
	return data().get("plans", {})

static func scan_id(plan: String, stop: String) -> String:
	return "frag:%s:%s" % [plan, stop]

## The plan a scan id is a piece of, or "".
static func plan_of(id: String) -> String:
	if not id.begins_with("frag:"): return ""
	var bits := id.split(":")
	return bits[1] if bits.size() >= 3 else ""

static func need(plan: String) -> int:
	return int((plans().get(plan, {}) as Dictionary).get("need", 1))

static func label(plan: String) -> String:
	return str((plans().get(plan, {}) as Dictionary).get("label", plan.capitalize()))

## Pieces of a plan scanned so far (in the lens's scanned record).
static func count(plan: String, scanned: Dictionary) -> int:
	var n := 0
	for id in scanned:
		if plan_of(str(id)) == plan: n += 1
	return n

static func known(plan: String) -> bool:
	return MHChapterOne.known.has(plan)

## A piece just scanned (already in `scanned`): learn the plan at full count.
## {plan, have, need, learned, duplicate, salvage_kg}
static func scanned_piece(id: String, scanned: Dictionary, was_known: bool) -> Dictionary:
	var plan := plan_of(id)
	var out := {"plan": plan, "have": count(plan, scanned), "need": need(plan), "learned": false, "duplicate": was_known, "salvage_kg": 0.0}
	if was_known:
		out.salvage_kg = float(data().get("duplicate_salvage_kg", 10.0))
		MHMaterials.add_salvage(out.salvage_kg)
	elif int(out.have) >= int(out.need):
		MHChapterOne.known[plan] = "scanned"
		out.learned = true
	return out

## The notice's text for it.
static func line(r: Dictionary) -> String:
	var what := label(str(r.plan))
	if bool(r.duplicate): return "A piece of the %s: you know that plan already. Its parts are salvage: %d kg." % [what.to_lower(), roundi(float(r.salvage_kg))]
	if bool(r.learned): return "%s: the last piece. The plan's whole now%s." % [what, " (the Garage fits it)" if is_vehicle_addon(str(r.plan)) else " (the Print Shop has it)"]
	return "%s: %d of %d pieces. More of it lies by the robots' other stalled units." % [what, int(r.have), int(r.need)]

static func is_vehicle_addon(plan: String) -> bool:
	return ["rack_extension", "range_pack", "solar_wing"].has(plan)
