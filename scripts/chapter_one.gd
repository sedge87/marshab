class_name MHChapterOne
extends RefCounted
const MHPack := preload("res://scripts/pack.gd")
const MHLocker := preload("res://scripts/locker.gd")
const MHItems := preload("res://scripts/items.gd")
const MHFinds := preload("res://scripts/finds.gd")

## The start and chapter one (core-loop step 4, docs/archive/design-notes/start-and-chapter-one.md):
## the precursor crates instead of a tonnes budget, plans and the fabricator,
## stores shown as sols left with a soft net, and the four self-sufficiency
## steps (ice, water, oxygen, food) that end chapter one.
##
## Survival and Freedom only. Creative and Missions are unchanged, and a save
## from before step 4 loads "as already supplied" (older_rules).
##
## How the cargo maths stays one system: non-printable equipment (and the
## non-printable site parts, ZONE_STOCK) costs no Earth cargo under these
## rules. Crate copies are free to place (stock, less what's placed, so
## removing something puts it back). The fabricator makes the plan: its first
## job makes one copy and puts the item on the build bar for good; after that
## each extra copy takes its feedstock as it's placed, and
## gives them back when it's removed (settle()). The Earth budget is only the
## hull kit from the shells crate, which printable shells, windows and
## partitions use after any printed material.

const MHResources := preload("res://scripts/mh_resources.gd")
const MANIFEST_PATH := "res://data/precursor_manifest.json"
const PLANS_PATH := "res://data/plans.json"
## Site parts that need stock, by zone kind.
const ZONE_STOCK := {"airlock": "airlock", "solar": "solar_array", "reactor": "surface_reactor", "ice_extractor": "ice_drill", "regolith_intake": "regolith_intake", "atmosphere_processor": "atmosphere_processor"}
const ZONE_STOCK_LABELS := {"airlock": "Airlock", "solar_array": "Solar Array", "surface_reactor": "Compact Reactor", "ice_drill": "Rodwell", "regolith_intake": "Regolith Intake", "atmosphere_processor": "Atmosphere Processor"}
const STEPS := ["ice", "water", "oxygen", "food"]
const FOOD_LOOP_KNOWN := ["grow_tray", "galley_kitchenette"]
## The fabricator's one standing job: spares kits for servicing and repairs
## (habitat_wear.gd). Always known; each job makes KITS_PER_JOB.
const SPARES_KIT := "spares_kit"
const KITS_PER_JOB := 2
## 23 Nov: the Print Shop prints from iron and salvage; regolith only grows
## the base (rooms, corridors, the site plan).
const KIT_COST := {"feedstock_kg": 0.0, "metal_kg": 3.0, "salvage_kg": 1.0, "hours": 2.0}
## The pit prototype's line kit (docs/archive/design-notes/pit-prototype.md §4): one 40 m rope and
## two anchors, printed as often as you like, straight into your kit
## (scripts/rope_routes.gd). Known in the pit prototype, or once handed over.
const LINE_KIT := "line_kit"
const LINE_KIT_COST := {"feedstock_kg": 0.0, "metal_kg": 8.0, "salvage_kg": 4.0, "hours": 2.0}
static func repeatable(id: String) -> bool:
	return id == SPARES_KIT or id == LINE_KIT
## Chunk 3 (docs/archive/design-notes/assets-chunk3-review.md): hand-sized parts. Each fits the
## Print Shop's build plate (0.65 x 0.32 m) and comes out in its output
## drawer: E at the printer takes it (scripts/fabricator.gd). One of each,
## and only once the story hands you its plan (known[id], set by the
## opening slice). Bigger things still go to the build bar, assembled where
## they're placed. Hours are the plan's (x PRINT_PACE like the rest).
const HAND := {
	"beacon_connector": {"label": "Beacon connector", "metal_kg": 3.0, "salvage_kg": 1.0, "hours": .7,
		"says": "A new connector for the pad beacon's torn lead. About 12 cm: it rides in your field kit."},
	"wind_logger": {"label": "Wind logger", "metal_kg": 6.0, "salvage_kg": 3.0, "hours": .8,
		"says": "A folding tripod with cups, a vane and a logger box (chunk 4, Devan's ask). It rides in kit slot five."},
	"radar_sled_fittings": {"label": "Survey sled fittings", "metal_kg": 70.0, "salvage_kg": 70.0, "hours": 16.0,
		"says": "The skid shoes, tow clevis and the antenna's electronics box for Tamsin's sled. Iron for the hardware, salvage for the electronics."},
}
## Furniture and small parts without their own numbers: 2-5 kg of iron by size.
const SMALL_IRON_MIN := 2.0
const SMALL_IRON_MAX := 5.0
const SMALL_IRON_PER_CARGO_KG := 1.0 / 30.0
## Feedstock is the one thing printing uses (playtest, 2 Nov: Earth parts are
## gone). Besides the crate and recycling, a running regolith intake makes it,
## and each wave of crew lands with more (data/resources.json).
const OLD_SAVE_TOP_UP := 1500.0
## Prints take an eighth of the plan's time, at least five minutes (§13.4).
const PRINT_PACE := .125
const MIN_PRINT_HOURS := 5.0 / 60.0
## 6 Dec resources pass: prints take real seconds, like Subnautica's
## fabricator ("if you have the stuff, you have the thing"). A plan's own
## hours (1-20) only set where it falls between these.
const PRINT_SECONDS_MIN := 5.0
const PRINT_SECONDS_MAX := 20.0

## A plan's own hours as print time: 5-20 real seconds, in game hours.
static func print_hours(plan_hours: float) -> float:
	var t := clampf((plan_hours - 1.0) / 19.0, 0.0, 1.0)
	return lerpf(PRINT_SECONDS_MIN, PRINT_SECONDS_MAX, t) / real_seconds_per_hour()

## Real seconds one game hour lasts, on average over a sol.
static func real_seconds_per_hour() -> float:
	return maxf(1.0, MHResources.revamp("sol_real_minutes", 30.0) * 60.0 / 24.0)
const QUEUE_MAX := 5
const STEP_LABELS := {"ice": "Ice found", "water": "Water self-sufficient", "oxygen": "Oxygen self-sufficient", "food": "Food self-sufficient"}
## A core this rich is a find (the same line GAR-Y flags at).
const GOOD_CORE := .25
## Under this a core comes up dry (the extractor's own limit).
const DRY_CORE := .12
## Hours of clean extractor water before it counts as tested.
const WATER_TEST_HOURS := 12.0
## The food step, by hand: a regolith sample bagged with the corer, washed
## at the Workshop Bench (this much water), then a test seed planted there;
## a seedling after this many hours is the discovery.
const WASH_WATER_L := 20.0
const SOIL_TEST_HOURS := 24.0
const RESERVE_SOLS := 10.0
const EMERGENCY_SOLS := 30.0
const EMERGENCY_HOURS := 72.0

