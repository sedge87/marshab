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
##   makes beyond what it already draws, in the same order as before: the
##   sun's spare power only, never the core's battery. D-130 (corrective, 14
##   Dec): they may take that surplus while the battery is still filling, as
##   long as a copy of the core run forward still reaches the next sunrise
##   powered with a reserve in hand (night_safe); before, they waited until
##   the battery was within 1 kWh of full, which a grown base never reached;
## - each base decides for its own outdoor kit (the regolith intake): one
##   base's shortage doesn't stop another base's intake (base_tiers);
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
## Within this many kWh of full the battery can't take the surplus anyway, so
## services may use it without a forecast (M2.2a's original rule, kept as the
## shortcut). A tuning value for M2.2b's power review, not a balance decision.
const FULL_BAND_KWH := 1.0
## D-130: below that, services may use the sun's surplus only if the core,
## run forward with them on for the next hour (FORECAST_RUN_H) and then off,
## stays powered until the next sunrise with at least this reserve left: the
## core's own low-reserve line (survival_core LOW_RESERVE_KWH, where it starts
## rationing heat) plus a tenth of its battery. Tuning values, not balance.
const FORECAST_RUN_H := 1.0
const RESERVE_FLOOR_KWH := 1.0
const RESERVE_SHARE := .1
## Why a base's services aren't running: id -> the words the screens use.
const WHY := {
	"flat": "the core's battery is flat",
	"night": "no spare sunlight (night)",
	"short": "not enough spare power right now",
	"reserve": "saving the battery for the night",
	"isolated": "the base is cut off from its power",
	"no_core": "no running core at this base",
}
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
		# A full store pauses the intake: it draws nothing (D-130 accounting).
		if kind == "regolith_intake" and builder.call("_zone_running", zone) and not MHStores.is_full("regolith"):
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
## reactor) to bring in more than the core already uses, and (D-130) either
## the battery nearly full or a forecast that the night stays safe with them
## (night_safe); `charged_before` is what was charged last time, already
## inside the core's draw. Across several bases an indoor tier runs only if it
## can run at every base with a running core (the old tiers are shared by the
## whole habitat), as before. Outdoor kit (OUTDOOR) runs on its own base's
## decision (base_tiers), so bases don't hold each other's intakes back.
## Returns {tiers: {1..4: bool}, charged: {base: [[label, kW]]},
## tier_kw: {1..4: kW}, generation_kw, load_kw, base_tiers: {base: {1..4: bool}},
## why: {base: reason id}}.
static func allocate(lives_by_base: Dictionary, loads: Dictionary, charged_before: Dictionary, isolated: bool) -> Dictionary:
	var on := {1: true, 2: true, 3: true, 4: true}
	var tier_kw := {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}
	var base_tiers := {}
	var why := {}
	var generation := 0.0
	var load := 0.0
	for base in lives_by_base:
		var last: Dictionary = lives_by_base[base].core.get("last")
		generation += float(last.get("solar", 0.0))
		load += float(last.get("draw", 0.0))
		base_tiers[base] = {1: true, 2: true, 3: true, 4: true}
	for base in loads:
		for tier in loads[base]: tier_kw[tier] = float(tier_kw[tier]) + total(loads[base][tier])
	if isolated:
		on = {1: false, 2: false, 3: false, 4: false}
		for base in lives_by_base:
			base_tiers[base] = {1: false, 2: false, 3: false, 4: false}
			why[base] = "isolated"
	elif not MHGame.debug_free_power:
		for base in lives_by_base:
			var life: Node = lives_by_base[base]
			var core: RefCounted = life.core
			var before: Array = charged_before.get(base, [])
			var available := -1.0
			var full := false
			var sun := 0.0
			if bool(core.call("powered")):
				var last: Dictionary = core.get("last")
				sun = float(last.get("sun", 0.0))
				available = maxf(0.0, float(last.get("solar", 0.0)) - float(last.get("draw", 0.0)) + total(before))
				full = float(core.get("battery_kwh")) >= float(core.get("battery_cap")) - FULL_BAND_KWH
			var used := 0.0
			var used_out := 0.0
			var ok := available >= 0.0
			if not ok: why[base] = "flat"
			for tier in [1, 2, 3, 4]:
				var rows: Array = (loads.get(base, {}) as Dictionary).get(tier, [])
				var kw := total(rows)
				if ok and kw > 0.0:
					if used + kw > available + .0001:
						ok = false
						why[base] = "night" if sun <= .001 else "short"
					elif not full and not night_safe(life, used + kw, used_out + _outdoor(rows), before):
						ok = false
						why[base] = "reserve"
				if ok:
					used += kw
					used_out += _outdoor(rows)
				else:
					base_tiers[base][tier] = false
					on[tier] = false
		for base in loads:
			if lives_by_base.has(base): continue
			why[base] = "no_core"
			for tier in loads[base]:
				if total(loads[base][tier]) > 0.0:
					for later in range(int(tier), 5): on[later] = false
	var charged := {}
	for base in loads:
		if not lives_by_base.has(base): continue
		var rows: Array = []
		for tier in [1, 2, 3, 4]:
			for row in (loads[base] as Dictionary).get(tier, []):
				# Indoor services follow the shared tier; outdoor kit its own base.
				if on[tier] or (OUTDOOR.has(str(row[0])) and bool(base_tiers[base][tier])): rows.append(row)
		if not rows.is_empty(): charged[base] = rows
	return {"tiers": on, "charged": charged, "tier_kw": tier_kw, "generation_kw": generation, "load_kw": load, "base_tiers": base_tiers, "why": why}

