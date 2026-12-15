extends RefCounted

## The habitat's life-support simulation: stores (battery charge, water, food,
## oxygen reserve, cabin air, each room's temperature, crew health) and the
## flows that fill and drain them. It steps through game hours, so real-time
## play and fast-forward tests behave the same. Numbers come from
## data/resources.json (docs/MarsHabitat_Balance.xlsx); docs/archive/design-notes/resource-model.md
## explains the rules.
const RODWELL := preload("res://scripts/rodwell.gd")
const WEATHER_WEAR := preload("res://scripts/weather_wear.gd")
const WALL_UPGRADES := preload("res://scripts/wall_upgrades.gd")
const TRENCHES := preload("res://scripts/trenches.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const MHResources := preload("res://scripts/mh_resources.gd")
const HABITAT_LIFE := preload("res://scripts/habitat_life.gd")
const HABITAT_FOOD := preload("res://scripts/habitat_food.gd")
const HABITAT_WASTE := preload("res://scripts/habitat_waste.gd")
const HABITAT_WEAR := preload("res://scripts/habitat_wear.gd")
## M2.2a (D-129): where a base's survival core runs, it owns air, heat and power.
const CORE := preload("res://scripts/core_authority.gd")

const STEP_HOURS := 0.1
## Shedding order when power runs short: 1 survives longest.
const TIER_LIFE := 1
const TIER_HEAT := 2
const TIER_LIGHT := 3
const TIER_OTHER := 4
const TIER_NAMES := {1: "life support", 2: "heating", 3: "lights", 4: "labs, galley, drills and grow lights"}
const LIFE_ITEMS := ["air_recycler", "oxygen_generator", "water_reclaimer", "thermal_control_unit", "airlock_control_panel", "power_distribution_panel"]
const HEAT_ITEMS := ["wall_cabin_heater", "portable_utility_heater"]
const LIGHT_ITEMS := ["task_light", "corridor_light_strip", "high_light_post"]
## Set true to let each air recycler also make oxygen (used before the Oxygen
## Generator model existed).
const RECYCLER_MAKES_OXYGEN := false
const WORK_ROOMS := ["science", "hydroponics", "engineering", "medical", "storage", "vehicle_bay", "general"]
const AIR_DENSITY := 1.2      # kg per m3 of cabin air
const CELL_VOLUME := 26.1     # m3: 3 x 3 x 2.9 m
const THERMAL_MASS_KWH_PER_C := 0.07  # per cell: air, structure and contents

var builder: Node
## Act 2: the crew as people and the hazards (radiation, breaches, breakdowns).
var life: RefCounted
var food: RefCounted   # crops, harvests, produce and the diet (habitat_food.gd)
var waste: RefCounted  # rubbish, recycling and compost (habitat_waste.gd)
var wear: RefCounted   # machine wear and the daily rounds (habitat_wear.gd)

# ---- stores (saved) ----
var battery_kwh := 0.0
var water_l := 0.0
var food_kg := 0.0
var o2_reserve_kg := 0.0
# The chains' own stores (docs/archive/design-notes/survival-systems.md §9 phase 1, §12.1): water_l
# is the clean tank and food_kg all the food, produce_kg the grown part of it.
# A store that's full vents overboard (lost), noted per sol in `vented`.
const STORE_KEYS := ["grey_l", "urine_l", "raw_l", "brine_l", "co2_kg", "h2_kg", "ch4_kg", "produce_kg", "compost_kg", "nutrients_kg", "spares", "waste_kg", "plastics_kg", "metals_kg", "organics_kg"]
const H2_PER_O2 := 0.126       # kg hydrogen per kg oxygen split from water
var stores := {}
var vented := {}
var o2_pct := 21.0
var co2_pct := 0.04
## One temperature for the whole habitat (merged from per-room, 23 Oct): like
## Subnautica, everything you monitor is base-wide. room_temp still gives each
## room a reading: heated rooms share habitat_temp; airlocks are unheated by
## design and sit between it and outside. (The vehicle bay was too, until
## 31 Oct: it's a room you work in, so it's heated like the rest.)
var habitat_temp := 20.0
## Heated rooms the heating can't keep up with (see _heat_coverage).
var cold_spots: Array = []
var room_temp := {}           # room key -> degrees C (derived, see _sync_room_temps)
const UNHEATED := ["airlock"]
var crew_health := 100.0
## Why crew health is falling right now (plain words), for the HUD.
var health_causes: Array = []
## Missions: at most this many crew aboard (0 while robots build; -1 = no cap).
var crew_cap := -1
## Mars-made building material printed so far (kg), by regolith printers fed
## by a running regolith intake. BuildController spends it on printable things.
var printed_kg := 0.0
## The fast-forward Test may take bigger steps for long runs (100 sols).
var run_step := STEP_HOURS
var crew_evacuated := false
## M2.2a: old-sim services charged to each base's core battery right now:
## base id -> [[label, kW]] (scripts/core_authority.gd, read by base_power.gd).
## Derived each step, not saved.
var core_charged := {}
## D-130: the last allocation at a core, per base (core_authority.allocate's
## base_tiers and why). Derived each step, not saved.
var core_alloc := {}
## D-131: regolith the intakes actually put in the store this sol (from
## midnight on the sol clock) and the sol before, and each intake base's
## state: {base: {state: running|paused|off|full, why: words}}. The two
## totals are saved; the state is derived each step.
var intake_today_kg := 0.0
var intake_yesterday_kg := 0.0
var intake_status := {}
var _intake_hour := -1.0
var storm_hours_left := 0.0
## How much sunlight this storm blocks (0-1); -1 uses the site's usual storm.
## Mission 5's planet-wide storm blocks far more than a regional one.
var storm_cut := -1.0
## Extra life-support load during the current storm (kW): fine dust clogs
## the air filters and outside kit needs heating to keep working.
var storm_load_kw := 0.0
## Hours until a forecast storm arrives (-1: none forecast). Orbiters map
## Mars weather every sol, so storms come with a warning.
var storm_eta_hours := -1.0
var hours_run := 0.0
## Weather wear (weather_wear.gd): dust on each solar array (0-1, by room key)
## and the dust coat on the hull. Off unless the world switches it on, so the
## mission Tests and Creative stay clean.
var weather_wear := false
var panel_dust := {}
var hull_dust := 0.0
## A core sample in the Lab (GAR-Y, Mission 6): research +20% while this lasts.
var research_boost_hours := 0.0
var _known_capacity := {"kwh": 0.0, "water": 0.0, "o2": 0.0}
var _food_delivered := false
## Chapter one (scripts/chapter_one.gd): the landed store tanks, and what the
## contingency reserve and emergency landers have added to them since.
var extra_store_l := 0.0
var extra_store_o2 := 0.0

# ---- latest step (for the HUD, not saved) ----
var last := {}
var _inventory: Dictionary = {}
var _pending_hours := 0.0
var _stale_power := true
var _rng := RandomNumberGenerator.new()
## Room lighting. Each room is "on", "dim" (night strips) or "off". Auto:
## on where the crew are scheduled to be this hour or where you are, dim
## elsewhere. A wall panel can force a room (saved). Lighting power follows.
var light_overrides := {}      # room key -> "on" | "dim" | "off"
var player_room := ""          # room key you're in (set by the world)
const LIGHT_FACTOR := {"on": 1.0, "dim": .12, "off": 0.0}

func light_state(room: Dictionary, occupants: float) -> String:
	var forced := str(light_overrides.get(room.key, ""))
	if not forced.is_empty(): return forced
	return "on" if occupants > .25 or str(room.key) == player_room else "dim"

## How much of the sky a cliff hides beyond an outside wall (0..1): the
## steepest rise of the ground in that direction within 80 m, from no cover at
## a 15° skyline to full cover at 45°.
static func cliff_cover(wall: Vector2, outward: Vector2, eye_y: float) -> float:
	var steepest := 0.0
	for distance in [4.0, 8.0, 12.0, 18.0, 25.0, 35.0, 45.0, 60.0, 80.0]:
		var at: Vector2 = wall + outward * float(distance)
		steepest = maxf(steepest, atan2(MHSiteTerrain.height(at.x, at.y) - eye_y, float(distance)))
	return clampf((rad_to_deg(steepest) - 15.0) / 30.0, 0.0, 1.0)

## Every room's light state right now: {room key: "on" | "dim" | "off"}.
func room_light_states(hour: float) -> Dictionary:
	var inv := inventory()
	var people := _crew_by_room(inv.rooms, crew_count_for(inv.capacity), hour)
	var states := {}
	for index in range(inv.rooms.size()):
		states[inv.rooms[index].key] = light_state(inv.rooms[index], float(people[index]))
	return states

## Random dust storms in play; Mission tests script their storms instead.
var random_storms := true

func _init(owner: Node = null) -> void:
	builder = owner
	_rng.randomize()
	life = HABITAT_LIFE.new(self)
	food = HABITAT_FOOD.new(self)
	waste = HABITAT_WASTE.new(self)
	wear = HABITAT_WEAR.new(self)
	stores = _empty_stores()

static func _empty_stores() -> Dictionary:
	var out := {}
	for key in STORE_KEYS: out[key] = 0.0
	return out

## Water each person uses a sol: drinking and food, the toilet, and washing.
## Without a shower the crew make do with a sponge bath: less water, but
## their wellbeing suffers (habitat_life.gd's hygiene need).
func crew_water_per_person(inv: Dictionary) -> float:
	var shower := (inv.items as Array).any(func(i): return str(i.id) == "hygiene_shower" and bool(i.on))
	var washing := MHResources.setting("shower_l", 5.0) if shower else MHResources.setting("sponge_bath_l", 2.0)
	# Freedom: nobody needs to drink; a shower still uses its water.
	if not MHGame.needs_food_water(): return MHResources.setting("shower_l", 5.0) if shower else 0.0
	return MHResources.setting("water_per_person", 10.0) - MHResources.setting("shower_l", 5.0) + washing

## Grey water and urine tank sizes (the tank models come with phase 3).
func store_caps(capacity: Dictionary) -> Dictionary:
	return {"grey_l": maxf(MHResources.setting("grey_tank_min_l", 60.0), float(capacity.water) * MHResources.setting("grey_tank_share", .25)),
		"urine_l": MHResources.setting("urine_tank_l", 30.0), "raw_l": MHResources.setting("raw_tank_l", 200.0), "co2_kg": MHResources.setting("co2_store_kg", 20.0), "h2_kg": MHResources.setting("h2_store_kg", 5.0)}

## Put `amount` in a store up to its cap; the rest vents. Returns what was kept.
func _keep(key: String, amount: float, cap: float, per_sol: float) -> float:
	var kept := clampf(amount, 0.0, maxf(0.0, cap - float(stores[key])))
	stores[key] = float(stores[key]) + kept
	if amount - kept > 0.0: vented[key] = float(vented.get(key, 0.0)) + (amount - kept) / maxf(.0001, per_sol)
	return kept

## Call whenever the layout or an item's switch changes.
func invalidate() -> void:
	_inventory = {}
	_stale_power = true

# ---------- saving ----------

func save() -> Dictionary:
	return {"battery_kwh": battery_kwh, "water_l": water_l, "food_kg": food_kg, "o2_reserve_kg": o2_reserve_kg, "o2_pct": o2_pct, "co2_pct": co2_pct,
		"habitat_temp": habitat_temp, "crew_health": crew_health, "crew_evacuated": crew_evacuated, "storm_hours_left": storm_hours_left, "storm_eta_hours": storm_eta_hours,
		"hours_run": hours_run, "known_capacity": _known_capacity.duplicate(), "food_delivered": _food_delivered, "extra_store_l": extra_store_l, "extra_store_o2": extra_store_o2, "printed_kg": printed_kg, "light_overrides": light_overrides.duplicate(), "research_boost_hours": research_boost_hours, "life": life.save(), "food": food.save(), "waste": waste.save(), "wear": wear.save(), "panel_dust": panel_dust.duplicate(), "hull_dust": hull_dust, "stores": stores.duplicate(),
		"intake_today_kg": intake_today_kg, "intake_yesterday_kg": intake_yesterday_kg, "intake_hour": _intake_hour}

func load(state: Dictionary) -> void:
	if state.is_empty(): return
	battery_kwh = float(state.get("battery_kwh", 0.0)); water_l = float(state.get("water_l", 0.0)); food_kg = float(state.get("food_kg", 0.0))
	o2_reserve_kg = float(state.get("o2_reserve_kg", 0.0)); o2_pct = float(state.get("o2_pct", 21.0)); co2_pct = float(state.get("co2_pct", 0.04))
	# Older saves kept a temperature per room: the warmest heated one stands in.
	habitat_temp = float(state.get("habitat_temp", -999.0))
	if habitat_temp < -500.0:
		var old: Dictionary = state.get("room_temp", {})
		habitat_temp = float(old.values().max()) if not old.is_empty() else 20.0
	room_temp = {}
	crew_health = float(state.get("crew_health", 100.0)); crew_evacuated = bool(state.get("crew_evacuated", false))
	storm_hours_left = float(state.get("storm_hours_left", 0.0)); storm_eta_hours = float(state.get("storm_eta_hours", -1.0)); hours_run = float(state.get("hours_run", 0.0))
	_known_capacity = (state.get("known_capacity", _known_capacity) as Dictionary).duplicate()
	_food_delivered = bool(state.get("food_delivered", false))
	extra_store_l = float(state.get("extra_store_l", 0.0)); extra_store_o2 = float(state.get("extra_store_o2", 0.0))
	printed_kg = float(state.get("printed_kg", 0.0))
	# D-131 (older saves: nothing counted yet).
	intake_today_kg = float(state.get("intake_today_kg", 0.0)); intake_yesterday_kg = float(state.get("intake_yesterday_kg", 0.0)); _intake_hour = float(state.get("intake_hour", -1.0))
	panel_dust = (state.get("panel_dust", {}) as Dictionary).duplicate()
	hull_dust = float(state.get("hull_dust", 0.0))
	# Older saves have no chain stores: everything is in the main stores.
	stores = _empty_stores()
	var saved: Dictionary = state.get("stores", {})
	for key in saved:
		if stores.has(key): stores[key] = float(saved[key])
	vented = {}
	# Rooms light themselves (the wall light panels went on 31 Oct): a room an
	# older save switched off would otherwise stay dark for good.
	light_overrides = {}
	research_boost_hours = float(state.get("research_boost_hours", 0.0))
	life.load(state.get("life", {}))
	food.load(state.get("food", {}))
	waste.load(state.get("waste", {}))
	wear.load(state.get("wear", {}))
	invalidate()

# ---------- what is in the habitat ----------

func _room_key(zone: Dictionary) -> String:
	if zone.has("angled_mount"):
		var at: Variant = zone.angled_mount.get("position", zone.angled_mount.get("start", Vector2.ZERO))
		return "%s@%s" % [str(zone.kind), str(at)]
	if zone.has("at"): return "%s@%s" % [str(zone.kind), str(Vector2i(((zone.at as Vector2) * 10.0).round()))]
	var cells: Array = zone.get("cells", [])
	return "%s@%s" % [str(zone.kind), str(cells[0]) if not cells.is_empty() else "?"]

## Rooms, items, power sources and drills, rebuilt only when the habitat changes.
func inventory() -> Dictionary:
	# Rebuilt when invalidated, or when the zone or item lists are replaced.
	if not _inventory.is_empty() and is_same(_inventory.get("zones_ref"), builder.zones) and int(_inventory.get("zone_count", -1)) == builder.zones.size() 			and is_same(_inventory.get("items_ref"), builder.placed_interior) and int(_inventory.get("item_count", -1)) == builder.placed_interior.size():
		return _inventory
	_stale_power = true
	var cell_size: float = BuildController.CELL
	var area_per_cell := MHResources.setting("hull_area_per_cell", 27.0)
	var rooms: Array = []
	var room_of_cell := {}
	for zone in builder.zones:
		if not builder._is_habitat_zone(zone): continue
		var kind := str(zone.kind)
		var cells: Array = zone.get("cells", [])
		var count := cells.size()
		var hull := 0.0
		if count == 0:
			count = builder._angled_corridor_bays(float(zone.angled_mount.get("length", cell_size))) if zone.has("angled_mount") and kind == "corridor" else 1
			hull = count * area_per_cell
		else:
			# Roof and floor of every cell, plus each wall facing Mars: compact
			# layouts lose less heat, like real habitats.
			for cell in cells:
				hull += cell_size * cell_size * 2.0
				for side in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if not builder._is_habitat_zone(builder._zone_across(cell, side)): hull += cell_size * BuildController.ROOM_HEIGHT
		var room := {"key": _room_key(zone), "kind": kind, "label": str(BuildController.ZONE_TYPES.get(kind, {}).get("label", kind)), "cells": count, "hull_m2": hull,
			"windows": 0, "zone": zone, "next": [], "shield_upgrades": 0.0, "quiet_from": []}
		for cell in cells: room_of_cell[cell] = rooms.size()
		rooms.append(room)
	# Rooms that share a wall: a spot heater also warms the rooms next door.
	for index in range(rooms.size()):
		for cell in rooms[index].zone.get("cells", []):
			for side in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var other: int = room_of_cell.get(cell + side, -1)
				if other >= 0 and other != index and not (rooms[index].next as Array).has(other): rooms[index].next.append(other)
	# Wall and roof upgrades. Radiation shielding protects the room it's on
	# (its roof squares, its outside wall bays): that's what shields a storm
	# shelter. The habitat's total (inventory.shield_upgrades) eases the
	# everyday background dose. Insulation quiets one neighbour.
	for record in builder.wall_upgrades:
		var points := float(WALL_UPGRADES.spec(str(record.kind)).get("points", 0.0))
		if points <= 0.0: continue
		var cell: Vector2i
		if record.has("cell"): cell = record.cell
		else:
			var inside: Vector2 = (record.mid as Vector2) - (record.outward as Vector2) * cell_size * .5
			cell = Vector2i(roundi(inside.x / cell_size), roundi(inside.y / cell_size))
		var room_index: int = room_of_cell.get(cell, -1)
		if room_index >= 0: rooms[room_index].shield_upgrades += points
	# Rooms in a trench: earth behind an outside wall shields like a regolith
	# panel on that bay (scripts/trenches.gd).
	var earth_total := 0.0
	var trenches: Array = builder.get("trenches") if builder.get("trenches") != null else []
	if not trenches.is_empty():
		var earth := float(WALL_UPGRADES.spec("regolith").get("points", 8.0))
		for index in range(rooms.size()):
			for cell in rooms[index].zone.get("cells", []):
				var points := earth * TRENCHES.earth_sides(trenches, cell)
				rooms[index].shield_upgrades += points
				earth_total += points
	# Cliffs and valley walls: ground rising steeply beside a room blocks part
	# of the sky, where most radiation comes from. Each outside wall bay facing
	# it gains up to a regolith panel's worth.
	var all_cells := {}
	for room in rooms:
		for cell in room.zone.get("cells", []): all_cells[cell] = true
	var full := float(WALL_UPGRADES.spec("regolith").get("points", 8.0))
	var eye_y := float(builder.get("habitat_base_y")) + 1.45 if builder.get("habitat_base_y") != null else 1.8
	for index in range(rooms.size()):
		for cell in rooms[index].zone.get("cells", []):
			for side in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if all_cells.has(cell + side): continue
				if TRENCHES.in_trench(trenches, cell) and not TRENCHES.in_trench(trenches, cell + side): continue   # earth, counted above
				var points := full * cliff_cover(Vector2(cell) * cell_size + Vector2(side) * cell_size * .5, Vector2(side), eye_y)
				rooms[index].shield_upgrades += points
				earth_total += points
	for index in range(rooms.size()):
		for other in rooms[index].next:
			if WALL_UPGRADES.insulated_between(builder, rooms[index].zone.get("cells", []), rooms[other].zone.get("cells", [])): rooms[index].quiet_from.append(other)
	for window in builder.hull_windows:
		if bool(window.get("inner", false)): continue   # looks into the next room: no heat lost, no view of Mars
		var inside: Vector2 = Vector2(window.mid) - Vector2(window.dir) * .75
		var cell := Vector2i(roundi(inside.x / cell_size), roundi(inside.y / cell_size))
		if room_of_cell.has(cell): rooms[room_of_cell[cell]].windows += 1
	# Equipment inside rooms.
	var items: Array = []
	# Every placed thing and its room, balanced or not (wellbeing, shielding).
	var all_items: Array = []
	for placed in builder.placed_interior:
		var id := str(placed.get("id", ""))
		var room_index: int = room_of_cell.get(placed.get("zone_cell", Vector2i(999999, 0)), -1)
		if room_index < 0:
			var at: Vector3 = placed.get("position", Vector3.ZERO)
			room_index = room_of_cell.get(Vector2i(roundi(at.x / cell_size), roundi(at.z / cell_size)), -1)
		all_items.append({"id": id, "room": room_index})
		var balance := MHResources.item(id)
		if balance.is_empty(): continue
		var record := _item_record(id, balance, placed.get("state", {}), room_index)
		record["pid"] = str(placed.get("placement_id", ""))
		# A Print Shop draws its power only while printing (§13.5).
		if id == "fabricator" and MHChapterOne.on(): record.power = float(balance.get("power_kw", 0.0)) if MHChapterOne.is_printing(record.pid) else 0.0
		items.append(record)
	# Outdoor grid equipment.
	for placed in builder.placed_surface:
		var id := str(placed.get("id", ""))
		if not id in ["high_light_post", "comms_antenna"]: continue
		items.append(_item_record(id, MHResources.item(id), placed.get("state", {}), -1))
	# Generators and drills.
	var solar: Array = []
	var solar_keys: Array = []
	var solar_boost: Array = []
	var reactors := 0
	var drills: Array = []
	var intakes := 0
	var processors := 0
	for zone in builder.zones:
		match str(zone.kind):
			"solar":
				if builder._power_source_connected(zone):
					solar.append(builder.solar_facing(zone))
					solar_keys.append(_room_key(zone))
					solar_boost.append(1.6 if bool((zone.get("state", {}) as Dictionary).get("mk2", false)) else 1.0)   # 6 Dec: Mk II
			"reactor":
				if builder._power_source_connected(zone) and builder._zone_running(zone): reactors += 1
			"ice_extractor":
				# 6 Dec: in the water loop it's the Rodwell (scripts/rodwell.gd), pumped in tick.
				if builder._zone_running(zone) and not RODWELL.on(): drills.append(builder._ice_richness_at_point(builder.site_point(zone)) * (2.0 if bool((zone.get("state", {}) as Dictionary).get("mk2", false)) else 1.0))   # Mk II: twice the ice
			"regolith_intake":
				if builder._zone_running(zone): intakes += 1
			"atmosphere_processor":
				if builder._zone_running(zone): processors += 1
	var isolated := false
	for placed in builder.placed_interior:
		var isolator := EquipmentCatalog.grid_isolator_key(str(placed.get("id", "")))
		if not isolator.is_empty() and not bool((placed.get("state", {}) as Dictionary).get(isolator, true)): isolated = true
	var capacity := {"kwh": 0.0, "water": 100.0, "o2": 0.0, "food": 0.0, "tcu_kw": 0.0, "berths": 0}
	for item in items:
		capacity.kwh += item.stores_kwh; capacity.water += item.stores_water; capacity.o2 += item.stores_o2; capacity.food += item.stores_food
		capacity.berths += item.berths
		if item.id == "thermal_control_unit" and item.on: capacity.tcu_kw += item.heat_kw
	if MHChapterOne.on() and MHChapterOne.stores_landed:
		# The landed store tanks (and anything the soft net added) hold the stores.
		var landed := MHChapterOne.stores_for(MHChapterOne.store_sols())
		capacity.water += float(landed.water_l) + extra_store_l; capacity.o2 += float(landed.o2_kg) + extra_store_o2
	_inventory = {"shield_upgrades": WALL_UPGRADES.habitat_points(builder) + earth_total, "rooms": rooms, "items": items, "all_items": all_items, "solar": solar, "solar_keys": solar_keys, "solar_boost": solar_boost, "reactors": reactors, "drills": drills, "intakes": intakes, "processors": processors, "isolated": isolated, "capacity": capacity,
		"cells": rooms.reduce(func(total, room): return total + int(room.cells), 0),
		"zones_ref": builder.zones, "zone_count": builder.zones.size(), "items_ref": builder.placed_interior, "item_count": builder.placed_interior.size()}
	_take_delivery(capacity)
	return _inventory

func _item_record(id: String, balance: Dictionary, state: Dictionary, room: int) -> Dictionary:
	var hours := float(balance.get("hours_per_sol", 0.0))
	var power := float(balance.get("power_kw", 0.0)) * (hours / 24.0 if hours > 0.0 else 1.0)
	var on := true
	var mk2 := bool(state.get("mk2", false))   # 6 Dec: a Mk II machine (scripts/machine_tiers.gd)
	var outputs := 2.0 if mk2 else 1.0
	var gate := EquipmentCatalog.effect_gate(id)
	if not gate.is_empty() and not bool(state.get(gate.key, gate.default)):
		power = 0.0
		if str(gate.scope) == "all": outputs = 0.0; on = false
	var levels := EquipmentCatalog.levels(id)
	if not levels.is_empty():
		var steps := maxi(1, (levels.power as Array).size() - 1)
		power = float(balance.get("power_kw", 0.0)) * clampi(int(state.get(levels.key, levels.default)), 0, steps) / steps
	var tier := TIER_OTHER
	if id in LIFE_ITEMS: tier = TIER_LIFE
	elif id in HEAT_ITEMS: tier = TIER_HEAT
	elif id in LIGHT_ITEMS: tier = TIER_LIGHT
	var record := {"id": id, "room": room, "tier": tier, "power": power, "on": on,
		"o2": float(balance.get("o2_kg", 0.0)) * outputs, "co2": float(balance.get("co2_kg", 0.0)) * outputs,
		"water": float(balance.get("water_l", 0.0)) * outputs, "food": float(balance.get("food_kg", 0.0)) * outputs,
		"stores_kwh": float(balance.get("stores_kwh", 0.0)), "stores_water": float(balance.get("stores_water_l", 0.0)),
		"stores_o2": float(balance.get("stores_o2_kg", 0.0)), "stores_food": float(balance.get("stores_food_kg", 0.0)),
		"heat_kw": float(balance.get("heat_kw", 0.0)), "berths": int(balance.get("berths", 0.0)), "mk2": mk2}
	if RECYCLER_MAKES_OXYGEN and id == "air_recycler" and on:
		var generator := MHResources.item("oxygen_generator")
		record.o2 += float(generator.get("o2_kg", 3.0)); record.water += float(generator.get("water_l", -3.4))
		record.power += float(generator.get("power_kw", 1.5))
	if HEAT_ITEMS.has(id): record.heat_kw = power   # a heater turns all its power into heat
	return record

## New batteries, water tanks and oxygen tanks arrive full from Earth.
## Under chapter-one rules only the landed stores arrive full: a tank made
## on Mars starts empty, so the fabricator can't make oxygen out of nothing.
func _take_delivery(capacity: Dictionary) -> void:
	if MHChapterOne.on():
		_take_landed_stores(capacity)
		return
	for key in ["kwh", "water", "o2"]:
		var grown := float(capacity[key]) - float(_known_capacity.get(key, 0.0))
		if grown > 0.0:
			match key:
				"kwh": battery_kwh += grown
				"water": water_l += grown
				"o2": o2_reserve_kg += grown
		_known_capacity[key] = float(capacity[key])
	battery_kwh = minf(battery_kwh, float(capacity.kwh)); water_l = minf(water_l, float(capacity.water)); o2_reserve_kg = minf(o2_reserve_kg, float(capacity.o2))
	if not _food_delivered and crew_count_for(capacity) > 0:
		# The lander brings food for the crew when they move in.
		_food_delivered = true
		food_kg += crew_count_for(capacity) * MHResources.setting("food_per_person", 1.8) * MHResources.setting("start_food_sols", 60.0)

func _take_landed_stores(capacity: Dictionary) -> void:
	if not MHChapterOne.stores_landed and crew_count_for(capacity) > 0:
		MHChapterOne.stores_landed = true
		var landed := MHChapterOne.stores_for(MHChapterOne.store_sols())
		water_l += float(landed.water_l); o2_reserve_kg += float(landed.o2_kg); food_kg += float(landed.food_kg)
		_food_delivered = true
		capacity.water += float(landed.water_l); capacity.o2 += float(landed.o2_kg)
	var kwh := float(capacity.kwh) - float(_known_capacity.get("kwh", 0.0))
	if kwh > 0.0: battery_kwh += kwh
	for key in ["kwh", "water", "o2"]: _known_capacity[key] = float(capacity[key])
	battery_kwh = minf(battery_kwh, float(capacity.kwh)); water_l = minf(water_l, float(capacity.water)); o2_reserve_kg = minf(o2_reserve_kg, float(capacity.o2))

## Crew live in the habitat once there are bunks for them (the rest wait on the lander).
func crew_count_for(capacity: Dictionary) -> int:
	if crew_evacuated: return 0
	# Chapter rules: you (once you've a bunk) plus Earth's landed crew, bunks or not
	# (crew_plan.gd); older chapter saves keep the bunk rule.
	var chapter_crew := MHChapterOne.on() and MHCrewPlan.solo
	# M2.2a (D-124): before Earth's crew land, a bunk in a core-equipped
	# habitat is a bed, not a crew member. You live on the core (your drink,
	# breath and warmth are counted there), so the old sim has nobody aboard:
	# no landed stores, no crew water, no freezing or evacuation.
	if chapter_crew and solo_before_landing(): return 0
	return _bunk_crew(capacity, chapter_crew)

## The old count: you once you've a bunk (chapter rules), plus landed crew.
func _bunk_crew(capacity: Dictionary, chapter_crew: bool) -> int:
	var most := 1 if chapter_crew else int(MHResources.setting("crew", 6.0))
	var crew := mini(most, int(capacity.berths)) + (MHCrewPlan.landed().size() if chapter_crew else 0)
	return mini(crew, crew_cap) if crew_cap >= 0 else crew

func crew_count() -> int:
	return crew_count_for(inventory().capacity)

## M2.2a: is a base's survival core running (so it owns air, heat and power)?
func core_mode() -> bool:
	return CORE.on(builder)

## M2.2a (D-124): playing alone in a core-equipped habitat, Earth's crew not landed.
func solo_before_landing() -> bool:
	return MHChapterOne.on() and MHCrewPlan.solo and MHCrewPlan.landed().is_empty() and core_mode()

## The people the chapter's oxygen and food steps measure for. Before M2.2a
## the first bunk made you count as one crew member; now that a bunk is only a
## bed, the steps keep that same prerequisite (one person once there's a bunk)
## without a crew member to feed or keep alive. Otherwise the crew aboard.
func step_people(capacity: Dictionary) -> int:
	if solo_before_landing(): return _bunk_crew(capacity, true)
	return crew_count_for(capacity)

## The battery the screens should show: the core's where one runs, else the
## old bank. {kwh, cap, rate_kw}.
func battery_view() -> Dictionary:
	var lives := CORE.lives(builder)
	if not lives.is_empty(): return CORE.battery(lives)
	return {"kwh": battery_kwh, "cap": float(inventory().capacity.kwh), "rate_kw": float(last.get("battery_rate_kw", 0.0))}

## M2.2a save repair, run each step (condition-based, so repeat-safe): before
## M2.2a the first bunk in a core habitat made you a hidden crew member who
## froze in the old sim's unheated rooms and was "evacuated" within two sols,
## which would also have kept Earth's real crew at zero when they land. With
## nobody landed, playing alone at a running core, that evacuation can only
## have been the hidden crew member: undo it. Stores, store caps, the landed
## flag and every unlock are kept (nothing is taken back).
func _repair_hidden_crew() -> bool:
	if not crew_evacuated or not solo_before_landing(): return false
	crew_evacuated = false
	crew_health = 100.0
	invalidate()
	return true

# ---------- the regolith intake (D-130, D-131) ----------

## Intakes running at a core on their base's own power decision now.
func core_intakes_running() -> int:
	var n := 0
	var by_base: Dictionary = CORE.intakes_by_base(builder)
	var allowed: Dictionary = core_alloc.get("base_tiers", {})
	for base in by_base:
		if bool((allowed.get(base, {}) as Dictionary).get(TIER_OTHER, false)): n += int(by_base[base])
	return n

## Count what the intakes made, start a new sol at midnight, and say what
## each intake base is doing and why.
func _count_intake(kg: float, hour: float, core_mode: bool, tiers_on: Dictionary) -> void:
	if _intake_hour >= 0.0 and hour < _intake_hour - 12.0:
		intake_yesterday_kg = intake_today_kg
		intake_today_kg = 0.0
	_intake_hour = hour
	intake_today_kg += kg
	intake_status = {}
	if builder == null: return
	var allowed: Dictionary = core_alloc.get("base_tiers", {})
	var why: Dictionary = core_alloc.get("why", {})
	for zone in builder.zones:
		if str(zone.get("kind", "")) != "regolith_intake": continue
		var base := str(zone.get("base", "w1"))
		var row := {"state": "running", "why": ""}
		if not builder._zone_running(zone): row = {"state": "off", "why": "switched off"}
		elif MHStores.is_full("regolith"): row = {"state": "full", "why": "the regolith store is full: Storage holds more"}
		elif core_mode:
			if not allowed.has(base): row = {"state": "paused", "why": str(CORE.WHY.no_core)}
			elif not bool((allowed[base] as Dictionary).get(TIER_OTHER, false)): row = {"state": "paused", "why": str(CORE.WHY.get(str(why.get(base, "short")), CORE.WHY.short))}
		elif not bool(tiers_on.get(TIER_OTHER, false)): row = {"state": "paused", "why": "not enough power"}
		var have: Dictionary = intake_status.get(base, {})
		# Several intakes at one base: a running one speaks for the base.
		if have.is_empty() or str(have.get("state")) != "running": intake_status[base] = row

## The intakes in a few words for the screens: "running", "paused: why", ...
func intake_words() -> String:
	if intake_status.is_empty(): return ""
	var running := intake_status.values().filter(func(r): return str(r.state) == "running").size()
	if running == intake_status.size(): return "running"
	var other: Dictionary = intake_status.values().filter(func(r): return str(r.state) != "running")[0]
	var words := "paused: %s" % str(other.why) if str(other.state) != "off" else "switched off"
	return words if running == 0 else "%d running, one %s" % [running, words]

# ---------- time ----------

## Outside temperature at a game hour, matching the sky (site_day_night.gd).
static func outside_temp_at(hour: float) -> float:
	var cycle: Dictionary = MHGame.site().get("day_cycle", {})
	var dawn := float(cycle.get("dawn_hour", 4.0)); var sunrise := float(cycle.get("sunrise_hour", 5.0))
	var sunset := float(cycle.get("sunset_hour", 19.0)); var dusk := float(cycle.get("dusk_hour", 20.0))
	var light := 0.0
	if hour >= dawn and hour < dusk:
		light = smoothstep(dawn, sunrise, hour) if hour < sunrise else (1.0 if hour <= sunset else 1.0 - smoothstep(sunset, dusk, hour))
	return lerpf(float(cycle.get("night_temp_c", -60.0)), float(cycle.get("day_temp_c", -25.0)), light)

## Advance by game hours (real-time play feeds the clock's progress here).
func advance(hours: float, start_hour: float) -> void:
	_pending_hours += hours
	var hour := start_hour
	while _pending_hours >= STEP_HOURS:
		_pending_hours -= STEP_HOURS
		hour = fmod(hour + STEP_HOURS, 24.0)
		step(STEP_HOURS, hour)

## Run whole sols at once (the fast-forward test). Returns hourly samples.
func run_hours(hours: float, start_hour: float, sample_every := 1.0) -> Array:
	var samples: Array = []
	var hour := start_hour
	var since := 0.0
	var elapsed := 0.0
	while elapsed < hours - .0001:
		step(run_step, hour)
		hour = fmod(hour + run_step, 24.0)
		elapsed += run_step
		since += run_step
		if since >= sample_every - .0001:
			since = 0.0
			samples.append(snapshot(hour))
	return samples

func start_storm(sols := -1.0, cut := -1.0, load_kw := 0.0) -> void:
	var length := sols if sols > 0.0 else float(MHResources.site(MHGame.site_id).get("storm_sols", 3.0))
	storm_hours_left = length * 24.0
	storm_cut = cut
	storm_load_kw = load_kw

## The share of sunlight the current storm blocks (0 when there's no storm).
func solar_cut() -> float:
	if storm_hours_left <= 0.0: return 0.0
	return storm_cut if storm_cut >= 0.0 else float(MHResources.site(MHGame.site_id).get("storm_solar_cut", .6))
	storm_eta_hours = -1.0

## Forecasts a storm to arrive in this many hours (the HUD warns until then).
## Chapter one: no storm reaches a new base before sol 15, so the landed kit
## has time to become a home (docs/archive/design-notes/start-and-chapter-one.md §13.7).
const STORM_GRACE_SOLS := 14.0
func _storm_grace() -> bool:
	return MHChapterOne.on() and hours_run < STORM_GRACE_SOLS * 24.0

func forecast_storm(hours := -1.0) -> void:
	storm_eta_hours = hours if hours >= 0.0 else MHResources.setting("storm_warning_hours", 10.0) * MHSamples.bonus("storm_warning")

# ---------- one step ----------

func step(dt: float, hour: float) -> void:
	_repair_hidden_crew()
	var inv := inventory()
	var rooms: Array = inv.rooms
	var lives := CORE.lives(builder)
	var core_mode := not lives.is_empty()
	var crew := crew_count_for(inv.capacity)
	var outside := outside_temp_at(hour)
	var u := MHResources.setting("hull_u", 0.25)
	var cop := MHResources.setting("heat_pump_cop", 3.0)
	var site := MHResources.site(MHGame.site_id)
	hours_run += dt
	# Dust storms (random in play; tests can start one).
	if storm_hours_left > 0.0: storm_hours_left = maxf(0.0, storm_hours_left - dt)
	if weather_wear: _wear(dt)
	if research_boost_hours > 0.0: research_boost_hours = maxf(0.0, research_boost_hours - dt)
	# The storm countdown runs on its own (a research boost used to stall it).
	if storm_eta_hours >= 0.0:
		storm_eta_hours -= dt
		if storm_eta_hours <= 0.0: start_storm()
	elif random_storms and not _storm_grace() and _rng.randf() < float(site.get("dust_storms_per_100_sols", 1.0)) / 100.0 / 24.0 * dt:
		forecast_storm()
	life.pre_step(dt, hour, inv)
	if room_temp.size() != rooms.size(): _sync_room_temps(rooms, outside)
	# --- people: where the crew are at this hour ---
	var people := _crew_by_room(rooms, crew, hour)
	# --- room loads and heat balance before power (to size the heat pump) ---
	var night := MHGame.solar_irradiance(hour) < .05
	var room_base_kw: Array = []
	for room in rooms:
		var spec := MHResources.room(str(room.kind))
		room_base_kw.append(float(room.cells) * float(spec.get("always_kw_per_cell", .03)))
	var room_light_kw: Array = []
	for index in range(rooms.size()):
		var room: Dictionary = rooms[index]
		var level: float = LIGHT_FACTOR[light_state(room, float(people[index]))]
		room_light_kw.append(float(room.cells) * float(MHResources.room(str(room.kind)).get("light_kw_per_cell", .05)) * level if night else 0.0)
	var loss: Array = []
	var window_u := u * MHResources.setting("window_loss_factor", 6.0) * MHResources.setting("window_area", 3.0)
	for index in range(rooms.size()):
		var room: Dictionary = rooms[index]
		loss.append((float(room.hull_m2) * u * shield_insulation(room) + float(room.windows) * window_u) * (habitat_temp - outside) / 1000.0 if _heated(room) else 0.0)
	# Heat reaching each room, assuming everything gets power (sizes the heat pump's draw).
	var working: Array = (inv.items as Array).filter(func(i): return not life.is_broken(i))
	var tcu_kw := 0.0
	for item in working:
		if item.id == "thermal_control_unit" and item.on: tcu_kw += float(item.heat_kw)
	var heat := _heat_coverage(rooms, working, people, room_base_kw, room_light_kw, {1: true, 2: true, 3: true, 4: true}, loss, tcu_kw)
	# --- power ---
	var tiers := {1: storm_load_kw if storm_hours_left > 0.0 else 0.0, 2: heat.electric_kw, 3: 0.0, 4: 0.0}
	for index in range(rooms.size()):
		tiers[TIER_LIFE] += room_base_kw[index]
		tiers[TIER_LIGHT] += room_light_kw[index]
	for item in working: tiers[item.tier] += item.power
	var drill_kw := 0.0
	for richness in inv.drills: drill_kw += MHResources.item_value("ice_drill", "power_kw", 3.0)
	tiers[TIER_OTHER] += drill_kw
	tiers[TIER_OTHER] += int(inv.intakes) * MHResources.item_value("regolith_intake", "power_kw", 1.5)
	tiers[TIER_LIFE] += int(inv.processors) * MHResources.item_value("atmosphere_processor", "power_kw", 2.5)
	var generation := 0.0
	var powered: Dictionary
	if core_mode:
		# M2.2a: the core's supply runs the services; the old battery and solar
		# count gate nothing (scripts/core_authority.gd).
		var shared := CORE.allocate(lives, CORE.services(builder, inv, working), core_charged, inv.isolated)
		core_charged = shared.charged
		core_alloc = shared
		tiers = shared.tier_kw
		generation = float(shared.generation_kw)
		powered = {"tiers": shared.tiers, "load_kw": float(shared.load_kw), "battery_kw": generation - float(shared.load_kw)}
	else:
		core_charged = {}
		core_alloc = {}
		var storm_factor := 1.0 - solar_cut()
		generation += _solar_kw(inv.solar, hour, inv.get("solar_keys", []), inv.get("solar_boost", [])) * storm_factor
		generation += inv.reactors * MHResources.setting("reactor_kw", 10.0)
		if MHGame.debug_free_power: generation = 1.0e6
		if inv.isolated: generation = 0.0
		powered = _power(dt, generation, tiers, float(inv.capacity.kwh), inv.isolated)
	# --- heat with the power actually available ---
	heat = _heat_coverage(rooms, working, people, room_base_kw, room_light_kw, powered.tiers, loss, tcu_kw)
	# One habitat temperature: the heat that actually reaches the heated rooms
	# (see _heat_coverage) against all the heat they lose through the hull and
	# windows. It relaxes exponentially towards the balance temperature, which
	# is stable for long fast-forward steps.
	var hull_g := 0.0
	var mass := 0.0
	var heat_in := float(heat.useful)
	for index in range(rooms.size()):
		if not _heated(rooms[index]): continue
		hull_g += (float(rooms[index].hull_m2) * u * shield_insulation(rooms[index]) + float(rooms[index].windows) * window_u) / 1000.0   # kW per °C to outside
		mass += float(rooms[index].cells) * THERMAL_MASS_KWH_PER_C
	if mass > 0.0:
		if hull_g <= 0.000001: habitat_temp += heat_in * dt / mass
		else:
			var balance := heat_in / hull_g + outside
			habitat_temp = balance + (habitat_temp - balance) * exp(-hull_g * dt / mass)
	cold_spots = heat.cold_spots
	_sync_room_temps(rooms, outside)
	if core_mode: _mirror_core(lives, rooms)
	# --- air, water, food ---
	var per_sol := dt / 24.0
	var air_kg := maxf(1.0, float(inv.cells) * CELL_VOLUME * AIR_DENSITY)
	var o2_made := 0.0
	var co2_removed := 0.0
	var water_made := 0.0
	var crew_water := crew * crew_water_per_person(inv) * per_sol
	var water_used := crew_water
	var reclaim_capacity := 0.0
	var urine_capacity := 0.0
	var electrolysis_o2 := 0.0
	var scrubbing := false
	var sabatier_h2 := 0.0
	var methane_cap := MHResources.setting("sabatier_holds_ch4_kg", 5.0)
	var food_grown := 0.0
	var research := 0.0
	for item in working:
		if not powered.tiers[item.tier] and item.power > 0.0: continue
		if not MHSamples.on(): research += MHResources.item_value(item.id, "research")   # chapter rules: samples instead (step 5)
		var worn: float = wear.factor(item)   # a worn machine gives less (habitat_wear.gd)
		o2_made += item.o2 * per_sol * worn
		if item.o2 > 0.0 and item.water < 0.0: electrolysis_o2 += item.o2 * per_sol * worn
		co2_removed += -minf(0.0, item.co2) * per_sol * worn
		if item.water > 0.0: water_made += item.water * per_sol * worn
		else: water_used += -item.water * per_sol
		if item.id == "water_reclaimer" and item.on: reclaim_capacity += MHResources.setting("water_processor_l", 150.0) * per_sol * worn * (2.0 if bool(item.get("mk2", false)) else 1.0)
		if item.id == "urine_processor" and item.on: urine_capacity += MHResources.setting("urine_processor_l", 15.0) * per_sol * worn
		if item.id == "air_recycler" and item.on: scrubbing = true
		if item.id == "sabatier_reactor" and item.on: sabatier_h2 += MHResources.setting("sabatier_h2_kg", .5) * per_sol * worn
	for item in inv.items:
		if item.id == "methane_tank": methane_cap += MHResources.setting("methane_tank_kg", 300.0)
	# The atmosphere processor (outside): oxygen from Mars air, no water (§3, §11).
	if powered.tiers[TIER_LIFE]: o2_made += int(inv.processors) * MHResources.item_value("atmosphere_processor", "o2_kg", 1.2) * per_sol
	# Used water goes to the grey tank and urine to its own; the water
	# processor cleans meltwater and grey water, the urine processor urine.
	# A full tank vents (§12.1: a missing part leaks).
	vented = {}
	var caps := store_caps(inv.capacity)
	var urine := minf(crew_water, crew * MHResources.setting("urine_per_person", 1.5) * per_sol)
	# Breath and sweat: the air recycler condenses it back (to the grey tank);
	# without one it's lost to the cabin walls and the airlock.
	var vapour := minf(crew_water - urine, crew * MHResources.setting("vapour_per_person", 1.5) * per_sol)
	var condensate := _keep("grey_l", vapour, caps.grey_l, per_sol) if scrubbing else 0.0
	_keep("grey_l", crew_water - urine - vapour, caps.grey_l, per_sol)
	_keep("urine_l", urine, caps.urine_l, per_sol)
	# Ice comes up as raw meltwater, with dust and perchlorate in it (§4).
	var drill_water := 0.0
	if powered.tiers[TIER_OTHER]:
		for richness in inv.drills: drill_water += MHResources.setting("ice_drill_l", 120.0) * float(richness) * per_sol
	_keep("raw_l", drill_water, caps.raw_l, per_sol)
	RODWELL.tick(builder, self, per_sol * 24.0)
	var from_raw := minf(reclaim_capacity, float(stores.raw_l))
	var from_grey := minf(reclaim_capacity - from_raw, float(stores.grey_l))
	var from_urine := minf(urine_capacity, float(stores.urine_l))
	stores.raw_l = float(stores.raw_l) - from_raw
	stores.grey_l = float(stores.grey_l) - from_grey
	stores.urine_l = float(stores.urine_l) - from_urine
	var urine_back := from_urine * MHResources.setting("urine_fraction", .85)
	stores.brine_l = float(stores.brine_l) + from_urine - urine_back   # the brine bag (swapped in step 7's rounds)
	var water_recovered := from_raw * MHResources.setting("raw_fraction", .95) + from_grey * MHResources.setting("reclaim_fraction", .93) + urine_back
	_keep("h2_kg", electrolysis_o2 * H2_PER_O2, caps.h2_kg, per_sol)
	# The Sabatier reactor: CO2 + 4 H2 -> CH4 + 2 H2O. Per kg of hydrogen:
	# 5.5 kg CO2 in, 2 kg methane and 4.5 L water out (to the grey tank).
	var h2_used := minf(sabatier_h2, minf(float(stores.h2_kg), float(stores.co2_kg) / 5.5))
	stores.h2_kg = float(stores.h2_kg) - h2_used
	stores.co2_kg = float(stores.co2_kg) - h2_used * 5.5
	var sabatier_water := _keep("grey_l", h2_used * 4.5, caps.grey_l, per_sol)
	_keep("ch4_kg", h2_used * 2.0, methane_cap, per_sol)
	water_l = clampf(water_l + water_made + water_recovered - water_used, 0.0, float(inv.capacity.water))
	# Crops grow over sols and are harvested in batches; the crew eat fresh
	# produce first (habitat_food.gd). food_in is the trays' average.
	wear.step(dt, inv, powered.tiers)
	var fed: Dictionary = food.step(dt, inv, powered.tiers, crew)
	waste.step(dt, inv, powered.tiers, crew, float(fed.eaten) - float(fed.eaten_fresh))
	food_grown = food.rate(inv, powered.tiers) * per_sol
	# Printing: running printers make material while tier 4 has power and an intake feeds them.
	if powered.tiers[TIER_OTHER]: printed_kg += print_rate(inv) * per_sol
	# Chapter rules: a running regolith intake sifts and sinters Mars dirt
	# into Print Shop feedstock (playtest, 2 Nov).
	# D-130: at a core each base's intakes run on that base's own decision.
	var regolith_in := 0.0
	if MHChapterOne.on():
		var want := 0.0
		if core_mode: want = float(core_intakes_running()) * MHResources.setting("intake_feedstock_kg_per_sol", 150.0) * per_sol
		elif powered.tiers[TIER_OTHER]: want = feedstock_rate(inv) * per_sol
		regolith_in = MHStores.fit("regolith", want)   # pauses when the store's full
		MHChapterOne.feedstock_kg += regolith_in
	_count_intake(regolith_in, hour, core_mode, powered.tiers)
	# M2.2a: at a running core the cabin air is the core's (mirrored above).
	if inv.cells > 0 and not core_mode:
		var o2_breathed := crew * MHResources.setting("o2_per_person", .84) * per_sol
		var co2_out := crew * MHResources.setting("co2_per_person", 1.0) * per_sol
		o2_pct += (o2_made - o2_breathed) / 32.0 / (air_kg / 29.0) * 100.0
		# The scrubber can only take out what is there (down to outdoor-air levels on Earth).
		var co2_kg_now := co2_pct / 100.0 * (air_kg / 29.0) * 44.0
		co2_removed = minf(co2_removed, maxf(0.0, co2_kg_now + co2_out - 0.0004 * (air_kg / 29.0) * 44.0))
		co2_pct = maxf(0.0, co2_pct + (co2_out - co2_removed) / 44.0 / (air_kg / 29.0) * 100.0)
		_keep("co2_kg", co2_removed, caps.co2_kg, per_sol)   # kept for the Sabatier (phase 2); the rest vents
		# Reserve tanks top the air up when oxygen falls.
		if o2_pct < 20.5 and o2_reserve_kg > 0.0:
			var needed := (20.9 - o2_pct) / 100.0 * (air_kg / 29.0) * 32.0
			var released := minf(needed, minf(o2_reserve_kg, 2.0 * dt))
			o2_reserve_kg -= released
			o2_pct += released / 32.0 / (air_kg / 29.0) * 100.0
		o2_pct = clampf(o2_pct, 0.0, 30.0)
	# --- crew condition ---
	if research_boost_hours > 0.0: research *= 1.2
	var effects: Dictionary = life.post_step(dt, inv, powered.tiers, crew, research)
	_crew_condition(dt, crew, rooms, people, effects)
	last = {"hour": hour, "generation_kw": generation, "load_kw": powered.load_kw, "demand_kw": tiers[1] + tiers[2] + tiers[3] + tiers[4],
		"tiers": powered.tiers, "tier_kw": tiers, "battery_rate_kw": powered.battery_kw, "heat_pump_kw": 0.0 if core_mode else heat.electric_kw, "outside_c": outside, "heat_wasted_kw": 0.0 if core_mode else heat.wasted,
		"core": core_mode, "step_crew": step_people(inv.capacity), "regolith_in": regolith_in / per_sol,
		"storm": storm_hours_left > 0.0, "storm_hours_left": storm_hours_left, "storm_eta": storm_eta_hours, "crew": crew, "people": people, "water_in": (water_made + water_recovered) / per_sol, "raw_in": drill_water / per_sol,
		"water_out": water_used / per_sol, "food_in": food_grown / per_sol, "o2_in": o2_made / per_sol, "co2_out": co2_removed / per_sol,
		"heat_capacity_short": heat.short, "night": night, "free_power": MHGame.debug_free_power, "vented": vented.duplicate(), "reclaimers": reclaim_capacity > 0.0,
		"condensate": condensate / per_sol, "sabatier_water": sabatier_water / per_sol, "ch4_in": h2_used * 2.0 / per_sol, "methane_cap": methane_cap,
		"recovered": water_recovered / per_sol, "processed": (from_raw + from_grey) / per_sol, "urine_done": from_urine / per_sol, "co2_back": h2_used * 5.5 / per_sol, "electrolysis_o2": electrolysis_o2 / per_sol}

## Solar output at an hour: each array catches most light facing the sun
## (same rule as the build view's "SOLAR % AT NOON" label).
func _solar_kw(facings: Array, hour: float, keys: Array = [], boosts: Array = []) -> float:
	var sun := MHGame.solar_irradiance(hour)
	if sun <= 0.0: return 0.0
	var heading := MHGame.sun_heading(hour)
	var total := 0.0
	for i in range(facings.size()):
		var clean := solar_clean(str(keys[i]), hour) if i < keys.size() else 1.0
		var boost := float(boosts[i]) if i < boosts.size() else 1.0
		total += MHResources.setting("solar_peak_kw", 10.0) * (.55 + .45 * (facings[i] as Vector2).dot(heading)) * sun * clean * boost
	return total

# ---------- weather wear ----------

## How much of an array's sunlight reaches its cells (1 = spotless): dust and
## any frost still on it this hour.
func solar_clean(key: String, hour: float) -> float:
	if not weather_wear: return 1.0
	var dust := float(panel_dust.get(key, 0.0))
	return (1.0 - dust * WEATHER_WEAR.DUST_LOSS) * (1.0 - WEATHER_WEAR.frost(MHGame.site_id, hour) * WEATHER_WEAR.FROST_LOSS)

## The average share of solar power lost to dust, and to frost, right now.
func solar_wear(hour: float) -> Dictionary:
	var keys: Array = inventory().get("solar_keys", [])
	if not weather_wear or keys.is_empty(): return {"dust": 0.0, "frost": 0.0}
	var dust := 0.0
	for key in keys: dust += float(panel_dust.get(key, 0.0)) * WEATHER_WEAR.DUST_LOSS
	return {"dust": dust / keys.size(), "frost": WEATHER_WEAR.frost(MHGame.site_id, hour) * WEATHER_WEAR.FROST_LOSS}

## Dust settles (fast in a storm), gusts now and then clean an array, and the
## hull's dust coat wears away.
func _wear(dt: float) -> void:
	var sols := dt / 24.0
	var storm := storm_hours_left > 0.0
	var rate := (WEATHER_WEAR.STORM_DUST_PER_SOL if storm else WEATHER_WEAR.dust_per_sol(MHGame.site_id)) * MHSamples.bonus("dust")
	for key in inventory().get("solar_keys", []):
		var dust := minf(WEATHER_WEAR.MAX_DUST, float(panel_dust.get(key, 0.0)) + rate * sols)
		if not storm and _rng.randf() < WEATHER_WEAR.GUST_CLEAN_PER_SOL * sols: dust *= WEATHER_WEAR.GUST_LEAVES
		panel_dust[key] = dust
	if storm: hull_dust = minf(1.0, hull_dust + 1.5 * sols)
	else: hull_dust *= pow(.5, sols / WEATHER_WEAR.HULL_HALF_LIFE_SOLS)
	_stale_power = true

## Clean an array (a dust devil, or a crew member with a brush): it keeps
## this share of its dust. Returns how much came off.
func clean_array(key: String, keep := 0.0) -> float:
	var before := float(panel_dust.get(key, 0.0))
	panel_dust[key] = before * keep
	_stale_power = true
	return before - before * keep

## The habitat's comfortable target (heat pump set point).
static func habitat_target() -> float:
	return MHResources.setting("habitat_target_c", 21.0)

## Radiation shielding piled on a room (regolith, water walls, earth) also
## keeps its heat in: the share of the bare hull's heat loss left (§7).
static func shield_insulation(room: Dictionary) -> float:
	var per_square := float(room.get("shield_upgrades", 0.0)) / maxf(1.0, float(room.get("cells", 1)))
	return 1.0 / (1.0 + per_square * float(HABITAT_LIFE.value("radiation", "insulation_per_point", .06)))

static func _heated(room: Dictionary) -> bool:
	return not str(room.kind) in UNHEATED

## M2.2a: every room of a base with a running core reads that core's
## temperature (one reading per base, as the body and the core feel it; no
## heat per room is implied), and the cabin air is the core's. The habitat
## reading is the coldest core while every heated room has one.
func _mirror_core(lives: Dictionary, rooms: Array) -> void:
	var read := CORE.air_and_heat(lives)
	var by_base: Dictionary = read.by_base
	var all_core := true
	for room in rooms:
		var base := str((room.zone as Dictionary).get("base", "w1"))
		if by_base.has(base): room_temp[room.key] = float(by_base[base])
		elif _heated(room): all_core = false
	if all_core:
		habitat_temp = float(read.temp_c)
		cold_spots = []
	o2_pct = float(read.o2_pct)
	co2_pct = float(read.co2_pct)

## Each room's reading: the habitat temperature, or (airlocks, unheated by
## design) halfway between it and outside.
func _sync_room_temps(rooms: Array, outside: float) -> void:
	room_temp = {}
	for room in rooms:
		room_temp[room.key] = habitat_temp if _heated(room) else (habitat_temp + outside) * .5

## Crew positions by hour: asleep in Quarters at night, in the Galley at
## mealtimes, spread over the work rooms in the day.
func _crew_by_room(rooms: Array, crew: int, hour: float) -> Array:
	var people: Array = []
	for room in rooms: people.append(0.0)
	if crew <= 0 or rooms.is_empty(): return people
	# A solar particle event: everyone goes to the storm shelter.
	if life != null and life.spe_active() and not _inventory.is_empty():
		var shelter: int = life.shelter_index(_inventory)
		if shelter >= 0 and shelter < people.size():
			people[shelter] = float(crew)
			return people
	var wanted: Array = ["living"]
	var h := int(hour)
	if h in [7, 12, 18]: wanted = ["galley"]
	elif (h >= 8 and h < 12) or (h >= 13 and h < 17): wanted = WORK_ROOMS
	elif h >= 19 and h < 22: wanted = ["galley", "living"]
	var choices: Array = []
	for index in range(rooms.size()):
		if str(rooms[index].kind) in wanted: choices.append(index)
	# No Quarters or Galley yet: the General Module does for both.
	if choices.is_empty():
		for index in range(rooms.size()):
			if str(rooms[index].kind) == "general": choices.append(index)
	if choices.is_empty():
		for index in range(rooms.size()):
			if str(rooms[index].kind) != "corridor" and str(rooms[index].kind) != "airlock": choices.append(index)
	if choices.is_empty(): choices = range(rooms.size())
	var total_cells := 0.0
	for index in choices: total_cells += float(rooms[index].cells)
	for index in choices: people[index] = crew * float(rooms[index].cells) / total_cells
	return people

## How heat reaches the rooms (the coverage rule, 23 Oct):
##   - people, lights and machines warm the room they're in;
##   - a spot heater (wall or portable) warms its own room and the rooms next
##     door, up to what they need; heat beyond that is wasted;
##   - the thermal control unit (a ducted heat pump, about 3 kW of heat per kW
##     of power) tops up every heated room, up to its capacity;
##   - a heated room still short of what it loses is a cold spot.
## A room "needs" what it loses, plus enough to warm up towards the target.
## Returns {useful, electric_kw, short, wasted, cold_spots: [labels]}.
func _heat_coverage(rooms: Array, items: Array, people: Array, base_kw: Array, light_kw: Array, tiers: Dictionary, loss: Array, tcu_kw: float) -> Dictionary:
	var target := habitat_target()
	var need: Array = []
	var have: Array = []
	for index in range(rooms.size()):
		var room: Dictionary = rooms[index]
		var warm_up := maxf(0.0, (target - habitat_temp) * float(room.cells) * THERMAL_MASS_KWH_PER_C)
		need.append(float(loss[index]) + warm_up if _heated(room) else 0.0)
		have.append(float(people[index]) * MHResources.setting("body_heat_kw", .1) + (base_kw[index] if tiers[TIER_LIFE] else 0.0) + (light_kw[index] if tiers[TIER_LIGHT] else 0.0))
	for item in items:
		if item.room < 0 or not tiers[item.tier] or item.id == "thermal_control_unit" or HEAT_ITEMS.has(item.id): continue
		have[item.room] += item.power   # almost all electricity ends up as heat
	# Spot heaters: their room and its neighbours, filling whoever still needs heat.
	var wasted := 0.0
	for item in items:
		if not HEAT_ITEMS.has(item.id) or item.room < 0 or not tiers[item.tier] or float(item.power) <= 0.0: continue
		var kw := float(item.power)
		var reach: Array = [item.room] + (rooms[item.room].next as Array)
		reach = reach.filter(func(r): return _heated(rooms[r]))
		for attempt in 4:
			var open: Array = reach.filter(func(r): return float(have[r]) < float(need[r]) - .001)
			if open.is_empty() or kw <= .001: break
			var each := kw / open.size()
			for r in open:
				var take := minf(each, float(need[r]) - float(have[r]))
				have[r] += take
				kw -= take
		wasted += kw
	# The thermal control unit reaches every heated room.
	var short := 0.0
	for index in range(rooms.size()): short += maxf(0.0, float(need[index]) - float(have[index]))
	var delivered := 0.0
	if tiers[TIER_HEAT] and tcu_kw > 0.0 and short > 0.0:
		delivered = minf(tcu_kw, short)
		var share := delivered / short
		for index in range(rooms.size()): have[index] += maxf(0.0, float(need[index]) - float(have[index])) * share
	var useful := 0.0
	var cold: Array = []
	for index in range(rooms.size()):
		if not _heated(rooms[index]): continue
		useful += minf(float(have[index]), float(need[index]))   # heat beyond what a room needs doesn't warm the others
		if float(loss[index]) > .05 and float(have[index]) < float(loss[index]) * .9: cold.append(str(rooms[index].label))
	# Too warm: the heat pump runs backwards and takes the excess out.
	if tiers[TIER_HEAT] and tcu_kw > 0.0 and habitat_temp > target + 4.0:
		var mass := 0.0
		for index in range(rooms.size()):
			if _heated(rooms[index]): mass += float(rooms[index].cells) * THERMAL_MASS_KWH_PER_C
		var cooling := minf(tcu_kw, (habitat_temp - target - 2.0) * mass)
		useful -= cooling
		delivered += cooling
	return {"useful": useful, "electric_kw": delivered / MHResources.setting("heat_pump_cop", 3.0), "short": short > tcu_kw + .01, "wasted": wasted, "cold_spots": cold}

## Supply the highest tiers the generators and batteries can carry; shed the rest.
func _power(dt: float, generation: float, tiers: Dictionary, capacity_kwh: float, isolated := false) -> Dictionary:
	var banks := capacity_kwh / maxf(1.0, MHResources.setting("battery_kwh", 50.0))
	# The main isolator disconnects the whole grid, batteries included.
	var max_rate := 0.0 if isolated else banks * 10.0
	var can_draw := minf(max_rate, battery_kwh / dt) if battery_kwh > 0.0 else 0.0
	var available := generation + can_draw
	var on := {1: false, 2: false, 3: false, 4: false}
	var load := 0.0
	for tier in [1, 2, 3, 4]:
		if load + float(tiers[tier]) <= available + .0001:
			load += float(tiers[tier])
			on[tier] = true
		else:
			break
	var net := generation - load
	var battery_kw := clampf(net, -max_rate, max_rate)
	battery_kwh = clampf(battery_kwh + battery_kw * dt, 0.0, capacity_kwh)
	return {"tiers": on, "load_kw": load, "battery_kw": battery_kw}

func _crew_condition(dt: float, crew: int, rooms: Array, people: Array, effects: Dictionary = {}) -> void:
	health_causes = []
	if crew <= 0: return
	var harm := float(effects.get("harm", 0.0))
	health_causes.append_array(effects.get("causes", []))
	if co2_pct > 3.0: harm += 10.0; health_causes.append("CO₂ dangerous")
	elif co2_pct > MHResources.setting("co2_danger_pct", 1.0): harm += 1.0; health_causes.append("CO₂ high")
	if o2_pct < 16.0: harm += 10.0; health_causes.append("oxygen dangerous")
	elif o2_pct < MHResources.setting("o2_min_pct", 19.5): harm += 1.0; health_causes.append("oxygen low")
	for index in range(rooms.size()):
		if float(people[index]) > 0.0 and float(room_temp.get(rooms[index].key, habitat_temp)) < MHResources.setting("danger_cold_c", 5.0): harm += 3.0; health_causes.append("the habitat is freezing"); break
	if water_l <= 0.0 and MHGame.needs_food_water(): harm += 1.0; health_causes.append("no water")
	if food_kg <= 0.0 and MHGame.needs_food_water(): harm += .3; health_causes.append("no food")
	if harm > 0.0:
		if MHGame.crew_can_be_harmed():
			crew_health = maxf(0.0, crew_health - harm * dt)
			if crew_health <= 0.0: crew_evacuated = true; invalidate()
	else:
		crew_health = minf(100.0, crew_health + .5 * dt)

# ---------- reading the state ----------

## Is power reaching this tier right now (between steps too, and straight
## after something is built or switched)?
func tier_powered(tier: int, hour: float) -> bool:
	inventory()
	if _stale_power or last.is_empty() or absf(float(last.get("hour", -99.0)) - hour) > .2 or bool(last.get("free_power", false)) != MHGame.debug_free_power:
		var keep := battery_kwh
		step_power_only(hour)
		battery_kwh = keep
		_stale_power = false
	return bool((last.get("tiers", {}) as Dictionary).get(tier, false))

## Power check without moving time (after building something, for example).
func step_power_only(hour: float) -> void:
	var inv := inventory()
	var tiers := {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}
	var night := MHGame.solar_irradiance(hour) < .05
	var people := _crew_by_room(inv.rooms, crew_count_for(inv.capacity), hour)
	for index in range(inv.rooms.size()):
		var room: Dictionary = inv.rooms[index]
		var spec := MHResources.room(str(room.kind))
		tiers[1] += float(room.cells) * float(spec.get("always_kw_per_cell", .03))
		if night: tiers[3] += float(room.cells) * float(spec.get("light_kw_per_cell", .05)) * float(LIGHT_FACTOR[light_state(room, float(people[index]))])
	for item in inv.items: tiers[item.tier] += item.power
	for richness in inv.drills: tiers[4] += MHResources.item_value("ice_drill", "power_kw", 3.0)
	tiers[4] += int(inv.get("intakes", 0)) * MHResources.item_value("regolith_intake", "power_kw", 1.5)
	tiers[1] += int(inv.get("processors", 0)) * MHResources.item_value("atmosphere_processor", "power_kw", 2.5)
	var lives := CORE.lives(builder)
	if not lives.is_empty():
		# M2.2a: the core's supply decides (as in step()).
		var shared := CORE.allocate(lives, CORE.services(builder, inv, (inv.items as Array).filter(func(i): return not life.is_broken(i))), core_charged, inv.isolated)
		core_charged = shared.charged
		core_alloc = shared
		last.merge({"hour": hour, "generation_kw": float(shared.generation_kw), "load_kw": float(shared.load_kw), "demand_kw": shared.tier_kw[1] + shared.tier_kw[2] + shared.tier_kw[3] + shared.tier_kw[4], "tiers": shared.tiers, "tier_kw": shared.tier_kw, "free_power": MHGame.debug_free_power, "core": true}, true)
		return
	var generation := 0.0
	generation += _solar_kw(inv.solar, hour, inv.get("solar_keys", []), inv.get("solar_boost", [])) * (1.0 - solar_cut())
	generation += inv.reactors * MHResources.setting("reactor_kw", 10.0)
	if MHGame.debug_free_power: generation = 1.0e6
	if inv.isolated: generation = 0.0
	var powered := _power(0.001, generation, tiers, float(inv.capacity.kwh), inv.isolated)
	last.merge({"hour": hour, "generation_kw": generation, "load_kw": powered.load_kw, "demand_kw": tiers[1] + tiers[2] + tiers[3] + tiers[4], "tiers": powered.tiers, "tier_kw": tiers, "free_power": MHGame.debug_free_power}, true)

## What the habitat makes and uses in a sol if everything has power: the
## Mars-made material a sol from the printers now (0 without a running intake).
func print_rate(inv: Dictionary) -> float:
	if int(inv.get("intakes", 0)) <= 0: return 0.0
	var printers := (inv.items as Array).filter(func(i): return i.id == "regolith_printer" and i.on).size()
	if printers == 0: return 0.0
	var recycling := (inv.items as Array).any(func(i): return i.id == "recycling_hopper_plastics")
	return printers * MHResources.setting("print_kg_per_sol", 2500.0) * (1.0 + (MHResources.setting("print_recycle_bonus", .25) if recycling else 0.0)) * MHSamples.bonus("print")

## Feedstock the regolith intakes make a sol under chapter rules.
func feedstock_rate(inv: Dictionary) -> float:
	return int(inv.get("intakes", 0)) * MHResources.setting("intake_feedstock_kg_per_sol", 150.0)

## numbers behind the readiness checklist and the systems panel.
## planned: for the full mission crew (readiness); otherwise for the crew on board now.
## A sol's flows for the crew planned for (Earth's crew plan under chapter
## rules, else the crew setting), the crew aboard, or crew_override people.
func daily_flows(planned := true, crew_override := -1) -> Dictionary:
	var inv := inventory()
	var plan := float(MHCrewPlan.planned()) if MHChapterOne.on() and MHCrewPlan.solo else float(MHResources.setting("crew", 6.0))
	var crew := float(crew_override) if crew_override >= 0 else (plan if planned else float(crew_count_for(inv.capacity)))
	var crew_water := crew * crew_water_per_person(inv)
	var out := {"crew": crew, "berths": int(inv.capacity.berths), "o2_made": 0.0, "co2_removed": 0.0, "food_grown": 0.0, "water_made": 0.0, "water_used": crew_water,
		"o2_need": crew * MHResources.setting("o2_per_person", .84), "co2_made": crew * MHResources.setting("co2_per_person", 1.0), "food_eaten": crew * MHGame.food_per_person(), "research": 0.0}
	var reclaimers := 0
	var urine_processors := 0
	for item in inv.items:
		if not item.on: continue
		out.o2_made += item.o2
		out.co2_removed += -minf(0.0, item.co2)
		if item.water > 0.0: out.water_made += item.water
		else: out.water_used += -item.water
		if item.id == "water_reclaimer": reclaimers += 2 if bool(item.get("mk2", false)) else 1
		if item.id == "urine_processor": urine_processors += 1
		if not MHSamples.on(): out.research += MHResources.item_value(item.id, "research")
	# What the processors can clean of what comes in: meltwater first, then grey water.
	var urine := minf(crew_water, crew * MHResources.setting("urine_per_person", 1.5))
	var raw := 0.0
	for richness in inv.drills: raw += MHResources.setting("ice_drill_l", 120.0) * float(richness)
	var capacity := reclaimers * MHResources.setting("water_processor_l", 150.0)
	var raw_cleaned := minf(capacity, raw)
	out.water_made += raw_cleaned * MHResources.setting("raw_fraction", .95) + minf(capacity - raw_cleaned, crew_water - urine) * MHResources.setting("reclaim_fraction", .93)
	out.water_made += minf(urine_processors * MHResources.setting("urine_processor_l", 15.0), urine) * MHResources.setting("urine_fraction", .85)
	out.o2_made += int(inv.get("processors", 0)) * MHResources.item_value("atmosphere_processor", "o2_kg", 1.2)
	out.food_grown = food.rate(inv, {}, true)
	if research_boost_hours > 0.0: out.research *= 1.2
	out["printed"] = print_rate(inv)
	return out

## Rooms where the crew live and work (not airlocks, corridors, storage or the bay).
func crewed_rooms() -> Array:
	return (inventory().rooms as Array).filter(func(room): return not str(room.kind) in ["airlock", "corridor", "storage", "vehicle_bay"])

func room_temperature(zone: Dictionary) -> float:
	return float(room_temp.get(_room_key(zone), 20.0))

## Oxygen for a suit or the rover's tank (scripts/suit.gd, crew_rover.gd):
## from the reserve tanks, then from the cabin air down to a little above the
## safe minimum (the oxygen generator makes it back). Returns the kg given.
func take_oxygen(kg: float) -> float:
	var given := clampf(kg, 0.0, o2_reserve_kg)
	o2_reserve_kg -= given
	var cells := int(inventory().cells)
	if given < kg and cells > 0:
		var moles := float(cells) * CELL_VOLUME * AIR_DENSITY / 29.0
		var spare := maxf(0.0, (o2_pct - MHResources.setting("o2_min_pct", 19.5) - .3) / 100.0 * moles * 32.0)
		var from_air := minf(kg - given, spare)
		o2_pct -= from_air / 32.0 / moles * 100.0
		given += from_air
	return given

## Charge for a suit from the batteries, or straight from the grid when it's
## making more than it uses. Returns the kWh given.
func take_energy(kwh: float) -> float:
	var given := clampf(kwh, 0.0, battery_kwh)
	battery_kwh -= given
	if given < kwh and float(last.get("generation_kw", 0.0)) > float(last.get("load_kw", 0.0)) + .5: given = kwh
	return given

## Tests start with the heating already having warmed every room (like
## full batteries): what's tested is whether it keeps them warm.
func prewarm_rooms() -> void:
	habitat_temp = maxf(habitat_temp, habitat_target())
	room_temp = {}

## One reading for graphs and test reports.
func snapshot(hour: float) -> Dictionary:
	var inv := inventory()
	# "coldest_c" (kept as the key for saved versions) is now the habitat temperature.
	var coldest := habitat_temp if not crewed_rooms().is_empty() else 99.0
	var bank := battery_view()   # M2.2a: the core's battery where one runs
	return {"hours": hours_run, "hour": hour, "battery_pct": 100.0 * float(bank.kwh) / maxf(.001, float(bank.cap)) if float(bank.cap) > 0.0 else 0.0,
		"battery_kwh": float(bank.kwh), "generation_kw": float(last.get("generation_kw", 0.0)), "load_kw": float(last.get("load_kw", 0.0)),
		"water_l": water_l, "food_kg": food_kg, "o2_pct": o2_pct, "co2_pct": co2_pct, "coldest_c": coldest if coldest < 98.0 else 0.0,
		"crew_health": crew_health, "storm": storm_hours_left > 0.0, "all_powered": bool((last.get("tiers", {}) as Dictionary).get(4, false)),
		"life_support": bool((last.get("tiers", {}) as Dictionary).get(1, true))}.merged(stores).merged(life.sample(inv))

## Plain-language problems, most serious first: [{level, text}].
func warnings() -> Array:
	var out: Array = []
	if not MHGame.simulation_on(): return out
	var inv := inventory()
	var crew := crew_count_for(inv.capacity)
	if crew_evacuated: out.append({"level": "danger", "text": "The crew were evacuated to the lander. Fix the habitat, then load an earlier save or start again."})
	if inv.cells == 0: return out
	var tiers: Dictionary = last.get("tiers", {})
	if not tiers.is_empty() and not tiers.get(4, true):
		var off: Array = []
		for tier in [4, 3, 2, 1]:
			if not tiers.get(tier, true): off.append(TIER_NAMES[tier])
		var why := "a dust storm is blocking the sun" if storm_hours_left > 0.0 else ("the batteries are empty" if float(inv.capacity.kwh) > 0.0 else "there are no batteries to store power")
		# M2.2a: at a core they run on what the core makes beyond its own use.
		if bool(last.get("core", false)): why = "the core has no power to spare right now (they run on the sun's surplus, not its battery)"
		out.append({"level": "danger" if not tiers.get(1, true) else "warn", "text": "Not enough power: %s switched off, because %s." % [", ".join(off), why]})
	if co2_pct > .5:
		var recyclers: Array = (inv.items as Array).filter(func(i): return i.id == "air_recycler")
		var why := "there is no air recycler" if recyclers.is_empty() else ("the air recycler has no power" if not tiers.get(1, true) else "there aren't enough air recyclers for %d crew" % crew)
		out.append({"level": "danger" if co2_pct > MHResources.setting("co2_danger_pct", 1.0) else "warn", "text": "CO₂ is %.1f%% and rising: %s." % [co2_pct, why]})
	if o2_pct < 20.0:
		out.append({"level": "danger" if o2_pct < MHResources.setting("o2_min_pct", 19.5) else "warn", "text": "Oxygen is %.1f%%: %s." % [o2_pct, "the reserve tanks are empty" if o2_reserve_kg <= 0.0 else "the reserve tanks are running down"]})
	# The habitat is cold (one temperature for the whole base).
	if not crewed_rooms().is_empty() and habitat_temp < MHResources.setting("cold_c", 12.0):
		var why := "the heating is still warming it up"
		var heaters_here: Array = (inv.items as Array).filter(func(i): return HEAT_ITEMS.has(i.id) and i.power > 0.0)
		if float(inv.capacity.tcu_kw) <= 0.0 and heaters_here.is_empty(): why = "there is no thermal control unit or heater"
		elif not tiers.get(2, true): why = "there is no power for heating"
		elif bool(last.get("heat_capacity_short", false)): why = "the heating is at full capacity"
		var windows: bool = int((inv.rooms as Array).reduce(func(total, room): return total + int(room.windows), 0)) > 0
		out.append({"level": "danger" if habitat_temp < MHResources.setting("danger_cold_c", 5.0) else "warn",
			"text": "The habitat is cold (%d °C): %s%s." % [roundi(habitat_temp), why, ", and windows lose heat" if windows else ""]})
	# Cold spots: heated rooms the heating doesn't reach well enough.
	elif not crewed_rooms().is_empty() and not cold_spots.is_empty():
		out.append({"level": "warn", "text": "Cold spot%s: %s. Not enough heat reaches %s: add a spot heater in or next to %s, or a thermal control unit (it reaches every room)." % [
			"s" if cold_spots.size() > 1 else "", ", ".join(cold_spots.slice(0, 3)), "them" if cold_spots.size() > 1 else "it", "them" if cold_spots.size() > 1 else "it"]})
	var water_per_sol := float(last.get("water_out", 0.0)) - float(last.get("water_in", 0.0))
	if crew > 0 and water_per_sol > 0.0 and water_l / water_per_sol < 3.0:
		out.append({"level": "danger" if water_l <= 0.0 else "warn", "text": "Water runs out in %.1f sols: using %d L more than is made each sol." % [water_l / water_per_sol, roundi(water_per_sol)]})
	var lost: Dictionary = last.get("vented", {})
	var processing := bool(last.get("reclaimers", false))
	if crew > 0 and float(lost.get("grey_l", 0.0)) > .5:
		out.append({"level": "warn", "text": "Grey water venting: %s, so %d L a sol is lost overboard." % ["the water processor can't keep up" if processing else "no water processor", roundi(float(lost.grey_l))]})
	if crew > 0 and float(lost.get("urine_l", 0.0)) > .5:
		out.append({"level": "info", "text": "Urine venting: no urine processor, so %d L a sol of water is lost." % roundi(float(lost.urine_l))})
	if float(lost.get("raw_l", 0.0)) > .5:
		out.append({"level": "warn", "text": "Meltwater spilling: %s, so the ice drill's water is wasted." % ("the water processor can't keep up" if processing else "no water processor to clean it")})
	if float(stores.waste_kg) >= waste.PILE_ALERT_KG:
		out.append({"level": "info", "text": "Rubbish piling up (%d kg): a waste sorter sorts it, so recycling hoppers can turn the packaging into print feedstock." % roundi(float(stores.waste_kg))})
	var crops: Dictionary = food.summary(inv)
	if int(crops.ripe) > 0:
		out.append({"level": "info", "text": "%d %s ripe: harvest %s (E) within %d sols, or a harvest cart in the room does it." % [int(crops.ripe), "trays are" if int(crops.ripe) > 1 else "tray is", "them" if int(crops.ripe) > 1 else "it", roundi(food.RIPE_SOLS)]})
	var food_per_sol := crew * MHGame.food_per_person() - float(last.get("food_in", 0.0))
	if crew > 0 and food_per_sol > 0.0 and food_kg / food_per_sol < 10.0:
		out.append({"level": "danger" if food_kg <= 0.0 else "warn", "text": "Food runs out in %d sols." % floori(food_kg / food_per_sol)})
	if int(inv.capacity.berths) < int(MHResources.setting("crew", 6.0)):
		out.append({"level": "info", "text": "%d of %d crew have bunks; the rest wait on the lander." % [mini(int(inv.capacity.berths), int(MHResources.setting("crew", 6.0))), int(MHResources.setting("crew", 6.0))]})
	var wear := solar_wear(MHGame.sol_hour)
	if float(wear.dust) >= .1:
		out.append({"level": "warn" if float(wear.dust) >= .25 else "info", "text": "Dusty solar panels: %d%% less power. Brush them off (E on an array), or wait for a dust devil or a gust to clean them." % roundi(float(wear.dust) * 100.0)})
	if float(wear.frost) >= .05 and MHGame.solar_irradiance(MHGame.sol_hour) > 0.0:
		out.append({"level": "info", "text": "Morning frost on the panels: %d%% less power until the sun sublimates it." % roundi(float(wear.frost) * 100.0)})
	if storm_hours_left > 0.0:
		out.append({"level": "warn", "text": "Dust storm: solar output is down for about %d more sols." % ceili(storm_hours_left / 24.0)})
	elif storm_eta_hours >= 0.0:
		out.append({"level": "warn", "text": "Dust storm forecast in %d hours: charge the batteries and cut what you don't need." % ceili(storm_eta_hours)})
	return out