## Off until the menu starts a new game (reset()) or a step-4 save loads, so
## a world started any other way (tests, the menu backdrop) keeps the old rules.
static var older_rules := true
## The old chapter one's two cargo landers of crates. Off for new games since
## the revamp (systems-and-items §14 step 2): your cargo comes on pallets
## scattered by the storm instead. Saves from before keep theirs.
static var crates_landing := false
static var unpacked: Dictionary = {}     # crate id -> true
static var stock: Dictionary = {}        # id -> count landed or made (placed ones included)
static var shell_kg := 0
## The regolith store (the intake's output; named feedstock before 23 Nov).
static var feedstock_kg := 0.0
## Regolith built into the site plan so far (settle_regolith); -1 for a save
## from before, which takes what's already built as paid.
static var regolith_paid := 0
static var glazing_paid := 0    # loop slice 5: hydroponics rooms whose silica glazing is paid
static var known: Dictionary = {}        # plan id -> how it came ("sent", "discovered")
## Each Print Shop's work (docs/archive/design-notes/start-and-chapter-one.md §13.5): placement id
## -> {current: {id, hours_left, hours} or {}, queue: [plan ids]}.
static var jobs: Dictionary = {}
static var made: Dictionary = {}         # id -> true once the fabricator has made one
## Chunk 3: a finished hand part waiting in a printer's drawer (placement id
## -> part id), and the hand parts you've taken out (id -> true).
static var tray: Dictionary = {}
static var parts: Dictionary = {}
static var paid: Dictionary = {}         # id -> copies placed beyond stock, paid for from the stores
static var has_corer := false
static var has_hammer := false   # the rock hammer, in your field kit
static var cores: Array = []             # [{x, z, depth_m, purity}]
static var steps: Dictionary = {}        # step -> sim hours it was met
static var finished_at := -1.0
static var stores_landed := false
static var reserve_used := false
static var emergency_eta := -1.0         # sim hours an emergency lander lands, -1: none due
static var said: Dictionary = {}
static var water_hours := 0.0
static var soil := ""                   # the food step: "", "bagged", "washed", "potted"
static var soil_potted_at := -1.0
static var lander_spots: Array = []     # the two cargo landers: [{position, yaw}]
static var _manifest: Dictionary = {}
static var _plans: Dictionary = {}

# ---------- rules ----------

static func on() -> bool:
	return new_rules() and str(MHGame.rule("cargo")) == "crates"

## A new game in free play (not Missions, an older save or Showcase): samples,
## the journal and Mission Control's story run, crates or not (Creative too).
static func new_rules() -> bool:
	return not older_rules and not MHGame.showcase

## A new game: the crates are all still packed.
static func reset() -> void:
	older_rules = false
	unpacked = {}; stock = {}; shell_kg = 0; feedstock_kg = 0.0; regolith_paid = 0; glazing_paid = 0
	known = {}; jobs = {}; made = {}; paid = {}; tray = {}; parts = {}; has_corer = false; has_hammer = false; cores = []; steps = {}; finished_at = -1.0
	stores_landed = false; reserve_used = false; emergency_eta = -1.0; said = {}
	water_hours = 0.0; soil = ""; soil_potted_at = -1.0; lander_spots = []
	crates_landing = false
	MHSamples.reset()   # step 5's samples and journal start with the chapter
	MHPack.reset()
	MHLocker.reset()
	MHItems.reset()
	MHMaterials.reset() # A5: metal and salvage come with the Print Shop's stock crate
	MHGreenhouse.reset()
	MHRoomTypes.reset() # no core upgrades fitted yet
	preload("res://scripts/machine_tiers.gd").reset()   # 6 Dec: no Mk II known
	MHCrewPlan.reset()  # you're alone; Earth's crew plan comes when the chapter ends
	MHJournal.reset()

static func export_state() -> Dictionary:
	return {"older_rules": older_rules, "crates": crates_landing, "unpacked": unpacked.duplicate(), "stock": stock.duplicate(), "shell_kg": shell_kg,
		"feedstock_kg": feedstock_kg, "regolith_paid": regolith_paid, "glazing_paid": glazing_paid, "known": known.duplicate(), "jobs": jobs.duplicate(true),
		"made": made.duplicate(), "paid": paid.duplicate(), "tray": tray.duplicate(), "parts": parts.duplicate(),
		"has_corer": has_corer, "has_hammer": has_hammer, "cores": cores.duplicate(true), "steps": steps.duplicate(), "finished_at": finished_at,
		"stores_landed": stores_landed, "reserve_used": reserve_used, "emergency_eta": emergency_eta, "said": said.duplicate(),
		"water_hours": water_hours, "soil": soil, "soil_potted_at": soil_potted_at, "lander_spots": lander_spots.duplicate(true), "crew_plan": MHCrewPlan.export_state(), "rooms": MHRoomTypes.export_state(),
		"tiers": preload("res://scripts/machine_tiers.gd").export_state(), "materials": MHMaterials.export_state(), "greenhouse": MHGreenhouse.export_state()}

## A loaded save. One from before step 4 has no "chapter_one" and plays as
## already supplied: every plan known, no crates, the old cargo budget.
static func load_state(state: Dictionary, has_section: bool) -> void:
	reset()
	MHCrewPlan.load_state(state.get("crew_plan", {}))   # older chapter saves: the bunk-based crew, no plan
	MHRoomTypes.load_state(state.get("rooms", {}))
	preload("res://scripts/machine_tiers.gd").load_state(state.get("tiers", {}))
	if not has_section:
		older_rules = true
		return
	older_rules = bool(state.get("older_rules", false))
	crates_landing = bool(state.get("crates", true))   # saved before the revamp: they had crates
	unpacked = (state.get("unpacked", {}) as Dictionary).duplicate()
	for key in (state.get("stock", {}) as Dictionary): stock[str(key)] = int(state.stock[key])
	shell_kg = int(state.get("shell_kg", 0))
	feedstock_kg = float(state.get("feedstock_kg", 0.0))
	regolith_paid = int(state.get("regolith_paid", -1))
	glazing_paid = int(state.get("glazing_paid", -1))
	# Saved when printing also took Earth parts: the crate was 1,500 kg then,
	# 3,000 now, so an unpacked one gets the difference.
	if state.has("earth_parts") and unpacked.has("fabricator_stock"): feedstock_kg += OLD_SAVE_TOP_UP
	known = (state.get("known", {}) as Dictionary).duplicate()
	jobs = (state.get("jobs", {}) as Dictionary).duplicate(true)
	# Saved with one job for the whole base: it goes to the first Print Shop
	# (key "", settled on the first tick), at the new pace.
	var old_job: Dictionary = state.get("job", {})
	if not old_job.is_empty():
		var hours := float(plan_cost(str(old_job.id)).hours)
		jobs[""] = {"current": {"id": str(old_job.id), "hours_left": minf(float(old_job.get("hours_left", hours)), hours), "hours": hours}, "queue": []}
	for key in (state.get("paid", {}) as Dictionary): paid[str(key)] = int(state.paid[key])
	tray = (state.get("tray", {}) as Dictionary).duplicate()
	parts = (state.get("parts", {}) as Dictionary).duplicate()
	if state.has("made"):
		for key in (state.made as Dictionary): made[str(key)] = true
	else:
		# Saved before plans: anything with more stock than its crates gave was made.
		var from_crates := crate_counts()
		for id in stock:
			if int(stock[id]) > int(from_crates.get(id, 0)): made[str(id)] = true
	has_corer = bool(state.get("has_corer", false))
	has_hammer = bool(state.get("has_hammer", false))
	# Saved before story plans arrived printed: they get their first copy now.
	for id in known: _give_first(str(id))
	cores = (state.get("cores", []) as Array).duplicate(true)
	steps = (state.get("steps", {}) as Dictionary).duplicate()
	finished_at = float(state.get("finished_at", -1.0))
	stores_landed = bool(state.get("stores_landed", false))
	reserve_used = bool(state.get("reserve_used", false))
	emergency_eta = float(state.get("emergency_eta", -1.0))
	said = (state.get("said", {}) as Dictionary).duplicate()
	water_hours = float(state.get("water_hours", 0.0))
	soil = str(state.get("soil", ""))
	soil_potted_at = float(state.get("soil_potted_at", -1.0))
	lander_spots = (state.get("lander_spots", []) as Array).duplicate(true)
	# A5: metal and salvage (a save from before them gets a full store of each,
	# and keeps the Lab's microscope and spectrometer plans).
	MHMaterials.load_state(state.get("materials", {}))
	MHGreenhouse.load_state(state.get("greenhouse", {}))
	if not state.has("materials"):
		for id in ["microscope_station", "spectrometer", "bake_oven"]: known[id] = "discovered"

