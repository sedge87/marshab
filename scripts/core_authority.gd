extends RefCounted

## M2.2a survival system ownership (Decision Register D-129, brief §1).
##
## A habitat is *core-equipped* once a base's survival core runs
## (scripts/module_life.gd, one per base in mars_world.cores). There the core
## owns air, temperature and power, as the HUD lamps already assumed
## (build_controller.grid_power_online). The old room simulation
## (habitat_sim.gd) stays as the store, service and compatibility layer:
## - its own generation, battery and solar count stop gating anything;
## - its four service tiers (life, heat, light, other) run on what the core
##   makes beyond what it already draws once its battery is (nearly) full,
##   in the same order as before: spare power only, never the core's battery
##   or what it needs to fill for the night (as before in a walker base,
##   whose old-sim battery was empty);
## - the services that run are charged to the core's battery through the
##   base power ledger (scripts/base_power.gd), so nothing is counted twice;
## - it mirrors the core's temperature and air, so every screen agrees.
## Nominal kW and rates are unchanged. Heaters are not charged and do nothing
## here (issue Q3: functional heating is M2.2b, D-123). The lander cabin and
## habitats without a running core keep the old code unchanged.

const RODWELL := preload("res://scripts/rodwell.gd")
const MHResources := preload("res://scripts/mh_resources.gd")

## Old-sim services charged to the core while their tier runs:
## item id -> label. Their kW come from the item's own record.
const CHARGED_ITEMS := {"water_reclaimer": "Water processor"}
## Services only take power the core's battery can't store: they may start or
## keep running while the battery is within this many kWh of full (M2.2a
## validation: sharing every daytime surplus left the battery flat at night,
## so the old services never take what the battery needs to get through the
## night). A tuning value for M2.2b's power review, not a balance decision.
const FULL_BAND_KWH := 1.0
## Charged services that stand outside the cabin: their power is not heat indoors.
const OUTDOOR := ["Regolith intake", "Ice drill"]

## Running base cores by base id (never the lander cabin).
static func lives(builder: Object) -> Dictionary:
	var out := {}
	if builder == null or not is_instance_valid(builder): return out
	var world: Variant = builder.get("world")
	if not (world is Node) or not is_instance_valid(world): return out
	var cores: Variant = (world as Node).get("cores")
	if cores is Dictionary:
		for id in cores:
			var life: Variant = (cores as Dictionary)[id]
			if life is Node and is_instance_valid(life) and bool(life.call("running")): out[str(id)] = life
	var first: Variant = (world as Node).get("module_life")
	if first is Node and is_instance_valid(first) and bool(first.call("running")): out[str(first.get("base_id"))] = first
	return out

static func on(builder: Object) -> bool:
	return not lives(builder).is_empty()

## The old-sim services that draw power, by base and tier:
## {base_id: {tier: [[label, kW], ...]}}. `items` are the habitat_sim item
## records still working (broken ones left out by the caller).
static func services(builder: Object, inv: Dictionary, items: Array) -> Dictionary:
	var out := {}
	var rooms: Array = inv.get("rooms", [])
	var fallback := str(builder.get("active_base")) if builder != null and builder.get("active_base") != null else "w1"
	for item in items:
		var id := str(item.get("id", ""))
		if not CHARGED_ITEMS.has(id) or float(item.get("power", 0.0)) <= 0.0: continue
		var room := int(item.get("room", -1))
		var base := str((rooms[room].zone as Dictionary).get("base", "w1")) if room >= 0 and room < rooms.size() else fallback
		_add(out, base, int(item.get("tier", 1)), CHARGED_ITEMS[id], float(item.power))
	if builder == null: return out
	for zone in builder.get("zones"):
		var kind := str(zone.get("kind", ""))
		var base := str(zone.get("base", "w1"))
		if kind == "regolith_intake" and builder.call("_zone_running", zone):
			_add(out, base, 4, "Regolith intake", MHResources.item_value("regolith_intake", "power_kw", 1.5))
		elif kind == "ice_extractor" and builder.call("_zone_running", zone) and not RODWELL.on():
			_add(out, base, 4, "Ice drill", MHResources.item_value("ice_drill", "power_kw", 3.0))
	return out

static func _add(out: Dictionary, base: String, tier: int, label: String, kw: float) -> void:
	if not out.has(base): out[base] = {}
	var rows: Array = (out[base] as Dictionary).get(tier, [])
	for row in rows:
		if str(row[0]) == label:
			row[1] = float(row[1]) + kw   # several of one kind: one line
			return
	rows.append([label, kw])
	out[base][tier] = rows

