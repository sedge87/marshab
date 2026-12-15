extends Node3D

## The lifepod days (step 3b of docs/archive/design-notes/systems-and-items.md §14; master-design
## §10): after night one, building waits. You live out of the lander and get
## to know the land round it.
## - Water: the lander's tank (scripts/survival_core.gd) runs low by the dawn
##   of sol 2. Chip ice with the rock hammer at the frost hollow or the ice
##   wall, carry it home and melt it in the lander's melter.
## - Threads you can't use yet (scripts/thread_site.gd): an iron outcrop and a
##   wall of buried ice, placed round your landing like the pallets. Each one
##   joins Notes; the General Module's plans answer them later (3c).
## - Salvage (scripts/salvage_piece.gd): the storm debris strips for parts.
## - The tiny printer on the lander's bench (scripts/lifepod_bench.gd) turns
##   parts into a sled hitch (GAR-Y tows ice), an ice pick head (bigger
##   chunks) and a water bladder (more water kept).
## - Samples looked at closely on the bench become Journal pages.
## - GAR-Y's sled: with the hitch, ice you chip near it goes on its sled, and
##   at the lander it's all melted at once.
## Once you've done most of these (water, print, sample, tow), the walker
## moves in the night: the hook into 3c.

const CARRY_FOOD := preload("res://scripts/carry_food.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const MHResources := preload("res://scripts/mh_resources.gd")
const SITE := preload("res://scripts/thread_site.gd")
const FIND := preload("res://scripts/carried_find.gd")
const SALVAGE := preload("res://scripts/salvage_piece.gd")
const BENCH := preload("res://scripts/lifepod_bench.gd")
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const RATION_CRATE := preload("res://scripts/ration_crate.gd")
const START_RATIONS := 2        # from the descent: a sol's food (step 4a)
const PALLET_RATIONS := 10      # pallet 1's: about five sols, two a sol
## [kind, nearest, furthest, the ground it wants]
# The ice wall first: it is a fixed landform (B5), the iron goes where there is room.
const THREADS := [["ice_wall", 1000.0, 1500.0, "low"], ["iron", 1000.0, 1400.0, "rough"]]
const PLANS := [["hitch", "the sled hitch", "print_hitch_parts", 3.0], ["pick", "an ice pick head", "print_pick_parts", 2.0], ["bladder", "a water bladder", "print_bladder_parts", 2.0], ["seal", "a wheel seal for Walker 1", "print_seal_parts", 3.0], ["battery", "a spare suit battery", "print_battery_parts", 3.0], ["heater", "a suit heater pack", "print_heater_parts", 3.0], ["air_pack", "a spare air bottle", "print_air_pack_parts", 4.0], ["lamp", "a helmet lamp+", "print_lamp_parts", 2.0], ["boots", "lope boots", "print_boots_parts", 3.0], ["beacon", "two beacon stakes", "print_beacon_parts", 2.0], ["big_bottle", "a big air bottle", "print_big_bottle_parts", 4.0], ["scrubber", "a CO2 scrubber", "print_scrubber_parts", 3.0], ["cape", "a storm cape", "print_cape_parts", 3.0], ["fertiliser", "a bag of fertiliser", "print_fertiliser_parts", 1.0], ["filter", "a water filter", "print_filter_parts", 2.0]]
## Loop slice 1 (docs/archive/design-notes/subnautica-loop-gap.md, 5 Dec): the suit printer works by
## recipe from what's in your pack ("ore" is a 10 kg lump of iron-rich rock).
const RECIPES := {
	"air_pack": {"ore": 1, "copper": 1}, "lamp": {"copper": 1, "silica": 1}, "boots": {"basalt": 2, "ore": 1},
	"beacon": {"basalt": 1, "copper": 1}, "heater": {"salt": 1, "copper": 2}, "battery": {"copper": 2, "salt": 1},
	"pick": {"ore": 1, "basalt": 1}, "bladder": {"basalt": 3}, "hitch": {"ore": 1, "copper": 1}, "seal": {"basalt": 1, "copper": 1},
	# Loop slice 2: the far places' materials.
	"big_bottle": {"ore": 2, "basalt": 2, "clay": 1}, "scrubber": {"clay": 2, "copper": 1}, "cape": {"basalt": 3, "gypsum": 1},
	"fertiliser": {"gypsum": 2}, "filter": {"clay": 1, "silica": 1},
}
## The printed water filter gives back this share of what you drink (the ISS
## recovers nearly all of it; a printed ceramic one, less).
const FILTER_RECOVERS := .4
## Printed again whenever you like (gear can be lost or left in a locker).
const AGAIN := ["air_pack", "lamp", "boots", "heater", "battery", "beacon", "big_bottle", "scrubber", "cape", "fertiliser"]
## Suit add-ons (scripts/suit.gd): printable once you hold the plan's
## cartridge (docs/archive/design-notes/pillars.md: plans are things you find).
const ADDON_PLANS := ["battery", "heater", "air_pack", "lamp", "boots", "big_bottle", "scrubber", "cape"]
## Plans that need their cartridge found first (15 Nov playtest: the printer
## offered all of these on day 1, with no reason to want them yet).
## Loop slice 1: the air bottle, lamp, boots, heater and stakes are on it from day one.
## 6 Dec playtest: the ice pick head, water bladder and spare suit battery are cut
## (the corer does ice, the suit drink bag holds water, the jump pack and
## cartridges carry power). Old saves keep what they printed.
const CUT := ["pick", "bladder", "battery"]
const FOUND_PLANS: Array = []
const PRINT_SECONDS := 6.0
## Slice 8 (6 Dec): the later suit gear is made at the Workshop's equipment
## bench now (scripts/equipment_bench.gd), not here. Printed ones you have keep.
const AT_BENCH := ["lamp", "big_bottle", "scrubber", "cape"]
## GAR-Y's day (docs/archive/design-notes/opening-days.md): the hitch printed, the module's cargo
## staged by the lander, a survey or core by GAR-Y, a sample on the bench.
const JOBS := ["print", "tow", "scout", "sample"]
const STAGE_REACH := 30.0       # cargo this near the lander is staged for the module
const WALKER_HOUR := 3.0        # the walker moves in the small hours
const GARY_NEAR := 15.0
const SLED_REACH := 16.0        # GAR-Y this close to the lander to melt the sled's ice

var world: Node
var sites := {}                 # kind → scripts/thread_site.gd
var bench: Node3D
var parts := 0
var prints := {}                # plan id → true
var cartridges := {}            # plan cartridges found: plan id → true (saved)
var jobs := {}                  # job → true
var sled_kg := 0.0
var sled_cargo: Array = []      # the module's cargo riding GAR-Y's sled (saved where it lies)
var walker_due := false
var walker_moved := false
var studied := {}               # source → true (a Journal page each)
var stripped_keys := {}         # debris path → true
var plan := 0
var printing := ""
var _print_left := 0.0
var _check := 0.0
var _last_hour := -1.0
var _photo_nudged := false
var gary_reported := false     # sol 2's dawn: GAR-Y's night out (playtest 8 Nov)
var rations := START_RATIONS    # packs in the cabin's ration crate (scripts/ration_crate.gd)
var rations_carried := 0        # pallet 1's, in your pockets until you're back in the cabin

func setup(target_world: Node, saved: Dictionary) -> void:
	world = target_world
	name = "Lifepod"
	add_to_group("lifepod")
	parts = int(saved.get("parts", 0))
	for id in saved.get("prints", []): prints[str(id)] = true
	for id in saved.get("cartridges", []): cartridges[str(id)] = true
	for id in saved.get("jobs", []): jobs[str(id)] = true
	for id in saved.get("studied", []): studied[str(id)] = true
	for key in saved.get("stripped", []): stripped_keys[str(key)] = true
	# 6 Dec: the material rule (docs/archive/design-notes/unlock-map.md). A save from before it knows them all.
	far_walked = bool(saved.get("far_walked", not saved.is_empty() and not saved.has("held")))
	if saved.has("held"):
		for kind in saved.get("held", []): held[str(kind)] = true
		for id in saved.get("recipes_told", []): recipes_told[str(id)] = true
	elif not saved.is_empty():
		for id in RECIPES:
			for kind in RECIPES[id]: held[str(kind)] = true
			recipes_told[str(id)] = true
	sled_kg = float(saved.get("sled_kg", 0.0))
	walker_due = bool(saved.get("walker_due", false))
	walker_moved = bool(saved.get("walker_moved", false))
	_photo_nudged = bool(saved.get("photo_nudged", false))
	gary_reported = bool(saved.get("gary_reported", false))
	rations = int(saved.get("rations", START_RATIONS))
	rations_carried = int(saved.get("rations_carried", 0))
	_place_sites(saved.get("sites", {}))
	_hook_salvage.call_deferred()
	bench = BENCH.new()
	bench.setup(self, world.lander)
	_hook_dispenser.call_deferred()
	_hook_ration_crate.call_deferred()
	for find in saved.get("finds", []):
		var p: Array = find.at
		_spawn_find(str(find.kind), float(find.kg), str(find.source), Vector3(float(p[0]), float(p[1]), float(p[2])))
	if prints.has("bladder"): _apply_bladder(false)
	if prints.has("filter") and core() != null: core().recovers = FILTER_RECOVERS
	if parts > 0: _parts_to_copper.call_deferred()

## Saves from before loop slice 1: the printer's parts become copper wire in the pack.
func _parts_to_copper() -> void:
	var n := ceili(parts / 2.0)
	parts = 0
	for i in n: MHItems.carried.append("copper")
	MHPack.sync()
	MHNotices.post("info", "Copper wire", "The printer's parts are copper wire in your pack now (%d)." % n, "log")

func n(key: String, fallback: float) -> float:
	return MHResources.revamp(key, fallback)

func core() -> RefCounted:
	var cabin: Node = world.get("cabin_life")
	return cabin.core if cabin != null else null

func water_l() -> float:
	return float(core().water_l) if core() != null else 0.0

func water_cap() -> float:
	return float(core().water_cap) if core() != null else 0.0

# ---------- the places ----------

func _place_sites(saved: Dictionary) -> void:
	# The old drop field placed the other threads round the pallets; with it
	# gone (1 Dec) only the ice wall, on a real ice scarp, is placed here.
	for spec in THREADS:
		var kind := str(spec[0])
		var state: Dictionary = saved.get(kind, {})
		var where := Vector3.INF
		var yaw := 0.0
		if state.has("at"):
			var p: Array = state.at
			where = Vector3(float(p[0]), float(p[1]), float(p[2]))
			yaw = float(state.get("yaw", 0.0))
		elif kind == "ice_wall" and not _near_ice(float(spec[1]), float(spec[2])).is_empty():
			var pick := _near_ice(float(spec[1]), float(spec[2]))
			where = pick.at
			yaw = float(pick.yaw)
		if is_inf(where.x): continue
		_add_site(kind, where, yaw, bool(state.get("seen", false)))

## The ice wall is one of the small ice scarps round home (B5: anchors
## near_ice_N.chip, at the foot of each face). The one nearest the middle of
## today's walk (nearest..furthest from the lander), and not the way the other
## threads lie, is the thread; the others are just ice to find. {} when none
## fits.
func _near_ice(nearest: float, furthest: float) -> Dictionary:
	var known: Node = world.get("known")
	var origin: Vector2 = known.origin as Vector2 if known != null else Vector2.ZERO
	var home: Vector3 = world.lander.global_position
	var aim := (nearest + furthest) * .5
	var best := {}
	var best_miss := INF
	for id in MHRegion.anchors():
		if not (id.begins_with("near_ice_") and id.ends_with(".chip")): continue
		var face_id := id.trim_suffix(".chip") + ".face"
		if not MHRegion.has_anchor(face_id): continue
		var chip := MHRegion.anchor_position(id) - origin
		var face := MHRegion.anchor_position(face_id) - origin
		var away := Vector2(chip.x - home.x, chip.y - home.z).length()
		if away < nearest or away > furthest: continue
		var miss := absf(away - aim)
		if miss < best_miss:
			best_miss = miss
			var out := chip - face   # local +Z looks out from the face
			best = {"at": Vector3(chip.x, MHSiteTerrain.height(chip.x, chip.y), chip.y), "yaw": atan2(out.x, out.y)}
	return best

func _add_site(kind: String, where: Vector3, yaw: float, seen: bool) -> void:
	var site: StaticBody3D = SITE.new()
	add_child(site)
	site.setup(self, kind, where, yaw, seen)
	sites[kind] = site

func region_at(p: Vector3) -> Vector2:
	var known: Node = world.get("known")
	return Vector2(p.x, p.z) + (known.origin as Vector2 if known != null else Vector2.ZERO)

## Every piece of storm debris strips for parts (not the boulders).
func _hook_salvage() -> void:
	for group in ["storm_debris", "drop_debris"]:
		for piece in get_tree().get_nodes_in_group(group):
			if not str((piece as Node).scene_file_path).contains("debris_"): continue
			if (piece as Node).get_node_or_null("Salvage") != null: continue
			var key := str(world.get_path_to(piece))
			var handle: StaticBody3D = SALVAGE.new()
			(piece as Node).add_child(handle)
			handle.setup(self, 0, stripped_keys.has(key))
			handle.set_meta("key", key)

## The cabin's water dispenser reads the tank.
func _hook_dispenser() -> void:
	for child in world.lander.get_children():
		if str(child.name).begins_with("Cabin_potable_water_dispenser"):
			child.set_meta("interaction_target", self)
			for body in child.find_children("*", "StaticBody3D", true, false): body.set_meta("interaction_target", self)

## The small supply crate by the airlock holds the rations (step 4a).
func _hook_ration_crate() -> void:
	for child in world.lander.get_children():
		if str(child.name).begins_with("Cabin_supply_crate_small"):
			var crate: Node = RATION_CRATE.new()
			crate.setup(self, child)
			return

## E at the ration crate: one pack eaten, hunger gone (scripts/body.gd).
func eat_ration() -> bool:
	if rations <= 0 or not MHGame.needs_food_water(): return false
	rations -= 1
	var body: Node = world.get("body")
	if body != null: body.eat()
	MHAudio.sfx("ration_eat", -4.0, .06)
	var notes: Node = world.get("notes")
	if notes != null:
		notes.answer("first_meal")
		if rations_carried <= 0: CARRY_FOOD.check_rations(world)
	MHNotices.post("valid", "Ate a ration", "%d pack%s left in the crate." % [rations, "" if rations == 1 else "s"], "log")
	return true

## Takes one pack for the suit's food bar; false when the crate's empty.
func take_ration() -> bool:
	if rations <= 0: return false
	rations -= 1
	return true

## Rations you carry: in your pockets until you're home.
func pocket_rations(count: int) -> void:
	rations_carried += count

func _stow_rations() -> void:
	if rations_carried <= 0 or not bool(world.lander.cabin_contains(world.player.global_position)): return
	rations += rations_carried
	MHNotices.post("valid", "Rations stowed", "Pallet 1's %d ration packs are in the cabin crate: %d in all." % [rations_carried, rations], "log")
	MHAudio.sfx("place", -6.0)
	rations_carried = 0
	var notes: Node = world.get("notes")
	if notes != null and notes.is_open("rations_low"): notes.let_go("rations_low")

func interaction_prompt() -> Dictionary:
	var c := core()
	if c == null: return {"label": "Cabin water"}
	var sols: float = c.water_sols()
	var out := {"label": "Cabin water · %.1f L · %s" % [float(c.water_l), "dry" if float(c.water_l) <= 0.0 else ("about %.1f sols" % sols)]}
	if CARRY_FOOD.on(): out["primary"] = "Fill a water pouch"
	return out

func interact(_actor: Node = null) -> bool:
	if not CARRY_FOOD.on(): return false
	MHNotices.post("info", "Cabin water", CARRY_FOOD.fill_pouch(world, "cabin"), "log")
	return true

# ---------- finding, chipping, carrying ----------

func _process(delta: float) -> void:
	if printing != "":
		_print_left -= delta
		if _print_left <= 0.0: _printed()
	_check -= delta
	if _check > 0.0 or world.get("player") == null: return
	_check = .5
	_note_held()
	var you: Vector3 = world.player.global_position
	_check_far(you)
	_stow_rations()
	_check_staging()
	for kind in sites:
		var site: Node = sites[kind]
		if not site.seen and you.distance_to(site.global_position) < SITE.SEEN_AT: see(site)
	var notes: Node = world.get("notes")
	var c := core()
	var hour := MHGame.sol_hour
	if notes != null and c != null:
		var sol := int(notes.call("_sol"))
		if not notes.is_settled("water") and not bool(c.water_recycled()):
			if float(c.water_l) <= 0.0: notes.think("water", "empty")
			elif float(c.water_l) < float(c.water_cap) * .5 or float(c.water_sols()) < 1.0:
				notes.think("water", "low", {"where": _ice_hint()})
	# The walker moves in the small hours once you've done enough.
	# (The guided chapters, version 2: Rao's pass finds its tracks by day instead, A6.)
	if _last_hour >= 0.0 and walker_due and not walker_moved and int(world.get("opening_version")) < 2 and _crossed(_last_hour, hour, WALKER_HOUR): walker_night()
	_last_hour = hour

static func _crossed(from: float, to: float, at: float) -> bool:
	if to >= from: return from < at and to >= at
	return from < at or to >= at

func _ice_hint() -> String:
	return " Frost forms in low ground at dawn. Ice under it, maybe."

# ---------- GAR-Y's night out (sol 2's dawn) ----------

## What GAR-Y calls a find before you've seen it.
const GARY_NAMES := {"frost": "GAR-Y · frost", "ice_wall": "GAR-Y · something big and cold", "iron": "GAR-Y · something metal"}

## Sol 2's morning, before it's told you: GAR-Y has finds to show.
func gary_report_ready() -> bool:
	if gary_reported or get_tree().get_first_node_in_group("gar_y") == null: return false
	if not world.has_method("opening_part") or int(world.opening_part()) != 2: return false
	return MHGame.sol_hour > 5.0 and MHGame.sol_hour < 18.0 and not _unseen().is_empty()

## "What did you find?": its night's scouting goes on your map and compass.
func gary_report() -> void:
	gary_reported = true
	var known: Node = world.get("known")
	for site in _unseen():
		if known != null: known.learn(site.id(), "find", region_at(site.global_position), str(GARY_NAMES.get(site.kind, "GAR-Y · a find")), "you", "gary")
	var notes: Node = world.get("notes")
	if notes != null: notes.think("gary_scouted")

func _unseen() -> Array:
	var out: Array = []
	for kind in ["frost", "ice_wall", "iron"]:
		if sites.has(kind) and not sites[kind].seen: out.append(sites[kind])
	return out

## "Show me": the nearest find GAR-Y marked that you haven't been to, or null.
func gary_mark_to_show(from: Vector3) -> Node:
	if not gary_reported: return null
	var best: Node = null
	for site in _unseen():
		if best == null or from.distance_to(site.global_position) < from.distance_to(best.global_position): best = site
	return best

## You come within sight of a thread: it joins Notes and your record.
func see(site: Node) -> void:
	site.seen = true
	var known: Node = world.get("known")
	if known != null:
		known.learn(site.id(), "find", region_at(site.global_position), str(SITE.NAMES.get(site.kind, "Find")), "you")
		known.rename(site.id(), str(SITE.NAMES.get(site.kind, "Find")))
	var notes: Node = world.get("notes")
	if notes == null: return
	if gary_reported and _unseen().is_empty() and notes.is_open("gary_scouted"): notes.answer("gary_scouted")
	match str(site.kind):
		"iron": notes.think("iron", "seen")
		"ice_wall": notes.think("ice_wall", "seen")
	if not _photo_nudged and site.kind != "frost":
		_photo_nudged = true
		notes.think("photo")

## A chunk came away (scripts/thread_site.gd): into your hands, or onto
## GAR-Y's sled if it's hitched up and close.
func chipped(site: Node) -> void:
	var kind := "rock" if str(site.kind) == "iron" else "ice"
	var kg := 2.0 if kind == "rock" else (n("ice_chunk_big_kg", 12.0) if prints.has("pick") else n("ice_chunk_kg", 8.0))
	var you: Node3D = world.player
	var gary: Node3D = world.get("scout_rover")
	if kind == "ice" and prints.has("hitch") and gary != null and is_instance_valid(gary) and gary.global_position.distance_to(you.global_position) < GARY_NEAR and sled_kg + kg <= n("sled_ice_kg", 48.0):
		sled_kg += kg
		gary.call("_say", "happy")
		MHNotices.post("info", "GAR-Y's sled", "%d kg of ice on GAR-Y's sled. At the lander, E on GAR-Y melts it." % roundi(sled_kg), "log")
		return
	var find := _spawn_find(kind, kg, str(site.kind), you.global_position)
	find.pick_up()

func _spawn_find(kind: String, kg: float, source: String, where: Vector3) -> Node:
	var find: StaticBody3D = FIND.new()
	add_child(find)
	find.setup(self, kind, kg, source)
	find.global_position = Vector3(where.x, MHSiteTerrain.height(where.x, where.z), where.z) if not world.lander.cabin_contains(where) else where
	return find

## E on the melter with ice: into the lander's tank.
func melt(find: Node) -> bool:
	var c := core()
	if c == null: return false
	var got: float = c.add_water(float(find.kg) * n("ice_melt_l_per_kg", .9))
	find.used_up()
	MHAudio.sfx("suit_fill", -6.0)
	MHNotices.post("valid", "Ice melted", "%.1f L into the lander's tank (now %.1f L)." % [got, float(c.water_l)], "log")
	var notes: Node = world.get("notes")
	if notes != null: notes.answer("water")
	done("water")
	return true

## E on GAR-Y by the lander with ice on its sled (scripts/companion_rover.gd).
func unload_sled() -> bool:
	var c := core()
	if c == null or sled_kg <= 0.0: return false
	var got: float = c.add_water(sled_kg * n("ice_melt_l_per_kg", .9))
	sled_kg = 0.0
	MHAudio.sfx("suit_fill", -6.0)
	MHNotices.post("valid", "GAR-Y's ice melted", "%.1f L into the lander's tank (now %.1f L)." % [got, float(c.water_l)], "log")
	var notes: Node = world.get("notes")
	if notes != null: notes.answer("water")
	done("water")
	done("tow")
	return true

func sled_ready(gary: Node3D) -> bool:
	return sled_kg > 0.0 and gary != null and gary.global_position.distance_to(world.lander.global_position) < SLED_REACH

## E on the bench with a sample: a closer look, and a Journal page.
func study(find: Node) -> bool:
	var source := str(find.source)
	var kind := str(find.kind)
	var notes: Node = world.get("notes")
	var sol := int(notes.call("_sol")) if notes != null else 1
	if not studied.has(source):
		studied[source] = true
		MHJournal.note(sol, _study_line(source))
		if notes != null:
			match source:
				"iron": notes.answer("iron")
				"ice_wall": notes.answer("ice_wall")
	bench.shelve(kind, source)
	find.used_up()
	MHAudio.sfx("place", -8.0)
	MHNotices.post("valid", "Under the lens", _study_line(source), "log")
	done("sample")
	return true

static func _study_line(source: String) -> String:
	match source:
		"iron": return "Under the lens the grey beads are haematite: iron oxide, grown in water that once soaked this ground. Iron for the taking, if I had anything to smelt it with."
		"ice_wall": return "The ice wall's chip is clear, with fine bands of dust, layer on layer: snow from another climate. There are tonnes of it out there."
		"frost": return "The hollow's ice is dusty and fine-grained: ground ice, frozen into the soil. Drinkable once it's melted and settled."
	return "Looked at it closely under the lens."

## Debris stripped (scripts/salvage_piece.gd).
func stripped(piece: Node) -> void:
	var wire := int(n("salvage_per_piece", 2.0))
	for i in wire: MHItems.carried.append("copper")   # loop slice 1: copper wire in the pack (loose if it's full)
	MHPack.sync()
	MHMaterials.add_salvage(MHMaterials.SALVAGE_PER_DEBRIS)   # A5: and salvage for the Print Shop
	stripped_keys[str(piece.get_meta("key", ""))] = true
	# 7 Dec playtest: it said only the wire, so the salvage went unnoticed.
	MHNotices.post("info", "Copper wire × %d · salvage +%s" % [wire, MHStyle.kg(roundi(MHMaterials.SALVAGE_PER_DEBRIS))], "%s Salvage store: %s." % [MHPack.line(), MHStyle.kg(roundi(MHMaterials.salvage_kg))], "log")
	var notes: Node = world.get("notes")
	if notes != null and _salvage_told(): notes.think("salvage")

## Version 2: the thought about the printer waits for Castellanos to raise
## it (day 2, the spares crate: data/radio/day2.txt d2_found).
func _salvage_told() -> bool:
	if int(world.get("opening_version")) < 2: return true
	var radio: Node = world.get("radio")
	return radio == null or (radio.heard as Dictionary).has("d2_found") or radio.flag("scrap_told")

# ---------- the tiny printer ----------

## A plan cartridge found (a pallet, a wreck): its plan comes up on the printer.
func learn_cartridge(id: String) -> void:
	if cartridges.has(id): return
	cartridges[id] = true
	MHNotices.post("info", "Plan cartridge", "The lander's printer can make %s now, from parts." % _plan_name(id), "log")

func _plan_cost(index: int) -> int:
	var spec: Array = PLANS[index]
	return int(n(str(spec[2]), float(spec[3])))

func recipe(id: String) -> Dictionary:
	return RECIPES.get(id, {})

# ---------- the material rule (6 Dec, docs/archive/design-notes/unlock-map.md) ----------
# Subnautica's: a recipe shows once you've held every material in it. Picking
# up a new kind of rock is how the printer grows.
var held := {}            # material kinds you've ever had in your pack
var recipes_told := {}    # recipes already announced
var far_walked := false   # been 300 m from the lander: beacon stakes make sense (6 Dec)
const FAR_WALK := 300.0

func _check_far(you: Vector3) -> void:
	if far_walked or Vector2(you.x - global_position.x, you.z - global_position.z).length() < FAR_WALK: return
	far_walked = true
	if not MHChapterOne.on(): return
	var notes: Node = world.get("notes")
	if notes != null: notes.think("far_walk")
	if recipe_known("beacon"):
		recipes_told["beacon"] = true
		MHNotices.post("valid", "New recipe at the suit printer", "Two beacon stakes, to mark a trail home.", "log")

## Whether you've met every material this recipe takes (always, outside the new rules).
func recipe_known(id: String) -> bool:
	if not MHChapterOne.on(): return true
	for kind in recipe(id):
		if not held.has(str(kind)) and MHItems.count(str(kind)) <= 0: return false
	return true

## New kinds in the pack join what you've held; any recipe that opens is told once.
func _note_held() -> void:
	var grew := false
	for kind in MHItems.carried:
		var k := str(kind)
		if k.begins_with("gear:") or held.has(k): continue
		held[k] = true
		grew = true
	if not held.has("ore") and MHItems.count("ore") > 0:   # iron-rich rock rides in the suit's ore bag (MHMaterials)
		held["ore"] = true
		grew = true
	if not grew or not MHChapterOne.on(): return
	var names: Array = []
	for i in _open_plans():
		var id := str(PLANS[int(i)][0])
		if recipes_told.has(id): continue
		recipes_told[id] = true
		names.append(str(PLANS[int(i)][1]))
	if names.is_empty(): return
	var line := ", ".join(names)
	MHNotices.post("valid", "New recipes at the suit printer", line.substr(0, 1).to_upper() + line.substr(1) + ".", "log")

func can_print(id: String) -> bool:
	return MHItems.short_of(recipe(id)).is_empty()

## What you're short of for a plan, and where to look: "1 silica (about 900 m north-east of the lander)".
func short_line(id: String) -> String:
	var bits: Array = []
	var field: Node = world.get("item_field")
	for kind in MHItems.short_of(recipe(id)):
		var where := ""
		if field != null:
			where = str(field.hint("ore" if kind == "ore" else kind))
		var what := "iron-rich rock" if kind == "ore" else MHItems.label(kind).to_lower()
		if kind == "copper" and where.is_empty(): where = "strip debris or wrecks"
		bits.append("%d %s%s" % [int(MHItems.short_of(recipe(id))[kind]), what, (" (" + where + ")") if not where.is_empty() else ""])
	return "Short: " + ", ".join(bits) if not bits.is_empty() else ""

## need_known false: also the ones whose materials you've never held (the
## printer lists them greyed, 6 Dec playtest: an empty printer looked broken).
func _open_plans(need_known := true) -> Array:
	var out: Array = []
	for i in PLANS.size():
		if prints.has(str(PLANS[i][0])) and not AGAIN.has(str(PLANS[i][0])): continue
		if AT_BENCH.has(str(PLANS[i][0])): continue   # slice 8: the Workshop's bench
		if CUT.has(str(PLANS[i][0])): continue
		if str(PLANS[i][0]) == "hitch" and not _gary_found(): continue   # nothing to hitch it to yet
		# The opening slice (version 3): the hitch bracket comes in the tools
		# pallet and you fit it to GAR-Y by hand (scripts/hitch_bracket.gd).
		if str(PLANS[i][0]) == "hitch" and int(world.get("opening_version")) >= 3: continue
		if str(PLANS[i][0]) == "seal" and not _seal_wanted(): continue
		if FOUND_PLANS.has(str(PLANS[i][0])) and not cartridges.has(str(PLANS[i][0])): continue
		if need_known and not recipe_known(str(PLANS[i][0])): continue   # 6 Dec: not until you've held its materials
		if str(PLANS[i][0]) == "beacon" and MHChapterOne.on() and not far_walked: continue   # nor stakes before you've been far
		if ADDON_PLANS.has(str(PLANS[i][0])):
			# The suit already has it, or one's waiting to go on.
			var suit: Node = world.get("suit")
			if suit != null and (suit.addons.has(str(PLANS[i][0])) or suit.waiting.has(str(PLANS[i][0]))): continue
			if MHItems.carried.has("gear:" + str(PLANS[i][0])): continue   # one's in your pack already
		out.append(i)
	return out

## Day 3 of version 2: Walker 1's split wheel seal, before it can walk home.
## The A6 rewrite (15 Nov) fixes Walker 1's wheel seal on the spot with the
## patch kit (scripts/walker.gd patch_seal), so the printed seal is never wanted.
func _seal_wanted() -> bool:
	return false

## GAR-Y met for real (not still out at work, waiting to be found on day 2).
func _gary_found() -> bool:
	if not bool(world.get("gary_met")): return false
	return true

## A plan Castellanos has just asked for (the hitch, the seal) comes up
## first on the printer, once; Next plan still cycles after that.
var _brought_up := {}
func _bring_up(open: Array) -> void:
	for id in ["hitch", "seal"]:
		if _brought_up.has(id): continue
		for i in open:
			if str(PLANS[int(i)][0]) == id:
				_brought_up[id] = true
				plan = int(i)
				return

func next_plan() -> void:
	var open := _open_plans()
	if open.is_empty(): return
	var at := open.find(plan)
	plan = int(open[(at + 1) % open.size()])
	MHAudio.sfx("ui_click", -6.0, .05)

func printer_prompt() -> Dictionary:
	var open := _open_plans()
	if printing != "": return {"label": "Tiny printer · printing %s" % _plan_name(printing)}
	if open.is_empty(): return {"label": "Suit printer · nothing left to print"}
	_bring_up(open)
	if not open.has(plan): plan = int(open[0])
	# E opens its screen (playtest 14 Nov); "plan" is what's first on it.
	var ready := open.filter(func(i): return can_print(str(PLANS[int(i)][0]))).size()
	return {"label": "Suit printer · %d ready to print from your pack" % ready, "primary": "Choose what to print", "plan": ""}

static func _plan_name(id: String) -> String:
	for spec in PLANS:
		if str(spec[0]) == id: return str(spec[1])
	return id

func print_now() -> bool:
	if printing != "": return false
	var open := _open_plans()
	if open.is_empty(): return false
	_bring_up(open)
	if not open.has(plan): plan = int(open[0])
	return print_plan(str(PLANS[plan][0]))

## The printer's screen (scripts/tiny_printer_screen.gd): what it can make.
## Each: {id, name, cost, state}: "ready", "short" (not enough parts),
## "locked" (a suit add-on whose cartridge you haven't found) or "printing".
func printer_rows() -> Array:
	var out: Array = []
	var open := _open_plans(false)
	_bring_up(_open_plans())
	for i in open:
		var id := str(PLANS[i][0])
		out.append({"id": id, "name": str(PLANS[i][1]), "cost": _plan_cost(i), "needs": MHItems.recipe_line(recipe(id)), "short": short_line(id),
			"state": "printing" if printing == id else ("ready" if can_print(id) else "short")})
	# Locked: the plans that need a cartridge you haven't found (slice 6: the
	# robots' data drives). Was every add-on, so the open ones showed twice.
	for id in FOUND_PLANS:
		if cartridges.has(id) or prints.has(id): continue
		var i := PLANS.map(func(spec): return str(spec[0])).find(id)
		out.append({"id": id, "name": str(PLANS[i][1]), "cost": _plan_cost(i), "needs": MHItems.recipe_line(recipe(id)), "short": "", "state": "locked"})
	return out

## Print one plan by id, if it's open and there are parts for it.
func print_plan(id: String) -> bool:
	if printing != "": return false
	var index := PLANS.map(func(spec): return str(spec[0])).find(id)
	if index < 0 or not _open_plans().has(index): return false
	plan = index
	if not can_print(id): return false
	var needs := recipe(id)
	for kind in needs: MHItems.take(str(kind), int(needs[kind]))
	MHPack.sync()
	printing = str(PLANS[plan][0])
	_print_left = PRINT_SECONDS
	bench.printing(true)
	MHAudio.sfx("mode_build", -10.0)
	return true

func _printed() -> void:
	var id := printing
	printing = ""
	prints[id] = true
	bench.printing(false)
	MHAudio.sfx("all_clear", -10.0)
	match id:
		"hitch":
			MHNotices.post("valid", "Printed: sled hitch", "GAR-Y can tow now. Anything too heavy to carry: bring GAR-Y close and E on it. Ice you chip with it close by goes on too.", "log")
			var thinking: Node = world.get("notes")
			if thinking != null and not (staged(_cartridge()) and staged(_pack())): thinking.think("staging")
		"pick": MHNotices.post("valid", "Printed: ice pick head", "Ice comes away in bigger chunks now.", "log")
		"seal":
			MHNotices.post("valid", "Printed: wheel seal", "GAR-Y will run it out to Walker 1 tonight. The walker fits it itself.", "log")
			var gary: Node3D = world.get("scout_rover")
			if gary != null and is_instance_valid(gary): gary.call("_say", "happy")
			var radio: Node = world.get("radio")
			if radio != null: radio.ring("d3_seal")
		"battery", "heater", "air_pack", "lamp", "boots", "big_bottle", "scrubber", "cape":
			# Loop slice 1: into the pack; you wear it from the Worn strip (I).
			MHItems.carried.append("gear:" + id)
			MHPack.sync()
			var mind: Node = world.get("notes")
			if id == "air_pack" and mind != null and mind.is_open("air_short"): mind.answer("air_short")
			MHNotices.post("valid", "Printed: %s" % MHItems.label("gear:" + id).to_lower(), "In your pack. Open it (I) and drag it onto its Worn slot to wear it.", "log")
		"beacon":
			var opening: Node = world.get("outposts")
			if opening != null and opening.has_method("first_print"): opening.first_print()
			MHItems.carried.append("beacon")
			MHItems.carried.append("beacon")
			MHPack.sync()
			MHNotices.post("valid", "Printed: two beacon stakes", "In your pack. Q on one (I) plants it where you stand; its light shows on your compass.", "log")
		"fertiliser":
			MHItems.carried.append("fertiliser")
			MHPack.sync()
			MHNotices.post("valid", "Printed: fertiliser", "In your pack. E on the grow cabinet's second action feeds it: twice as fast for three sols.", "log")
		"filter":
			if core() != null: core().recovers = FILTER_RECOVERS
			MHNotices.post("valid", "Printed: water filter", "Fitted in the lander's water loop: it gives back about %d%% of what you drink." % roundi(FILTER_RECOVERS * 100.0), "log")
		"bladder":
			_apply_bladder(true)
			MHNotices.post("valid", "Printed: water bladder", "The lander keeps %d L more water." % roundi(n("water_bladder_l", 6.0)), "log")
	var notes: Node = world.get("notes")
	if notes != null: notes.answer("salvage")
	done("print")

func _apply_bladder(fresh: bool) -> void:
	var c := core()
	if c == null: return
	var want := maxf(n("cabin_water_l", 7.5), 12.0) + n("water_bladder_l", 6.0)
	if fresh or float(c.water_cap) < want: c.water_cap = want

# ---------- the gate into 3c ----------

func done(job: String) -> void:
	if jobs.has(job): return
	jobs[job] = true
	var counted := 0
	for id in JOBS: if jobs.has(id): counted += 1
	if counted >= int(n("lifepod_jobs_for_walker", 3.0)): walker_due = true

# ---------- the module's cargo, staged by the lander ----------

## The old opening's air cartridge and power pack came in the storm's pallets
## (gone 1 Dec): none to stage now.
func _cartridge() -> Node3D:
	return null

func _pack() -> Node3D:
	return null

## Waiting by the lander (or already in the module).
func staged(item: Node3D) -> bool:
	if item == null: return true
	var where := str(item.where)
	if where in ["plugged", "laid"]: return true
	if where != "ground": return false
	var home: Vector3 = world.lander.global_position
	return Vector2(item.global_position.x - home.x, item.global_position.z - home.z).length() < STAGE_REACH

func _check_staging() -> void:
	if jobs.has("tow"): return
	# The opening slice (version 3) has no air cartridge or power pack to stage:
	# with both missing this read as staged at once ("Cargo staged" at touchdown).
	if int(world.get("opening_version")) >= 3: return
	var notes: Node = world.get("notes")
	var cart := _cartridge()
	if notes != null and cart != null and staged(cart) and notes.is_open("module_air"): notes.think("module_air", "staged")
	if staged(cart) and staged(_pack()):
		done("tow")
		if notes != null:
			notes.answer("staging")
			notes.answer("power_pallet")   # the power's home: that thought's done
		MHNotices.post("valid", "Cargo staged", "The module's air cartridge and power pack are waiting by the lander.", "log")

## Carrying cargo, E on a hitched GAR-Y: onto its sled (scripts/o2_cartridge.gd, power_pack.gd).
func sled_takes(target: Node) -> bool:
	return target != null and target.is_in_group("gar_y") and prints.has("hitch") and sled_cargo.size() < 2

func load_on_sled(item: Node3D, gary: Node3D) -> void:
	world.player.set_meta("load_speed", 1.0)
	var hud: Node = world.get("explore_hud")
	if hud != null: hud.hide_equipment_note("Carrying")
	item.where = "sled"
	item.reachable(false)
	item.get_parent().remove_child(item)
	gary.add_child(item)
	item.position = Vector3(0, .32, .85 + .55 * sled_cargo.size())   # behind it (its front is -Z)
	item.rotation = Vector3(0, PI * .5, 0)
	sled_cargo.append(item)
	MHAudio.sfx("suit_clamp", -6.0)
	gary.call("_say", "happy")
	if gary.has_method("order"): gary.order("come")
	MHNotices.post("info", "On GAR-Y's sled", "GAR-Y tows it now. Home by the lander or your base, E on GAR-Y unloads it; then E on the crate opens it.", "log")

## 23 Nov playtest: the cargo comes off wherever you are (it only came off
## by the lander or a base, so the power module was stuck on the sled out at
## Walker 1). Away from the lander it's set down just behind GAR-Y.
func cargo_ready(gary: Node3D) -> bool:
	if gary == null: return false
	return sled_cargo.any(func(item): return item != null and is_instance_valid(item))

## The power module on the sled with GAR-Y beside Walker 1: E on GAR-Y plugs
## it straight in (scripts/power_module.gd).
func sled_module_for_walker(gary: Node3D) -> Node:
	if gary == null: return null
	for item in sled_cargo:
		if item != null and is_instance_valid(item) and item.is_in_group("power_module") and item.get_parent() == gary and item.near_walker(): return item
	return null

## E on GAR-Y by the lander: the cargo comes off, set down side by side.
func unload_cargo() -> void:
	var i := 0
	var gary: Node3D = sled_cargo[0].get_parent() as Node3D if not sled_cargo.is_empty() and is_instance_valid(sled_cargo[0]) else null
	var at_lander: bool = gary == null or gary.global_position.distance_to(world.lander.global_position) < SLED_REACH
	for item in sled_cargo:
		if item == null or not is_instance_valid(item): continue
		var home: Node = item.get("drop") if item.get("drop") != null else item.get("site")
		var behind: Vector3 = gary.global_position + gary.global_basis.z * (2.2 + 1.6 * i) if gary != null else Vector3.ZERO
		item.get_parent().remove_child(item)
		home.add_child(item)
		var at: Vector3 = world.lander.to_global(Vector3(-3.4 - 1.6 * i, 0, -6.6)) if at_lander else behind
		item.global_position = Vector3(at.x, MHSiteTerrain.height(at.x, at.z), at.z)
		item.rotation = Vector3(0, world.lander.rotation.y, 0)
		item.where = "ground"
		item.reachable(true)
		# Off the sled and left on the ground: on the compass (scripts/power_module.gd).
		var known_left: Node = world.get("known")
		if known_left != null and item.get_script() != null and (item.get_script() as Script).get_script_constant_map().has("LEFT_ID"): known_left.set_down(str(item.LEFT_ID), "Power module", item.global_position)
		i += 1
	sled_cargo.clear()
	MHAudio.sfx("place", -6.0)
	_check_staging()

## In the small hours: something big moves out on the flats (3c follows it).
func walker_night() -> void:
	walker_moved = true
	var notes: Node = world.get("notes")
	if notes != null: notes.think("night_sound")
	var walker: Node = world.get("walker")
	if walker != null: walker.lay_tracks()   # 3c: it came close, then wandered off

func export_state() -> Dictionary:
	var site_state := {}
	for kind in sites: site_state[kind] = sites[kind].export_state()
	var finds: Array = []
	for find in get_tree().get_nodes_in_group("carried_find"):
		if not (find as Node).is_queued_for_deletion(): finds.append(find.export_state())
	return {"far_walked": far_walked, "held": held.keys(), "recipes_told": recipes_told.keys(), "parts": parts, "prints": prints.keys(), "cartridges": cartridges.keys(), "jobs": jobs.keys(), "studied": studied.keys(), "stripped": stripped_keys.keys(),
		"sled_kg": sled_kg, "walker_due": walker_due, "walker_moved": walker_moved, "photo_nudged": _photo_nudged, "gary_reported": gary_reported, "rations": rations, "rations_carried": rations_carried, "sites": site_state, "finds": finds}