# ---------- the crates ----------

static func manifest() -> Dictionary:
	if _manifest.is_empty() and FileAccess.file_exists(MANIFEST_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
		if parsed is Dictionary: _manifest = parsed
	return _manifest

static func crates() -> Array:
	return manifest().get("crates", [])

static func crate(id: String) -> Dictionary:
	for entry in crates():
		if str(entry.id) == id: return entry
	return {}

## The E-inspect card: a short manifest (the crates carry no lettering).
static func manifest_lines(crate_id: String) -> Array:
	var lines: Array = []
	var contents: Dictionary = crate(crate_id).get("contents", {})
	for key in contents:
		match str(key):
			"_shell_kg": lines.append("Old hull kit · %s" % MHStyle.kg(int(contents[key])))
			"_feedstock_kg": lines.append("Regolith · %s" % MHStyle.kg(int(contents[key])))
			"_metal_kg": lines.append("Metal stock · %s" % MHStyle.kg(int(contents[key])))
			"_salvage_kg": lines.append("Salvage · %s" % MHStyle.kg(int(contents[key])))
			"_hand_corer": lines.append("Sampling kit (corer, scoop, sample case)")
			_: lines.append("%s%s" % [label(str(key)), " ×%d" % int(contents[key]) if int(contents[key]) > 1 else ""])
	return lines

static func unpack(crate_id: String) -> bool:
	if unpacked.has(crate_id) or crate(crate_id).is_empty(): return false
	unpacked[crate_id] = true
	var contents: Dictionary = crate(crate_id).get("contents", {})
	for key in contents:
		match str(key):
			"_shell_kg": shell_kg += int(contents[key])
			"_feedstock_kg": feedstock_kg += float(contents[key])
			"_metal_kg": MHMaterials.metal_kg += float(contents[key])
			"_salvage_kg": MHMaterials.salvage_kg += float(contents[key])
			"_hand_corer": has_corer = true
			_: stock[str(key)] = int(stock.get(str(key), 0)) + int(contents[key])
	return true

## Copies the unpacked crates gave: {id: count}.
static func crate_counts() -> Dictionary:
	var out := {}
	for crate_id in unpacked:
		var contents: Dictionary = crate(str(crate_id)).get("contents", {})
		for key in contents:
			if not str(key).begins_with("_"): out[str(key)] = int(out.get(str(key), 0)) + int(contents[key])
	return out

static func crates_left() -> int:
	return crates().filter(func(c): return not unpacked.has(str(c.id))).size()

# ---------- stock ----------

static func label(id: String) -> String:
	if id == SPARES_KIT: return "Spares kits (%d)" % KITS_PER_JOB
	if id == LINE_KIT: return "Line kit"
	if ZONE_STOCK_LABELS.has(id): return str(ZONE_STOCK_LABELS[id])
	if HAND.has(id): return str(HAND[id].label)
	return str(EquipmentCatalog.get_entry(id).get("label", id.capitalize()))

## Whether placing this needs stock under these rules (printable things and
## the free groups don't).
static func needs_stock(id: String) -> bool:
	if not on(): return false
	if id == "survey_mast": return true # Functional upgrade, not a free exterior prop.
	if ZONE_STOCK_LABELS.has(id): return true
	var entry := EquipmentCatalog.get_entry(id)
	if entry.is_empty() or bool(entry.get("printable", false)): return false
	return not (plans_data().get("free_groups", []) as Array).has(str(entry.get("group", "")))

static func placed_count(id: String, builder: Object) -> int:
	if builder == null: return 0
	var count := 0
	# Survey masts use the same printed-copy accounting as indoor equipment.
	if id == "survey_mast":
		for item in builder.get("placed_surface"):
			if str(item.get("id", "")) == id: count += 1
	var kind := ""
	for zone_kind in ZONE_STOCK:
		if ZONE_STOCK[zone_kind] == id: kind = zone_kind
	if not kind.is_empty():
		for zone in builder.get("zones"):
			if str(zone.get("kind", "")) == kind: count += 1
		return count
	for list_name in ["placed_interior", "placed_equipment"]:
		for item in builder.get(list_name):
			if str(item.get("id", "")) == id: count += 1
	return count

## Free copies: from crates, the fabricator's first, and the key piece each
## new room brings (scripts/room_types.gd; worked out from the rooms, so
## removing a room takes its key piece back).
static func free_copies(id: String, builder: Object) -> int:
	return int(stock.get(id, 0)) + MHRoomTypes.key_grants(id, builder)

## Free copies not yet placed.
static func available(id: String, builder: Object) -> int:
	return maxi(0, free_copies(id, builder) - placed_count(id, builder))

## Free copies ready to place: {id: count}.
static func ready_to_place(builder: Object) -> Dictionary:
	var out := {}
	var ids: Array = stock.keys()
	for kind in MHRoomTypes.ROOMS:
		var key := MHRoomTypes.key_of(str(kind))
		if not ids.has(key) and MHRoomTypes.key_grants(key, builder) > 0: ids.append(key)
	for id in ids:
		var left := available(str(id), builder)
		if left > 0: out[str(id)] = left
	return out

## Everything on the Unpacked tab: free copies and anything the fabricator has made.
static func on_build_bar(builder: Object) -> Array:
	var out: Array = ready_to_place(builder).keys()
	for id in made:
		if not out.has(id): out.append(id)
	return out

## Copies placed beyond the free ones take their feedstock;
## removing one gives them back. Worked out from what's placed, so every way
## of placing, removing or undoing is covered.
static func settle(builder: Object) -> void:
	if not on() or builder == null: return
	var ids: Array = made.keys()
	for id in paid:
		if not ids.has(id): ids.append(id)
	for id in ids:
		var want := maxi(0, placed_count(str(id), builder) - free_copies(str(id), builder))
		var diff := want - int(paid.get(id, 0))
		if diff == 0: continue
		var cost := plan_cost(str(id))
		feedstock_kg = maxf(0.0, feedstock_kg - float(cost.feedstock_kg) * diff)
		MHMaterials.pay(cost, diff)
		if want > 0: paid[id] = want
		else: paid.erase(id)

## 23 Nov: the site plan's regolith, worked out from what's planned (like
## settle), so placing takes it from the store and removing gives it back.
## Loop slice 5: rooms that need named finds as well as regolith (the
## hydroponics room's glass glazing, from silica). Paid as the room's placed,
## given back (into the pack) when it's taken down, like settle_regolith.
const ROOM_FINDS := {"hydroponics": {"silica": 4}}
static func settle_glazing(builder: Object) -> void:
	if not on() or builder == null: return
	var want := 0
	for zone in builder.get("zones"):
		if str(zone.get("kind", "")) == "hydroponics": want += 1
	if glazing_paid < 0: glazing_paid = want   # a save from before: what's built was paid
	var items: Dictionary = ROOM_FINDS.hydroponics
	while glazing_paid < want:
		if not MHFinds.take(items, builder, _you(builder)): break   # short: placing was refused anyway
		glazing_paid += 1
	while glazing_paid > want:
		MHFinds.give_back(items)
		glazing_paid -= 1

## Where you are (the lockers near you count for a room's finds).
static func _you(builder: Object) -> Vector3:
	var world: Variant = builder.get("world") if builder != null else null
	var player: Variant = (world as Node).get("player") if world is Node else null
	return (player as Node3D).global_position if player is Node3D else Vector3.INF

static func _field(builder: Object) -> Object:
	var world: Variant = builder.get("world") if builder != null else null
	return (world as Node).get("item_field") if world is Node else null

static func settle_regolith(builder: Object) -> void:
	if not on() or builder == null or not builder.has_method("total_cargo"): return
	var want := maxi(0, int(builder.total_cargo()) - shell_kg)
	if regolith_paid < 0: regolith_paid = want   # a save from before: what's built was paid
	var diff := want - regolith_paid
	if diff == 0: return
	feedstock_kg = maxf(0.0, feedstock_kg - float(diff))
	regolith_paid = want

## Empty when this can be placed; otherwise what to do about it.
static func item_reason(id: String, builder: Object) -> String:
	if not needs_stock(id): return ""
	settle(builder)
	if available(id, builder) > 0: return ""
	if not plan_known(id): return plan_hint(id)
	if not made.has(id): return "Print the first one at the Print Shop"
	return MHMaterials.short_of(plan_cost(id))

static func zone_reason(kind: String, builder: Object) -> String:
	if on() and ROOM_FINDS.has(kind):
		var finds := MHFinds.short_line(ROOM_FINDS[kind], builder, _you(builder), _field(builder))
		if not finds.is_empty(): return "Its glazing needs %s. %s" % [MHFinds.line(ROOM_FINDS[kind]), finds]
	if not on() or not ZONE_STOCK.has(kind): return ""
	return item_reason(str(ZONE_STOCK[kind]), builder)

## Build-bar card line: "×2 ready", "30 kg", "MAKE FIRST", "NO PLAN".
static func card_line(id: String, builder: Object) -> String:
	if not needs_stock(id): return ""
	var left := available(id, builder)
	if left > 0: return "×%d ready" % left
	if made.has(id):
		return MHMaterials.cost_line(plan_cost(id))
	if not plan_known(id): return "NO PLAN"
	return "MAKE FIRST"

# ---------- plans ----------

static func plans_data() -> Dictionary:
	if _plans.is_empty() and FileAccess.file_exists(PLANS_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PLANS_PATH))
		if parsed is Dictionary: _plans = parsed
	return _plans