static func total(rows: Array) -> float:
	var sum := 0.0
	for r in rows: sum += float(r[1])
	return sum

## Which tiers run, and what each base's core is charged. A base's tiers run
## in order while the core is powered; tiers with a load also need the sun (or
## reactor) to bring in more than the core already uses while its battery is
## (nearly) full; `charged_before` is what was charged last
## time, already inside the core's draw. Across several bases a tier runs
## only if it can run at every base with a running core (the old tiers are
## shared by the whole habitat): the conservative choice, documented in the
## M2.2a report. Services at a base without a running core don't run.
## Returns {tiers: {1..4: bool}, charged: {base: [[label, kW]]},
## tier_kw: {1..4: kW}, generation_kw, load_kw}.
static func allocate(lives_by_base: Dictionary, loads: Dictionary, charged_before: Dictionary, isolated: bool) -> Dictionary:
	var on := {1: true, 2: true, 3: true, 4: true}
	var tier_kw := {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}
	var generation := 0.0
	var load := 0.0
	for base in lives_by_base:
		var last: Dictionary = lives_by_base[base].core.get("last")
		generation += float(last.get("solar", 0.0))
		load += float(last.get("draw", 0.0))
	for base in loads:
		for tier in loads[base]: tier_kw[tier] = float(tier_kw[tier]) + total(loads[base][tier])
	if isolated:
		on = {1: false, 2: false, 3: false, 4: false}
	elif not MHGame.debug_free_power:
		for base in lives_by_base:
			var core: RefCounted = lives_by_base[base].core
			var available := -1.0
			if bool(core.call("powered")):
				available = 0.0
				# Only power the battery can't store: it is (nearly) full.
				if float(core.get("battery_kwh")) >= float(core.get("battery_cap")) - FULL_BAND_KWH:
					var last: Dictionary = core.get("last")
					available = maxf(0.0, float(last.get("solar", 0.0)) - float(last.get("draw", 0.0)) + total(charged_before.get(base, [])))
			var used := 0.0
			var ok := available >= 0.0
			for tier in [1, 2, 3, 4]:
				var kw := total((loads.get(base, {}) as Dictionary).get(tier, []))
				if ok and used + kw <= available + .0001: used += kw
				else:
					ok = false
					on[tier] = false
		for base in loads:
			if lives_by_base.has(base): continue
			for tier in loads[base]:
				if total(loads[base][tier]) > 0.0:
					for later in range(int(tier), 5): on[later] = false
	var charged := {}
	for base in loads:
		if not lives_by_base.has(base): continue
		var rows: Array = []
		for tier in [1, 2, 3, 4]:
			if on[tier]: rows.append_array((loads[base] as Dictionary).get(tier, []))
		if not rows.is_empty(): charged[base] = rows
	return {"tiers": on, "charged": charged, "tier_kw": tier_kw, "generation_kw": generation, "load_kw": load}

## The core's battery as the old screens show it: {kwh, cap, rate_kw}.
static func battery(lives_by_base: Dictionary) -> Dictionary:
	var kwh := 0.0
	var cap := 0.0
	var rate := 0.0
	for base in lives_by_base:
		var core: RefCounted = lives_by_base[base].core
		kwh += float(core.get("battery_kwh"))
		cap += float(core.get("battery_cap"))
		var last: Dictionary = core.get("last")
		rate += float(last.get("solar", 0.0)) - float(last.get("draw", 0.0))
	return {"kwh": kwh, "cap": cap, "rate_kw": rate}

## The coldest core temperature, the lowest O₂ and the highest CO₂ (with the
## still-air build-up) of the running cores: one habitat reading.
static func air_and_heat(lives_by_base: Dictionary) -> Dictionary:
	var temp := INF
	var o2 := INF
	var co2 := 0.0
	var by_base := {}
	for base in lives_by_base:
		var c: Dictionary = lives_by_base[base].core.call("conditions")
		by_base[base] = float(c.get("temp_c", 20.0))
		temp = minf(temp, float(c.get("temp_c", 20.0)))
		o2 = minf(o2, float(c.get("o2_pct", 20.9)))
		co2 = maxf(co2, float(c.get("co2_pct", 0.04)))
	return {"temp_c": temp, "o2_pct": o2, "co2_pct": co2, "by_base": by_base}