static func _outdoor(rows: Array) -> float:
	var kw := 0.0
	for r in rows:
		if OUTDOOR.has(str(r[0])): kw += float(r[1])
	return kw

## D-130: would the base's core get to the next sunrise powered, with
## RESERVE_FLOOR_KWH + RESERVE_SHARE of its battery in hand all through the
## dark, if services drawing
## `kw` (`outdoor_kw` of it outside) ran for the next FORECAST_RUN_H hours?
## Runs a copy of the core (with the base's ledger: arrays, rooms, their heat
## loss) on the core's own model. What is charged now (`charged_rows`) is taken
## out of the copy first, so nothing is counted twice. One forecast per base,
## load and game half-hour (cached), so long fast-forwards stay cheap.
static var _forecasts := {}
static func night_safe(life: Node, kw: float, outdoor_kw: float, charged_rows: Array) -> bool:
	var core: RefCounted = life.core
	var hour := MHGame.sol_hour
	var key := "%s|%.2f|%.2f|%d|%d" % [str(life.get("base_id")), kw, outdoor_kw, floori(hour * 2.0), roundi(float(core.get("battery_kwh")) * 4.0)]
	if _forecasts.has(key): return bool(_forecasts[key])
	if _forecasts.size() > 256: _forecasts.clear()
	var charged_kw := total(charged_rows)
	var charged_out := _outdoor(charged_rows)
	var copy: RefCounted = core.get_script().new(str(core.get("prefix")))
	copy.call("load_state", core.call("export_state"))
	copy.set("self_sufficient", core.get("self_sufficient"))
	copy.set("extra_sun_kw", core.get("extra_sun_kw"))
	copy.set("extra_steady_kw", core.get("extra_steady_kw"))
	copy.set("extra_ua", core.get("extra_ua"))
	copy.set("people", maxf(float(core.get("people")), 1.0))   # you sleep in here
	var draw_in := maxf(0.0, float(core.get("extra_draw_kw")) - (charged_kw - charged_out))
	var draw_out := maxf(0.0, float(core.get("extra_outdoor_kw")) - charged_out)
	var sunrise := float(MHGame.site().get("day_cycle", {}).get("sunrise_hour", 5.0)) + .5
	var horizon := fposmod(sunrise - hour, 24.0)
	if horizon < 6.0: horizon += 24.0   # always look through a whole night
	var floor_kwh := RESERVE_FLOOR_KWH + RESERVE_SHARE * float(core.get("battery_cap"))
	var t := 0.0
	var h := hour
	var safe := true
	while t < horizon:
		var running := t < FORECAST_RUN_H
		copy.set("extra_draw_kw", draw_in + (kw - outdoor_kw if running else 0.0))
		copy.set("extra_outdoor_kw", draw_out + (outdoor_kw if running else 0.0))
		copy.call("advance", .25, h)
		h = wrapf(h + .25, 0.0, 24.0)
		t += .25
		# Never flat, and through the dark the reserve stays in hand (by day the
		# sun is still filling it, so a low morning battery is no reason to wait).
		var dark := float((copy.get("last") as Dictionary).get("sun", 0.0)) <= .001
		if not bool(copy.call("powered")) or (dark and float(copy.get("battery_kwh")) < floor_kwh):
			safe = false
			break
	_forecasts[key] = safe
	return safe

## Running regolith intakes (switched on) by base id.
static func intakes_by_base(builder: Object) -> Dictionary:
	var out := {}
	if builder == null: return out
	for zone in builder.get("zones"):
		if str(zone.get("kind", "")) == "regolith_intake" and builder.call("_zone_running", zone):
			var base := str(zone.get("base", "w1"))
			out[base] = int(out.get(base, 0)) + 1
	return out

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