static func plan(id: String) -> Dictionary:
	return (plans_data().get("plans", {}) as Dictionary).get(id, {})

## 6 Dec Print Shop audit: a plan with no entry is found, not brought (the
## old default put ~90 plans on sol 1). The sol-1 basics say "brought".
static func plan_source(id: String) -> String:
	if id == SPARES_KIT or id == LINE_KIT: return "brought"
	return str(plan(id).get("source", "found"))

## What the Print Shop says about a plan (data/print_shop.json): kind
## (machine, decor, later, fixture), does, why. {} if it isn't listed.
const SHOP_INFO_PATH := "res://data/print_shop.json"
static var _shop_info: Dictionary = {}
static func shop_info(id: String) -> Dictionary:
	if _shop_info.is_empty() and FileAccess.file_exists(SHOP_INFO_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(SHOP_INFO_PATH))
		if parsed is Dictionary: _shop_info = parsed
	return (_shop_info.get("items", {}) as Dictionary).get(id, {})

## Whether the Print Shop lists this plan at all: "later" plans wait for
## their job (audit §4), fixtures come with something else.
static func shop_lists(id: String) -> bool:
	return not (str(shop_info(id).get("kind", "")) in ["later", "fixture"])

static func plan_known(id: String) -> bool:
	if HAND.has(id): return known.has(id)   # the story hands these over
	# F2 (docs/archive/design-notes/food-loop-rundown.md): in the food loop you grow and cook your
	# own from the start, as Subnautica lets you cook from day one.
	if id in FOOD_LOOP_KNOWN and preload("res://scripts/base_water.gd").on(): return true
	if str(MHGame.rule("plans")) == "all" or plan_source(id) == "brought": return true
	return known.has(id)

## How to get a plan you don't have.
static func plan_hint(id: String) -> String:
	var after := str(plan(id).get("after", ""))
	if plan_source(id) == "discovered":
		return {"ice": "Plan: find ice (GAR-Y's survey, then a core)", "water": "Plan: test the ice extractor's water",
			"oxygen": "Plan: make enough water to split", "food": "Plan: wash regolith of perchlorate"}.get(after, "Plan: a discovery")
	# 6 Dec: Mission Control sends nothing (docs/archive/design-notes/timed-plans-pass.md).
	if after.begins_with("scan:"):
		var where := str((preload("res://scripts/slate_lens.gd").scannables_data().get(after.trim_prefix("scan:"), {}) as Dictionary).get("where", "one"))
		return "Plan: scan %s with the slate (hold C, Scan) and walk round it" % where
	if after.begins_with("partial:"): return "Plan: an idea comes when the Lab can't fully read a find"
	if after.begins_with("discovery:"): return "Plan: an idea comes after a find"
	if (preload("res://scripts/fragments.gd").plans() as Dictionary).has(id): return "Plan: scan pieces of it by the robots' stalled units"
	if plan_source(id) == "found": return "Plan: on a data drive at a robot stop"
	return "Plan: not found yet"

## Plans that arrive when something happens; returns the ids that just came.
static func learn_after(event: String) -> Array:
	var learned: Array = []
	var all: Dictionary = plans_data().get("plans", {})
	for id in all:
		var hit: bool = str(all[id].get("after", "")) == event or (all[id].get("after_any", []) as Array).has(event)
		if hit and not known.has(id):
			known[id] = str(all[id].get("source", "sent"))
			if SURVIVAL_FIRST.has(str(id)): _give_first(str(id))
			learned.append(str(id))
			for kind in MHRoomTypes.opened_by(str(id)):   # 6 Dec: a room appears when its machine's found
				MHNotices.post("valid", "New room: %s" % MHRoomTypes.label(kind), "The %s plan is yours. Plan a %s at the Site terminal, print the %s and put it in." % [label(str(id)), MHRoomTypes.label(kind), label(str(id))], "log")
	return learned

## 6 Dec (docs/archive/design-notes/timed-plans-pass.md): learning a plan only teaches it, as in
## Subnautica; you print it from what you gathered. The exception keeps the
## basics to survive in reach: the four survival machines' first copies still
## arrive printed (§13.3).
const SURVIVAL_FIRST := ["ice_drill", "water_reclaimer", "oxygen_generator", "grow_tray"]
static func _give_first(id: String) -> void:
	if made.has(id) or not needs_stock(id): return
	stock[id] = int(stock.get(id, 0)) + 1
	made[id] = true

## {feedstock_kg, hours} for one job.
static func plan_cost(id: String) -> Dictionary:
	if id == SPARES_KIT: return {"feedstock_kg": 0.0, "metal_kg": KIT_COST.metal_kg, "salvage_kg": KIT_COST.salvage_kg, "hours": print_hours(KIT_COST.hours)}
	if id == LINE_KIT: return {"feedstock_kg": 0.0, "metal_kg": LINE_KIT_COST.metal_kg, "salvage_kg": LINE_KIT_COST.salvage_kg, "hours": print_hours(LINE_KIT_COST.hours)}
	if HAND.has(id): return {"feedstock_kg": 0.0, "metal_kg": float(HAND[id].metal_kg), "salvage_kg": float(HAND[id].salvage_kg), "hours": print_hours(float(HAND[id].hours) * 8.0)}
	var p := plan(id)
	var d: Dictionary = plans_data().get("defaults", {})
	var mass := float(p.get("cargo_kg", EquipmentCatalog.get_entry(id).get("cargo_cost", 50)))
	# 23 Nov: no regolith. Machines carry their own iron and salvage (plans.json);
	# anything else is a small part, 2-5 kg of iron by size.
	var small := clampf(roundf(mass * SMALL_IRON_PER_CARGO_KG), SMALL_IRON_MIN, SMALL_IRON_MAX)
	return {"feedstock_kg": 0.0, "items": (p.get("items", {}) as Dictionary).duplicate(),
		"metal_kg": float(p.get("metal_kg", small)), "salvage_kg": float(p.get("salvage_kg", 0.0)),
		"hours": print_hours(float(p.get("hours", clampf(roundf(mass / float(d.get("kg_per_hour", 25))), float(d.get("min_hours", 1)), float(d.get("max_hours", 20))))))}

## Whether any base's core (survival_core.gd) has charge in its battery.
static func cores_powered(builder: Object) -> bool:
	var world: Variant = builder.get("world") if builder != null else null
	if not (world is Node): return false
	var lives: Array = []
	var cores: Variant = (world as Node).get("cores")
	if cores is Dictionary: lives.append_array((cores as Dictionary).values())
	lives.append((world as Node).get("module_life"))
	for life in lives:
		if life == null or not is_instance_valid(life): continue
		var core: Variant = life.get("core")
		if core != null and bool(core.powered()): return true
	return false

## Everything the fabricator could make now (known plans), in catalogue order.
static func fabricable() -> Array:
	var out: Array = [SPARES_KIT]
	# Rope and anchors: known from the start in the pit prototype and the older
	# rules. Under the new rules (6 Dec) they're made at the equipment bench,
	# once the surveyors' kit at s03 is scanned.
	if not on(): out.append(LINE_KIT)
	for id in HAND:
		if plan_known(str(id)) and not parts.has(id) and not made.has(id): out.append(str(id))
	for id in ZONE_STOCK_LABELS:
		if plan_known(id): out.append(id)
	for id in EquipmentCatalog.entries():
		var entry: Dictionary = EquipmentCatalog.get_entry(str(id))
		if bool(entry.get("retired", false)) or not needs_stock(str(id)) or not plan_known(str(id)): continue
		# Already listed as zone stock above (the Ice Extractor and Regolith Intake showed twice).
		if ZONE_STOCK_LABELS.has(str(id)) or not shop_lists(str(id)): continue
		# Freedom: nobody needs food, so its plans (grow trays and the rest) aren't offered.
		if not MHGame.needs_food_water() and str(plan(str(id)).get("after", "")) == "food": continue
		out.append(str(id))
	return out

# ---------- the fabricator ----------

static func fabricators(builder: Object) -> Array:
	if builder == null: return []
	return (builder.get("placed_interior") as Array).filter(func(i): return str(i.get("id", "")) == "fabricator")

## Work speed: full rate anywhere, faster in a Workshop (its key piece is the
## Print Shop itself; rooms only help, 14 Nov). For one printer, or the best.
static func fabricator_speed(builder: Object, printer := "") -> float:
	var best := 0.0
	for item in fabricators(builder):
		if not printer.is_empty() and str(item.get("placement_id", "")) != printer: continue
		var zone: Dictionary = builder.call("_zone_at_point", Vector2((item.position as Vector3).x, (item.position as Vector3).z)) if item.has("position") else {}
		var mk2 := 2.0 if bool((item.get("state", {}) as Dictionary).get("mk2", false)) else 1.0   # 6 Dec: a Print Shop Mk II
		best = maxf(best, (MHRoomTypes.WORKSHOP_PRINT if str(zone.get("kind", "")) == "engineering" else 1.0) * mk2)
	return best

## The printer a call means: the one named, or the first placed.
static func _printer(builder: Object, printer: String) -> String:
	if not printer.is_empty(): return printer
	var all := fabricators(builder)
	return str(all[0].get("placement_id", "")) if not all.is_empty() else ""

## A printer's work: {current, queue}.
static func printer_work(printer: String) -> Dictionary:
	if not jobs.has(printer): jobs[printer] = {"current": {}, "queue": []}
	return jobs[printer]

## Whether any printer is printing (the tutorial's "start a job").
static func printing() -> bool:
	return jobs.values().any(func(w): return not (w.current as Dictionary).is_empty())

## Where a plan is printing or waiting: the printer's placement id, or "".
static func printing_where(id: String) -> String:
	for printer in jobs:
		var work: Dictionary = jobs[printer]
		if str((work.current as Dictionary).get("id", "")) == id or (work.queue as Array).has(id): return str(printer)
	return ""

static func job_reason(id: String, builder: Object, printer := "") -> String:
	if fabricators(builder).is_empty(): return "Place the Print Shop first"
	printer = _printer(builder, printer)
	if HAND.has(id) and (made.has(id) or parts.has(id)): return "Already made: it's in the drawer" if tray.values().has(id) else "Already made"
	if made.has(id) and not repeatable(id): return "Already made: place it from the build bar"
	if not repeatable(id) and not printing_where(id).is_empty():
		return "Already printing" if printing_where(id) == printer else "Printing at the other Print Shop"
	if not plan_known(id) and not repeatable(id): return plan_hint(id)
	var work := printer_work(printer)
	if HAND.has(id) and tray.has(printer): return "Take the %s out of the drawer first" % label(str(tray[printer])).to_lower()
	if (work.queue as Array).size() >= QUEUE_MAX: return "The queue is full (%d)" % QUEUE_MAX
	# Started now, it's paid for now; queued, it's paid for when it starts.
	if (work.current as Dictionary).is_empty():
		var cost := plan_cost(id)
		if feedstock_kg < float(cost.feedstock_kg): return "Not enough regolith"
		var short := MHMaterials.short_of(cost)
		if not short.is_empty(): return short
		var finds := finds_short(cost, builder, printer)
		if not finds.is_empty(): return finds
	return ""

## Loop slice 5: a plan's named finds (scripts/finds.gd), from the pack and
## lockers near this Print Shop. "" when there are enough (or it needs none).
static func finds_short(cost: Dictionary, builder: Object, printer := "") -> String:
	var items: Dictionary = cost.get("items", {})
	if items.is_empty(): return ""
	var world: Variant = builder.get("world") if builder != null else null
	var field: Object = (world as Node).get("item_field") if world is Node else null
	return MHFinds.short_line(items, builder, printer_at(builder, printer), field)

## Where a Print Shop stands (its hopper reaches lockers near it).
static func printer_at(builder: Object, printer := "") -> Vector3:
	printer = _printer(builder, printer)
	for item in fabricators(builder):
		if str(item.get("placement_id", "")) == printer: return item.get("position", Vector3.INF)
	return Vector3.INF

## Prints it now on an idle printer, or adds it to that printer's queue.
static func start_job(id: String, builder: Object, printer := "") -> String:
	var reason := job_reason(id, builder, printer)
	if not reason.is_empty(): return reason
	var work := printer_work(_printer(builder, printer))
	if (work.current as Dictionary).is_empty(): _begin(work, id, builder, _printer(builder, printer))
	else: (work.queue as Array).append(id)
	return ""

static func _begin(work: Dictionary, id: String, builder: Object, printer := "") -> void:
	var cost := plan_cost(id)
	feedstock_kg -= float(cost.feedstock_kg)
	MHMaterials.pay(cost)
	MHFinds.take(cost.get("items", {}), builder, printer_at(builder, printer))
	work.current = {"id": id, "hours_left": float(cost.hours), "hours": float(cost.hours)}
	_power_changed(builder)

## Stops the printer's job and gives its feedstock back.
static func cancel_job(builder: Object = null, printer := "") -> void:
	var work := printer_work(_printer(builder, printer))
	var current: Dictionary = work.current
	if current.is_empty(): return
	var cost := plan_cost(str(current.id))
	feedstock_kg += float(cost.feedstock_kg)
	MHMaterials.pay(cost, -1.0)
	MHFinds.give_back(cost.get("items", {}))
	work.current = {}
	_power_changed(builder)

## Takes a waiting plan off a printer's queue (nothing was paid yet).
static func unqueue(printer: String, index: int) -> void:
	var queue: Array = printer_work(printer).queue
	if index >= 0 and index < queue.size(): queue.remove_at(index)

## Chunk 3: the part in this printer's drawer into your hands; its id or "".
static func take_part(printer: String) -> String:
	if not tray.has(printer): return ""
	var id := str(tray[printer])
	tray.erase(printer)
	parts[id] = true
	return id

## The story hands over a hand part's plan (scripts/opening_slice.gd).
static func hand_plan(id: String) -> bool:
	if known.has(id) or not HAND.has(id): return false
	known[id] = "story"
	return true

## Whether this printer is printing now (its power draw, the sim).
static func is_printing(printer: String) -> bool:
	return jobs.has(printer) and not (jobs[printer].current as Dictionary).is_empty()

## The habitat's power use follows whether its Print Shops are printing.
static func _power_changed(builder: Object) -> void:
	if builder != null and builder.has_method("simulation"): builder.call("simulation").invalidate()

## Advances every printer; returns what finished.
static func _run_printers(hours: float, builder: Object, sim: Object) -> Array:
	var out: Array = []
	var present := fabricators(builder).map(func(i): return str(i.get("placement_id", "")))
	# An old save's one job goes to the first printer.
	if jobs.has("") and not present.is_empty():
		var old: Dictionary = jobs[""]
		jobs.erase("")
		jobs[str(present[0])] = old
	# A removed printer: what it was printing is refunded, its queue dropped.
	for printer in jobs.keys():
		if str(printer).is_empty() or present.has(printer): continue
		cancel_job(builder, str(printer))
		jobs.erase(printer)
	for printer in present:
		var work := printer_work(str(printer))
		var current: Dictionary = work.current
		# Idle with something waiting: start it if it can be paid for.
		if current.is_empty() and not (work.queue as Array).is_empty():
			var next := str(work.queue[0])
			var cost := plan_cost(next)
			if MHMaterials.short_of(cost).is_empty() and finds_short(cost, builder, str(printer)).is_empty():
				(work.queue as Array).pop_front()
				_begin(work, next, builder, str(printer))
				current = work.current
		if current.is_empty(): continue
		current.hours_left = float(current.hours_left) - hours * fabricator_speed(builder, str(printer))
		if float(current.hours_left) > 0.0: continue
		var id := str(current.id)
		work.current = {}
		_power_changed(builder)
		if id == SPARES_KIT:
			var life: Object = sim.get("life")
			life.set("spares", int(life.get("spares")) + KITS_PER_JOB)
			out.append({"id": "made", "title": "Print Shop: %d spares kits printed" % KITS_PER_JOB, "text": "%d on the shelf. Each one services a worn machine or repairs a broken one." % int(life.get("spares")), "tone": "valid"})
		elif id == LINE_KIT:
			var ropes: Node = (builder as Node).get_tree().get_first_node_in_group("rope_routes") if builder is Node else null
			if ropes != null: ropes.add_line_kit()
			out.append({"id": "made", "title": "Print Shop: line kit printed", "text": "A 40 m rope and two anchors, in your kit: 6 brings it out. %s" % (ropes.kit_text() if ropes != null else ""), "tone": "valid"})
		elif HAND.has(id):
			# Chunk 3: it's in the output drawer, waiting for your hand.
			made[id] = true
			tray[str(printer)] = id
			out.append({"id": "made", "title": "Print Shop: %s printed" % label(id).to_lower(), "text": "It's in the output drawer. E at the Print Shop takes it out.", "tone": "valid"})
		else:
			stock[id] = int(stock.get(id, 0)) + 1
			made[id] = true
			out.append({"id": "made", "title": "Print Shop: %s printed" % label(id), "text": "It's on the build bar's Unpacked tab now: place as many as your stores allow.", "tone": "valid"})
		for learned in learn_after("first_job"): out.append(_plan_message(learned))
	return out

# ---------- ice ----------

## What a core at this point shows. Depth and purity both follow the deposit:
## near its middle the ice is shallow and clean, towards its edge deeper and dirtier.
static func core_at(point: Vector2, richness: float) -> Dictionary:
	var dry := richness < DRY_CORE
	return {"x": point.x, "z": point.y, "purity": snappedf(richness, .01), "dry": dry,
		"depth_m": 0.0 if dry else snappedf(lerpf(4.5, .6, clampf(richness / .6, 0.0, 1.0)), .1), "good": richness >= good_core()}

## Richness a core needs to count as the find: GOOD_CORE, or on a site whose
## best ice is poorer (the plains peak at .32), half its peak, so the middle
## of the zone always works.
static func good_core() -> float:
	var peak := 0.0
	for deposit in MHGame.site().get("ice_deposits", []): peak = maxf(peak, float(deposit.get("richness", 0.0)))
	return maxf(DRY_CORE + .01, minf(GOOD_CORE, peak * .5))

static func record_core(core: Dictionary) -> void:
	cores.append(core)
	while cores.size() > 200: cores.pop_front()

# ---------- stores ----------

## Sols the landed stores last (the Starting stores rule: 90 or 150) and for how many crew.
static func store_sols() -> float:
	return MHResources.setting("chapter_store_sols_freedom", 150.0) if str(MHGame.rule("stores")) == "150" else MHResources.setting("chapter_store_sols", 90.0)

static func store_crew() -> float:
	return MHResources.setting("chapter_store_crew", 2.0)

## Landed water and oxygen, as {water_l, o2_kg, food_kg} for `sols` sols.
static func stores_for(sols: float, crew := -1.0) -> Dictionary:
	var people := store_crew() if crew < 0.0 else crew
	return {"water_l": people * MHResources.setting("water_per_person", 10.0) * sols,
		"o2_kg": people * MHResources.setting("o2_per_person", .84) * sols,
		"food_kg": people * MHResources.setting("food_per_person", 1.8) * sols}

## Sols left of water, oxygen and food at today's use, or -1 when not running down.
## Before anyone lives in the habitat nothing is used yet: the full store life.
static func sols_left(sim: Object) -> Dictionary:
	var last: Dictionary = sim.get("last")
	var crew := float(last.get("crew", 0))
	var out := {"water": -1.0, "oxygen": -1.0, "food": -1.0}
	if crew <= 0.0:
		if on(): out = {"water": store_sols(), "oxygen": store_sols(), "food": store_sols()}
		return out
	var water_net := float(last.get("water_out", 0.0)) - float(last.get("water_in", 0.0))
	if water_net > .01: out.water = float(sim.get("water_l")) / water_net
	var o2_net := crew * MHResources.setting("o2_per_person", .84) - float(last.get("o2_in", 0.0))
	if o2_net > .01: out.oxygen = float(sim.get("o2_reserve_kg")) / o2_net
	var food_net := crew * MHGame.food_per_person() - float(last.get("food_in", 0.0))
	if food_net > .01: out.food = float(sim.get("food_kg")) / food_net
	return out

static func sols_text(sols: float) -> String:
	if sols < 0.0: return "steady"
	if sols < 1.0: return "under a sol"
	return "%d sol%s" % [floori(sols), "" if floori(sols) == 1 else "s"]

# ---------- each tick ----------

## Called by the world a few times a second of play with the sim hours
## passed. Returns messages to show: [{id, title, text, tone}].
static func tick(hours: float, builder: Object) -> Array:
	var out: Array = []
	if not on() or builder == null or hours <= 0.0: return out
	settle(builder)
	var sim: Object = builder.call("simulation")
	var last: Dictionary = sim.get("last")
	var crew := int(last.get("crew", 0))
	var now := float(sim.get("hours_run"))
	var powered := float(last.get("generation_kw", 0.0)) > 0.0 or float(sim.get("battery_kwh")) > .5
	# A base runs on its core's power module (the new survival core), which
	# the old habitat sim doesn't see: either has power, the printer runs.
	powered = powered or cores_powered(builder)
	# M2.2a: where a core runs it is the only supply (the old sim's
	# generation and battery count no longer decide anything there).
	if sim.has_method("core_mode") and bool(sim.call("core_mode")): powered = cores_powered(builder)
	# The Print Shops' jobs.
	if powered: out.append_array(_run_printers(hours, builder, sim))
	# A5: the Workshop's smelters turn stored rock (or spare regolith) into metal.
	out.append_array(MHMaterials.tick(hours, builder, powered))
	# Recycling tops the feedstock up from what the crew throw away (habitat_waste.gd).
	# Plans Mission Control sends on a given sol. Not in the silent-outposts
	# opening (version 5): plans are print files you find (silent-outposts §15).
	var sol := floori(now / 24.0) + 1
	var game_world: Variant = builder.get("world") if builder != null else null
	var opening: Variant = game_world.get("opening_version") if game_world != null else null
	var timers := opening == null or int(opening) < 5
	for event in ["sol_10", "sol_30"]:
		if timers and sol >= int(event.trim_prefix("sol_")):
			for learned in learn_after(event): out.append(_plan_message(learned))
	out.append_array(_check_steps(builder, sim, last, hours, now))
	out.append_array(_check_stores(sim, crew, now))
	out.append_array(MHCrewPlan.tick(hours, sim, finished_at >= 0.0, now))
	return out

static func _plan_message(id: String) -> Dictionary:
	# 6 Dec: your own idea, in your own voice (the plan's note), not a gift from above.
	var note := str(plan(id).get("note", ""))
	if not note.is_empty():
		return {"id": "plan", "title": "An idea: %s" % label(id), "text": "%s It's a plan now: print it at the Print Shop." % note, "tone": "info"}
	return {"id": "plan", "title": "New plan: %s" % label(id), "text": "The plan's on your slate: print it at the Print Shop.", "tone": "info"}

static func _count(builder: Object, kind: String) -> int:
	return (builder.get("zones") as Array).filter(func(z): return str(z.get("kind", "")) == kind).size()

static func _check_steps(builder: Object, sim: Object, last: Dictionary, hours: float, now: float) -> Array:
	var out: Array = []
	# M2.2a (D-124): the people the steps measure for (habitat_sim.step_people):
	# before landing in a core habitat, you once there's a bunk, as before.
	var crew := float(last.get("step_crew", last.get("crew", 0)))
	# 1. Feedstock: the first regolith the intake actually makes (tutorial step
	# "intake"; D-131: before, any power made at all set it off).
	var intakes := int(sim.inventory().get("intakes", 0))
	if intakes > 0 and not steps.has("feedstock") and float(last.get("regolith_in", 0.0)) > 0.0:
		steps["feedstock"] = now
		out.append({"id": "step", "title": "Regolith is coming in", "text": ("The intake is sifting Mars dirt into regolith: up to %d kg a sol on spare daytime power (the slate shows what it made today). It builds rooms, corridors and airlocks. Build more and it multiplies. While it fills, go exploring." if preload("res://scripts/base_water.gd").on() else "The intake is sifting Mars dirt into regolith: up to %d kg a sol on spare daytime power (the slate shows what it made today). It builds rooms, corridors and airlocks. Build more and it multiplies. While the crate refills, go exploring: on your slate's Map, radar shows where ice might be, and GAR-Y can survey it for you.") % roundi(sim.feedstock_rate(sim.inventory())), "tone": "valid"})
	# 2. Water, the water loop (6 Dec, docs/archive/design-notes/water-loop.md): a base tank with
	# water in it and a processor sending used water round again.
	if preload("res://scripts/base_water.gd").on() and not steps.has("water") and placed_count("water_reclaimer", builder) > 0 and float(sim.get("water_l")) >= 30.0:
		steps["water"] = now
		out.append({"id": "step", "title": "Water in hand", "text": "Clean water in the base tank, and a processor sending what you use round again. Next: split some into oxygen.", "tone": "valid"})
	# 2. Water: the extractor's meltwater is tested once it has run a while.
	if steps.has("ice") and not known.has("water_reclaimer") and _count(builder, "ice_extractor") > 0 and float(last.get("raw_in", 0.0)) > 0.0:
		water_hours += hours
		if water_hours >= WATER_TEST_HOURS:
			learn_after("water")
			out.append({"id": "water_clean", "title": "The meltwater is tested", "text": "Dust and a little perchlorate: nothing a filter can't take out. Plan: Water Processor, to clean the meltwater and send used water round again. The first one is ready on the build bar.", "tone": "valid"})
	var water_steady := crew > 0.0 and float(last.get("water_in", 0.0)) >= float(last.get("water_out", 0.0)) - .01
	if known.has("water_reclaimer") and not steps.has("water") and water_steady and placed_count("water_reclaimer", builder) > 0:
		steps["water"] = now
		out.append({"id": "step", "title": "Water self-sufficient", "text": "The extractor and water processor cover the crew's water. Next: split some into oxygen.", "tone": "valid"})
	# 3. Oxygen: enough water to split.
	if steps.has("water") and not known.has("oxygen_generator"):
		learn_after("oxygen")
		out.append({"id": "plan", "title": "Plan: Oxygen Generator", "text": "There's water to spare now. Electrolysis splits it into oxygen (and hydrogen, vented). The first one is ready on the build bar.", "tone": "info"})
	var o2_need := crew * MHResources.setting("o2_per_person", .84)
	if known.has("oxygen_generator") and not steps.has("oxygen") and crew > 0.0 and float(last.get("o2_in", 0.0)) >= o2_need - .01:
		steps["oxygen"] = now
		out.append({"id": "step", "title": "Oxygen self-sufficient", "text": "The generator covers the crew's breathing. Last: food. Take a core on surveyed ground to bag some regolith, then wash it at the Engineering Bench.", "tone": "valid"})
	# 4. Food: the test seed in washed regolith comes up (see bench_use()).
	if soil == "potted" and not known.has("grow_tray") and now - soil_potted_at >= SOIL_TEST_HOURS:
		learn_after("food")
		out.append({"id": "plan", "title": "The test seed came up", "text": "Washed of its perchlorate, Mars soil grows plants. Plans: grow trays (the first is ready on the build bar), a seedling station and a nutrient mixer. Planters for a proper Greenhouse: the robots' dome had some.", "tone": "valid"})
	if known.has("grow_tray") and not steps.has("food") and crew > 0.0 and float(last.get("food_in", 0.0)) >= crew * MHGame.food_per_person() - .01:
		steps["food"] = now
		out.append({"id": "step", "title": "Food self-sufficient", "text": "The crew eat what they grow.", "tone": "valid"})
	# Freedom: nobody needs food, so the food step comes with the oxygen one.
	if steps.has("oxygen") and not steps.has("food") and not MHGame.needs_food_water(): steps["food"] = now
	if finished_at < 0.0 and STEPS.all(func(s): return steps.has(s)):
		finished_at = now
		out.append({"id": "chapter_one", "title": "Self-sufficient", "text": report(), "tone": "valid"})
	return out

## Mission Control's chapter-one report.
static func report() -> String:
	var lines: Array = ["Mission Control: the base makes its own water, oxygen and food."]
	for s in STEPS:
		if steps.has(s): lines.append("%s · sol %d" % [STEP_LABELS[s], floori(float(steps[s]) / 24.0) + 1])
	if finished_at >= 0.0: lines.append("Chapter one took %d sols." % (floori(finished_at / 24.0) + 1))
	return "\n".join(lines)

# ---------- the food step, by hand ----------

static func soil_due() -> bool:
	return on() and steps.has("oxygen") and not known.has("grow_tray")

## A core taken while the food step is due bags its top layer of regolith.
static func bag_soil() -> Array:
	if not soil_due() or not soil.is_empty(): return []
	soil = "bagged"
	return [{"id": "soil", "title": "Regolith sample bagged", "text": "Take it to the Engineering Bench and wash the perchlorate out (E there).", "tone": "info"}]

## What E does at the Workshop Bench for the food step, or "".
static func bench_action() -> String:
	if not on(): return ""
	match soil:
		"bagged": return "Wash the regolith sample"
		"washed": return "Plant a test seed"
	return ""

static func bench_use(sim: Object, now: float) -> Array:
	match soil:
		"bagged":
			if float(sim.get("water_l")) < WASH_WATER_L:
				return [{"id": "soil", "title": "Not enough water to wash it", "text": "Washing needs about %d L." % roundi(WASH_WATER_L), "tone": "warn"}]
			sim.set("water_l", float(sim.get("water_l")) - WASH_WATER_L)
			soil = "washed"
			return [{"id": "soil", "title": "Sample washed", "text": "%d L of water rinsed the perchlorate out. Now plant a test seed in it (E again)." % roundi(WASH_WATER_L), "tone": "valid"}]
		"washed":
			soil = "potted"
			soil_potted_at = now
			return [{"id": "soil", "title": "Test seed planted", "text": "Give it a sol. If it comes up, the soil can grow food.", "tone": "info"}]
	return []

## The crew rover comes with a later lander (question 2): once ice is found,
## so the first trip to the ice is on foot.
static func rover_landed() -> bool:
	return not on() or steps.has("ice")

## The ice step, from a good core (the player's hand corer).
static func ice_found(now: float) -> Array:
	if steps.has("ice"): return []
	steps["ice"] = now
	learn_after("ice")
	if preload("res://scripts/base_water.gd").on():
		return [{"id": "step", "title": "Water ice confirmed", "text": "A good core, and it's on your map. Chip ice to carry home, or put a Rodwell on it: the robots ran one at the Ice Mine.", "tone": "valid"}]
	return [{"id": "step", "title": "Water ice confirmed", "text": "A good core. Plan: Ice Extractor, and the first one is ready on the build bar. Place it within 7 m of a core that found ice.", "tone": "valid"}]
	# (14 Nov: the "crew rover is on its way" notice went: no Earth resupply,
	# and the rovers are found in wrecks, docs/archive/design-notes/bases-and-vehicles.md.)

## The soft net (question 3): no game over from the stores alone.
static func _check_stores(sim: Object, crew: int, now: float) -> Array:
	var out: Array = []
	if crew <= 0: return out
	if emergency_eta >= 0.0 and now >= emergency_eta:
		emergency_eta = -1.0
		_add_stores(sim, EMERGENCY_SOLS, crew)
		out.append({"id": "emergency_landed", "title": "Emergency lander down", "text": "%d sols of water, oxygen and food are in the stores." % roundi(EMERGENCY_SOLS), "tone": "valid"})
	var left := sols_left(sim)
	for key in ["water", "oxygen", "food"]:
		var s := float(left[key])
		for mark in [["half", store_sols() * .5], ["quarter", store_sols() * .25]]:
			if s >= 0.0 and s < float(mark[1]) and not said.has("%s_%s" % [key, mark[0]]):
				said["%s_%s" % [key, mark[0]]] = true
				out.append({"id": "stores", "title": "Stores: %s for %s" % [key.capitalize(), sols_text(s)], "text": "Mission Control: no rush, but worth planning for.", "tone": "info"})
	var empty := float(sim.get("food_kg")) <= 0.0 or float(sim.get("water_l")) <= 0.0 or (float(sim.get("o2_reserve_kg")) <= 0.0 and float(sim.get("o2_pct")) < MHResources.setting("o2_min_pct", 19.5))
	if empty and emergency_eta < 0.0:
		if not reserve_used:
			reserve_used = true
			_add_stores(sim, RESERVE_SOLS, crew)
			out.append({"id": "reserve", "title": "Contingency reserve opened", "text": "The crew lander's reserve gives %d more sols. Mission Control is sending an emergency lander." % roundi(RESERVE_SOLS), "tone": "warn"})
		else:
			out.append({"id": "emergency_sent", "title": "Emergency lander on its way", "text": "Mission Control has launched more stores. They land in about 3 sols.", "tone": "warn"})
		emergency_eta = now + EMERGENCY_HOURS
	return out

static func _add_stores(sim: Object, sols: float, crew: int) -> void:
	var add := stores_for(sols, crew)
	sim.set("water_l", float(sim.get("water_l")) + float(add.water_l))
	sim.set("o2_reserve_kg", float(sim.get("o2_reserve_kg")) + float(add.o2_kg))
	sim.set("food_kg", float(sim.get("food_kg")) + float(add.food_kg))
	sim.set("extra_store_l", float(sim.get("extra_store_l")) + float(add.water_l))
	sim.set("extra_store_o2", float(sim.get("extra_store_o2")) + float(add.o2_kg))
	sim.call("invalidate")
