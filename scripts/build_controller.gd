class_name BuildController
extends Node
const RODWELL := preload("res://scripts/rodwell.gd")
const MHPalette := preload("res://scripts/mh_palette.gd")
const HOW_IT_WORKS := preload("res://scripts/how_it_works.gd")
const ROOM_BUILD_MOMENT := preload("res://scripts/room_build_moment.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

# One floorplan is the source of truth for plan tiles, visible shell and collision.
const CELL := 3.0
const LIMIT := 60
const MHResources := preload("res://scripts/mh_resources.gd")
const HABITAT_SIM := preload("res://scripts/habitat_sim.gd")
const ModelThumbnails := preload("res://scripts/model_thumbnails.gd")
const PARTITION_DOOR_SCRIPT := preload("res://scripts/partition_door.gd")
const ICE_SURVEY_SHADER := preload("res://shaders/ice_survey.gdshader")
const ICE_KNOWLEDGE := preload("res://scripts/ice_knowledge.gd")
const ROOM_IDENTITY := preload("res://scripts/room_identity.gd")
## Interior partition walls: 1.5 m segments on the half-cell grid inside a
## room (bedrooms, toilet cubicles). The room stays one zone for the simulation.
const PARTITION_STEP := 1.5
const PARTITION_THICKNESS := .1
var partitions: Array = []
var mars_made_label: Label   # [{"a": Vector2, "b": Vector2, "door": bool}]
var chapter_label: Label   # chapter one: unpacked items and feedstock
const MODEL_PREVIEW := preload("res://scripts/model_preview.gd")
## Site-plan parts that have a real model (for thumbnails and the 3D preview).
const RODWELL_MODEL := "res://assets/models/field/rodwell.glb"
const PART_MODELS := {"reactor": "surface_reactor", "ice_extractor": "ice_drill", "regolith_intake": "regolith_intake", "atmosphere_processor": "atmosphere_processor"}
## Single-cell outdoor machines (not rooms): power sources, drills, intakes.
const SITE_MACHINES := ["solar", "reactor", "ice_extractor", "regolith_intake", "atmosphere_processor", "landing_pad"]
## Not ordinary rooms: connectors, the bay, and the outdoor machines.
const NON_ROOM_KINDS := ["airlock", "corridor", "vehicle_bay", "solar", "reactor", "ice_extractor", "regolith_intake", "atmosphere_processor", "landing_pad"]
## Room shells Mars-made (printed) material can pay for. Airlocks keep
## Earth-made seals and mechanisms; outdoor machines are all Earth-made.
const PRINTABLE_ZONE_EXCLUDES := ["airlock", "solar", "reactor", "ice_extractor", "regolith_intake", "atmosphere_processor", "ladder", "shield_water"]   # the landing pad is printed
## Site machines placed freely (not snapped to the grid) and turned to any
## angle; solar can also go on a room's roof. Footprint radius in metres.
const FREE_SITE_KINDS := {"solar": 1.25, "reactor": 1.45, "ice_extractor": 1.25, "regolith_intake": 1.35, "atmosphere_processor": 1.35}
## These snap to one cell each, turned in quarter turns (playtest feedback,
## 25 Oct); machines placed freely in older saves stay where they were.
## 6 Dec playtest: none now. Every machine goes anywhere at any angle, placed
## outside in first person (B, scripts/surface_build_controller.gd); older
## saves' cell machines stay where they were.
const CELL_SITE_KINDS := []
const ROOF_TOP := 2.975
## Site plan cards that put a wall upgrade on (scripts/wall_upgrades.gd), not a
## zone: card id -> upgrade kind. Shielding goes on from here or from inside.
const SITE_UPGRADES := {"ladder": "ladder", "shield_regolith": "regolith", "shield_water": "water", "shield_roof": "roof"}
var catalogue_preview: SubViewportContainer
var catalogue_stage: PanelContainer
var catalogue_details: PanelContainer
var _sim: RefCounted
## The crew lander (scripts/crew_lander.gd): nothing can be built on top of it.
var lander: Node3D

## The habitat's life-support simulation (scripts/habitat_sim.gd).
func simulation() -> RefCounted:
	if _sim == null: _sim = HABITAT_SIM.new(self)
	return _sim

## Game hours passing (the day/night clock calls this every frame).
func advance_simulation(hours: float, start_hour: float) -> void:
	if not MHGame.simulation_on() or hours <= 0.0: return
	simulation().advance(hours, start_hour)
const CELL_COST := 50
const ANGLED_CORNER_CLEARANCE := 0.6
# CELL / √2: the spacing between parallel 45° wall lines on the cell-corner
# lattice. DIAGONAL_CELL (CELL·√2) is one cell crossed corner to corner, the
# length of each stretch of a 45° wall between lattice corners.
const DIAGONAL_STEP := 2.1213203
# How close to a 45° wall the cursor must be before Corridor/Airlock switches
# to an angled connector; anywhere else places ordinary grid pieces.
const ANGLED_MOUNT_REACH := 1.6
const DIAGONAL_CELL := 4.2426407
const AIRLOCK_DOOR := preload("res://scripts/airlock_door.gd")
const SHOWCASE_WALL := preload("res://assets/showcase_modules/mh_wall_bay.glb")
const SHOWCASE_CORNER := preload("res://assets/showcase_modules/mh_corner_post.glb")
const SHOWCASE_AIRLOCK := preload("res://assets/showcase_modules/mh_airlock_surround.glb")
const SHOWCASE_CORRIDOR := preload("res://assets/showcase_modules/mh_corridor_bay.glb")
const SHOWCASE_SOLAR := preload("res://assets/showcase_modules/mh_solar_array.glb")
const WEATHER_WEAR := preload("res://scripts/weather_wear.gd")
const SOLAR_ARRAY_INTERACTABLE := preload("res://scripts/solar_array_interactable.gd")
const WALL_UPGRADES := preload("res://scripts/wall_upgrades.gd")
const TRENCHES := preload("res://scripts/trenches.gd")
const BUILD_RULES := preload("res://scripts/build_rules.gd")   # step 3c: the gate and the first lesson
const FLOOR_PLAN := preload("res://scripts/floor_plan.gd")
var plan_legend: Control
# What each room shows on its roof. 31 Oct (room changes): the General Module
# takes the comms mast; Quarters, the Galley and Storage &
# Recycling got their own (asset_packs/mars_roof_fittings_v2).
const ROOF_ACCESSORY_SCENES := {
	"general": preload("res://assets/structural_kit/roof_living_comms_mast.glb"),
	"living": preload("res://assets/structural_kit/roof_sleeping_quarters.glb"),
	"galley": preload("res://assets/structural_kit/roof_day_room.glb"),
	"storage": preload("res://assets/structural_kit/roof_storage_recycling.glb"),
	"science": preload("res://assets/structural_kit/roof_science_dish.glb"),
	"hydroponics": preload("res://assets/structural_kit/roof_hydroponics_vent_bank.glb"),
	"life_support": preload("res://assets/structural_kit/roof_life_support_exhaust.glb"),
	"engineering": preload("res://assets/structural_kit/roof_engineering_radiator.glb"),
	"communications": preload("res://assets/structural_kit/roof_communications_array.glb"),
	"survey": preload("res://assets/structural_kit/roof_communications_array.glb")
}
const SOLAR_POWER_RADIUS := 30.0
const REACTOR_POWER_RADIUS := 42.0
const SOLAR_OUTPUT := 24
# Heating: each pressurised cell needs this much power per degree C that Mars
# is colder than the habitat, so cold sites and nights cost more to keep warm.
const HABITAT_TEMPERATURE_C := 20.0
const HEATING_PER_CELL_DEGREE := 1.0 / 60.0
# Hull windows: a framed glazed band swapped into one Mars-facing 3 m wall
# bay. Glass loses heat faster than the insulated hull.
const WINDOW_HEAT_LOSS_CELLS := 1.5 # heat loss of one window, in cells of hull
const WINDOW_SILL := .9
const WINDOW_HEAD := 2.3
const REACTOR_OUTPUT := 360
const CREW_TARGET := 6
const RESEARCH_TARGET := 6
const ZONE_TYPES := {
	# The ids stay so saves keep working; the names are the 14 Nov room model
	# (docs/archive/design-notes/rooms-and-equipment.md, scripts/room_types.gd): general is the
	# walker's core (once the General Module), living Quarters, science the
	# Lab, hydroponics the Greenhouse, engineering the Workshop, medical the
	# Shelter, vehicle_bay the Garage. Life Support, Hygiene, Mission
	# Operations and Waste Management were cut (CUT_ROOMS).
	"general":{"label":"Core","colour":Color(.47,.53,.58),"cost":CELL_COST},
	# 7 Dec playtest: a plain room, free from the start, no key machine and no
	# bonus: anything that goes in a room goes in here (equipment_catalog.gd).
	"hab":{"label":"Hab","colour":Color(.56,.60,.63),"cost":CELL_COST},
	"living":{"label":"Quarters","colour":Color(.22,.48,.78),"cost":CELL_COST},
	"science":{"label":"Lab","colour":Color(.55,.26,.74),"cost":CELL_COST},
	"storage":{"label":"Storage","colour":Color(.62,.46,.18),"cost":CELL_COST},
	"hydroponics":{"label":"Greenhouse","colour":Color(.18,.62,.31),"cost":CELL_COST},
	"life_support":{"label":"Life Support","colour":Color(.12,.63,.67),"cost":CELL_COST},
	"engineering":{"label":"Workshop","colour":Color(.88,.30,.16),"cost":CELL_COST},
	"galley":{"label":"Galley","colour":Color(.90,.53,.16),"cost":CELL_COST},
	"hygiene":{"label":"Hygiene","colour":Color(.18,.56,.75),"cost":CELL_COST},
	"medical":{"label":"Shelter","colour":Color(.78,.26,.34),"cost":CELL_COST},
	"waste_management":{"label":"Storage","colour":Color(.38,.45,.27),"cost":CELL_COST},
	"communications":{"label":"Mission Operations","colour":Color(.25,.45,.80),"cost":CELL_COST},
	"survey":{"label":"Survey","colour":Color(.20,.66,.62),"cost":CELL_COST},
	"corridor":{"label":"Corridor","colour":Color(.76,.30,.08),"plan_colour":Color("#8FA3AD"),"cost":CELL_COST},
	"airlock":{"label":"Airlock","colour":Color(.95,.43,.08),"cost":CELL_COST},
	"vehicle_bay":{"label":"Garage","colour":Color(.88,.62,.12),"cost":CELL_COST},
	"solar":{"label":"Solar Array","colour":Color(.18,.64,.94),"cost":CELL_COST},
	"reactor":{"label":"Compact Reactor","colour":Color(.88,.30,.16),"cost":1200},
	"ice_extractor":{"label":"Rodwell","colour":Color(.20,.82,.92),"cost":450},   # 6 Dec: the Rodwell (scripts/rodwell.gd)
	"regolith_intake":{"label":"Regolith Intake","colour":Color(.78,.48,.28),"cost":900},
	"atmosphere_processor":{"label":"Atmosphere Processor","colour":Color(.62,.80,.92),"cost":600},
	# A4: the crew's landing pad and beacon. Where it goes is the main base.
	"landing_pad":{"label":"Landing Pad","colour":Color(.86,.80,.70),"plan_colour":Color("#C9BBA4"),"cost":20},
	# Not a zone: a ladder up an outside wall (a wall upgrade, scripts/wall_upgrades.gd).
	"ladder":{"label":"Roof Ladder","colour":Color(.85,.58,.30),"cost":60},
	"shield_regolith":{"label":"Regolith Shielding","colour":Color(.60,.42,.30),"cost":900},
	"shield_water":{"label":"Water Wall","colour":Color(.25,.51,.72),"cost":260},
	"shield_roof":{"label":"Roof Shielding","colour":Color(.55,.45,.38),"cost":900},
	# Not a zone: a trench dug for the base to stand in (scripts/trenches.gd).
	"trench":{"label":"Trench","colour":Color(.52,.38,.30),"cost":0}
}

# Catalogue metadata for the build HUD. Gameplay values stay in ZONE_TYPES.
const ZONE_INFO := {
	"hab":{"cat":"rooms","icon":"box","rule":"Drag an area","desc":"A plain habitat room: no special job, so anything that goes in a room goes in here. Grow the base with it, then fit it out however you like."},
	"general":{"cat":"rooms","icon":"box","rule":"Click to set it down · R turns it","desc":"The walker's core: the airlock and suit rack, life support (a water tank, oxygen), the power hub and a poor bunk. The only rigid module; every other room is a liner."},
	"living":{"cat":"rooms","icon":"bed-double","rule":"Drag an area","desc":"Bunks, lockers and the things you've found. Key piece: a bunk. A night here is a full night's sleep: you're rested for longer than after the core's bunk."},
	"science":{"cat":"rooms","icon":"flask-conical","rule":"Drag an area","desc":"Put a find through the stations and it tells you what it is and where to go next. Key piece: the Science Workbench (the analyser): scan the robots' bench at the north scarp weather mast."},
	"storage":{"cat":"rooms","icon":"package","rule":"Drag an area","desc":"Racks for spares, tools and supplies, and the recycling hoppers that turn rubbish into regolith-grade fill. Key piece: a cargo rack."},
	"hydroponics":{"cat":"rooms","icon":"sprout","rule":"Drag an area","desc":"Plant and harvest by hand. Key piece: a planter: scan the robots' one by their Greenhouse dome. Grows food and a little oxygen."},
	"life_support":{"cat":"rooms","icon":"wind","rule":"Drag an area","desc":"Makes space for air and water recyclers. Furnish it to support crew."},
	"engineering":{"cat":"rooms","icon":"wrench","rule":"Drag an area","desc":"Print add-ons, kit and adapters, and mend worn kit with spares. Key piece: the Print Shop, which prints faster here."},
	"galley":{"cat":"rooms","icon":"utensils","rule":"Drag an area","desc":"The kitchen and the table, where you eat properly. Key piece: the kitchenette, worked out once you have water of your own."},
	"hygiene":{"cat":"rooms","icon":"droplets","rule":"Drag an area","desc":"A private washroom for hygiene and daily routines."},
	"medical":{"cat":"rooms","icon":"heart-pulse","rule":"Drag an area","desc":"Sit out solar storms and treat injuries. Key piece: a storm shelter locker: scan the one at the Fuel Plant. With it in, the room has twice the hull's shielding."},
	"waste_management":{"cat":"rooms","icon":"recycle","rule":"Merged into Storage","desc":"Merged into Storage (31 Oct); older saves convert on load."},
	"communications":{"cat":"rooms","icon":"radio","rule":"Drag an area","desc":"Plan missions, map the site and keep in touch with Earth and the rovers."},
	"survey":{"cat":"rooms","icon":"map-pin","rule":"Drag an area","desc":"The Survey room: pick a material at its console and it sweeps the land, putting every outcrop of it on your slate's map (500 m, or 1.5 km with a survey mast outside). Key piece: the survey console: scan the robots' one at the Relay Mast."},
	"corridor":{"cat":"structure","icon":"move-vertical","rule":"Click to start · click each bend · R flips · T 45°","desc":"A sealed passage. Click to start (on a room to leave from it), click to place each leg, and click a room to finish: it gets a hatch there. T while drawing makes the next leg 45°. Right-click ends it anywhere. Click an exact 45° free-form wall for a rotated connector."},
	"airlock":{"cat":"structure","icon":"door-closed","rule":"1–3 cells · R rotates · click 45° wall","desc":"The way in and out. Click an exact 45° free-form wall for a rotated airlock; otherwise the inner end must touch a room."},
	"shield_regolith":{"cat":"structure","icon":"shield","rule":"Click an outside wall","desc":"Bags of Mars soil against an outside wall, against radiation. Printed by the regolith printer. You can also add it from inside: Furnish room, aim at the wall."},
	"shield_water":{"cat":"structure","icon":"droplets","rule":"Click an outside wall","desc":"A water tank panel on an outside wall: water is one of the best radiation shields. You can also add it from inside: Furnish room, aim at the wall."},
	"shield_roof":{"cat":"structure","icon":"house","rule":"Click a room","desc":"Regolith over a room's whole roof: most radiation comes from overhead. You can also add it from inside: Furnish room, aim at the ceiling."},
	"trench":{"cat":"structure","icon":"shovel","rule":"Drag an area · R turns the ramp","desc":"Dig the base into the ground: a trench a room deep, with retaining walls and a ramp. Rooms built in it have earth against their outside walls, a free radiation shield; add Roof Shielding to bury them completely. The whole base goes in, or stays on top. Region sites only, for now."},
	"ladder":{"cat":"structure","icon":"arrow-up","rule":"Click an outside wall","desc":"A ladder up an outside wall to the roof, with a safety rail round the edge. Outside, look at it and press E to climb."},
	"vehicle_bay":{"cat":"structure","icon":"truck","rule":"2–4 cells · R rotates","desc":"The Garage: charge, repair and fit add-ons to the rover and the drone. Key piece: the GAR-Y Dock (charger and trike bench): scan the haulers' dock by hauler H-4, east of the pad. Its wide door must face outside."},
	"solar":{"cat":"power","icon":"sun","rule":"One cell, or a roof · R turns","desc":"Cabled to the grid wherever it stands. Facing north gives full output."},
	"reactor":{"cat":"power","icon":"atom","rule":"One cell · R turns","desc":"A compact fission reactor, cabled to the grid. High output, day and night, but a high cargo cost."},
	"ice_extractor":{"cat":"power","icon":"drill","rule":"On ice you've cored · R turns","desc":"Melts a pool down in buried ice and pumps it up. Near the base a heated hose runs it into the base tank; further out it fills its own tank for the HabRover."},
	"regolith_intake":{"cat":"power","icon":"mountain-snow","rule":"Anywhere · R turns","desc":"Digs Martian soil: it fills the regolith store while it runs: up to about 150 kg a sol, only on spare daytime power (it pauses to keep the base's battery for the night, and when the store is full; the slate shows what it made today). Regolith builds the site plan: rooms, corridors, airlocks and the pad."},
	"atmosphere_processor":{"cat":"power","icon":"wind","rule":"Anywhere · R turns","desc":"Splits oxygen out of the Mars air, like NASA's MOXIE scaled up. No water needed, but 2.5 kW."},
	"landing_pad":{"cat":"structure","icon":"rocket","rule":"18 m square · one only","desc":"A printed pad for the crew's lander, with edge lights and a beacon mast. The base you build it at becomes the main base, where the crew will land. Once it's down it stays, and that base can't be refolded."}
}
# Exterior construction deliberately excludes furnishing. Interior equipment is
# selected only through the first-person construction controller.
## 6 Dec playtest: the site plan is for the hab's shape. Machines (the old
## Resources tab) and outdoor props (Surface gear) are placed outside with B.
const CATEGORIES := [["rooms","Rooms","bed-double"],["structure","Structure","box"]]
const SURFACE_EQUIPMENT := {
	"survey_mast": {"label":"Survey Mast", "icon":"satellite", "asset":"res://assets/models/loop/survey_mast.tscn", "radius":0.85, "height":6.0, "print_stock":true},
	"cargo_crate_small": {"label":"Small Cargo Crate", "icon":"package", "asset":"res://assets/equipment/mars_exterior_support_martian_hailmary_v2/cargo_crate_small.tscn", "radius":0.4, "height":0.45, "stackable":true, "top":0.41, "top_radius":0.3},
	"cargo_crate_large": {"label":"Large Cargo Crate", "icon":"package", "asset":"res://assets/equipment/mars_exterior_support_martian_hailmary_v2/cargo_crate_large.tscn", "radius":0.6, "height":0.7, "stackable":true, "top":0.66, "top_radius":0.45},
	"equipment_pallet": {"label":"Loaded Cargo Pallet", "icon":"package", "asset":"res://assets/equipment/mars_exterior_support_martian_hailmary_v2/equipment_pallet.tscn", "radius":1.0, "height":1.1, "top":1.05, "top_radius":0.7},
	"comms_antenna": {"label":"Communications Mast", "icon":"satellite", "asset":"res://assets/equipment/mars_exterior_support_martian_hailmary_v2/comms_antenna.tscn", "radius":0.95, "height":4.5},
	"exterior_workbench": {"label":"Outdoor Workbench", "icon":"wrench", "asset":"res://assets/equipment/mars_exterior_support_martian_hailmary_v2/exterior_workbench.tscn", "radius":0.95, "height":1.8, "top":0.96, "top_radius":0.5},
	"camera_mast": {"label":"Camera Mast", "icon":"monitor", "asset":"res://assets/equipment/mars_observation_v1/camera_mast.tscn", "radius":0.9, "height":6.2},
	"high_light_post": {"label":"Tall Light Post", "icon":"lightbulb", "asset":"res://assets/equipment/mars_exterior_hero_refresh_martian_hailmary_v1/high_light_post.tscn", "radius":0.4, "height":3.7},
	"path_beacon": {"label":"Path Beacon", "icon":"map-pin", "asset":"res://assets/equipment/mars_exterior_support_martian_hailmary_v2/path_beacon.tscn", "radius":0.22, "height":1.1},
	"portable_work_light": {"label":"Portable Floodlight", "icon":"lightbulb", "asset":"res://assets/equipment/mars_exterior_hero_refresh_martian_hailmary_v1/portable_work_light.tscn", "radius":0.42, "height":2.0},
	"safety_barrier": {"label":"Safety Barrier", "icon":"shield", "asset":"res://assets/equipment/mars_exterior_support_martian_hailmary_v2/safety_barrier.tscn", "radius":0.9, "height":1.1},
	"solar_floodlight": {"label":"Solar Floodlight", "icon":"sun", "asset":"res://assets/equipment/mars_exterior_hero_refresh_martian_hailmary_v1/solar_floodlight.tscn", "radius":0.4, "height":2.9},
	"hazard_bollard": {"label":"Hazard Bollard", "icon":"triangle-alert", "asset":"res://assets/equipment/mars_exterior_support_martian_hailmary_v2/hazard_bollard.tscn", "radius":0.2, "height":1.0},
}
const HALF_CELL := 1.5
# Plan tiles are unshaded and tone-mapped; darken them so white zone labels stay readable.
const PLAN_TILE_SHADE := .35
const ROOM_HEIGHT := 2.9
const GRID_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 centre;
uniform float radius = 46.0;
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fade = clamp(1.0 - distance(world_pos.xz, centre.xz) / radius, 0.0, 1.0);
	ALBEDO = COLOR.rgb * COLOR.a * fade;
}
"""

const GRID_WASH_SHADER := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 centre;
uniform float radius = 58.0;
uniform vec4 ink : source_color = vec4(0.063, 0.125, 0.169, 1.0);
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fade = clamp(1.0 - distance(world_pos.xz, centre.xz) / radius, 0.0, 1.0);
	ALBEDO = ink.rgb;
	ALPHA = 0.62 * smoothstep(0.0, 0.5, fade);
}
"""

signal habitat_changed
## Generation or draw changed with the sun or temperature (not the layout).
signal power_changed
signal mission_control_requested
signal interior_build_requested
signal surface_build_requested(id: String)

var kind := "living"
var airlock_direction := Vector2i(0,-1)
var zones: Array = []
# First-person furnishing controllers own their visual instances. This lightweight
# record is the simulation state used by the resource and wellbeing systems.
var placed_equipment: Array = []
# Free-positioned first-person furnishings are intentionally separate from the
# legacy top-down, cell-keyed equipment records.  They share the catalogue's
# effects and cargo cost, but do not participate in exterior grid snapping.
var placed_interior: Array = []
# Deliberate openings between two completed, adjacent rooms.  Unlike the old
# automatic join behaviour, these are player-built interior structures.
var interior_doors: Array = []
# Free ground props are deliberately separate from grid zones and interior
# furnishings. They carry no resource effects until a gameplay design is added.
var placed_surface: Array = []
# Selected interior item; empty while a zone is selected.
var equipment_id := ""
# Greybox stand-ins for placed equipment, keyed by cell, until final art lands.
var furnishing: Node3D
var surface_furnishing: Node3D
var _equipment_visuals := {}
# Undo order across zones and equipment: {"type":"zone","zone":…} / {"type":"equipment","id":…,"cell":…}.
var _history: Array = []
var dragging := false
var drag_start := Vector2i.ZERO
var hover := Vector2i.ZERO
var angled_corridor_mount: Dictionary = {}
## Drawing a corridor, click to click: where it started, the corridor being
## grown (empty before its first leg), and which way the next leg bends.
var corridor_drawing := false
var corridor_anchor := Vector2i.ZERO
var corridor_zone: Dictionary = {}
var corridor_flip := false
var _corridor_last_leg: Dictionary = {}
## T while drawing: the next leg runs at 45°. A 45° leg is its own free-form
## corridor piece, so `corridor_tip` (its far square) and `corridor_tip_diagonal`
## (its direction) say where the next straight leg leaves from.
var corridor_diagonal := false
var corridor_tip := Vector2i.ZERO
var corridor_tip_diagonal := Vector2i.ZERO
## Free-form rooms are intentionally a second, isolated placement path.  They
## have their own outline and never participate in the old cell-wall logic.
var room_draw_mode := "rectangle"
var freeform_points := PackedVector2Array()
# The footprint editor grows an existing ordinary room one cell at a time.
# A zone already stores an arbitrary cell array, so this is deliberately a
# lightweight editing layer rather than a second room representation.
var footprint_zone_index := -1
var build_mode := false
var tool := "place"
# Display-only builders (menu backdrop) skip the camera, grid and HUD.
var display_only := false
var root: Node3D
var preview: Node3D
var pivot: Node3D
var camera: Camera3D
var grid: MeshInstance3D
var player_marker: Node3D
var player_marker_label: Label3D
var zoom := 54.0
var habitat_base_y := 0.35
## Several bases (A4, 14 Nov; scripts/bases.gd, docs/archive/design-notes/bases-and-vehicles.md).
## Each zone has its base and its own floor; habitat_base_y is the floor where
## you are (the room you're in, or your nearest base's core, or the base the
## Site plan is on), and while the habitat is rebuilt, the piece being built's.
const BASES := preload("res://scripts/bases.gd")
const GUIDE_OVERLAY := preload("res://scripts/guide_overlay.gd")
const BASE_PIECES := preload("res://scripts/base_pieces.gd")
var bases: Dictionary = {}
var active_base := "w1"
var main_base := ""      # the base with the crew's landing pad ("" until it's down)
var traces: Array = []   # what refolded bases left behind: [{"cells": [...], "y": float}]
var _here_refresh := 0.0
var ui: Control
var hud_layer: CanvasLayer
var cargo_meter: MHWidgets.Meter
var placing_label: Label
var placing_delta: Label
var ready_badge_slot: Control
var catalogue: PanelContainer
var catalogue_rail: PanelContainer
var catalogue_grid: HBoxContainer
var catalogue_detail: VBoxContainer
var equipment_list: VBoxContainer
var catalogue_count: Label
var category := "rooms"
var category_buttons := {}
var tool_buttons := {}
var hologram_pill: Control
var notice_column: VBoxContainer
var _last_reason := ""
var _preview_valid_material: StandardMaterial3D
var _preview_invalid_material: StandardMaterial3D
var _line_valid_material: StandardMaterial3D
var _line_invalid_material: StandardMaterial3D
var _preview_key := ""
var _debug_backings_visible := true
var _mode_switcher: Dictionary = {}
## Saved windows: {"mid": Vector2, "dir": Vector2} for each glazed hull bay.
var hull_windows: Array = []
## Wall and roof upgrades (scripts/wall_upgrades.gd): shielding and insulation.
var wall_upgrades: Array = []
## Trenches dug on the pad: {cells, ramp} (scripts/trenches.gd).
var trenches: Array = []
## Every Mars-facing wall bay built this rebuild, where a window may go:
## {mid, dir, tangent, outward, length, zone_kind}.
var _hull_bays: Array = []
## Shared walls between two rooms that can take an inner window: same records
## as _hull_bays plus inner = true. Kept apart, as everything outward-facing
## (shielding, emblems) reads _hull_bays.
var _inner_bays: Array = []
var _windows_built: Dictionary = {}
@onready var world := get_parent()

## Colour a zone is drawn in on the site plan. Defaults to its deck colour;
## corridors use steel so they read apart from the rust terrain and orange airlocks.
static func plan_colour(zone_kind: String) -> Color:
	var info: Dictionary = ZONE_TYPES.get(zone_kind, {})
	return info.get("plan_colour", info.get("colour", Color.WHITE)) as Color

func _site_build_limit() -> float:
	# Most regions retain the standard 120 m-wide construction area. Individual
	# maps can offer a different surveyed landing field without changing cell size.
	return float(MHGame.site().get("build_limit", LIMIT))

# ---------- several bases (A4, scripts/bases.gd) ----------

## Where you are: the base you're at (or nearest) and the floor under you. In
## the Site plan, the base it's on.
func refresh_here(_force := false) -> void:
	BASES.ensure(self)
	var player := world.get_node_or_null("Player") as Node3D if world != null and is_inside_tree() else null
	if build_mode or player == null:
		habitat_base_y = BASES.base_y(self, active_base)
	else:
		var p := Vector2(player.global_position.x, player.global_position.z)
		var id := BASES.at(self, p)
		active_base = id if not id.is_empty() else BASES.nearest(self, p)
		habitat_base_y = BASES.floor_at(self, p)
	MHRoomTypes.here = active_base
	if grid != null: grid.position.y = BASES.base_y(self, active_base) + .09

## Opening the Site plan: it's on the base you're at (or nearest), its grid
## and camera over that base's build area.
func _plan_at_base() -> void:
	BASES.ensure(self)
	var player := world.get_node_or_null("Player") as Node3D
	var middle := BASES.centre(self, active_base)
	if player != null:
		var p := Vector2(player.global_position.x, player.global_position.z)
		var id := BASES.at(self, p)
		active_base = id if not id.is_empty() else BASES.nearest(self, p)
		middle = BASES.centre(self, active_base)
		var reach := _site_build_limit() if bool(bases.get(active_base, {}).get("landing", false)) else BASES.REACH
		if is_inf(middle.x): middle = p
		if absf(pivot.position.x - middle.x) > reach or absf(pivot.position.z - middle.y) > reach:
			pivot.position.x = clampf(p.x, middle.x - reach, middle.x + reach)
			pivot.position.z = clampf(p.y, middle.y - reach, middle.y + reach)
	habitat_base_y = BASES.base_y(self, active_base)
	pivot.position.y = 0.0 if bool(bases.get(active_base, {}).get("landing", false)) else habitat_base_y
	MHRoomTypes.here = active_base
	if grid != null and not is_inf(middle.x):
		grid.position = Vector3(snappedf(middle.x, CELL), habitat_base_y + .09, snappedf(middle.y, CELL))
		for overlay in get_tree().get_nodes_in_group("site_plan_overlay"):
			if overlay is Node3D and overlay.name == "UnbuildableOverlay": (overlay as Node3D).visible = bool(bases.get(active_base, {}).get("landing", false)) and build_mode

## A point the active base can build on ("" when it can).
func _point_site_reason(point: Vector2) -> String:
	if BASES.in_area(self, active_base, point): return ""
	if bool(bases.get(active_base, {}).get("landing", false)):
		var site := MHSiteTerrain.unbuildable_reason(point)
		return site if not site.is_empty() else "Outside the surveyed build area"
	return "Too far from the base's core: build within %d m of it" % roundi(BASES.REACH)

## The floor an interior door stands on.
func _door_floor(door_data: Dictionary) -> float:
	for key in ["cell", "outline_grid_cell"]:
		if door_data.has(key):
			var cell: Vector2i = door_data[key]
			return BASES.floor_at(self, Vector2(cell.x * CELL, cell.y * CELL))
	if door_data.get("wall_a") is Vector2: return BASES.floor_at(self, door_data.wall_a as Vector2)
	return habitat_base_y

## A new base for a walker's core: its build area round centre (site metres).
func found_base(id: String, centre: Vector2) -> void:
	BASES.ensure(self)
	var y := _proposed_base_y([Vector2i(roundi(centre.x / CELL), roundi(centre.y / CELL))]) if is_inside_tree() else .35
	var record := BASES.record(id, BASES.label_for(id), centre, y)
	if bases.has(id): record["name"] = str(bases[id].get("name", record.name))
	bases[id] = record

## Refold a base's core (scripts/core_panel.gd): everything comes along, back
## into the shared store (liners, kit, materials); the printed pads and the
## rooms' footprints stay on the ground. The walker stands up again, ready
## for a new spot. Returns why not ("" when it went).
func refold_reason(id: String) -> String:
	if not bases.has(id): return "No base here"
	if main_base == id: return "The crew's landing pad is down here: this is the main base now"
	if BASES.zones_of(self, id).is_empty(): return "Nothing set down here"
	return ""

func refold_base(id: String) -> String:
	var why := refold_reason(id)
	if not why.is_empty(): return why
	var middle := BASES.centre(self, id)
	for index in range(zones.size() - 1, -1, -1):
		var zone: Dictionary = zones[index]
		if BASES.base_of(zone) != id: continue
		if BASES.is_room(zone) and not zone.has("outline") and not zone.has("angled_mount"):
			traces.append({"cells": (zone.get("cells", []) as Array).duplicate(), "y": BASES.zone_y(self, zone), "base": id})
		zones.remove_at(index)
	_history = _history.filter(func(step): return not (str(step.get("type", "")) == "zone" and BASES.base_of(step.zone) == id))
	# Outdoor kit round the base comes too.
	for index in range(placed_surface.size() - 1, -1, -1):
		if index >= placed_surface.size(): continue
		var at: Vector3 = placed_surface[index].get("position", Vector3.ZERO)
		if not is_inf(middle.x) and absf(at.x - middle.x) <= BASES.REACH and absf(at.z - middle.y) <= BASES.REACH:
			remove_surface_equipment(str(placed_surface[index].get("placement_id", "")))
	_prune_equipment()
	bases[id]["centre"] = Vector2.INF
	bases[id]["landing"] = false
	bases[id]["refolds"] = int(bases[id].get("refolds", 0)) + 1
	_rebuild()
	return ""

func _ready() -> void:
	add_to_group("habitat_builder")
	habitat_changed.connect(_refresh_mode_switcher)
	habitat_changed.connect(func() -> void: _mark_interior_layer.call_deferred())
	root=Node3D.new(); root.name="Habitat"; world.add_child(root)
	preview=Node3D.new(); preview.name="ZonePreview"; world.add_child(preview)
	furnishing=Node3D.new(); furnishing.name="HabitatEquipment"; world.add_child(furnishing)
	surface_furnishing=Node3D.new(); surface_furnishing.name="SurfaceEquipment"; world.add_child(surface_furnishing)
	if display_only: return
	_camera(); _grid(); _ui(); _create_player_marker()

## Everything the habitat is made of (and furnished with) also sits on visual
## layer 2, so the indoor fill lights (OriginalMarsEnvironment) light the
## inside of the base and nothing else: the night outside stays dark.
const INTERIOR_LAYER := 2
func _mark_interior_layer() -> void:
	for holder in [root, furnishing]:
		if holder == null or not is_instance_valid(holder): continue
		for node in holder.find_children("*", "VisualInstance3D", true, false):
			(node as VisualInstance3D).layers |= INTERIOR_LAYER

func _unhandled_input(event: InputEvent) -> void:
	if display_only: return
	# The gamepad (scripts/mh_input.gd): D-pad left in and out, RB/LB turn, B backs out.
	if event is InputEventJoypadButton:
		var active_player := world.get_node_or_null("Player") as Node
		if MHInput.pressed(event, "build") and not (active_player != null and (bool(active_player.get_meta("driving", false)) or bool(active_player.get_meta("interior_build_active", false)) or bool(active_player.get_meta("surface_build_active", false)))):
			if build_mode: _toggle()
			elif not BUILD_RULES.b_reason(self).is_empty(): _flash_notice("info", BUILD_RULES.b_reason(self), BUILD_RULES.b_detail(self))
			elif player_can_furnish(): interior_build_requested.emit()
			elif BUILD_RULES.stage(self) == "set_down": open_from_terminal()
			elif BUILD_RULES.slice(self): open_outdoor_build()
			else: _toggle()
			get_viewport().set_input_as_handled()
		elif build_mode and (MHInput.pressed(event, "rotate") or MHInput.pressed(event, "rotate_back")):
			var back := MHInput.pressed(event, "rotate_back")
			if equipment_id.is_empty() and kind in FREE_SITE_KINDS: _turn_free_site(-PI/12.0 if back else PI/12.0); MHAudio.sfx("rotate")
			elif equipment_id.is_empty() and kind=="corridor" and corridor_drawing: corridor_flip=not corridor_flip; _preview_key=""; MHAudio.sfx("rotate")
			elif not equipment_id.is_empty() or kind in ["airlock", "vehicle_bay", "corridor", "trench", "general"]: _rotate_airlock(); _preview_key=""; _refresh_catalogue()
			get_viewport().set_input_as_handled()
		elif build_mode and MHInput.pressed(event, "cancel"):
			if corridor_drawing: _end_corridor_drawing()
			elif dragging or not angled_corridor_mount.is_empty(): dragging=false; angled_corridor_mount={}; _draw_preview([],false)
			else: _toggle()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_B:
			var active_player := world.get_node_or_null("Player") as Node
			if active_player != null and bool(active_player.get_meta("driving", false)):
				return   # get out of the rover first
			if active_player != null and bool(active_player.get_meta("interior_build_active", false)):
				return
			if active_player != null and bool(active_player.get_meta("surface_build_active", false)):
				return
			# B opens the view that fits where the player stands (Interior inside a
			# room, Site plan outside) and closes either. Shift+B swaps between the
			# two views; from Explore it always opens the Site plan, so a player
			# inside the habitat can still add rooms or an airlock.
			if build_mode:
				if event.shift_pressed: _switch_to_interior()
				else: _toggle()
			elif not BUILD_RULES.b_reason(self).is_empty():
				_flash_notice("info", BUILD_RULES.b_reason(self), BUILD_RULES.b_detail(self))
			elif not event.shift_pressed and player_can_furnish():
				interior_build_requested.emit()
			elif BUILD_RULES.stage(self) == "set_down":
				open_from_terminal()   # the walker's knelt with the hab: plan where it goes
			elif BUILD_RULES.slice(self):
				# 23 Nov: outside, B places outdoor gear (first person, on the
				# ground). Rooms are planned at a Site plan terminal.
				open_outdoor_build()
			else:
				_toggle()
		elif event.keycode == KEY_F9 and event.ctrl_pressed:   # F9 alone is quickload
			_toggle_backing_debug_visibility()
		elif build_mode and event.keycode==KEY_V and _freeform_mode_available():
			room_draw_mode = "freeform" if room_draw_mode == "rectangle" else "rectangle"
			_cancel_freeform()
			_refresh_catalogue()
		elif build_mode and _freeform_active() and event.keycode == KEY_ENTER:
			_finish_freeform()
		elif build_mode and _freeform_active() and event.keycode == KEY_BACKSPACE:
			if not freeform_points.is_empty(): freeform_points.remove_at(freeform_points.size() - 1)
		elif build_mode and catalogue!=null and catalogue.visible and event.keycode>=KEY_1 and event.keycode<=KEY_9 and not event.ctrl_pressed:
			# 1-9 pick a card in the build bar's current tab.
			for card in catalogue_grid.get_children():
				if int(card.get_meta("pick_index",0))==int(event.keycode)-int(KEY_0): (card as Button).pressed.emit()
		elif build_mode and event.keycode==KEY_R and equipment_id.is_empty() and kind in FREE_SITE_KINDS: _turn_free_site(-PI/12.0 if event.shift_pressed else PI/12.0); MHAudio.sfx("rotate")
		elif build_mode and event.keycode==KEY_R and equipment_id.is_empty() and kind=="corridor" and corridor_drawing: corridor_flip=not corridor_flip; _preview_key=""; MHAudio.sfx("rotate")
		elif build_mode and event.keycode==KEY_T and equipment_id.is_empty() and kind=="corridor" and corridor_drawing: corridor_diagonal=not corridor_diagonal; _preview_key=""; MHAudio.sfx("rotate")
		# 21 Nov playtest: R never turned the walker's core ("general"); its long side follows the airlock arrow (build_rules.gd fixed_cells).
		elif build_mode and event.keycode==KEY_R and (not equipment_id.is_empty() or kind=="airlock" or kind=="vehicle_bay" or kind=="corridor" or kind=="trench" or kind=="general"): _rotate_airlock(); _preview_key=""; _refresh_catalogue()
		elif build_mode and event.keycode==KEY_ESCAPE:
			# Escape first cancels an in-progress placement; only an idle planner
			# lets it through to open the pause screen.
			if _freeform_active() and not freeform_points.is_empty():
				_cancel_freeform(); get_viewport().set_input_as_handled()
			elif corridor_drawing:
				_end_corridor_drawing(); get_viewport().set_input_as_handled()
			elif dragging or not angled_corridor_mount.is_empty():
				dragging=false; angled_corridor_mount={}; _draw_preview([],false); get_viewport().set_input_as_handled()
		elif build_mode and event.keycode==KEY_DELETE: _remove_at(hover)
		elif build_mode and event.keycode==KEY_X: _set_tool("place" if tool=="remove" else "remove")
		elif build_mode and event.keycode==KEY_Z and event.ctrl_pressed: _undo()
		elif build_mode and event.keycode==KEY_TAB: _set_catalogue_open(not catalogue.visible); get_viewport().set_input_as_handled()
		elif build_mode and event.keycode==KEY_F and not event.ctrl_pressed: _set_tool("place" if tool=="footprint" else "footprint"); get_viewport().set_input_as_handled()
		elif build_mode and event.keycode==KEY_L and plan_legend!=null: plan_legend.visible=not plan_legend.visible; get_viewport().set_input_as_handled()
	if not build_mode or not event is InputEventMouseButton: return
	# Wheel notches arrive as a press and a release; zoom once per notch.
	if event.button_index==MOUSE_BUTTON_WHEEL_UP:
		if event.pressed: zoom=maxf(20.0,zoom-4.0); _zoom(); lesson_done["look"]=true
	elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
		if event.pressed: zoom=minf(90.0,zoom+4.0); _zoom(); lesson_done["look"]=true
	elif event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		if _freeform_active(): _cancel_freeform()
		elif corridor_drawing: _end_corridor_drawing()
		else: dragging=false; angled_corridor_mount={}; _set_tool("place"); _draw_preview([],false)
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if tool=="remove":
			if event.pressed: _remove_at(hover)
			return
		if tool=="footprint":
			if event.pressed and not _pointer_over_ui(): _edit_room_footprint(hover, event.ctrl_pressed)
			return
		if tool=="reassign":
			if event.pressed and not _pointer_over_ui(): reassign_room_at(hover)
			return
		if not equipment_id.is_empty():
			if event.pressed and not _pointer_over_ui(): _place_selected_equipment(hover)
			return
		if _freeform_active():
			if event.pressed and not _pointer_over_ui(): _add_freeform_point()
			return
		if kind in SITE_UPGRADES:
			if event.pressed and not _pointer_over_ui(): _place_ladder()
			return
		if kind in FREE_SITE_KINDS:
			if event.pressed and not _pointer_over_ui(): _place_free_site()
			return
		if event.pressed and not _pointer_over_ui() and kind in ["airlock", "corridor"] and not corridor_drawing:
			if kind == "corridor" and _begin_angled_corridor_drag(): return
			if _try_place_angled_outline_connector(): return
		if not event.pressed and not angled_corridor_mount.is_empty():
			_finish_angled_corridor_drag()
			return
		if kind == "corridor":
			if event.pressed and not _pointer_over_ui(): _corridor_click()
			return
		if event.pressed: dragging=true; drag_start=hover
		elif dragging:
			dragging=false
			var cells := _cells(drag_start,hover)
			var reason := _invalid_reason(cells)
			if reason.is_empty() and kind=="trench":
				var trench := {"cells":cells,"ramp":airlock_direction}
				trenches.append(trench); _history.append({"type":"trench","trench":trench}); _learn("trench")
				_rebuild()
				MHAudio.sfx("place")
				_flash_notice("valid","Trench dug","Build rooms in it: earth against their walls shields them. Roof Shielding buries them.")
			elif reason.is_empty():
				if zones.is_empty(): habitat_base_y=_proposed_base_y(cells)
				var zone := {"kind":kind,"cells":cells,"door_direction":airlock_direction,"cost":_zone_cost(cells)}
				BUILD_RULES.placed(self, zone)
				zones.append(zone); _history.append({"type":"zone","zone":zone}); _learn(str(zone.kind))
				BUILD_RULES.with_airlock(self, zone)
				_rebuild()
				_after_room_placed()
				MHAudio.sfx("place")
				var left := MHGame.cargo_budget()-_used_cargo()
				if left<MHGame.cargo_budget()*.1: _flash_notice("warn","Cargo is getting tight","%s left — about %d more cells." % [MHStyle.kg(left),left/cell_cost("living")])
			elif not _pointer_over_ui():
				_flash_notice("invalid","Can't place here",reason+".")
			_draw_preview([],false)

var _r_held := 0.0
var _r_repeat := 0.0

var _budget_refresh := 0.0

func _process(delta: float) -> void:
	_here_refresh -= delta
	if _here_refresh <= 0.0:
		_here_refresh = .25
		refresh_here()
	if not build_mode:
		corridor_drawing = false
		return
	if corridor_drawing and (kind != "corridor" or tool != "place" or not equipment_id.is_empty()): _end_corridor_drawing()
	# Printing and resupplies change the cargo over time, not only on edits.
	_budget_refresh -= delta
	if _budget_refresh <= 0.0:
		_budget_refresh = .5
		_update_budget()
	_hold_rotate_plan(delta)
	_update_player_marker()
	_update_plan_legend()
	_update_kit_panel()
	# Removing and furnishing pick against the deck the player sees, not the ground.
	# Everything picks against the plan grid's own plane (the site's level), not
	# height 0: on a raised site a zero-height cast slid the ghost off the mouse.
	hover=_cell_at_mouse(_plan_plane_y())
	if grid!=null:
		(grid.material_override as ShaderMaterial).set_shader_parameter("centre",pivot.position)
		((grid.get_child(0) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("centre",pivot.position)
	var move:=Vector3.ZERO
	if Input.is_key_pressed(KEY_W): move.z-=1
	if Input.is_key_pressed(KEY_S): move.z+=1
	if Input.is_key_pressed(KEY_A): move.x-=1
	if Input.is_key_pressed(KEY_D): move.x+=1
	if Input.is_key_pressed(KEY_Q): pivot.rotate_y(1.4*delta)
	if Input.is_key_pressed(KEY_E): pivot.rotate_y(-1.4*delta)
	# The gamepad: the left stick pans, the right stick orbits.
	var pad_pan := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if pad_pan.length() > MHInput.PAD_DEADZONE: move += Vector3(pad_pan.x, 0.0, pad_pan.y)
	var pad_orbit := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(pad_orbit) > MHInput.PAD_DEADZONE: pivot.rotate_y(-1.4 * pad_orbit * delta)
	if move.length()>0 or Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_E) or absf(pad_orbit)>MHInput.PAD_DEADZONE: lesson_done["look"]=true
	if move.length()>0:
		# Faster when zoomed out; Shift doubles it.
		var pan_speed:=28.0*zoom/54.0*(2.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
		pivot.position+=pivot.basis*move.normalized()*pan_speed*delta
		var site_limit := _site_build_limit() if bool(bases.get(active_base, {}).get("landing", false)) else BASES.REACH
		var middle := BASES.centre(self, active_base)
		pivot.position.x=clampf(pivot.position.x,middle.x-site_limit,middle.x+site_limit); pivot.position.z=clampf(pivot.position.z,middle.y-site_limit,middle.y+site_limit)
	_update_player_marker()
	if not kind in SITE_UPGRADES or tool=="remove" or not equipment_id.is_empty(): _hide_ladder_ghost()
	if not kind in FREE_SITE_KINDS or tool=="remove" or not equipment_id.is_empty(): _hide_free_ghost()
	if tool=="remove" or _pointer_over_ui():
		_draw_preview([],false); _update_hologram_ui([],"")
		return
	if tool=="footprint":
		_draw_footprint_preview()
		_update_hologram_ui([] if hover.x == 999 else [hover], _footprint_hover_reason(hover))
		return
	if tool=="reassign":
		# The whole room under the cursor lights up: green if it can change.
		var target:=_zone_at(hover)
		var target_reason:=reassign_reason(target)
		_draw_preview(target.get("cells", []) if not target.is_empty() else [], target_reason.is_empty())
		_update_hologram_ui([], target_reason)
		return
	if not equipment_id.is_empty():
		var equipment_reason:=equipment_invalid_reason(equipment_id,hover)
		_draw_equipment_preview(hover,equipment_reason.is_empty())
		_update_hologram_ui([] if hover.x==999 else [hover],equipment_reason)
		return
	if _freeform_active():
		var cursor_point := _freeform_cursor_point()
		var freeform_reason := freeform_invalid_reason(freeform_points) if freeform_points.size() >= 3 else "Place at least 3 points"
		_draw_freeform_preview(cursor_point, freeform_reason)
		_update_hologram_ui([], freeform_reason)
		return
	if kind in ["airlock", "corridor"] and not corridor_drawing:
		var mouse_point := _world_point_at_mouse(habitat_base_y)
		if not is_inf(mouse_point.x):
			if kind == "corridor" and not angled_corridor_mount.is_empty():
				var dragged_mount: Dictionary = angled_corridor_mount.duplicate(true)
				dragged_mount["length"] = _angled_corridor_length(dragged_mount, Vector2(mouse_point.x, mouse_point.z))
				var dragged_reason := _angled_outline_mount_invalid_reason(dragged_mount)
				_draw_angled_outline_connector_preview(dragged_mount, dragged_reason.is_empty())
				_update_hologram_ui([], dragged_reason, dragged_mount)
				return
			var angled_mount := _angled_outline_mount_at(Vector2(mouse_point.x, mouse_point.z))
			if not angled_mount.is_empty():
				var mount_reason := _angled_outline_mount_invalid_reason(angled_mount)
				_draw_angled_outline_connector_preview(angled_mount, mount_reason.is_empty())
				_update_hologram_ui([], mount_reason, angled_mount)
				return
	if kind in FREE_SITE_KINDS:
		_draw_preview([],false)
		if kind == "ice_extractor" and preview.get_child_count() == 0 and not RODWELL.on(): _add_ice_heatmap()
		_update_hologram_ui([], _free_site_preview())
		return
	if kind in SITE_UPGRADES:
		_draw_preview([],false)
		var ladder_reason := _ladder_preview()
		_update_hologram_ui([], ladder_reason)
		return
	if kind == "corridor":
		_corridor_preview()
		return
	var cells:=_cells(drag_start if dragging else hover,hover)
	var reason:=_invalid_reason(cells)
	_draw_preview(cells,reason.is_empty())
	_update_hologram_ui(cells,reason)

## Holding R in the site plan keeps rotating, one 90° step about every third
## of a second after a short delay (a tap is still one step).
func _hold_rotate_plan(delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_R) and equipment_id.is_empty() and kind in FREE_SITE_KINDS and not kind in CELL_SITE_KINDS:
		_r_held += delta
		if _r_held >= .4: _turn_free_site(delta * (-1.8 if Input.is_key_pressed(KEY_SHIFT) else 1.8))
		return
	if not Input.is_physical_key_pressed(KEY_R) or (kind == "corridor" and corridor_drawing) or not (not equipment_id.is_empty() or kind in ["airlock", "vehicle_bay", "corridor"]):
		_r_held = 0.0
		return
	_r_held += delta
	if _r_held < .4: return
	_r_repeat -= delta
	if _r_repeat <= 0.0:
		_r_repeat = .33
		_rotate_airlock()
		_refresh_catalogue()

func _pointer_over_ui() -> bool:
	var hovered:=get_viewport().gui_get_hovered_control()
	return hovered!=null and hovered.mouse_filter!=Control.MOUSE_FILTER_IGNORE

## Opened at a Site plan terminal (version 3: the only way in).
var from_terminal := false
func open_from_terminal() -> void:
	if build_mode or display_only: return
	if not BUILD_RULES.b_reason(self, true).is_empty():
		_flash_notice("info", BUILD_RULES.b_reason(self, true), BUILD_RULES.b_detail(self))
		return
	from_terminal = true
	_toggle()

func _toggle() -> void:
	if build_mode: from_terminal = false
	_hide_ladder_ghost()
	_hide_free_ghost()
	build_mode=!build_mode; ui.visible=build_mode; grid.visible=build_mode; camera.current=build_mode
	if build_mode: _plan_at_base()
	MHAudio.sfx("mode_build" if build_mode else "mode_explore",0.0,0.0); MHAudio.build_layer(build_mode)
	world.get_node("Player/Head/Camera3D").current=!build_mode
	var explore_hud:=world.get_node_or_null("ExploreHUD") as CanvasLayer
	if explore_hud!=null: explore_hud.visible=not build_mode
	if not build_mode: _set_tool("place"); _update_hologram_ui([],""); _preview_key=""; _draw_preview([],false); BUILD_RULES.plan_closed(self)
	elif not display_only and not BUILD_RULES.kit_drop(self): preload("res://scripts/feature_hints.gd").first(get_tree(), "site_plan")   # the kit drop teaches it (docs/archive/design-notes/first-base-kit.md)
	if build_mode and BUILD_RULES.stage(self) == "set_down":
		# The first lesson: the module first, then its airlock.
		equipment_id = ""
		if BUILD_RULES.module_zone(self).is_empty(): category = "rooms"; kind = "general"
		else: category = str(ZONE_INFO.airlock.cat); kind = "airlock"
		_refresh_catalogue()
	_set_build_view(build_mode)
	_update_player_marker()
	_refresh_mode_switcher()
	var player:=world.get_node("Player"); player.set_meta("build_mode_active",build_mode)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if build_mode else Input.MOUSE_MODE_CAPTURED
	if not build_mode:
		dragging=false; _draw_preview([],false)
		# Leave the player exactly where they were when the plan view was opened.
		# Build mode is a camera/tool mode, not a teleport or respawn.
		player.velocity=Vector3.ZERO

## Version 3, B outside: outdoor props, placed in first person
## (scripts/surface_build_controller.gd: the same build bar as inside).
## Never equipment: the power module, stakes and field kit are carried.
func open_outdoor_build() -> void:
	if SURFACE_EQUIPMENT.is_empty(): return
	surface_build_requested.emit(str(SURFACE_EQUIPMENT.keys()[0]))

## True when the player stands inside a habitat zone, where Interior build works.
func player_can_furnish() -> bool:
	var player := world.get_node_or_null("Player") as Node3D
	return player != null and is_inside(player.global_position)

## Name of the room the player stands in ("" outside), for build-mode banners.
func player_room_label() -> String:
	if not player_can_furnish(): return ""
	var player := world.get_node("Player") as Node3D
	var zone := _zone_at_point(Vector2(player.global_position.x, player.global_position.z))
	return str(ZONE_TYPES.get(str(zone.get("kind", "")), {}).get("label", "Habitat"))

## Site plan → Interior. Leaves the plan view and hands over to the interior
## builder, or explains why it can't from here.
func _switch_to_interior() -> void:
	if not player_can_furnish():
		_flash_notice("warn", "Interior needs a room", "Your astronaut is outside. Walk into a room, then press B to furnish it.")
		return
	if build_mode: _toggle()
	interior_build_requested.emit()

func _refresh_mode_switcher() -> void:
	if _mode_switcher.is_empty(): return
	var interior_tab := _mode_switcher.interior as Button
	interior_tab.disabled = not player_can_furnish()
	interior_tab.tooltip_text = "Furnish the room your astronaut is standing in" if not interior_tab.disabled else "Your astronaut is outside. Walk into a room to furnish it."

func _create_player_marker() -> void:
	player_marker = Node3D.new()
	player_marker.name = "BuildModePlayerMarker"
	player_marker.visible = false
	world.add_child(player_marker)
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = .22
	mesh.bottom_radius = .34
	mesh.height = .08
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#FF8A3D")
	material.emission_enabled = true
	material.emission = Color("#FF5C22")
	material.emission_energy_multiplier = 1.8
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_instance.material_override = material
	mesh_instance.position.y = .14
	player_marker.add_child(mesh_instance)
	var arrow := MeshInstance3D.new()
	var arrow_mesh := CylinderMesh.new()
	arrow_mesh.top_radius = 0.0
	arrow_mesh.bottom_radius = .16
	arrow_mesh.height = .34
	arrow.mesh = arrow_mesh
	arrow.rotation.x = PI * .5
	arrow.position = Vector3(0, .16, -.28)
	arrow.material_override = material
	player_marker.add_child(arrow)
	player_marker_label = _label3d("PLAYER CELL", 28, Color("#FFE2B4"), 800)
	player_marker_label.position = Vector3(0, .55, 0)
	player_marker.add_child(player_marker_label)

func _update_player_marker() -> void:
	if player_marker == null:
		return
	var player := world.get_node_or_null("Player") as Node3D
	player_marker.visible = build_mode and player != null
	if player != null:
		var cell := Vector2i(roundi(player.global_position.x / CELL), roundi(player.global_position.z / CELL))
		# The planner communicates occupancy at construction-cell resolution. Keep
		# the marker on the blueprint plane instead of following the player's body
		# height over uneven terrain or a raised deck.
		player_marker.global_position = Vector3(cell.x * CELL, habitat_base_y + .13, cell.y * CELL)
		player_marker_label.text = "PLAYER CELL\n(%d, %d)" % [cell.x, cell.y]

## The plane the Site plan's grid is drawn on: the base's floor level.
func _plan_plane_y() -> float:
	if is_finite(habitat_base_y): return habitat_base_y
	return BASES.base_y(self, active_base)

# Equipment sits on the raised deck, so it projects onto the floor height
# rather than the ground plane the zone painter uses.
func _cell_at_mouse(plane_y := 0.0) -> Vector2i:
	var origin:=camera.project_ray_origin(get_viewport().get_mouse_position())
	var direction:=camera.project_ray_normal(get_viewport().get_mouse_position())
	if absf(direction.y)<.001: return Vector2i(999,999)
	var point:=origin+direction*((plane_y-origin.y)/direction.y)
	return Vector2i(roundi(point.x/CELL),roundi(point.z/CELL))

func _world_point_at_mouse(plane_y := 0.0) -> Vector3:
	var origin := camera.project_ray_origin(get_viewport().get_mouse_position())
	var direction := camera.project_ray_normal(get_viewport().get_mouse_position())
	if absf(direction.y) < .001: return Vector3.INF
	return origin + direction * ((plane_y - origin.y) / direction.y)

func _cells(a: Vector2i,b: Vector2i) -> Array:
	var out:Array=[]
	if a.x==999 or b.x==999: return out
	var fixed := BUILD_RULES.fixed_cells(self, kind, b, a)
	if not fixed.is_empty(): return fixed
	if kind=="airlock":
		# Airlocks are short, straight chambers: drag along their orange outside arrow.
		if airlock_direction.x!=0 and a.y!=b.y: return out
		if airlock_direction.y!=0 and a.x!=b.x: return out
		var length:=absi(b.x-a.x)+absi(b.y-a.y)+1
		if length>3: return out
		for x in range(mini(a.x,b.x),maxi(a.x,b.x)+1):
			for z in range(mini(a.y,b.y),maxi(a.y,b.y)+1): out.append(Vector2i(x,z))
		return out
	if kind == "landing_pad": return BASE_PIECES.pad_cells(b)
	if kind in SITE_MACHINES: return [b]
	if kind=="corridor" and a.x!=b.x and a.y!=b.y: return out
	for x in range(mini(a.x,b.x),maxi(a.x,b.x)+1):
		for z in range(mini(a.y,b.y),maxi(a.y,b.y)+1): out.append(Vector2i(x,z))
	return out

# ---------- corridors, click to click ----------

## The L from a to b: along one axis to the bend, then along the other.
func _corridor_route(a: Vector2i, b: Vector2i, x_first: bool) -> Array:
	var out: Array = [a]
	var at := a
	for axis in ([0, 1] if x_first else [1, 0]):
		var target: int = b.x if axis == 0 else b.y
		while (at.x if axis == 0 else at.y) != target:
			if axis == 0: at.x += signi(target - at.x)
			else: at.y += signi(target - at.y)
			out.append(at)
	return out

## The next leg towards `target`: {cells, into, direction, reason}. A start
## inside a room leaves it where the route crosses its wall; a route that
## reaches a room or corridor stops against it (`into`).
func _corridor_leg(target: Vector2i) -> Dictionary:
	var leg := {"cells": [], "into": {}, "direction": Vector2i.ZERO, "reason": ""}
	if target.x == 999: leg.reason = "Point at the ground"; return leg
	var after_diagonal := corridor_zone.has("outline")
	var growing := not corridor_zone.is_empty() and not after_diagonal
	var from: Vector2i = corridor_tip if after_diagonal else ((corridor_zone.cells as Array).back() if growing else corridor_anchor)
	var delta := target - from
	var x_first := absi(delta.x) >= absi(delta.y)
	if corridor_flip: x_first = not x_first
	var route := _corridor_route(from, target, x_first)
	if growing or after_diagonal: route.remove_at(0)
	if after_diagonal and not route.is_empty():
		# Out of a 45° leg's far square, straight on along one of its two directions.
		var first_step: Vector2i = route[0] - from
		leg.direction = first_step
		if first_step != Vector2i(corridor_tip_diagonal.x, 0) and first_step != Vector2i(0, corridor_tip_diagonal.y):
			leg.reason = "Carry straight on out of the 45° leg (R flips the bend)"
	elif not growing:
		while not route.is_empty() and _occupied(route[0]):
			var left: Vector2i = route.pop_front()
			if not route.is_empty(): leg.direction = route[0] - left
	for index in range(route.size()):
		if _occupied(route[index]):
			leg.into = _zone_at(route[index])
			route = route.slice(0, index)
			break
	leg.cells = route
	if growing and leg.into == corridor_zone: leg.reason = "A corridor can't cross itself"
	return leg

## The square of one cell, as an outline.
func _cell_square(cell: Vector2i) -> PackedVector2Array:
	return _freeform_cell_polygon(cell)

## The next 45° leg towards `target`: {outline, cells, tip, diagonal, reason}.
## It starts one cell straight on from the corridor's end (so it meets it on a
## whole cell face) and runs diagonally; its outline is the hull of its two end
## squares, so its long walls run at 45° along the cell corners and its ends
## are square, ready for the next straight leg.
func _corridor_diagonal_leg(target: Vector2i) -> Dictionary:
	var leg := {"outline": PackedVector2Array(), "cells": [], "tip": Vector2i.ZERO, "diagonal": Vector2i.ZERO, "reason": ""}
	if target.x == 999: leg.reason = "Point at the ground"; return leg
	var start := corridor_anchor
	var travel := Vector2i.ZERO
	if corridor_zone.has("outline"):
		leg.reason = "Add a straight leg between two 45° legs"; return leg
	if corridor_zone.is_empty():
		if _occupied(corridor_anchor) or not _zone_at_point(Vector2(corridor_anchor) * CELL).is_empty():
			leg.reason = "Leave the room with a straight leg, then turn 45° (T)"; return leg
	else:
		var cells: Array = corridor_zone.cells
		travel = cells.back() - cells[cells.size() - 2] if cells.size() > 1 else corridor_zone.get("door_direction", Vector2i(0, -1))
		start = cells.back() + travel
	var delta := target - start
	var direction := Vector2i(signi(delta.x), signi(delta.y))
	var steps := mini(absi(delta.x), absi(delta.y))
	if steps == 0: leg.reason = "Move the cursor off to one side for a 45° leg"; return leg
	if travel != Vector2i.ZERO and travel != Vector2i(direction.x, 0) and travel != Vector2i(0, direction.y):
		leg.reason = "Too sharp: a 45° leg bends off the way the corridor is going"; return leg
	var finish := start + direction * steps
	var corners := _cell_square(start) + _cell_square(finish)
	var hull := Geometry2D.convex_hull(corners)
	if hull.size() > 1 and hull[0].is_equal_approx(hull[hull.size() - 1]): hull.remove_at(hull.size() - 1)
	leg.outline = hull
	leg.cells = _freeform_cells(hull)
	leg.tip = finish
	leg.diagonal = direction
	leg.reason = freeform_invalid_reason(hull)
	return leg

func _corridor_click() -> void:
	if not corridor_drawing:
		if hover.x == 999: return
		corridor_drawing = true; corridor_anchor = hover; corridor_zone = {}; corridor_flip = false; _preview_key = ""
		MHAudio.sfx("ui_click", -6.0)
		return
	if corridor_diagonal:
		_corridor_click_diagonal()
		return
	var leg := _corridor_leg(hover)
	var cells: Array = leg.cells
	if cells.is_empty():
		# Clicking where it already ends (or the room beside that end) finishes it.
		if leg.reason.is_empty(): _end_corridor_drawing()
		else: _flash_notice("invalid", "Can't place here", str(leg.reason) + ".")
		return
	var reason := str(leg.reason)
	if reason.is_empty(): reason = _invalid_reason(cells)
	if not reason.is_empty():
		_flash_notice("invalid", "Can't place here", reason + ".")
		return
	if zones.is_empty(): habitat_base_y = _proposed_base_y(cells)
	if corridor_zone.is_empty() or corridor_zone.has("outline"):
		var facing: Vector2i = leg.direction
		if facing == Vector2i.ZERO: facing = cells[1] - cells[0] if cells.size() > 1 else airlock_direction
		corridor_zone = {"kind": "corridor", "cells": cells, "door_direction": facing, "cost": _zone_cost(cells)}
		zones.append(corridor_zone); _history.append({"type": "zone", "zone": corridor_zone}); _learn("corridor")
	else:
		var index := zones.find(corridor_zone)
		if index < 0: _end_corridor_drawing(); return
		# Each leg undoes on its own: the grown corridor remembers the shorter one.
		var grown := corridor_zone.duplicate(true)
		grown["cells"] = (corridor_zone.cells as Array) + cells
		grown["cost"] = _zone_cost(grown.cells)
		grown["undo_restore"] = corridor_zone
		zones[index] = grown
		_history.append({"type": "zone", "zone": grown})
		corridor_zone = grown
	var hatched := _hatch_corridor_ends(corridor_zone)
	_rebuild()
	MHAudio.sfx("place")
	if not hatched.is_empty(): _flash_notice("info", "Hatch fitted", "Where it meets the %s. Remove it in Interior mode (X) to leave that end open." % ", ".join(hatched), false)
	if not (leg.into as Dictionary).is_empty(): _end_corridor_drawing()
	corridor_flip = false
	_preview_key = ""

func _corridor_click_diagonal() -> void:
	var leg := _corridor_diagonal_leg(hover)
	if not str(leg.reason).is_empty():
		_flash_notice("invalid", "Can't place here", str(leg.reason) + ".")
		return
	var outline: PackedVector2Array = leg.outline
	if zones.is_empty(): habitat_base_y = _proposed_freeform_base_y(outline)
	var zone := {"kind": "corridor", "cells": leg.cells, "outline": outline, "door_direction": leg.diagonal, "cost": _freeform_cost(outline)}
	zones.append(zone); _history.append({"type": "zone", "zone": zone}); _learn("corridor")
	corridor_zone = zone
	corridor_tip = leg.tip
	corridor_tip_diagonal = leg.diagonal
	corridor_diagonal = false   # the next leg is straight again; T for another 45°
	_rebuild()
	MHAudio.sfx("place")
	_preview_key = ""

func _end_corridor_drawing() -> void:
	corridor_drawing = false
	corridor_diagonal = false
	corridor_zone = {}
	_corridor_last_leg = {}
	_preview_key = ""
	if preview != null: _draw_preview([], false)

func _corridor_preview() -> void:
	if not corridor_drawing:
		_corridor_last_leg = {}
		var start: Array = [] if hover.x == 999 else [hover]
		var start_reason := "" if start.is_empty() or _occupied(hover) else _invalid_reason(start)
		_draw_preview(start, start_reason.is_empty())
		_update_hologram_ui([], start_reason)
		return
	if corridor_diagonal:
		var diagonal := _corridor_diagonal_leg(hover)
		_corridor_last_leg = {}
		_draw_corridor_diagonal_preview(diagonal.outline, str(diagonal.reason).is_empty())
		_update_hologram_ui([], str(diagonal.reason))
		return
	var leg := _corridor_leg(hover)
	_corridor_last_leg = leg
	var reason := str(leg.reason)
	if reason.is_empty() and not (leg.cells as Array).is_empty(): reason = _invalid_reason(leg.cells)
	_draw_preview(leg.cells, reason.is_empty())
	_update_hologram_ui(leg.cells, reason)

## The ghost of a 45° leg: its outline, filled, and an arrow out of its far end.
func _draw_corridor_diagonal_preview(outline: PackedVector2Array, valid: bool) -> void:
	var key := "diagonal|%s|%s" % [outline, valid]
	if key == _preview_key: return
	_preview_key = key
	for child in preview.get_children(): child.queue_free()
	if outline.size() < 3: return
	_ensure_preview_materials()
	var fill := _preview_valid_material if valid else _preview_invalid_material
	var edge := _freeform_marker_material(MHStyle.HOLO_VALID if valid else MHStyle.HOLO_INVALID)
	var base_y := habitat_base_y if not zones.is_empty() else _proposed_freeform_base_y(outline)
	for index in range(outline.size()):
		_add_freeform_preview_strip(outline[index], outline[(index + 1) % outline.size()], base_y, edge)
	var fill_mesh := ImmediateMesh.new(); fill_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, fill)
	for index in Geometry2D.triangulate_polygon(outline): fill_mesh.surface_add_vertex(Vector3(outline[index].x, base_y + .045, outline[index].y))
	fill_mesh.surface_end()
	var polygon := MeshInstance3D.new(); polygon.mesh = fill_mesh; polygon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; preview.add_child(polygon)

## What each open end of the corridor being drawn will do, on the ghost.
func _corridor_end_tags(cells: Array) -> void:
	if not corridor_drawing or cells.is_empty(): return
	var path: Array = ((corridor_zone.get("cells", []) as Array) + cells) if not corridor_zone.is_empty() and not corridor_zone.has("outline") else cells
	var facing: Vector2i = corridor_zone.get("door_direction", _corridor_last_leg.get("direction", Vector2i.ZERO))
	if facing == Vector2i.ZERO: facing = path[1] - path[0] if path.size() > 1 else airlock_direction
	var draft := {"kind": "corridor", "cells": path, "door_direction": facing}
	for end in _corridor_ends(draft):
		var cell: Vector2i = end[0]
		# The start of a corridor already placed is settled; tag only what this leg changes.
		if not corridor_zone.is_empty() and not corridor_zone.has("outline") and not cells.has(cell): continue
		var other := _zone_across(cell, end[1])
		var text := "SEALED END"
		if _mergeable_room(other): text = "HATCH · %s" % str(ZONE_TYPES[str(other.kind)].label).to_upper()
		elif _is_habitat_zone(other): text = "OPEN · %s" % str(ZONE_TYPES[str(other.kind)].label).to_upper()
		_airlock_arrow(cell, text, end[1])

## A hatch wherever a corridor's end meets a room, so the rooms keep their own
## air. Corridor and airlock ends stay open, and a vehicle bay has its own
## door. Only for `target` (the corridor or room just placed), so a hatch the
## player took out stays out.
func _hatch_corridor_ends(target: Dictionary) -> Array:
	var joined: Array = []
	for zone in zones:
		if not _is_grid_corridor(zone): continue
		for end in _corridor_ends(zone):
			var cell: Vector2i = end[0]
			var side: Vector2i = end[1]
			var other := _zone_across(cell, side)
			if other.is_empty() or not (zone == target or other == target): continue
			if not _mergeable_room(other) or _has_interior_door(cell, side): continue
			if interior_door_invalid_reason(cell, side).is_empty():
				_store_interior_door({"cell": cell, "side": side})
				var label := str(ZONE_TYPES[str(other.kind)].label)
				if not joined.has(label): joined.append(label)
	return joined

func _freeform_mode_available() -> bool:
	return equipment_id.is_empty() and category == "rooms" and _is_ordinary_room_kind(kind)

func _freeform_active() -> bool:
	return tool == "place" and room_draw_mode == "freeform" and _freeform_mode_available()

func _is_ordinary_room_kind(zone_kind: String) -> bool:
	return zone_kind not in NON_ROOM_KINDS

# ---------- reassigning a room ----------

## Why the room here can't become the selected room type ("" if it can).
func reassign_reason(zone: Dictionary) -> String:
	if zone.is_empty(): return "Click a room to reassign it to %s" % str(ZONE_TYPES[kind].label)
	if str(ZONE_INFO[kind].cat) != "rooms": return "Pick the new room type in the Rooms tab first"
	if str(ZONE_INFO.get(str(zone.kind), {}).get("cat", "")) != "rooms" or str(zone.kind) == "vehicle_bay": return "Only rooms can be reassigned"
	if str(zone.kind) == kind: return "It's already %s" % str(ZONE_TYPES[kind].label)
	if not zone_offered(kind): return "No longer made"
	if not MHRoomTypes.locked_reason(kind).is_empty(): return MHRoomTypes.locked_reason(kind)
	if not MHChapterOne.zone_reason(kind, self).is_empty(): return MHChapterOne.zone_reason(kind, self)
	if _used_cargo() - int(zone.cost) + _reassigned_cost(zone, kind) > MHGame.cargo_budget(): return short_note()
	return ""

## Room kinds cut on 14 Nov (docs/archive/design-notes/rooms-and-equipment.md): their kit moved to
## the core and the eight rooms, and older saves convert them on load.
const CUT_ROOMS := {"life_support": "engineering", "hygiene": "living", "communications": "science", "waste_management": "storage"}

## Whether a room or site kind is still offered (the cut rooms above;
## trenches dropped 7 Nov, though older saves keep the ones they dug).
static func zone_offered(kind: String) -> bool:
	return not CUT_ROOMS.has(kind) and kind != "trench"

## A room's cargo as another room type (same size).
func _reassigned_cost(zone: Dictionary, new_kind: String) -> int:
	var old := cell_cost(str(zone.kind))
	if old <= 0: return int(zone.cost)
	return roundi(float(zone.cost) * float(cell_cost(new_kind)) / float(old))

## " · 2 items won't fit and come out (cargo back)", or "".
func _reassign_losses(zone: Dictionary) -> String:
	var count := 0
	for item in placed_interior:
		var at: Vector3 = item.get("position", Vector3.ZERO)
		if _zone_at_point(Vector2(at.x, at.z)) != zone: continue
		if not (EquipmentCatalog.get_entry(str(item.get("id", ""))).get("valid_zones", []) as Array).has(kind): count += 1
	return "" if count == 0 else " · %d item%s won't fit and come out (cargo back)" % [count, "" if count == 1 else "s"]

## Turn the room under the cursor into the selected room type, keeping its
## shape, doors and fittings; equipment that doesn't belong in the new room
## comes out with its cargo back. Ctrl+Z turns it back.
func reassign_room_at(cell: Vector2i) -> bool:
	var zone := _zone_at(cell)
	var why := reassign_reason(zone)
	if not why.is_empty():
		_flash_notice("invalid", "Can't reassign", why + ".")
		MHAudio.sfx("invalid")
		return false
	var was := str(zone.kind)
	_history.append({"type": "reassign", "zone": zone, "was": was, "was_cost": int(zone.cost)})
	zone.cost = _reassigned_cost(zone, kind)
	zone.kind = kind
	var refund := _prune_equipment()
	_rebuild()
	_learn(kind)
	MHAudio.sfx("place")
	_flash_notice("valid", "Room reassigned", "%s is now %s%s." % [str(ZONE_TYPES[was].label), str(ZONE_TYPES[kind].label), (" · items that didn't fit came out (+%s cargo)" % MHStyle.kg(refund)) if refund > 0 else ""])
	return true

func _try_place_angled_outline_connector() -> bool:
	var world_point := _world_point_at_mouse(habitat_base_y)
	if is_inf(world_point.x): return false
	var mount := _angled_outline_mount_at(Vector2(world_point.x, world_point.z))
	if mount.is_empty(): return false
	var reason := _angled_outline_mount_invalid_reason(mount)
	if not reason.is_empty():
		_flash_notice("invalid", "Can't place here", reason + ".")
		return true
	var zone := {"kind": kind, "cells": [], "angled_mount": mount, "door_direction": airlock_direction, "cost": cell_cost(kind)}
	zones.append(zone)
	_history.append({"type": "zone", "zone": zone})
	_learn(str(zone.kind))
	_rebuild()
	MHAudio.sfx("place")
	return true

func _begin_angled_corridor_drag() -> bool:
	var world_point := _world_point_at_mouse(habitat_base_y)
	if is_inf(world_point.x): return false
	var mount := _angled_outline_mount_at(Vector2(world_point.x, world_point.z))
	if mount.is_empty(): return false
	angled_corridor_mount = mount
	dragging = true
	return true

func _angled_corridor_length(mount: Dictionary, point: Vector2) -> float:
	var position: Vector2 = mount.get("position", Vector2.ZERO)
	var outward: Vector2 = mount.get("outward", Vector2.UP)
	# Whole diagonal cells (4.24 m): starting from the middle of a diagonal
	# cell, the far end then lands on the middle of another, where a one-cell
	# 45° wall of the next room fits exactly.
	var raw_length := (point - position).dot(outward)
	return float(clampi(roundi(raw_length / DIAGONAL_CELL), 1, 5)) * DIAGONAL_CELL

## Cargo bays an angled corridor of this length is charged as (3 m each).
func _angled_corridor_bays(length: float) -> int:
	return maxi(1, ceili(length / CELL - .01))

func _finish_angled_corridor_drag() -> void:
	var mount: Dictionary = angled_corridor_mount.duplicate(true)
	angled_corridor_mount = {}
	dragging = false
	var world_point := _world_point_at_mouse(habitat_base_y)
	if is_inf(world_point.x): return
	mount["length"] = _angled_corridor_length(mount, Vector2(world_point.x, world_point.z))
	var reason := _angled_outline_mount_invalid_reason(mount)
	if not reason.is_empty():
		_flash_notice("invalid", "Can't place here", reason + ".")
		return
	var bays := _angled_corridor_bays(float(mount.get("length", CELL)))
	var zone := {"kind": "corridor", "cells": [], "angled_mount": mount, "door_direction": airlock_direction, "cost": cell_cost("corridor") * bays}
	zones.append(zone)
	_history.append({"type": "zone", "zone": zone})
	_learn(str(zone.kind))
	_rebuild()
	MHAudio.sfx("place")

func _outline_outward_at(outline: PackedVector2Array, point: Vector2, tangent: Vector2) -> Vector2:
	var normal := Vector2(-tangent.y, tangent.x)
	var side_a := Geometry2D.is_point_in_polygon(point + normal * .15, outline)
	var side_b := Geometry2D.is_point_in_polygon(point - normal * .15, outline)
	if side_a == side_b:
		return Vector2.ZERO
	return -normal if side_a else normal

func _angled_outline_mount_at(point: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := ANGLED_MOUNT_REACH
	for zone_index in range(zones.size()):
		var zone: Dictionary = zones[zone_index]
		if not zone.has("outline"): continue
		var outline := zone_outline(zone)
		for edge_index in range(outline.size()):
			var start := outline[edge_index]
			var finish := outline[(edge_index + 1) % outline.size()]
			var edge := finish - start
			var length := edge.length()
			if length < CELL - .01: continue
			var tangent := edge / length
			if absf(absf(tangent.x) - absf(tangent.y)) > .01: continue
			# Only alongside this 45° wall: past either end the cursor is beside
			# the neighbouring wall, where grid pieces belong.
			var raw_along := (point - start).dot(tangent)
			if raw_along < 0.0 or raw_along > length: continue
			var along := raw_along
			var distance := point.distance_to(start + tangent * along)
			if distance >= best_distance: continue
			# Centre the doorway on the middle of the diagonal cell under the cursor,
			# so it always clears the corners and lines up with the cell lattice.
			var cells_along := roundi(length / DIAGONAL_CELL)
			var doorway_centre := clampf(along, CELL * .5, length - CELL * .5)
			if cells_along >= 1 and absf(length - cells_along * DIAGONAL_CELL) < .05:
				doorway_centre = (float(clampi(floori(along / DIAGONAL_CELL), 0, cells_along - 1)) + .5) * DIAGONAL_CELL
			var outward := _outline_outward_at(outline, start + tangent * doorway_centre, tangent)
			if outward == Vector2.ZERO: continue
			best_distance = distance
			best = {"host_zone": zone_index, "edge_index": edge_index, "edge_start": start, "edge_finish": finish, "position": start + tangent * doorway_centre, "tangent": tangent, "outward": outward, "opening_start": doorway_centre - CELL * .5, "opening_end": doorway_centre + CELL * .5}
	return best

func _angled_outline_mount_invalid_reason(mount: Dictionary) -> String:
	var mount_length := float(mount.get("length", CELL))
	var mount_cost := cell_cost(kind) * (_angled_corridor_bays(mount_length) if kind == "corridor" else 1)
	if _used_cargo() + earth_cost(mount_cost, zone_printable(kind)) > MHGame.cargo_budget(): return short_note()
	for sample in _outline_site_samples(_angled_mount_outline(mount)):
		var site_reason := _point_site_reason(sample)
		if not site_reason.is_empty(): return site_reason
	var host_index := int(mount.get("host_zone", -1))
	if host_index < 0 or host_index >= zones.size(): return "No room to attach to"
	var host_outline := zone_outline(zones[host_index])
	var position: Vector2 = mount.get("position", Vector2.ZERO)
	var tangent: Vector2 = mount.get("tangent", Vector2.RIGHT)
	var outward: Vector2 = mount.get("outward", Vector2.ZERO)
	var edge_start: Vector2 = mount.get("edge_start", Vector2.ZERO)
	var edge_finish: Vector2 = mount.get("edge_finish", Vector2.ZERO)
	var edge_length := edge_start.distance_to(edge_finish)
	if float(mount.get("opening_start", 0.0)) < ANGLED_CORNER_CLEARANCE or float(mount.get("opening_end", 0.0)) > edge_length - ANGLED_CORNER_CLEARANCE:
		return "Too close to a corner"
	for offset in [-1.0, 0.0, 1.0]:
		var p: Vector2 = position + tangent * (CELL * .5 * float(offset))
		if not Geometry2D.is_point_in_polygon(p - outward * .3, host_outline): return "Doorway must sit fully on one wall"
		if Geometry2D.is_point_in_polygon(p + outward * .3, host_outline): return "Door would lead outside to outside"
	var proposed_outline := _angled_mount_outline(mount)
	if _polygons_overlap_area(proposed_outline, host_outline): return "Connector overlaps its own room"
	var far_beyond := position + outward * (mount_length + .3)
	if kind == "corridor":
		# A corridor may run on into another room, but only by meeting one of
		# its 45° walls square-on, clear of the corners.
		if _angled_far_end_target(mount).is_empty() and not _zone_at_point(far_beyond).is_empty(): return "Corridor end must meet a 45° wall square-on, clear of its corners"
	elif not _zone_at_point(far_beyond).is_empty(): return "Outer door would open into another room"
	for index in range(zones.size()):
		if index == host_index: continue
		var zone: Dictionary = zones[index]
		if zone.has("angled_mount"):
			if _polygons_overlap_area(proposed_outline, _angled_mount_outline(zone.get("angled_mount", {}))): return "Overlaps an angled connector"
			continue
		if zone.has("outline"):
			if _polygons_overlap_area(proposed_outline, zone_outline(zone)): return "Connector overlaps another room"
			continue
		for cell in zone.get("cells", []):
			if _polygons_overlap_area(proposed_outline, _freeform_cell_polygon(cell)): return "Connector overlaps existing habitat"
	return ""

## The mount with host_zone/edge_index/opening refreshed from the free-form
## wall its doorway actually sits on; empty when no such wall remains.
func _resolve_angled_host(mount: Dictionary) -> Dictionary:
	var position: Vector2 = mount.get("position", Vector2.ZERO)
	var tangent: Vector2 = mount.get("tangent", Vector2.RIGHT)
	var outward: Vector2 = mount.get("outward", Vector2.UP)
	for zone_index in range(zones.size()):
		if not zones[zone_index].has("outline"): continue
		var outline := zone_outline(zones[zone_index])
		if not Geometry2D.is_point_in_polygon(position - outward * .3, outline): continue
		for edge_index in range(outline.size()):
			var a := outline[edge_index]
			var b := outline[(edge_index + 1) % outline.size()]
			var length := a.distance_to(b)
			if length < .01: continue
			var t := (b - a) / length
			if absf(t.cross(tangent)) > .01 or absf(t.cross(position - a)) > .05: continue
			var along := (position - a).dot(t)
			if along < -.01 or along > length + .01: continue
			var resolved := mount.duplicate(true)
			resolved.merge({"host_zone": zone_index, "edge_index": edge_index, "edge_start": a, "edge_finish": b, "opening_start": along - HALF_CELL, "opening_end": along + HALF_CELL}, true)
			return resolved
	return {}

## The free-form 45° wall an angled corridor's far end meets square-on, as a
## doorway {zone_index, edge_index, opening_start, opening_end}; empty if none.
func _angled_far_end_target(mount: Dictionary) -> Dictionary:
	var position: Vector2 = mount.get("position", Vector2.ZERO)
	var tangent: Vector2 = mount.get("tangent", Vector2.RIGHT)
	var outward: Vector2 = mount.get("outward", Vector2.UP)
	var far := position + outward * float(mount.get("length", CELL))
	for zone_index in range(zones.size()):
		if zone_index == int(mount.get("host_zone", -1)) or not zones[zone_index].has("outline"): continue
		var outline := zone_outline(zones[zone_index])
		if not Geometry2D.is_point_in_polygon(far + outward * .3, outline): continue
		for edge_index in range(outline.size()):
			var a := outline[edge_index]
			var b := outline[(edge_index + 1) % outline.size()]
			var length := a.distance_to(b)
			if length < .01: continue
			var t := (b - a) / length
			if absf(t.cross(tangent)) > .01 or absf(t.cross(far - a)) > .05: continue
			var along := (far - a).dot(t)
			if along - HALF_CELL < ANGLED_CORNER_CLEARANCE - .01 or along + HALF_CELL > length - ANGLED_CORNER_CLEARANCE + .01: continue
			return {"zone_index": zone_index, "edge_index": edge_index, "opening_start": along - HALF_CELL, "opening_end": along + HALF_CELL}
	return {}

func _angled_mount_outline(mount: Dictionary) -> PackedVector2Array:
	var position: Vector2 = mount.get("position", Vector2.ZERO)
	var tangent: Vector2 = mount.get("tangent", Vector2.RIGHT).normalized()
	var outward: Vector2 = mount.get("outward", Vector2.UP).normalized()
	var length := float(mount.get("length", CELL))
	return PackedVector2Array([
		position - tangent * CELL * .5,
		position + tangent * CELL * .5,
		position + tangent * CELL * .5 + outward * length,
		position - tangent * CELL * .5 + outward * length
	])

func _cancel_freeform() -> void:
	freeform_points = PackedVector2Array()
	dragging = false
	_preview_key = ""
	_draw_preview([], false)

## Nearest construction-cell corner. Free-form corners live only on this 3 m
## lattice, so every straight wall lies on a cell face (where grid corridors,
## airlocks and rooms can meet it) and every diagonal runs corner to corner.
static func snap_to_cell_corner(point: Vector2) -> Vector2:
	return Vector2(roundf((point.x - HALF_CELL) / CELL) * CELL + HALF_CELL, roundf((point.y - HALF_CELL) / CELL) * CELL + HALF_CELL)

func _freeform_cursor_point() -> Vector2:
	var world_point := _world_point_at_mouse(_plan_plane_y())
	if is_inf(world_point.x): return Vector2.INF
	var raw := Vector2(world_point.x, world_point.z)
	var point := snap_to_cell_corner(raw)
	if freeform_points.is_empty(): return point
	# Walls run straight or at exactly 45°: offer the horizontal, vertical and
	# diagonal corners from the last point and take the one nearest the cursor.
	var last := freeform_points[freeform_points.size() - 1]
	var steps := Vector2i(roundi((point.x - last.x) / CELL), roundi((point.y - last.y) / CELL))
	var diagonal := maxi(absi(steps.x), absi(steps.y))
	var direction := Vector2(1.0 if steps.x >= 0 else -1.0, 1.0 if steps.y >= 0 else -1.0)
	var candidates := PackedVector2Array([Vector2(point.x, last.y), Vector2(last.x, point.y), last + direction * diagonal * CELL])
	var closest := candidates[0]
	for candidate in candidates:
		if raw.distance_squared_to(candidate) < raw.distance_squared_to(closest): closest = candidate
	return closest

func _freeform_wall_angle(cursor: Vector2) -> String:
	if freeform_points.is_empty() or is_inf(cursor.x): return "0°"
	var delta := cursor - freeform_points[freeform_points.size() - 1]
	if delta.length_squared() < .0001: return "0°"
	var degrees := roundi(rad_to_deg(atan2(delta.y, delta.x)))
	if degrees < 0: degrees += 360
	if degrees > 180: degrees = 360 - degrees
	return "%d°" % degrees

func _add_freeform_point() -> void:
	var point := _freeform_cursor_point()
	if is_inf(point.x): return
	if freeform_points.size() >= 3 and point.distance_to(freeform_points[0]) < .01:
		_finish_freeform()
		return
	if not freeform_points.is_empty() and point.distance_to(freeform_points[freeform_points.size() - 1]) < .01:
		return
	freeform_points.append(point)

func _finish_freeform() -> void:
	var reason := freeform_invalid_reason(freeform_points)
	if not reason.is_empty():
		_flash_notice("invalid", "Can't place here", reason + ".")
		return
	var cells := _freeform_cells(freeform_points)
	if zones.is_empty(): habitat_base_y = _proposed_freeform_base_y(freeform_points)
	var zone := {"kind": kind, "cells": cells, "outline": freeform_points.duplicate(), "door_direction": airlock_direction, "cost": _freeform_cost(freeform_points)}
	zones.append(zone)
	_history.append({"type": "zone", "zone": zone})
	_learn(str(zone.kind))
	_cancel_freeform()
	_rebuild()
	_after_room_placed()
	MHAudio.sfx("place")

func _freeform_area(points: PackedVector2Array) -> float:
	if points.size() < 3: return 0.0
	var twice_area := 0.0
	for index in range(points.size()):
		var next := points[(index + 1) % points.size()]
		twice_area += points[index].x * next.y - next.x * points[index].y
	return absf(twice_area) * .5

func _freeform_perimeter(points: PackedVector2Array) -> float:
	if points.size() < 2: return 0.0
	var length := 0.0
	for index in range(points.size() - 1): length += points[index].distance_to(points[index + 1])
	if points.size() >= 3: length += points[points.size() - 1].distance_to(points[0])
	return length

func _freeform_current_wall_length(cursor: Vector2) -> float:
	if freeform_points.is_empty() or is_inf(cursor.x): return 0.0
	return freeform_points[freeform_points.size() - 1].distance_to(cursor)

func _freeform_cost(points: PackedVector2Array) -> int:
	return ceili(_freeform_area(points) * cell_cost(kind) / (CELL * CELL))

func _freeform_cells(points: PackedVector2Array) -> Array:
	var cells: Array = []
	if points.size() < 3: return cells
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points: bounds = bounds.expand(point)
	for x in range(floori(bounds.position.x / CELL) - 1, ceili(bounds.end.x / CELL) + 2):
		for z in range(floori(bounds.position.y / CELL) - 1, ceili(bounds.end.y / CELL) + 2):
			var cell := Vector2i(x, z)
			if Geometry2D.is_point_in_polygon(Vector2(cell.x * CELL, cell.y * CELL), points): cells.append(cell)
	return cells

func _freeform_cell_polygon(cell: Vector2i) -> PackedVector2Array:
	var half := CELL * .5
	var centre := Vector2(cell.x * CELL, cell.y * CELL)
	return PackedVector2Array([centre + Vector2(-half, -half), centre + Vector2(half, -half), centre + Vector2(half, half), centre + Vector2(-half, half)])

func freeform_invalid_reason(points: PackedVector2Array) -> String:
	if points.size() < 3: return "Place at least 3 points"
	for index in range(points.size()):
		if points[index].distance_to(points[(index + 1) % points.size()]) < 2.0: return "Each wall must be at least 2 m"
	for first in range(points.size()):
		var first_end := (first + 1) % points.size()
		for second in range(first + 1, points.size()):
			var second_end := (second + 1) % points.size()
			if first == second or first_end == second or second_end == first: continue
			if Geometry2D.segment_intersects_segment(points[first], points[first_end], points[second], points[second_end]) != null: return "Walls cannot cross"
	var area := _freeform_area(points)
	if area < 9.0: return "Room must be at least 9 m²"
	for sample in _outline_site_samples(points):
		var site_reason := _point_site_reason(sample)
		if not site_reason.is_empty(): return site_reason
	var player := world.get_node_or_null("Player") as Node3D
	if player != null and Geometry2D.is_point_in_polygon(Vector2(roundi(player.global_position.x / CELL) * CELL, roundi(player.global_position.z / CELL) * CELL), points): return "Move clear of the player before building"
	# Rooms may share walls with anything; corners all sit on the cell lattice,
	# so touching walls line up exactly. Only real floor overlap is rejected.
	for zone in zones:
		if zone.has("angled_mount"):
			if _polygons_overlap_area(points, _angled_mount_outline(zone.get("angled_mount", {}))): return "Overlaps an angled corridor or airlock"
		elif zone.has("outline"):
			if _polygons_overlap_area(points, zone_outline(zone)): return "Overlaps existing habitat"
		else:
			for cell in zone.get("cells", []):
				if _polygons_overlap_area(points, _freeform_cell_polygon(cell)): return "Overlaps existing habitat"
	if _used_cargo() + earth_cost(_freeform_cost(points), zone_printable(kind)) > MHGame.cargo_budget(): return short_note()
	if is_inside_tree():
		var base_y := BASES.base_y(self, active_base) if not BASES.zones_of(self, active_base).is_empty() else _proposed_freeform_base_y(points)
		var samples := points.duplicate()
		var centre := Vector2.ZERO
		for point in points: centre += point
		centre /= points.size()
		samples.append(centre)
		for sample in samples:
			var terrain := _terrain_height(Vector3(sample.x, 0, sample.y))
			if terrain > base_y + .12: return "Ground is too high here"
			if terrain < base_y - 1.85: return "Ground drops away too far"
	return ""

## Points checked against the site's build area for an outline: corners, every
## 1.5 m along each wall, and every cell centre inside.
func _outline_site_samples(points: PackedVector2Array) -> PackedVector2Array:
	var samples := PackedVector2Array()
	for index in range(points.size()):
		var start := points[index]
		var finish := points[(index + 1) % points.size()]
		var steps := maxi(1, ceili(start.distance_to(finish) / HALF_CELL))
		for step in range(steps): samples.append(start.lerp(finish, float(step) / float(steps)))
	for cell in _freeform_cells(points): samples.append(Vector2(cell.x * CELL, cell.y * CELL))
	return samples

func _proposed_freeform_base_y(points: PackedVector2Array) -> float:
	if not is_inside_tree(): return .35
	# The real ground, wherever it is: -INF, never a floor of -0.5 m (2 Dec
	# playtest: a hollow 8.7 m down set the hab on 8 m stilts).
	var highest := -INF
	for point in points: highest = maxf(highest, _terrain_height(Vector3(point.x, 0, point.y)))
	var centre := Vector2.ZERO
	for point in points: centre += point
	if not points.is_empty(): highest = maxf(highest, _terrain_height(Vector3(centre.x / points.size(), 0, centre.y / points.size())))
	if is_inf(highest): return .35
	return highest + .35

func _occupied(cell: Vector2i) -> bool:
	for zone in zones:
		if zone.has("outline") or zone.get("roof", false): continue
		if cell in zone.cells: return true
	return false

func _zone_at(cell: Vector2i) -> Dictionary:
	for zone in zones:
		if zone.has("outline") or zone.get("roof", false): continue
		if cell in zone.cells: return zone
	return {}

func _zone_at_point(point: Vector2) -> Dictionary:
	for zone in zones:
		if _point_in_zone(point, zone): return zone
	return {}

func _point_in_zone(point: Vector2, zone: Dictionary) -> bool:
	if zone.has("at"): return not zone.get("roof", false) and point.distance_to(zone.at) <= float(FREE_SITE_KINDS.get(str(zone.kind), 1.2))
	if zone.has("angled_mount"): return _point_in_angled_mount(point, zone.get("angled_mount", {}))
	if zone.has("outline"): return Geometry2D.is_point_in_polygon(point, zone_outline(zone))
	return Vector2i(roundi(point.x / CELL), roundi(point.y / CELL)) in zone.get("cells", [])

func _point_in_angled_mount(point: Vector2, mount: Dictionary) -> bool:
	var origin: Vector2 = mount.get("position", Vector2.ZERO)
	var outward: Vector2 = mount.get("outward", Vector2.UP)
	var tangent: Vector2 = mount.get("tangent", Vector2.RIGHT)
	var length := float(mount.get("length", CELL))
	var relative := point - (origin + outward * length * .5)
	return absf(relative.dot(outward)) <= length * .5 and absf(relative.dot(tangent)) <= CELL * .5

func _is_habitat_zone(zone: Dictionary) -> bool:
	if zone.is_empty(): return false
	var zone_kind := str(zone.kind)
	# Power sources sit outside the pressure hull.  They must not erase an
	# exterior wall simply because their build cell touches one.
	return not zone_kind in SITE_MACHINES

## Public placement API (Build-mode inventory, tests and any future first-person
## furnishing).  `visual` is optional so the systems can be tested without art;
## a caller that passes one keeps ownership of it.
func place_equipment(id: String, cell: Vector2i, visual: Node3D = null, facing := Vector2i(0, -1)) -> bool:
	if not equipment_invalid_reason(id, cell).is_empty():
		return false
	placed_equipment.append({"id": id, "cell": cell, "facing": facing})
	if visual != null:
		visual.set_meta("equipment_id", id)
	_update_budget()
	_update_systems()
	_apply_grid_power()
	habitat_changed.emit()
	return true

## First-person interior construction records exact metres rather than cells.
## Only the interior controller calls this API; the exterior planner remains
## grid based.  `zone_cell` keeps room restrictions and safe pruning explicit.
## The first time something key is placed, its How it works card (once ever).
func _learn(id: String) -> void:
	if is_inside_tree() and not display_only: HOW_IT_WORKS.first_time.call_deferred(get_tree(), id)

func place_free_interior_equipment(id: String, position: Vector3, rotation_y: float, zone_cell: Vector2i, visual: Node3D, anchor_normal := Vector3.UP) -> bool:
	var entry := EquipmentCatalog.get_entry(id)
	if entry.is_empty() or (not _stock_covers(id) and _used_cargo() + item_earth_cost(id) > MHGame.cargo_budget()):
		return false
	var placement_id := "interior_%d" % Time.get_ticks_usec()
	placed_interior.append({"placement_id": placement_id, "id": id, "position": position, "rotation_y": rotation_y, "zone_cell": zone_cell, "anchor_normal": anchor_normal})
	_learn(id)
	visual.name = "Interior_%s" % placement_id
	visual.set_meta("equipment_id", id)
	visual.set_meta("interior_placement_id", placement_id)
	furnishing.add_child(visual)
	_update_budget()
	_update_systems()
	_apply_grid_power()
	if MHRoomTypes.gated(): _add_key_outlines()   # a key machine in: its room's faint footprint goes
	habitat_changed.emit()
	return true

func remove_free_interior_equipment(placement_id: String) -> Dictionary:
	for index in range(placed_interior.size() - 1, -1, -1):
		var item: Dictionary = placed_interior[index]
		if str(item.get("placement_id", "")) != placement_id:
			continue
		# Whatever stood on it comes off with it.
		for resting in items_resting_on(item):
			remove_free_interior_equipment(str(resting.get("placement_id", "")))
		index = placed_interior.find(item)
		placed_interior.remove_at(index)
		for child in furnishing.get_children():
			if str(child.get_meta("interior_placement_id", "")) == placement_id:
				child.queue_free()
				break
		_update_budget()
		_update_systems()
		_apply_grid_power()
		if MHRoomTypes.gated(): _add_key_outlines()
		habitat_changed.emit()
		return item
	return {}

## Why an already-placed item couldn't sit at a new spot ("" if it can),
## judged as if it weren't where it is now (GAR-Y moving clutter).
func free_interior_move_reason(placement_id: String, world_position: Vector3, rotation_y: float) -> String:
	var index := placed_interior.find_custom(func(item): return str(item.get("placement_id", "")) == placement_id)
	if index < 0: return "Not placed"
	var item: Dictionary = placed_interior[index]
	placed_interior.remove_at(index)
	var reason := free_interior_invalid_reason(str(item.id), world_position, Vector3.UP, rotation_y)
	placed_interior.insert(index, item)
	return reason

## Moves a placed item (and its visual) to a new legal spot; saved like any change.
func move_free_interior_equipment(placement_id: String, world_position: Vector3, rotation_y: float) -> bool:
	if not free_interior_move_reason(placement_id, world_position, rotation_y).is_empty(): return false
	for item in placed_interior:
		if str(item.get("placement_id", "")) != placement_id: continue
		item.position = world_position
		item.rotation_y = rotation_y
		item.zone_cell = Vector2i(roundi(world_position.x / CELL), roundi(world_position.z / CELL))
	for child in furnishing.get_children():
		if str(child.get_meta("interior_placement_id", "")) == placement_id:
			(child as Node3D).global_position = world_position
			(child as Node3D).rotation = Vector3(0, rotation_y, 0)
	habitat_changed.emit()
	return true

## Nothing may stand in a doorway or hang on a door: a box through every door
## (its width, and a metre each side) must stay clear of the item's footprint.
func _blocks_doorway(entry: Dictionary, world_position: Vector3, rotation_y: float) -> bool:
	var size := _free_interior_size(entry)
	var facing := Vector2(cos(rotation_y), -sin(rotation_y))
	var side := Vector2(-facing.y, facing.x)
	var points: Array = [Vector2(world_position.x, world_position.z)]
	for sign_x in [-1.0, 1.0]:
		for sign_z in [-1.0, 1.0]:
			points.append(Vector2(world_position.x, world_position.z) + facing * size.x * .5 * sign_x + side * size.z * .5 * sign_z)
	for node in get_tree().get_nodes_in_group("airlock_door"):
		var door := node as Node3D
		if door == null or not door.is_inside_tree() or door.is_queued_for_deletion(): continue
		if world_position.y > door.global_position.y + 2.6: continue
		var along := Vector2(door.global_transform.basis.x.x, door.global_transform.basis.x.z).normalized()
		var through := Vector2(door.global_transform.basis.z.x, door.global_transform.basis.z.z).normalized()
		var centre := Vector2(door.global_position.x, door.global_position.z)
		for point in points:
			var offset: Vector2 = point - centre
			if absf(offset.dot(along)) < 1.3 and absf(offset.dot(through)) < 1.0: return true
	return false

func free_interior_invalid_reason(id: String, world_position: Vector3, surface_normal: Vector3, rotation_y := 0.0) -> String:
	var entry := EquipmentCatalog.get_entry(id)
	if entry.is_empty(): return "Unknown interior item"
	if bool(entry.get("retired", false)): return str(entry.get("retired_note", "No longer made"))
	var stock_reason := MHChapterOne.item_reason(id, self)
	if not stock_reason.is_empty(): return stock_reason
	var sample := world_position + Vector3.UP * .35
	if not is_inside(sample): return "Must be placed inside a completed habitat room"
	var zone := _zone_at_point(Vector2(world_position.x, world_position.z))
	var valid_zones: Array = entry.get("valid_zones", [])
	if not valid_zones.has(str(zone.get("kind", ""))): return "Fits in %s" % _zone_list_text(valid_zones)
	if id == "crew_bunk" and str(zone.get("kind", "")) == "general" and _bunks_in(zone) >= GENERAL_MODULE_BUNKS:
		return "The core takes %d bunks: build Quarters for more" % GENERAL_MODULE_BUNKS
	var placement := str(entry.get("placement", "floor"))
	if placement == "floor" and surface_normal.dot(Vector3.UP) < .82: return "Place this on the floor"
	if placement == "wall" and absf(surface_normal.dot(Vector3.UP)) > .28: return "Mount this on an interior wall"
	if placement == "ceiling" and surface_normal.dot(Vector3.UP) > -.82: return "Mount this on the ceiling"
	# Above the floor: only small items, and only on a table, desk, counter,
	# shelf or crate, with room under the shelf above.
	var support := {}
	if placement in ["floor", "floor_wall"] and world_position.y > habitat_base_y + .2:
		if not bool(entry.get("stackable", false)): return "Place this on the floor"
		support = stack_support(id, world_position, rotation_y)
		if support.is_empty(): return "Set this on a table, desk, counter, shelf or crate"
		if world_position.y + _free_interior_size(entry).y > _headroom(support, world_position.y): return "Too tall for this shelf"
	if not _stock_covers(id) and _used_cargo() + item_earth_cost(id) > MHGame.cargo_budget(): return short_note()
	if _blocks_doorway(entry, world_position, rotation_y): return "Keep the doorway clear"
	# A free-positioned item must fit wholly inside valid room cells. Checking the
	# four footprint corners prevents a player from burying it in the shell wall
	# or bleeding it across into an incompatible room.
	if placement == "floor" or placement == "floor_wall":
		# Catalogue footprints describe a coarse grid slot.  Free placement needs a
		# closer approximation to the delivered model, otherwise a clear gap reads
		# as a collision to the player.
		var size := _free_interior_size(entry)
		var footprint := Vector2(size.x * .5, size.z * .5)
		var facing := Vector2(cos(rotation_y), -sin(rotation_y))   # node rotation.y: local x -> (cos, -sin) on the ground
		var side := Vector2(-facing.y, facing.x)
		for sign_x in [-1.0, 1.0]:
			for sign_z in [-1.0, 1.0]:
				var corner: Vector2 = Vector2(world_position.x, world_position.z) + facing * footprint.x * sign_x + side * footprint.y * sign_z
				var corner_in_valid_room := false
				for candidate in zones:
					var candidate_kind := str(candidate.get("kind", ""))
					if candidate_kind in SITE_MACHINES:
						continue
					# Bays, airlocks and corridors are cells (or angled mounts), not outlines.
					var inside := _point_in_zone(corner, candidate) if candidate_kind in ["airlock", "corridor", "vehicle_bay"] else Geometry2D.is_point_in_polygon(corner, zone_outline(candidate))
					if valid_zones.has(candidate_kind) and inside:
						corner_in_valid_room = true
						break
				if not corner_in_valid_room:
					return "Doesn't fit inside this room"
		for item in placed_interior:
			var other_entry := EquipmentCatalog.get_entry(str(item.get("id", "")))
			var other_size := _free_interior_size(other_entry)
			var other_position: Vector3 = item.get("position", Vector3.ZERO)
			var other_rotation := float(item.get("rotation_y", 0.0))
			if item == support: continue
			# A rug lies under things: furniture stands on it.
			if bool(entry.get("underlay", false)) or bool(other_entry.get("underlay", false)): continue
			# Stacked: one sits on top of the other, so their heights don't meet.
			if world_position.y >= other_position.y + _occupied_height(other_entry) - .03 or world_position.y + size.y <= other_position.y + .03:
				continue
			# Test the actual rotated floor footprints rather than a circular
			# approximation. It permits neat adjacent rows but catches the visual
			# intersections that the previous forgiving radius allowed.
			if _interior_footprints_overlap(world_position, size, rotation_y, other_position, other_size, other_rotation):
				return "Too close to existing equipment"
		if _partition_crossing(world_position, size, rotation_y) >= 0:
			return "Blocked by a partition wall"
	return ""

## How high an item fills: up to its working top for tables, desks and
## crates (things stand on that), otherwise its full height. Shelving fills
## its full height: things go on its shelves, not beside them.
func _occupied_height(entry: Dictionary) -> float:
	var tops := surface_tops(entry)
	return tops[0] if tops.size() == 1 else _free_interior_size(entry).y

## Heights (above its base) that things can stand on: one working top, or
## every shelf of a shelving unit.
func surface_tops(entry: Dictionary) -> Array:
	if entry.has("surface_heights"): return entry.surface_heights
	var top := float(entry.get("surface_height", 0.0))
	if top > 0.0: return [top]
	# Anything else low and solid on the floor (a hopper, an oven, a console)
	# takes small things on its top too.
	if str(entry.get("placement", "floor")) == "floor" and not bool(entry.get("walkthrough", false)) and not bool(entry.get("stackable", false)):
		var height := _free_interior_size(entry).y
		if height > .25 and height <= 1.35: return [height]
	return []

## The top of anything standing on this surface at height y: the underside
## of the next shelf up (shelves are 2.5 cm thick), or no limit.
func _headroom(support: Dictionary, y: float) -> float:
	var base := (support.get("position", Vector3.ZERO) as Vector3).y
	var limit := INF
	for top in surface_tops(EquipmentCatalog.get_entry(str(support.get("id", "")))):
		if base + float(top) > y + .05: limit = minf(limit, base + float(top) - .025 + .01)
	return limit

## The table, desk, counter or crate a small item would rest on at this spot,
## or {} if none. Its whole footprint has to sit on that top.
func stack_support(id: String, world_position: Vector3, rotation_y: float) -> Dictionary:
	var size := _free_interior_size(EquipmentCatalog.get_entry(id))
	for item in placed_interior:
		var other := EquipmentCatalog.get_entry(str(item.get("id", "")))
		var at: Vector3 = item.get("position", Vector3.ZERO)
		for top in surface_tops(other):
			if absf(at.y + float(top) - world_position.y) > .05: continue
			if _rests_within(world_position, size, rotation_y, at, _surface_size(other), float(item.get("rotation_y", 0.0))):
				return item
	return {}

## Items resting on this one (placed on its top).
func items_resting_on(item: Dictionary) -> Array:
	var resting: Array = []
	var other := EquipmentCatalog.get_entry(str(item.get("id", "")))
	var at: Vector3 = item.get("position", Vector3.ZERO)
	for top in surface_tops(other):
		for candidate in placed_interior:
			var position: Vector3 = candidate.get("position", Vector3.ZERO)
			if candidate == item or absf(at.y + float(top) - position.y) > .05: continue
			if _rests_within(position, Vector3(.02, 0, .02), 0.0, at, _surface_size(other), float(item.get("rotation_y", 0.0))):
				resting.append(candidate)
	return resting

## The usable top of a surface item (width, depth), centred on it.
func _surface_size(entry: Dictionary) -> Vector2:
	var given: Array = entry.get("surface_size", [])
	if given.size() == 2: return Vector2(float(given[0]), float(given[1]))
	var size := _free_interior_size(entry)
	return Vector2(size.x, size.z)

## True when a rotated footprint lies on a rotated top (with a little overhang).
func _rests_within(at: Vector3, size: Vector3, rotation_y: float, top_at: Vector3, top_size: Vector2, top_rotation: float) -> bool:
	var facing := Vector2(cos(rotation_y), -sin(rotation_y))
	var side := Vector2(-facing.y, facing.x)
	var top_facing := Vector2(cos(top_rotation), -sin(top_rotation))
	var top_side := Vector2(-top_facing.y, top_facing.x)
	for sign_x in [-1.0, 1.0]:
		for sign_z in [-1.0, 1.0]:
			var corner: Vector2 = Vector2(at.x - top_at.x, at.z - top_at.z) + facing * size.x * .5 * sign_x + side * size.z * .5 * sign_z
			if absf(corner.dot(top_facing)) > top_size.x * .5 + .06 or absf(corner.dot(top_side)) > top_size.y * .5 + .06:
				return false
	return true

## Index of the first partition whose panel overlaps a rotated floor footprint, or -1.
func _partition_crossing(at: Vector3, size: Vector3, rotation_y: float) -> int:
	for index in range(partitions.size()):
		var segment: Dictionary = partitions[index]
		var a: Vector2 = segment.a
		var b: Vector2 = segment.b
		var mid := (a + b) * .5
		if _interior_footprints_overlap(at, size, rotation_y, Vector3(mid.x, 0, mid.y), Vector3((b - a).length(), 0, PARTITION_THICKNESS), -atan2((b - a).y, (b - a).x)):
			return index
	return -1

func _interior_footprints_overlap(first_position: Vector3, first_size: Vector3, first_rotation: float, second_position: Vector3, second_size: Vector3, second_rotation: float) -> bool:
	var first_forward := Vector2(cos(first_rotation), -sin(first_rotation))
	var first_side := Vector2(-first_forward.y, first_forward.x)
	var second_forward := Vector2(cos(second_rotation), -sin(second_rotation))
	var second_side := Vector2(-second_forward.y, second_forward.x)
	var offset := Vector2(second_position.x - first_position.x, second_position.z - first_position.z)
	# A small practical breathing gap avoids z-fighting and makes removal sane,
	# without wasting the several metres imposed by the old distance test.
	for axis in [first_forward, first_side, second_forward, second_side]:
		var first_radius := absf(axis.dot(first_forward)) * first_size.x * .5 + absf(axis.dot(first_side)) * first_size.z * .5
		var second_radius := absf(axis.dot(second_forward)) * second_size.x * .5 + absf(axis.dot(second_side)) * second_size.z * .5
		if absf(offset.dot(axis)) >= first_radius + second_radius + .02:
			return false
	return true

## Room culling: furniture is the biggest drawing cost (about 40 meshes an
## item), so only what you could see is drawn. Inside, that's your room, any
## room seen through an open interior door, and anything within a few metres;
## outside, what's near enough to glimpse through a window; in the site plan,
## everything. MarsWorld calls this a few times a second.
const FURNITURE_NEAR := 5.0
const FURNITURE_OUTSIDE := 18.0

func update_furniture_visibility(eye: Vector3) -> void:
	if furnishing == null: return
	if build_mode:
		for child in furnishing.get_children(): (child as Node3D).visible = true
		return
	var here: Dictionary = _zone_at_point(Vector2(eye.x, eye.z)) if is_inside(eye) else {}
	var rooms := {}
	if not here.is_empty():
		rooms[zones.find(here)] = true
		# Through open doors (twice, to see a room beyond a corridor).
		for pass_index in 2:
			for node in get_tree().get_nodes_in_group("airlock_door"):
				var door := node as AirlockDoor
				if door == null or door.is_closed(): continue
				var at := door.global_position
				for axis in [Vector2(1.2, 0), Vector2(0, 1.2)]:
					var a: Dictionary = _zone_at_point(Vector2(at.x, at.z) - axis)
					var b: Dictionary = _zone_at_point(Vector2(at.x, at.z) + axis)
					if a.is_empty() or b.is_empty() or a == b: continue
					if rooms.has(zones.find(a)) or rooms.has(zones.find(b)):
						rooms[zones.find(a)] = true
						rooms[zones.find(b)] = true
	var item_rooms := {}
	for item in placed_interior:
		var at: Vector3 = item.get("position", Vector3.ZERO)
		item_rooms[str(item.get("placement_id", ""))] = zones.find(_zone_at_point(Vector2(at.x, at.z)))
	for child in furnishing.get_children():
		var visual := child as Node3D
		var distance := visual.global_position.distance_to(eye)
		var show := distance < FURNITURE_NEAR
		if not show:
			show = rooms.has(item_rooms.get(str(visual.get_meta("interior_placement_id", "")), -2)) if not here.is_empty() else distance < FURNITURE_OUTSIDE
		visual.visible = show

## Furniture is only drawn within this distance of the camera: across the
## base or behind walls it costs nothing (outdoor props get further).
const INTERIOR_DRAW_DISTANCE := 30.0
const SURFACE_DRAW_DISTANCE := 90.0

static func set_draw_distance(node: Node, distance: float) -> void:
	for geometry in node.find_children("*", "GeometryInstance3D", true, false):
		var instance := geometry as GeometryInstance3D
		instance.visibility_range_end = distance
		instance.visibility_range_end_margin = 2.0

func free_interior_visual(id: String, position: Vector3, rotation_y: float) -> Node3D:
	var entry := EquipmentCatalog.get_entry(id)
	var size := _free_interior_size(entry)
	var holder := Node3D.new()
	holder.position = position
	holder.rotation.y = rotation_y
	var body := StaticBody3D.new()
	body.name = "InteriorCollision"
	# Wall items hang centred on the aimed point and stand out from the wall.
	body.position = Vector3(0, 0, -size.z * .5) if str(entry.get("placement", "floor")) == "wall" else Vector3(0, size.y * .5, 0)
	body.collision_layer = 1
	holder.add_child(body)
	var model_loaded := false
	var model_has_collision := false
	var asset_path := str(entry.get("asset_scene", ""))
	if not asset_path.is_empty() and (ResourceLoader.exists(asset_path) or FileAccess.file_exists(asset_path)):
		var resource := load(asset_path)
		if resource is PackedScene:
			var model := (resource as PackedScene).instantiate() as Node3D
			if model != null:
				model.name = "Model"
				MHPalette.apply(model)   # house materials (docs/house-style.md)
				model.rotation.x = float(entry.get("model_rotation_x", 0.0))
				model.rotation.z = float(entry.get("model_rotation_z", 0.0))
				# Lets one model serve a second mounting (a floor kit hung on a wall).
				var model_offset: Array = entry.get("model_offset", [])
				if model_offset.size() == 3: model.position = Vector3(float(model_offset[0]), float(model_offset[1]), float(model_offset[2]))
				# Items with an interaction rig (asset packs) handle themselves; the
				# generic inspect wrapper is only for older un-rigged models.
				var interaction_note := str(entry.get("interaction_note", "")) if EquipmentCatalog.rig(id).is_empty() else ""
				if not interaction_note.is_empty():
					var interactable := MHEquipmentInteractable.new()
					interactable.display_name = str(entry.get("label", id))
					interactable.primary_action = str(entry.get("primary_action", "Read"))
					interactable.info_note = interaction_note
					holder.add_child(interactable)
					interactable.add_child(model)
					body.set_meta("interaction_target", interactable)
				else:
					holder.add_child(model)
					if model.has_method("interaction_prompt"):
						body.set_meta("interaction_target", model)
				model_loaded = true
				model_has_collision = not model.find_children("*", "CollisionShape3D", true, false).is_empty()
	if not bool(entry.get("walkthrough", false)) and size.y > .15 and not model_has_collision:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new(); shape.size = size
		collision.shape = shape
		body.add_child(collision)
	if not model_loaded:
		var tint: Color = (ZONE_TYPES.get(str((entry.get("valid_zones", ["storage"]) as Array)[0]), ZONE_TYPES.storage).colour as Color)
		_add_equipment_placeholder(body, size, tint)
	# Rigged items show power through their own lamps; the status lamp is for un-rigged models.
	if EquipmentCatalog.rig(id).is_empty() and int(EquipmentCatalog.effects(id).get("power_draw", 0)) > 0 and (not model_loaded or not _bind_equipment_power_visuals(holder)):
		_add_equipment_power_lamp(body, size)
	set_draw_distance(holder, INTERIOR_DRAW_DISTANCE)
	return holder

## The first-person palette is an art-facing build surface. Do not advertise a
## catalogue plan whose final scene has not arrived yet; greybox fallback stays
## available for automated systems and future development only.
func interior_asset_available(id: String) -> bool:
	var entry := EquipmentCatalog.get_entry(id)
	var asset_path := str(entry.get("asset_scene", ""))
	# ResourceLoader only recognises imported scenes in some headless startup
	# orders. The source file check keeps delivered GLBs selectable while their
	# import is being indexed; load() still guards instantiation below.
	return not asset_path.is_empty() and (ResourceLoader.exists(asset_path) or FileAccess.file_exists(asset_path))

## Empty when `id` can be placed in `cell`; otherwise a short hologram reason.
func equipment_invalid_reason(id: String, cell: Vector2i) -> String:
	var entry := EquipmentCatalog.get_entry(id)
	if entry.is_empty(): return "Unknown equipment"
	var zone := _zone_at(cell)
	if not _is_habitat_zone(zone): return "Point at a room"
	var valid_zones: Array = entry.get("valid_zones", [])
	if not valid_zones.has(str(zone.kind)): return "Fits in %s" % _zone_list_text(valid_zones)
	if not equipment_at(cell).is_empty(): return "This cell is already furnished"
	var stock_reason := MHChapterOne.item_reason(id, self)
	if not stock_reason.is_empty(): return stock_reason
	if not _stock_covers(id) and _used_cargo() + item_earth_cost(id) > MHGame.cargo_budget(): return short_note()
	return ""

func equipment_at(cell: Vector2i) -> Dictionary:
	for item in placed_equipment:
		if item.get("cell", Vector2i(9999, 9999)) == cell:
			return item
	return {}

func remove_equipment_at(cell: Vector2i) -> Dictionary:
	for index in range(placed_equipment.size() - 1, -1, -1):
		var item: Dictionary = placed_equipment[index]
		if item.get("cell", Vector2i(9999, 9999)) == cell:
			placed_equipment.remove_at(index)
			if _equipment_visuals.has(cell):
				(_equipment_visuals[cell] as Node).queue_free()
				_equipment_visuals.erase(cell)
			_update_budget()
			_update_systems()
			_apply_grid_power()
			habitat_changed.emit()
			return item
	return {}

func _zone_list_text(zone_kinds: Array) -> String:
	var names: Array = []
	for zone_kind in zone_kinds: names.append(str(ZONE_TYPES.get(zone_kind, {}).get("label", zone_kind)))
	if names.size() <= 1: return "".join(names)
	return ", ".join(names.slice(0, names.size() - 1)) + " or " + str(names[-1])

func _place_selected_equipment(cell: Vector2i) -> void:
	var reason := equipment_invalid_reason(equipment_id, cell)
	if not reason.is_empty():
		_flash_notice("invalid", "Can't place here", reason + ".")
		return
	var visual := _equipment_visual(equipment_id, cell, airlock_direction)
	if not place_equipment(equipment_id, cell, visual, airlock_direction):
		visual.queue_free()
		return
	furnishing.add_child(visual)
	_equipment_visuals[cell] = visual
	_apply_grid_power() # The new status lamp joins the grid bus only once it is in the tree.
	_history.append({"type": "equipment", "id": equipment_id, "cell": cell})
	_preview_key = ""
	MHAudio.sfx("place")
	var left := MHGame.cargo_budget() - _used_cargo()
	if left < MHGame.cargo_budget() * .1: _flash_notice("warn", "Cargo is getting tight", "%s left." % MHStyle.kg(left))

# Equipment whose room was removed goes with it, so its cargo is refunded too.
func _prune_equipment() -> int:
	var refund := 0
	# Outdoor items a new or bigger room now covers: they'd be stuck inside
	# where the outdoor tools can't reach them, so they come off (cargo back).
	var swallowed := 0
	for index in range(placed_surface.size() - 1, -1, -1):
		var outdoor: Dictionary = placed_surface[index]
		if not is_inside(outdoor.get("position", Vector3.ZERO) as Vector3): continue
		placed_surface.remove_at(index)
		for child in surface_furnishing.get_children():
			if str(child.get_meta("surface_placement_id", "")) == str(outdoor.get("placement_id", "")): child.queue_free()
		swallowed += 1
	if swallowed > 0:
		_flash_notice("info", "Outdoor items cleared", "%d outdoor item%s inside the new room %s removed (cargo returned)." % [swallowed, "" if swallowed == 1 else "s", "was" if swallowed == 1 else "were"])
	for index in range(placed_equipment.size() - 1, -1, -1):
		var item: Dictionary = placed_equipment[index]
		var cell: Vector2i = item.get("cell", Vector2i(9999, 9999))
		var zone := _zone_at_point(Vector2(cell.x * CELL, cell.y * CELL))
		if zone.is_empty() or not still_fits(str(item.get("id", "")), str(zone.kind), bool(item.get("legacy", false))):
			refund += int(EquipmentCatalog.get_entry(str(item.get("id", ""))).get("cargo_cost", 0))
			placed_equipment.remove_at(index)
			if _equipment_visuals.has(cell):
				(_equipment_visuals[cell] as Node).queue_free()
				_equipment_visuals.erase(cell)
	for index in range(placed_interior.size() - 1, -1, -1):
		var item: Dictionary = placed_interior[index]
		var cell: Vector2i = item.get("zone_cell", Vector2i(9999, 9999))
		# Use the item's own position: beside a 45° wall its grid cell's centre
		# can fall outside an angled room even though the item is inside.
		var item_position: Vector3 = item.get("position", Vector3(cell.x * CELL, 0, cell.y * CELL))
		var zone := _zone_at_point(Vector2(item_position.x, item_position.z))
		# Dropped outside when you blacked out (scripts/carry.gd): it waits there.
		if bool(item.get("dropped_outside", false)) and zone.is_empty(): continue
		var entry := EquipmentCatalog.get_entry(str(item.get("id", "")))
		var wall_lost := false
		if str(entry.get("placement", "floor")) == "wall" and item.has("anchor_normal"):
			# A wall mount remains valid while a physical wall occupies its boundary.
			# A neighbouring sealed room still supplies that wall; an explicit
			# interior door replaces it and correctly releases the mounted item.
			var anchor: Vector3 = item.get("anchor_normal", Vector3.ZERO) as Vector3
			var outward := Vector2i(-roundi(anchor.x), -roundi(anchor.z))
			if abs(outward.x) + abs(outward.y) != 1:
				wall_lost = true
			else:
				var other_cell := cell + outward
				wall_lost = not (_should_build_wall(cell, outward) or _should_build_wall(other_cell, -outward))
		if zone.is_empty() or not still_fits(str(item.get("id", "")), str(zone.kind), bool(item.get("legacy", false))) or wall_lost:
			refund += int(EquipmentCatalog.get_entry(str(item.get("id", ""))).get("cargo_cost", 0))
			remove_free_interior_equipment(str(item.get("placement_id", "")))
	return refund

## A General Module sleeps this many at most (docs/archive/design-notes/room-changes.md).
const GENERAL_MODULE_BUNKS := 2

func _bunks_in(zone: Dictionary) -> int:
	var count := 0
	for item in placed_interior:
		if str(item.get("id", "")) != "crew_bunk": continue
		var at: Vector3 = item.get("position", Vector3.ZERO)
		if is_same(_zone_at_point(Vector2(at.x, at.z)), zone): count += 1
	return count

## Kit a room type used to take before the room changes (31 Oct): already
## placed, it stays and keeps working, but no more can be placed there.
const LEGACY_ROOM_ITEMS := {
	"living": ["lounge_sofa", "bean_bag", "arcade_cabinet", "vr_station", "table_football", "telescope", "music_station", "dartboard", "games_shelf",
		"projector_screen", "sectional_sofa", "coffee_bar", "bar_stool", "table_tennis", "climbing_wall", "exercise_station", "common_table",
		"galley_table_set", "integrated_mess_booth", "floor_cushions"],
}

## Whether placed kit may stay in a room: allowed there now, or loaded from
## an older save that put it there when it was allowed.
static func still_fits(id: String, zone_kind: String, legacy := false) -> bool:
	if (EquipmentCatalog.get_entry(id).get("valid_zones", []) as Array).has(zone_kind): return true
	return legacy and (LEGACY_ROOM_ITEMS.get(zone_kind, []) as Array).has(id)

# Footprint in metres from the catalogue's 1.5 m half-cell footprint.
func _equipment_size(entry: Dictionary) -> Vector3:
	var footprint: Array = entry.get("footprint", [1, 1])
	var placement := str(entry.get("placement", "floor"))
	var width := float(footprint[0]) * HALF_CELL - .2
	var depth := float(footprint[1]) * HALF_CELL - .2
	if placement == "wall": depth = minf(depth, .22)
	return Vector3(width, maxf(.04, float(entry.get("height", 1.0))), depth)

func _free_interior_size(entry: Dictionary) -> Vector3:
	# Delivered packs give the model's real size; use it as the footprint.
	var measured: Array = entry.get("size_m", [])
	if measured.size() == 3: return Vector3(float(measured[0]), float(measured[1]), float(measured[2]))
	var size := _equipment_size(entry)
	# Models occupy about three quarters of their old half-cell proxy.  Keep the
	# shell clearance check above, but allow deliberate, tidy rows of furniture.
	if str(entry.get("placement", "floor")) in ["floor", "floor_wall"]:
		size.x = maxf(.38, size.x * .74)
		size.z = maxf(.30, size.z * .74)
	return size

# Local transform inside a cell: floor items centre, wall items back onto the
# far side of the cell from their facing, ceiling items hang from the roof.
func _equipment_offset(entry: Dictionary, size: Vector3) -> Vector3:
	var placement := str(entry.get("placement", "floor"))
	var y := 0.0
	match placement:
		"wall": y = float(entry.get("mount_height", 1.0))
		"ceiling": y = ROOM_HEIGHT - .15 - size.y
	var back := 0.0
	if placement == "wall" or placement == "floor_wall": back = CELL * .5 - size.z * .5 - .12
	return Vector3(0, y, back)

func _equipment_visual(id: String, cell: Vector2i, facing: Vector2i) -> Node3D:
	# The catalogue remains authoritative for placement, collision and game effects.
	# Verified GLB art is presentation-only; the original sized proxy is retained as
	# an explicit fallback when an external asset is unavailable or fails to instantiate.
	var entry := EquipmentCatalog.get_entry(id)
	var size := _equipment_size(entry)
	var offset := _equipment_offset(entry, size)
	var holder := Node3D.new()
	holder.name = "Equipment_%s" % id
	holder.position = Vector3(cell.x * CELL, habitat_base_y, cell.y * CELL)
	holder.rotation.y = _direction_yaw(facing)
	holder.set_meta("equipment_id", id)
	var tint: Color = (ZONE_TYPES.get(str((entry.get("valid_zones", ["storage"]) as Array)[0]), ZONE_TYPES.storage).colour as Color)
	var body := StaticBody3D.new()
	body.position = offset + Vector3(0, size.y * .5, 0)
	body.collision_layer = 1
	holder.add_child(body)
	var model_loaded := false
	var model_has_collision := false
	var asset_path := str(entry.get("asset_scene", ""))
	if not asset_path.is_empty() and (ResourceLoader.exists(asset_path) or FileAccess.file_exists(asset_path)):
		var resource := load(asset_path)
		if resource is PackedScene:
			var model := (resource as PackedScene).instantiate() as Node3D
			if model != null:
				model.name = "Model"
				MHPalette.apply(model)   # house materials (docs/house-style.md)
				model.rotation.x = float(entry.get("model_rotation_x", 0.0))
				model.rotation.z = float(entry.get("model_rotation_z", 0.0))
				# Lets one model serve a second mounting (a floor kit hung on a wall).
				var model_offset: Array = entry.get("model_offset", [])
				if model_offset.size() == 3: model.position = Vector3(float(model_offset[0]), float(model_offset[1]), float(model_offset[2]))
				# Items with an interaction rig (asset packs) handle themselves; the
				# generic inspect wrapper is only for older un-rigged models.
				var interaction_note := str(entry.get("interaction_note", "")) if EquipmentCatalog.rig(id).is_empty() else ""
				if not interaction_note.is_empty():
					# GLB-only deliveries still get a compact, reticle-based readout.
					# Keeping the adapter as the model's parent also applies its
					# compatibility material pass to the delivered mesh hierarchy.
					var interactable := MHEquipmentInteractable.new()
					interactable.display_name = str(entry.get("label", id))
					interactable.primary_action = str(entry.get("primary_action", "Read"))
					interactable.info_note = interaction_note
					interactable.position = offset
					holder.add_child(interactable)
					interactable.add_child(model)
					body.set_meta("interaction_target", interactable)
				else:
					model.position = offset
					holder.add_child(model)
					if model.has_method("interaction_prompt"):
						body.set_meta("interaction_target", model)
				model_loaded = true
				model_has_collision = not model.find_children("*", "CollisionShape3D", true, false).is_empty()
	if not bool(entry.get("walkthrough", false)) and size.y > .15 and not model_has_collision:
		var collision := CollisionShape3D.new(); var shape := BoxShape3D.new(); shape.size = size; collision.shape = shape; body.add_child(collision)
	if not model_loaded:
		_add_equipment_placeholder(body, size, tint)
	# Generated model indicator meshes remain linked to the existing grid bus.
	# If a model has no named status mesh, preserve the legacy visible lamp.
	# Rigged items show power through their own lamps; the status lamp is for un-rigged models.
	if EquipmentCatalog.rig(id).is_empty() and int(EquipmentCatalog.effects(id).get("power_draw", 0)) > 0 and (not model_loaded or not _bind_equipment_power_visuals(holder)):
		_add_equipment_power_lamp(body, size)
	set_draw_distance(holder, INTERIOR_DRAW_DISTANCE)
	return holder

func _add_equipment_placeholder(body: StaticBody3D, size: Vector3, tint: Color) -> void:
	var visual := MeshInstance3D.new(); var mesh := BoxMesh.new(); mesh.size = size; visual.mesh = mesh
	var material := StandardMaterial3D.new(); material.albedo_color = MHStyle.STRUCTURAL_WHITE.lerp(tint, .38).darkened(.12); material.roughness = .62
	visual.material_override = material
	body.add_child(visual)
	# Dark seal band and an orange service marker on the front face (−Z).
	if size.y > .3:
		var band := MeshInstance3D.new(); var band_mesh := BoxMesh.new(); band_mesh.size = Vector3(size.x + .02, minf(.08, size.y * .2), size.z + .02); band.mesh = band_mesh
		var seal := StandardMaterial3D.new(); seal.albedo_color = MHStyle.SEAL_DARK; seal.roughness = .5; band.material_override = seal
		band.position = Vector3(0, -size.y * .5 + band_mesh.size.y * .5, 0); body.add_child(band)
	var marker := MeshInstance3D.new(); var marker_mesh := BoxMesh.new(); marker_mesh.size = Vector3(minf(.3, size.x * .4), minf(.06, size.y * .5), .02); marker.mesh = marker_mesh
	var orange := StandardMaterial3D.new(); orange.albedo_color = MHStyle.SAFETY_ORANGE; marker.material_override = orange
	marker.position = Vector3(-size.x * .5 + marker_mesh.size.x * .5 + .08, size.y * .5 - marker_mesh.size.y - .04, -size.z * .5 - .011); body.add_child(marker)

func _add_equipment_power_lamp(body: StaticBody3D, size: Vector3) -> void:
	var lamp := MeshInstance3D.new(); var lamp_mesh := BoxMesh.new(); lamp_mesh.size = Vector3(.14, minf(.06, size.y * .5), .02); lamp.mesh = lamp_mesh
	var glow := StandardMaterial3D.new(); glow.emission_enabled = true; glow.emission = MHStyle.HOLO_VALID; glow.albedo_color = Color("#F3E4C6"); lamp.material_override = glow
	lamp.add_to_group("grid_powered_light"); lamp.set_meta("grid_emission_on", MHStyle.HOLO_VALID); lamp.set_meta("grid_emission_off", Color("#293034"))
	lamp.position = Vector3(size.x * .5 - .14, size.y * .5 - lamp_mesh.size.y - .04, -size.z * .5 - .011); body.add_child(lamp)

func _bind_equipment_power_visuals(holder: Node) -> bool:
	var bound := false
	for node in holder.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or not (mesh.name.begins_with("Light_") or mesh.name.begins_with("Screen_") or mesh.name.begins_with("Status_")):
			continue
		var source := mesh.get_active_material(0) as StandardMaterial3D
		var material := source.duplicate() as StandardMaterial3D if source != null else StandardMaterial3D.new()
		material.emission_enabled = true
		if material.emission == Color.BLACK:
			material.emission = MHStyle.HOLO_VALID
		mesh.material_override = material
		mesh.add_to_group("grid_powered_light")
		mesh.set_meta("grid_emission_on", material.emission)
		mesh.set_meta("grid_emission_off", Color("#293034"))
		bound = true
	return bound

func _draw_equipment_preview(cell: Vector2i, valid: bool) -> void:
	var key := "equip|%s|%s|%s|%s" % [equipment_id, cell, valid, airlock_direction]
	if key == _preview_key: return
	_preview_key = key
	for child in preview.get_children(): child.queue_free()
	if cell.x == 999: return
	_ensure_preview_materials()
	var entry := EquipmentCatalog.get_entry(equipment_id)
	var size := _equipment_size(entry)
	var holder := Node3D.new()
	holder.position = Vector3(cell.x * CELL, habitat_base_y, cell.y * CELL)
	holder.rotation.y = _direction_yaw(airlock_direction)
	preview.add_child(holder)
	var tile := MeshInstance3D.new(); var tile_mesh := BoxMesh.new(); tile_mesh.size = Vector3(CELL - .06, .04, CELL - .06); tile.mesh = tile_mesh
	tile.material_override = _preview_valid_material if valid else _preview_invalid_material; tile.position.y = .05; tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; holder.add_child(tile)
	var centre := _equipment_offset(entry, size) + Vector3(0, size.y * .5, 0)
	var ghost := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = size; ghost.mesh = box
	ghost.material_override = _preview_valid_material if valid else _preview_invalid_material; ghost.position = centre; ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; holder.add_child(ghost)
	holder.add_child(_box_edges(centre, size, _line_valid_material if valid else _line_invalid_material))
	# Facing arrow on the floor shows where the front panel will point.
	_airlock_arrow(cell, str(entry.get("label", equipment_id)).to_upper())

func _equipment_effects() -> Dictionary:
	var totals := {"berths": 0, "food": 0, "life": 0, "research": 0, "happiness": 0, "storage": 0, "power_draw": 0, "water_draw": 0}
	for item in placed_equipment:
		var effects := EquipmentCatalog.effects(str(item.get("id", "")))
		for effect in totals:
			totals[effect] += int(effects.get(effect, 0))
	for item in placed_interior:
		var item_id := str(item.get("id", ""))
		var effects := EquipmentCatalog.effects(item_id)
		# Switched items: a lamp draws power only while on; a machine (scope
		# "all") produces and draws nothing while switched off.
		var gate := EquipmentCatalog.effect_gate(item_id)
		var switched_off := not gate.is_empty() and not bool((item.get("state", {}) as Dictionary).get(gate.key, gate.default))
		for effect in totals:
			if switched_off and (gate.scope == "all" or effect == "power_draw"):
				continue
			totals[effect] += int(effects.get(effect, 0))
		# Heaters draw power by their Off / Low / High setting.
		var levels := EquipmentCatalog.levels(item_id)
		if not levels.is_empty():
			var level := int((item.get("state", {}) as Dictionary).get(levels.key, levels.get("default", 0)))
			if level >= 0 and level < (levels.power as Array).size(): totals.power_draw += int(levels.power[level])
	return totals

## Extra warmth (degrees C) from heaters switched on in a zone. Heaters run on
## grid power; Life Support's climate control stays the main heating.
func _heater_warmth(zone: Dictionary) -> float:
	var warmth := 0.0
	for item in placed_interior:
		var levels := EquipmentCatalog.levels(str(item.get("id", "")))
		if levels.is_empty() or not (zone.get("cells", []) as Array).has(item.get("zone_cell", Vector2i(999999, 0))): continue
		var level := int((item.get("state", {}) as Dictionary).get(levels.key, levels.get("default", 0)))
		if level > 0 and level < (levels.heat as Array).size(): warmth += float(levels.heat[level])
	return warmth

## Saved interaction state of a placed interior item (curtain, light, doors…).
func interior_state(placement_id: String) -> Dictionary:
	for list in [placed_interior, placed_surface, zones]:
		for item in list:
			if str(item.get("placement_id", "")) == placement_id: return (item.get("state", {}) as Dictionary).duplicate()
	return {}

## Record an interaction so it is saved, and update power if a light changed.
func set_interior_state(placement_id: String, key: String, value: Variant) -> void:
	simulation().invalidate()
	# Outdoor props, the reactor and the ice extractor save their switches too.
	for item in placed_surface + zones:
		if str(item.get("placement_id", "")) != placement_id: continue
		var outdoor_state: Dictionary = item.get("state", {})
		outdoor_state[key] = value
		item["state"] = outdoor_state
		if item.has("kind"): _update_systems()
		return
	for item in placed_interior:
		if str(item.get("placement_id", "")) != placement_id: continue
		var state: Dictionary = item.get("state", {})
		state[key] = value
		item["state"] = state
		var item_id := str(item.get("id", ""))
		if key == str(EquipmentCatalog.effect_gate(item_id).get("key", "light")) or key == EquipmentCatalog.grid_isolator_key(item_id) or key == str(EquipmentCatalog.levels(item_id).get("key", "")):
			_update_systems()
			_apply_grid_power()
			refresh_power_grid()
		return

func _is_habitat_cell(cell: Vector2i) -> bool:
	return _is_habitat_zone(_zone_at(cell))

func _valid(cells: Array) -> bool:
	return _invalid_reason(cells).is_empty()

func _edit_room_footprint(cell: Vector2i, remove_cell: bool) -> void:
	if cell.x == 999:
		return
	var hit_zone := _zone_at(cell)
	if not hit_zone.is_empty():
		var hit_index := zones.find(hit_zone)
		if hit_index < 0 or not _footprint_zone_is_editable(hit_zone):
			_flash_notice("invalid", "Can't edit this footprint", "Choose an ordinary sealed room, not a specialised structure.")
			return
		if hit_index != footprint_zone_index:
			footprint_zone_index = hit_index
			_refresh_footprint_selection_overlay()
			_flash_notice("info", "Room footprint selected", "Click adjacent empty cells to grow it. Ctrl-click a selected edge cell to remove it.")
			return
		if remove_cell:
			_remove_footprint_cell(cell)
		else:
			_flash_notice("info", "Room footprint selected", "Click an adjacent empty cell to add it. Ctrl-click an edge cell to remove it.")
		return
	if footprint_zone_index < 0 or footprint_zone_index >= zones.size():
		_flash_notice("info", "Select a room first", "Then click an adjacent empty cell to grow its footprint.")
		return
	var reason := _footprint_add_reason(cell)
	if not reason.is_empty():
		_flash_notice("invalid", "Can't extend this room", reason + ".")
		return
	var zone: Dictionary = zones[footprint_zone_index]
	var cells: Array = (zone.get("cells", []) as Array).duplicate()
	cells.append(cell)
	zone["cells"] = cells
	zone["cost"] = cell_cost(str(zone.kind)) * cells.size()
	zones[footprint_zone_index] = zone
	_rebuild()
	_refresh_footprint_selection_overlay()
	MHAudio.sfx("place")
	_flash_notice("valid", "Room extended", "%s is now %d cells." % [str(ZONE_TYPES[str(zone.kind)].label), cells.size()])

func _footprint_zone_is_editable(zone: Dictionary) -> bool:
	return not zone.has("outline") and _is_habitat_zone(zone) and str(zone.kind) not in ["airlock", "vehicle_bay", "corridor"]

func _footprint_add_reason(cell: Vector2i) -> String:
	if _occupied(cell): return "That cell is already part of the habitat"
	var zone: Dictionary = zones[footprint_zone_index]
	var connected := false
	for side in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
		if cell + side in zone.get("cells", []):
			connected = true
	if not connected: return "New cells must touch the selected room"
	var site_reason := BASES.cell_reason(self, cell)
	if not site_reason.is_empty(): return site_reason
	# Walker 1's Quarters liner stretches to a few cells, free (22 Nov playtest:
	# "you can only place 1 block").
	if bool(zone.get("kit", false)):
		if (zone.get("cells", []) as Array).size() >= BUILD_RULES.FREE_QUARTERS_CELLS: return "Walker 1's Quarters liner covers %d cells" % BUILD_RULES.FREE_QUARTERS_CELLS
	elif _used_cargo() + earth_cost(cell_cost(str(zone.kind)), zone_printable(str(zone.kind))) > MHGame.cargo_budget(): return short_note()
	var player := world.get_node_or_null("Player") as Node3D
	if player != null and cell == Vector2i(roundi(player.global_position.x / CELL), roundi(player.global_position.z / CELL)):
		return "Move clear of the player before building"
	if is_inside_tree() and not zones.is_empty():
		var ground := BASES.ground_reason(self, cell, BASES.zone_y(self, zone))
		if not ground.is_empty(): return ground
	return ""

func _remove_footprint_cell(cell: Vector2i) -> void:
	if footprint_zone_index < 0 or footprint_zone_index >= zones.size():
		return
	var zone: Dictionary = zones[footprint_zone_index]
	var cells: Array = zone.get("cells", [])
	if cell not in cells:
		_flash_notice("invalid", "Choose this room", "Ctrl-click a selected room cell to remove it.")
		return
	if cells.size() <= 1:
		_flash_notice("invalid", "Keep one cell", "Remove the room with the remove tool instead.")
		return
	if not _footprint_cell_is_edge(cell, cells):
		_flash_notice("invalid", "Keep the room connected", "Only an outer edge cell can be removed.")
		return
	for item in placed_equipment:
		if item.get("cell", Vector2i.ZERO) == cell:
			_flash_notice("invalid", "Clear this cell first", "Remove its equipment before reshaping the room.")
			return
	for item in placed_interior:
		if item.get("zone_cell", Vector2i.ZERO) == cell:
			_flash_notice("invalid", "Clear this cell first", "Remove its equipment before reshaping the room.")
			return
	var next_cells := cells.duplicate()
	next_cells.erase(cell)
	if not _cells_are_connected(next_cells):
		_flash_notice("invalid", "Keep the room connected", "That cell would split the room into separate spaces.")
		return
	zone["cells"] = next_cells
	zone["cost"] = cell_cost(str(zone.kind)) * next_cells.size()
	zones[footprint_zone_index] = zone
	_rebuild()
	_refresh_footprint_selection_overlay()
	_flash_notice("valid", "Cell removed", "%s is now %d cells." % [str(ZONE_TYPES[str(zone.kind)].label), next_cells.size()])

func _footprint_cell_is_edge(cell: Vector2i, cells: Array) -> bool:
	for side in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
		if cell + side not in cells:
			return true
	return false

func _cells_are_connected(cells: Array) -> bool:
	if cells.is_empty(): return false
	var seen: Array = [cells[0]]
	var open: Array = [cells[0]]
	while not open.is_empty():
		var current: Vector2i = open.pop_back()
		for side in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
			var neighbour: Vector2i = current + side
			if neighbour in cells and neighbour not in seen:
				seen.append(neighbour)
				open.append(neighbour)
	return seen.size() == cells.size()

func _footprint_hover_reason(cell: Vector2i) -> String:
	if footprint_zone_index < 0 or footprint_zone_index >= zones.size():
		return "Click an ordinary room to edit its footprint"
	if not _zone_at(cell).is_empty():
		return "Ctrl-click a selected edge cell to remove it"
	return _footprint_add_reason(cell)

func _draw_footprint_preview() -> void:
	if footprint_zone_index < 0 or footprint_zone_index >= zones.size() or hover.x == 999:
		_draw_preview([], false)
		return
	var zone: Dictionary = zones[footprint_zone_index]
	if not _zone_at(hover).is_empty():
		_draw_preview([], false)
		return
	var valid := _footprint_add_reason(hover).is_empty()
	_draw_preview([hover], valid)

func _refresh_footprint_selection_overlay() -> void:
	for node in get_tree().get_nodes_in_group("footprint_selection_overlay"):
		node.queue_free()
	if not build_mode or tool != "footprint" or footprint_zone_index < 0 or footprint_zone_index >= zones.size():
		return
	var zone: Dictionary = zones[footprint_zone_index]
	var overlay := Node3D.new()
	overlay.name = "SelectedRoomFootprint"
	overlay.add_to_group("footprint_selection_overlay")
	overlay.add_to_group("habitat_plan")
	root.add_child(overlay)
	var material := StandardMaterial3D.new()
	material.albedo_color = (ZONE_TYPES[str(zone.kind)].colour as Color).lightened(.45)
	material.emission_enabled = true
	material.emission = material.albedo_color
	material.emission_energy_multiplier = 1.5
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for cell in zone.get("cells", []):
		var visual := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(CELL - .08, .035, CELL - .08)
		visual.mesh = mesh
		visual.material_override = material
		visual.position = Vector3(cell.x * CELL, habitat_base_y + .18, cell.y * CELL)
		overlay.add_child(visual)

# Empty when the cells can be placed; otherwise a short reason for the
# hologram status ("Can't place here · Overlaps a room").
func _invalid_reason(cells: Array) -> String:
	if kind=="trench": return TRENCHES.invalid_reason(self, cells, airlock_direction)
	for trench in trenches:
		for cell in cells:
			if TRENCHES.ramp_cells(trench).has(cell): return "On the trench's ramp"
	# All of it in a trench or none of it (the first room sets the base's level).
	if not trenches.is_empty() and not cells.is_empty():
		var dug := cells.filter(func(c): return TRENCHES.in_trench(trenches, c)).size()
		if dug > 0 and dug < cells.size(): return "Partly in a trench: build it all in the trench, or all on top"
	if cells.is_empty():
		if kind=="airlock": return "Airlocks are 1–3 cells in a straight line"
		if kind=="corridor": return "Corridors run in straight lines"
		return "Point at the ground"
	for cell in cells:
		var site_reason := BASES.cell_reason(self, cell)
		if not site_reason.is_empty(): return site_reason
	if not zone_offered(kind): return "No longer made"
	if not MHRoomTypes.locked_reason(kind, active_base).is_empty(): return MHRoomTypes.locked_reason(kind, active_base)
	if not MHChapterOne.zone_reason(kind, self).is_empty(): return MHChapterOne.zone_reason(kind, self)
	var pad_reason := BASE_PIECES.pad_reason(self, kind, cells)
	if not pad_reason.is_empty(): return pad_reason
	var rules_reason := BUILD_RULES.zone_reason(self, kind, cells)
	if not rules_reason.is_empty(): return rules_reason
	for cell in cells:
		if lander != null and lander.keeps_clear(Vector2(cell.x * CELL, cell.y * CELL), CELL * .5): return "Too close to the lander"
	for cell in cells:
		if _occupied(cell): return "Overlaps existing habitat"
		for machine in zones:
			if machine.has("at") and not machine.get("roof", false) and _cell_reaches(cell, machine.at, float(FREE_SITE_KINDS.get(str(machine.kind), 1.2))):
				return "Overlaps the %s" % str(ZONE_TYPES[str(machine.kind)].label)
		for zone in zones:
			if zone.has("angled_mount") and _cell_overlaps_outline_area(cell, _angled_mount_outline(zone.get("angled_mount", {}))):
				return "Overlaps an angled airlock or corridor"
			if zone.has("outline") and _cell_overlaps_outline_area(cell, zone_outline(zone)):
				return "Overlaps free-form habitat"
	var player := world.get_node_or_null("Player") as Node3D
	if player != null and not bool(player.get_meta("riding", false)):   # riding the walker that carries it: you're up on its deck
		var player_cell := Vector2i(roundi(player.global_position.x / CELL), roundi(player.global_position.z / CELL))
		for cell in cells:
			if cell == player_cell:
				return "Move clear of the player before building"
	if kind=="airlock":
		var airlock_reason := _airlock_invalid_reason(cells)
		if not airlock_reason.is_empty(): return airlock_reason
	if kind=="vehicle_bay" and not _valid_vehicle_bay(cells): return "2–4 cells each way, door facing outside, beside a room"
	if kind=="ice_extractor" and not _extractor_ice_reason(Vector2(cells[0].x*CELL,cells[0].y*CELL)).is_empty(): return _extractor_ice_reason(Vector2(cells[0].x*CELL,cells[0].y*CELL))
	if _used_cargo()+earth_cost(_zone_cost(cells), zone_printable(kind))>MHGame.cargo_budget(): return short_note()
	# Build on a local, reasonably flat patch. A short foundation can bridge a
	# shallow dip, but we reject hills and deep drops instead of making towers.
	# The floor follows the ground: the rooms it touches decide its level, and
	# a step of up to a storey goes through a corridor (scripts/bases.gd). The
	# deck may ride over shallow undulations under its skirt, but not a ridge
	# that would break through it or a drop too deep for its supports.
	if is_inside_tree() and not kind in SITE_MACHINES:
		var level := BASES.level_for(self, cells, kind)
		if not str(level.reason).is_empty(): return str(level.reason)
	return ""

# A cell sharing only an edge with an outline is adjacent, not overlapping.
# That distinction lets a grid airlock meet a qualifying free-form wall while
# still rejecting a grid room or structure that occupies the outlined floor.
func _cell_overlaps_outline_area(cell: Vector2i, outline: PackedVector2Array) -> bool:
	return _polygons_overlap_area(_freeform_cell_polygon(cell), outline)

func _polygons_overlap_area(first: PackedVector2Array, second: PackedVector2Array) -> bool:
	for intersection in Geometry2D.intersect_polygons(first, second):
		if absf(_outline_area(intersection)) > .001: return true
	return false

func _outline_area(points: PackedVector2Array) -> float:
	var area := 0.0
	for index in range(points.size()):
		var first := points[index]
		var second := points[(index + 1) % points.size()]
		area += first.x * second.y - second.x * first.y
	return area * .5

func _valid_airlock(cells: Array) -> bool:
	return _airlock_invalid_reason(cells).is_empty()

func _airlock_invalid_reason(cells: Array) -> String:
	if cells.size()<1 or cells.size()>3: return "Airlocks are 1–3 cells in a straight line"
	var outside_cell:=_airlock_end(cells,airlock_direction,true)
	var inner_cell:=_airlock_end(cells,airlock_direction,false)
	# The outer end must face Mars; the far end must join an existing habitat.
	if _occupied(outside_cell + airlock_direction): return "Outer end must face Mars"
	var outer_point := Vector2((outside_cell.x + airlock_direction.x) * CELL, (outside_cell.y + airlock_direction.y) * CELL)
	if not _zone_at_point(outer_point).is_empty(): return "Outer end must face Mars"
	if _is_habitat_cell(inner_cell - airlock_direction): return ""
	var attachment := _outline_attachment_for_face(inner_cell, -airlock_direction)
	if bool(attachment.get("valid", false)): return ""
	return str(attachment.get("reason", "Inner end must touch a room"))

# Checks a 3 m grid structure face against free-form room outlines. The
# structure remains wholly outside; only its end face is allowed to meet a
# qualifying straight wall. Later corridor and vehicle-bay work reuses this.
func _outline_attachment_for_face(end_cell: Vector2i, toward_room: Vector2i) -> Dictionary:
	var face_centre := Vector2(end_cell.x * CELL + toward_room.x * HALF_CELL, end_cell.y * CELL + toward_room.y * HALF_CELL)
	var face_normal := Vector2(toward_room.x, toward_room.y)
	var saw_straight_edge := false
	var saw_off_grid_edge := false
	var saw_short_edge := false
	for zone_index in range(zones.size()):
		var zone: Dictionary = zones[zone_index]
		if not zone.has("outline"): continue
		var outline := zone_outline(zone)
		for edge_index in range(outline.size()):
			var start := outline[edge_index]
			var finish := outline[(edge_index + 1) % outline.size()]
			var edge := finish - start
			var length := edge.length()
			if length < .01: continue
			var tangent := edge / length
			var axis_aligned := absf(tangent.x) < .001 or absf(tangent.y) < .001
			if not axis_aligned: continue
			if absf(tangent.dot(face_normal)) > .001: continue
			saw_straight_edge = true
			var wall_coordinate := start.x if absf(face_normal.x) > .5 else start.y
			if not _is_cell_face_line(wall_coordinate):
				saw_off_grid_edge = true
				continue
			if absf(face_centre.x - start.x) > .10 and absf(face_centre.y - start.y) > .10:
				continue
			var along := (face_centre - start).dot(tangent)
			if along - HALF_CELL < -.10 or along + HALF_CELL > length + .10:
				saw_short_edge = true
				continue
			if not _cell_is_outside_outline(end_cell, outline):
				return {"valid": false, "reason": "Structure end must stay outside the room"}
			return {"valid": true, "zone_index": zone_index, "edge_index": edge_index, "opening_start": clampf(along - HALF_CELL, 0.0, length), "opening_end": clampf(along + HALF_CELL, 0.0, length)}
	if saw_off_grid_edge: return {"valid": false, "reason": "Wall is half a cell off the grid - move the room 1.5 m"}
	if saw_short_edge: return {"valid": false, "reason": "Wall is too short for a 3 m doorway"}
	if saw_straight_edge: return {"valid": false, "reason": "Inner end must meet the straight wall"}
	return {"valid": false, "reason": "Attach to a straight wall"}

func _is_cell_face_line(value: float) -> bool:
	var remainder := fposmod(value - HALF_CELL, CELL)
	return remainder < .10 or remainder > CELL - .10

func _cell_is_outside_outline(cell: Vector2i, outline: PackedVector2Array) -> bool:
	var centre := Vector2(cell.x * CELL, cell.y * CELL)
	if Geometry2D.is_point_in_polygon(centre, outline): return false
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			if Geometry2D.is_point_in_polygon(centre + Vector2(x_sign * (HALF_CELL - .01), z_sign * (HALF_CELL - .01)), outline): return false
	return true

func _valid_vehicle_bay(cells: Array) -> bool:
	var min_x: int=cells[0].x; var max_x: int=cells[0].x; var min_z: int=cells[0].y; var max_z: int=cells[0].y
	for cell in cells:
		min_x=mini(min_x,cell.x); max_x=maxi(max_x,cell.x); min_z=mini(min_z,cell.y); max_z=maxi(max_z,cell.y)
	var width: int=max_x-min_x+1; var depth: int=max_z-min_z+1
	# Keep the hangar legible and modest: 2–4 cells each way, rectangular only.
	if cells.size()!=width*depth or width<2 or depth<2 or width>4 or depth>4: return false
	var connected:=false
	for cell in cells:
		if not (cell+airlock_direction in cells) and not _zone_across(cell,airlock_direction).is_empty(): return false # Keep the hangar face outside.
		for side in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if side!=airlock_direction and not (cell+side in cells) and _is_habitat_zone(_zone_across(cell,side)): connected=true
	return connected

func _power_radius(source_kind: String) -> float:
	return REACTOR_POWER_RADIUS if source_kind == "reactor" else SOLAR_POWER_RADIUS

func _valid_power_source(cells: Array) -> bool:
	if cells.size()!=1 or zones.is_empty(): return false
	return _power_source_connected({"kind": kind, "cells": cells})

## Power sources are cabled to the grid wherever they stand (real plans put
## reactors a kilometre or more away), so any placed source is connected.
## The old range-field check is kept below for reference but not used.
func _power_source_connected(source: Dictionary) -> bool:
	return not (source.get("cells", []) as Array).is_empty()

func _power_source_in_field(source: Dictionary) -> bool:
	var cells: Array = source.get("cells", [])
	if cells.is_empty(): return false
	var cell: Vector2i = cells[0]
	var radius := _power_radius(str(source.get("kind", "solar")))
	# A StarCraft-style field reaches the shell directly—no visible cable and no
	# requirement to place hardware immediately beside a wall.
	var source_point := Vector2(cell.x * CELL, cell.y * CELL)
	for zone in zones:
		if not _is_habitat_zone(zone): continue
		# Free-form rooms and angled connectors are reached at their nearest wall.
		var shape := _angled_mount_outline(zone.get("angled_mount", {})) if zone.has("angled_mount") else (zone_outline(zone) if zone.has("outline") else PackedVector2Array())
		if not shape.is_empty():
			for index in range(shape.size()):
				if source_point.distance_to(Geometry2D.get_closest_point_to_segment(source_point, shape[index], shape[(index + 1) % shape.size()])) <= radius: return true
			continue
		for habitat_cell in zone.cells:
			if Vector2(cell.x-habitat_cell.x,cell.y-habitat_cell.y).length()*CELL<=radius: return true
	return false

## Why an ice extractor can't drill here, or "". Chapter one: only where a
## core has shown ice (within a stake's coring reach of it), so the drill goes
## where you found the ice, not anywhere ice happens to be.
func _extractor_ice_reason(at: Vector2) -> String:
	if RODWELL.on(): return RODWELL.reason(at)
	if _ice_richness_at_point(at) < .12: return "No recoverable subsurface ice here"
	if MHChapterOne.on() and not MHChapterOne.cores.any(func(c): return not bool(c.get("dry", false)) and Vector2(float(c.x), float(c.z)).distance_to(at) <= ICE_KNOWLEDGE.CORE_REACH):
		return "Drill where a core found ice: within %d m of it" % roundi(ICE_KNOWLEDGE.CORE_REACH)
	return ""

func _ice_richness_at(cell: Vector2i) -> float:
	return _ice_richness_at_point(Vector2(cell.x * CELL, cell.y * CELL))

func _ice_richness_at_point(point: Vector2) -> float:
	var strongest := 0.0
	for deposit in MHGame.site().get("ice_deposits", []):
		var centre := Vector2(float(deposit.get("x", 0.0)), float(deposit.get("z", 0.0)))
		var radius := maxf(1.0, float(deposit.get("radius", 1.0)))
		var falloff := clampf(1.0 - point.distance_to(centre) / radius, 0.0, 1.0)
		strongest = maxf(strongest, float(deposit.get("richness", 0.0)) * falloff)
	return strongest

## Litres of water a sol a drill makes here: the simulation's own figure.
func _ice_yield(cell: Vector2i) -> int:
	return roundi(MHResources.setting("ice_drill_l", 120.0) * _ice_richness_at(cell))

func _ice_yield_at_point(point: Vector2) -> int:
	return roundi(MHResources.setting("ice_drill_l", 120.0) * _ice_richness_at_point(point))

func _draw_preview(cells: Array,valid: bool) -> void:
	# A trench shows its ramp too.
	if kind=="trench" and not cells.is_empty(): cells=cells+TRENCHES.ramp_cells({"cells":cells,"ramp":airlock_direction})
	# The ghost only changes when the footprint, validity or facing changes.
	var key:="%s|%s|%s|%s|%s|%d" % [str(cells),valid,airlock_direction,kind,corridor_drawing,(corridor_zone.get("cells", []) as Array).size()]
	if key==_preview_key: return
	_preview_key=key
	for child in preview.get_children(): child.queue_free()
	if cells.is_empty(): return
	_ensure_preview_materials()
	if kind=="ice_extractor" and not RODWELL.on(): _add_ice_heatmap()
	var fill:=_preview_valid_material if valid else _preview_invalid_material
	var edge:=_line_valid_material if valid else _line_invalid_material
	var base_y:=_plan_plane_y()
	# Footprint quad on the ground, one per cell so L-shaped drags still read.
	for cell in cells:
		var tile:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=Vector3(CELL-.06,.04,CELL-.06); tile.mesh=mesh; tile.material_override=fill; tile.position=Vector3(cell.x*CELL,base_y+.05,cell.y*CELL); tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; preview.add_child(tile)
	# Hologram volume: translucent shell with bright edges (unlit #3EE58A / #FF4D4D).
	var bounds:=_cell_bounds(cells)
	var height:=2.9 if not kind in SITE_MACHINES else (2.25 if kind=="reactor" else 1.6)
	var volume_size:=Vector3(bounds.size.x*CELL,height,bounds.size.y*CELL)
	var volume_centre:=Vector3((bounds.position.x+bounds.size.x*.5-.5)*CELL,base_y+height*.5,(bounds.position.y+bounds.size.y*.5-.5)*CELL)
	if kind=="solar": volume_size=Vector3(2.4,height,1.6)
	if kind=="reactor": volume_size=Vector3(2.1,height,2.1)
	if kind=="ice_extractor": volume_size=Vector3(1.7,height,1.7)
	if kind=="regolith_intake" or kind=="atmosphere_processor": volume_size=Vector3(2.0,1.2,2.4)
	if kind=="corridor":
		# A bent corridor's ghost follows its cells, not their bounding box.
		for cell in cells:
			var cell_centre:=Vector3(cell.x*CELL,base_y+height*.5,cell.y*CELL); var cell_size:=Vector3(CELL-.1,height,CELL-.1)
			var cell_ghost:=MeshInstance3D.new(); var cell_box:=BoxMesh.new(); cell_box.size=cell_size; cell_ghost.mesh=cell_box; cell_ghost.material_override=fill; cell_ghost.position=cell_centre; cell_ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; preview.add_child(cell_ghost)
			preview.add_child(_box_edges(cell_centre,cell_size,edge))
	else:
		var ghost:=MeshInstance3D.new(); var box:=BoxMesh.new(); box.size=volume_size; ghost.mesh=box; ghost.material_override=fill; ghost.position=volume_centre; ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; preview.add_child(ghost)
		preview.add_child(_box_edges(volume_centre,volume_size,edge))
	if kind=="airlock": _airlock_arrow(_airlock_end(cells,airlock_direction,true),"OUTSIDE")
	if kind=="general" and BUILD_RULES.stage(self)=="set_down" and BUILD_RULES.kit_drop(self):
		# The kit hab's airlock goes on with it: show where, and which way it opens.
		var door:=BUILD_RULES.airlock_cell(cells,airlock_direction)
		var door_centre:=Vector3(door.x*CELL,base_y+1.45,door.y*CELL); var door_size:=Vector3(CELL-.1,2.9,CELL-.1)
		var door_ghost:=MeshInstance3D.new(); var door_box:=BoxMesh.new(); door_box.size=door_size; door_ghost.mesh=door_box; door_ghost.material_override=fill; door_ghost.position=door_centre; door_ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; preview.add_child(door_ghost)
		preview.add_child(_box_edges(door_centre,door_size,edge))
		_airlock_arrow(door,"AIRLOCK")
	if kind=="vehicle_bay": _airlock_arrow(_face_preview_cell(cells,airlock_direction),"HANGAR")
	if kind=="corridor": _corridor_end_tags(cells)
	if kind=="solar": _airlock_arrow(cells[0],"SOLAR %d%% AT NOON" % roundi(_solar_efficiency(airlock_direction, Vector2(0, 1))*100.0))
	if kind=="ice_extractor":
		var ice_here := _ice_richness_at(cells[0])
		_ice_tag(cells[0], ice_here)

func _draw_angled_outline_connector_preview(mount: Dictionary, valid: bool) -> void:
	var position: Vector2 = mount.get("position", Vector2.ZERO)
	var outward: Vector2 = mount.get("outward", Vector2.UP)
	var basis: Basis = _angled_mount_basis(mount)
	var length := float(mount.get("length", CELL))
	var key := "angled-preview|%s|%s|%s|%s" % [position, outward, length, valid]
	if key == _preview_key: return
	_preview_key = key
	for child in preview.get_children(): child.queue_free()
	_ensure_preview_materials()
	var fill := _preview_valid_material if valid else _preview_invalid_material
	var edge := _line_valid_material if valid else _line_invalid_material
	var base_y := _plan_plane_y()
	# The local X axis runs along the diagonal wall and local -Z points outside.
	# Showing the ghost from the wall centre makes its outside placement explicit.
	var holder := Node3D.new()
	holder.position = Vector3(position.x + outward.x * length * .5, base_y, position.y + outward.y * length * .5)
	holder.basis = basis
	preview.add_child(holder)
	var tile := MeshInstance3D.new()
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(CELL - .06, .04, length - .06)
	tile.mesh = tile_mesh
	tile.material_override = fill
	tile.position = Vector3(0, .05, 0)
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(tile)
	var height := 2.9
	var ghost := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(CELL, height, length)
	ghost.mesh = box
	ghost.material_override = fill
	ghost.position = Vector3(0, height * .5, 0)
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ghost)
	holder.add_child(_box_edges(Vector3(0, height * .5, 0), Vector3(CELL, height, length), edge))
	var direction := _label3d("45° WALL · OUTSIDE", 24, MHStyle.INK_100, 500)
	direction.position = Vector3(0, height + .35, 0)
	direction.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	direction.visible = true
	holder.add_child(direction)

func _draw_freeform_preview(cursor: Vector2, reason: String) -> void:
	var key := "freeform|%s|%s|%s" % [freeform_points, cursor, reason]
	if key == _preview_key: return
	_preview_key = key
	for child in preview.get_children(): child.queue_free()
	_ensure_preview_materials()
	var valid := reason.is_empty()
	var fill := _preview_valid_material if valid else _preview_invalid_material
	# Bold, always-on-top line with a dark border so it reads on bright ground
	# and over the grid lines.
	var edge := _freeform_marker_material(MHStyle.HOLO_VALID if valid else MHStyle.HOLO_INVALID)
	var base_y := habitat_base_y if not zones.is_empty() else _proposed_freeform_base_y(freeform_points)
	var outline_mesh := ImmediateMesh.new()
	outline_mesh.surface_begin(Mesh.PRIMITIVE_LINES, edge)
	for index in range(freeform_points.size() - 1):
		outline_mesh.surface_add_vertex(Vector3(freeform_points[index].x, base_y + .08, freeform_points[index].y))
		outline_mesh.surface_add_vertex(Vector3(freeform_points[index + 1].x, base_y + .08, freeform_points[index + 1].y))
		_add_freeform_preview_strip(freeform_points[index], freeform_points[index + 1], base_y, edge)
	if not freeform_points.is_empty() and not is_inf(cursor.x):
		outline_mesh.surface_add_vertex(Vector3(freeform_points[freeform_points.size() - 1].x, base_y + .08, freeform_points[freeform_points.size() - 1].y))
		outline_mesh.surface_add_vertex(Vector3(cursor.x, base_y + .08, cursor.y))
		_add_freeform_preview_strip(freeform_points[freeform_points.size() - 1], cursor, base_y, edge)
	outline_mesh.surface_end()
	var lines := MeshInstance3D.new(); lines.mesh = outline_mesh; lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; preview.add_child(lines)
	for point in freeform_points:
		var marker := MeshInstance3D.new(); var marker_mesh := SphereMesh.new(); marker_mesh.radius = .32; marker_mesh.height = .64; marker.mesh = marker_mesh
		marker.material_override = edge; marker.position = Vector3(point.x, base_y + .11, point.y); marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; preview.add_child(marker)
	if not is_inf(cursor.x):
		_add_freeform_snap_dot(cursor, base_y, valid)
	for index in range(freeform_points.size() - 1):
		var start := freeform_points[index]
		var finish := freeform_points[index + 1]
		if _is_door_ready_preview_edge(start, finish): _add_door_ready_preview_marker((start + finish) * .5, base_y)
	if freeform_points.size() >= 3:
		var fill_mesh := ImmediateMesh.new(); fill_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, fill)
		var triangles := Geometry2D.triangulate_polygon(freeform_points)
		for index in triangles: fill_mesh.surface_add_vertex(Vector3(freeform_points[index].x, base_y + .045, freeform_points[index].y))
		fill_mesh.surface_end()
		var polygon := MeshInstance3D.new(); polygon.mesh = fill_mesh; polygon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; preview.add_child(polygon)
	var label_point := cursor if freeform_points.is_empty() else freeform_points[freeform_points.size() - 1]
	if not is_inf(label_point.x):
		var label := _label3d("%s · %.1f m wall · %.1f m²" % [_freeform_wall_angle(cursor), _freeform_current_wall_length(cursor), _freeform_area(freeform_points)], 24, MHStyle.HOLO_VALID if valid else MHStyle.HOLO_INVALID, 600)
		label.position = Vector3(label_point.x, base_y + .32, label_point.y); preview.add_child(label)

func _add_freeform_snap_dot(point: Vector2, base_y: float, valid: bool) -> void:
	# A bright ring around the snapped corner under the cursor, so you can see
	# exactly which cell corner the next click will use.
	var colour: Color = MHStyle.HOLO_VALID if valid else MHStyle.HOLO_INVALID
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new(); torus.inner_radius = .42; torus.outer_radius = .62; torus.rings = 32
	ring.mesh = torus
	ring.scale = Vector3(1, .25, 1)
	ring.material_override = _freeform_marker_material(colour)
	ring.position = Vector3(point.x, base_y + .1, point.y)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	preview.add_child(ring)
	var dot := MeshInstance3D.new()
	var mesh := SphereMesh.new(); mesh.radius = .16; mesh.height = .32; dot.mesh = mesh
	dot.material_override = _freeform_marker_material(colour)
	dot.position = Vector3(point.x, base_y + .12, point.y)
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	preview.add_child(dot)

func _is_door_ready_preview_edge(start: Vector2, finish: Vector2) -> bool:
	var edge := finish - start
	if edge.length() < CELL - .01: return false
	if absf(edge.x) < .01: return _is_cell_face_line(start.x)
	if absf(edge.y) < .01: return _is_cell_face_line(start.y)
	return false

func _add_door_ready_preview_marker(point: Vector2, base_y: float) -> void:
	var marker := MeshInstance3D.new()
	var mesh := CylinderMesh.new(); mesh.top_radius = .11; mesh.bottom_radius = .11; mesh.height = .08; marker.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(MHStyle.SAFETY_ORANGE.r, MHStyle.SAFETY_ORANGE.g, MHStyle.SAFETY_ORANGE.b, .72)
	material.emission_enabled = true; material.emission = MHStyle.SAFETY_ORANGE; material.emission_energy_multiplier = .7
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker.material_override = material
	marker.position = Vector3(point.x, base_y + .1, point.y)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	preview.add_child(marker)

func _add_freeform_preview_strip(start: Vector2, finish: Vector2, base_y: float, material: Material) -> void:
	var length := start.distance_to(finish)
	if length < .01: return
	var tangent := (finish - start) / length
	# A dark border strip under the coloured line keeps it legible on bright
	# terrain; both draw on top of the grid.
	for layer in [[.56, _freeform_marker_material(Color("#0A0F12"), .8), 0], [.32, material, 1]]:
		var strip := MeshInstance3D.new(); var mesh := BoxMesh.new(); mesh.size = Vector3(length + float(layer[0]), .04, float(layer[0])); strip.mesh = mesh
		strip.material_override = layer[1]
		strip.sorting_offset = float(layer[2])
		strip.position = Vector3((start.x + finish.x) * .5, base_y + .09, (start.y + finish.y) * .5)
		strip.rotation.y = atan2(-tangent.y, tangent.x)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		preview.add_child(strip)

var _freeform_materials := {}
## Unshaded marker colour drawn over the terrain and grid (cached per colour).
func _freeform_marker_material(colour: Color, alpha := 1.0) -> StandardMaterial3D:
	var key := "%s|%s" % [colour.to_html(), alpha]
	if _freeform_materials.has(key): return _freeform_materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(colour, alpha)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	material.no_depth_test = true
	material.render_priority = 1 if alpha < 1.0 else 2
	material.disable_fog = true
	_freeform_materials[key] = material
	return material

## The ice overlay while placing an ice extractor: what's known about the ice
## (scripts/ice_knowledge.gd), drawn by shaders/ice_survey.gdshader.
func _add_ice_heatmap() -> void:
	var limit := _site_build_limit()
	var plane := PlaneMesh.new()
	plane.size = Vector2(limit * 2.0, limit * 2.0)
	var field := MeshInstance3D.new()
	field.name = "SubsurfaceIceSurvey"
	field.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = ICE_SURVEY_SHADER
	# Only what's known: likely zones from orbit, and GAR-Y's surveyed spots
	# (the most recent ones if there are more than the shader takes).
	var known := ICE_KNOWLEDGE.overlay(get_tree())
	var packed := PackedVector4Array()
	var zones := ICE_KNOWLEDGE.likely_zones().size()
	for i in range(mini(zones, 48)): packed.append(known[i])
	for i in range(maxi(zones, known.size() - (48 - packed.size())), known.size()): packed.append(known[i])
	var count := packed.size()
	while packed.size() < 48: packed.append(Vector4.ZERO)
	material.set_shader_parameter("deposits", packed)
	material.set_shader_parameter("deposit_count", count)
	field.material_override = material
	field.position.y = habitat_base_y + .07
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	preview.add_child(field)

func _ensure_preview_materials() -> void:
	if _preview_valid_material!=null: return
	_preview_valid_material=_holo_material(MHStyle.HOLO_VALID,.2)
	_preview_invalid_material=_holo_material(MHStyle.HOLO_INVALID,.2)
	_line_valid_material=_holo_material(MHStyle.HOLO_VALID,.95)
	_line_invalid_material=_holo_material(MHStyle.HOLO_INVALID,.95)

func _holo_material(colour: Color,alpha: float) -> StandardMaterial3D:
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(colour,alpha)
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.no_depth_test=false
	material.disable_fog=true
	return material

func _cell_bounds(cells: Array) -> Rect2i:
	var min_x: int=cells[0].x; var max_x: int=cells[0].x; var min_z: int=cells[0].y; var max_z: int=cells[0].y
	for cell in cells:
		min_x=mini(min_x,cell.x); max_x=maxi(max_x,cell.x); min_z=mini(min_z,cell.y); max_z=maxi(max_z,cell.y)
	return Rect2i(min_x,min_z,max_x-min_x+1,max_z-min_z+1)

func _box_edges(centre: Vector3,size: Vector3,material: Material) -> MeshInstance3D:
	var h:=size*.5
	var corners:=[]
	for y in [-1,1]:
		for c in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]: corners.append(Vector3(c.x*h.x,y*h.y,c.y*h.z))
	var mesh:=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES,material)
	for i in 4:
		for pair in [[i,(i+1)%4],[i+4,(i+1)%4+4],[i,i+4]]:
			mesh.surface_add_vertex(corners[pair[0]]); mesh.surface_add_vertex(corners[pair[1]])
	mesh.surface_end()
	var lines:=MeshInstance3D.new(); lines.mesh=mesh; lines.position=centre; lines.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lines

func _airlock_arrow(cell: Vector2i,label_text := "OUTSIDE",facing := Vector2i.ZERO) -> void:
	var arrow:=MeshInstance3D.new(); var mesh:=ImmediateMesh.new(); var material:=StandardMaterial3D.new()
	material.albedo_color=MHStyle.accent; material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; material.cull_mode=BaseMaterial3D.CULL_DISABLED
	var y:=(_plan_plane_y())+.12
	# Draw directly in world X/Z. The old rotated local triangle used a different
	# sign convention from the label on east/west sides, so the two disagreed.
	var pointing := facing if facing != Vector2i.ZERO else airlock_direction
	var direction := Vector2(float(pointing.x), float(pointing.y))
	var sideways := Vector2(-direction.y, direction.x)
	var centre := Vector2(cell.x * CELL, cell.y * CELL)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
	mesh.surface_add_vertex(Vector3(centre.x + direction.x * 1.20, y, centre.y + direction.y * 1.20))
	mesh.surface_add_vertex(Vector3(centre.x - direction.x * .35 + sideways.x * .65, y, centre.y - direction.y * .35 + sideways.y * .65))
	mesh.surface_add_vertex(Vector3(centre.x - direction.x * .35 - sideways.x * .65, y, centre.y - direction.y * .35 - sideways.y * .65))
	mesh.surface_end()
	arrow.mesh=mesh; preview.add_child(arrow)
	var label:=_label3d(label_text,44,MHStyle.accent); label.position=Vector3(centre.x + direction.x*1.4,y+.9,centre.y + direction.y*1.4); preview.add_child(label)

## Ice readout above the drill ghost: richness, and the water it would make.
func _ice_tag(cell: Vector2i, richness: float) -> void:
	var y := (_plan_plane_y()) + 2.9
	var at := Vector3(cell.x * CELL, y, cell.y * CELL)
	if richness < .12:
		var none := _label3d("NO DRILLABLE ICE", 40, MHStyle.TEXT_SECONDARY)
		none.position = at
		preview.add_child(none)
		return
	var head := _label3d("%d%% ICE" % roundi(richness * 100.0), 58, Color("#8FE6FF"))
	head.position = at + Vector3.UP * .45
	preview.add_child(head)
	var water := _label3d("≈ %d L of water a sol" % _ice_yield(cell), 30, MHStyle.TEXT_PRIMARY, 600)
	water.position = at
	preview.add_child(water)

func _label3d(text: String,size: int,colour: Color,weight := 800) -> Label3D:
	var label:=Label3D.new(); label.text=text; label.font=MHStyle.font(weight,false,2); label.font_size=size; label.outline_size=10; label.outline_modulate=Color(MHStyle.INK_950,.85); label.modulate=colour; label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; label.no_depth_test=true; label.render_priority=2; label.pixel_size=.013
	return label

func _rebuild() -> void:
	MHSiteTerrain.trench_areas = TRENCHES.areas(trenches)   # before anything reads the ground
	_merge_touching_same_type_rooms()
	BASES.settle(self)   # every piece gets its base and its floor (A4)
	if not display_only: OriginalMarsEnvironment.clear_rocks_under(_rock_free_areas())   # no rocks through the floor (29 Nov)
	if not display_only:
		MHChapterOne.settle_regolith(self)   # 23 Nov: the site plan takes its regolith
		MHChapterOne.settle_glazing(self)    # loop slice 5: a hydroponics room's silica glazing
		MHStores.storage_cells = MHStores.count_cells(zones)   # Storage cells raise every store's cap
		# 7 Dec playtest: the stock piles that filled Storage rooms by themselves
		# (scripts/storage_piles.gd) stood in the doorways. Gone: a Storage room
		# still raises the caps; what's in store shows on the slate and the tub.
		var piles := get_node_or_null("StoragePiles")
		if piles != null: piles.queue_free()
	# Solar on a roof comes down with the room under it (cargo back).
	zones = zones.filter(func(z): return not z.get("roof", false) or _roof_under(z.at))
	_prune_angled_outline_connectors()
	var attachment_refund := _prune_equipment()
	_prune_interior_doors()
	_prune_partitions()
	if attachment_refund > 0:
		_flash_notice("info", "Mounted equipment removed", "+%s cargo returned — its wall changed." % MHStyle.kg(attachment_refund))
	# Out of the tree straight away (not just queued), so nothing built below
	# finds the old doors, lights or panels.
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	_hull_bays = []
	_inner_bays = []
	_windows_built = {}
	_bay_hangars = []
	_airlock_inner_doors = {}
	_ensure_bay_doors()
	# A walker's core on its way down (and its airlock) isn't built yet.
	var all_zones := zones
	zones = zones.filter(func(z): return not bool(z.get("arriving", false)))
	for zone in zones:
		habitat_base_y = BASES.zone_y(self, zone)
		if zone.has("rise"):
			BASE_PIECES.build_climbing_corridor(self, zone)
			continue
		if str(zone.kind) == "landing_pad":
			BASE_PIECES.build_landing_pad(self, zone)
			continue
		if zone.has("angled_mount"):
			_build_angled_outline_connector(zone)
			continue
		if zone.has("outline"):
			_build_freeform_zone(zone)
			_build_outline_walls(zone)
			_add_zone_lighting(zone)
			_add_zone_roof_accessory(zone)
			continue
		_zone_surfaces(zone)
		if str(zone.kind)=="airlock": _build_airlock_zone(zone)
		elif str(zone.kind)=="vehicle_bay": _build_vehicle_bay(zone)
		elif str(zone.kind)=="solar": _build_solar(zone)
		elif str(zone.kind)=="reactor": _build_reactor(zone)
		elif str(zone.kind)=="ice_extractor": _build_ice_extractor(zone)
		elif str(zone.kind)=="regolith_intake": _build_regolith_intake(zone)
		elif str(zone.kind)=="atmosphere_processor": _build_atmosphere_processor(zone)
		else:
			for cell in zone.cells: _cell_walls(cell,zone)
	for door_data in interior_doors:
		habitat_base_y = _door_floor(door_data)
		if door_data.has("wall_a"):
			var door_transform := interior_door_target_transform(door_data)
			_add_angled_door(door_transform.origin, door_transform.basis, "INTERIOR", true)
			continue
		if door_data.has("outline_grid_cell"):
			var outline_grid_cell: Vector2i = door_data.get("outline_grid_cell", Vector2i.ZERO)
			var outline_grid_side: Vector2i = door_data.get("outline_grid_side", Vector2i.ZERO)
			if str(_zone_at(outline_grid_cell).get("kind", "")) == "vehicle_bay": continue   # the bay builds its own hatch
			_add_door(Vector3(outline_grid_cell.x * CELL, 0, outline_grid_cell.y * CELL), outline_grid_side, "INTERIOR", true)
			continue
		if bool(door_data.get("open", false)): continue   # an open wall: nothing in the gap
		var door_cell: Vector2i = door_data.get("cell", Vector2i.ZERO)
		var door_side: Vector2i = door_data.get("side", Vector2i.ZERO)
		var first_zone := _zone_at(door_cell)
		var second_zone := _zone_at(door_cell + door_side)
		# Vehicle bays build their own interlocked personnel hatch below, rather
		# than adding a second generic door into the same wall opening.
		if str(first_zone.get("kind", "")) == "vehicle_bay" or str(second_zone.get("kind", "")) == "vehicle_bay":
			continue
		# The framed hatch fills the complete 3 m shared wall bay. The unframed
		# shutter is deliberately narrower and left visible slits at either edge.
		_add_door(Vector3(door_cell.x * CELL, 0, door_cell.y * CELL), door_side, "INTERIOR", true)
	_link_bay_airlocks()
	_build_partitions()
	ROOM_IDENTITY.build(self)   # colour bands, door signs, per-room overhead detail
	_add_room_fills()
	_add_reflection_probes()
	_add_dust_decals()
	_prune_hull_windows()
	WALL_UPGRADES.build(self)
	TRENCHES.build(self, root)   # trench walls, ramps, rims, and the cut in the ground
	FLOOR_PLAN.build(self)   # walls and symbols on the Site plan
	_build_foundation_supports()
	for zone in zones:
		habitat_base_y = BASES.zone_y(self, zone)
		_add_zone_label(zone)
	zones = all_zones
	_add_key_outlines()
	BASE_PIECES.build_traces(self)
	refresh_here(true)
	_set_build_view(build_mode); _update_budget(); _update_summary(); _update_systems(); _apply_grid_power()
	update_room_lights(true)
	habitat_changed.emit()

# ---------- room lighting ----------
# Each room is on, dim or off (HabitatSim.light_state: the crew's schedule,
# where you are, and wall-panel overrides). Every ceiling fixture has its own
# downlight (Forward+, 26 Oct), so rooms get pools of light and shadow; a
# soft fill light per room (one per 3x3 cells in big rooms) stands in for
# light bouncing off the walls. The nearest `light_budget` lights are on at
# once (MarsWorld), and on High the ceiling lights in the room you're in cast
# shadows.

const FILL_ON := Color("#FFF0D8")
const FILL_DIM := Color("#8FA6CF")

func _room_key_at(point: Vector2) -> String:
	var zone := _zone_at_point(point)
	return simulation()._room_key(zone) if not zone.is_empty() else ""

## Clusters of a room's floor (centre, radius) for its fill lights.
func _fill_spots(zone: Dictionary) -> Array:
	if zone.has("outline"):
		var outline := zone_outline(zone)
		var middle := _outline_centroid(outline)
		var reach := 0.0
		for point in outline: reach = maxf(reach, point.distance_to(middle))
		return [[middle, minf(reach * .85 + 1.0, 11.0)]]
	var blocks := {}
	for cell in zone.get("cells", []):
		var block := Vector2i(floori(float(cell.x) / 3.0), floori(float(cell.y) / 3.0))
		if not blocks.has(block): blocks[block] = []
		blocks[block].append(cell)
	var spots: Array = []
	for block in blocks:
		var middle := Vector2.ZERO
		for cell in blocks[block]: middle += Vector2(cell.x, cell.y) * CELL
		middle /= float(blocks[block].size())
		var reach := 0.0
		for cell in blocks[block]: reach = maxf(reach, (Vector2(cell.x, cell.y) * CELL).distance_to(middle))
		spots.append([middle, reach + 2.6])
	return spots

func _add_room_fills() -> void:
	for zone in zones:
		if not _is_habitat_zone(zone): continue
		habitat_base_y = BASES.zone_y(self, zone)
		var key: String = simulation()._room_key(zone)
		for spot in _fill_spots(zone):
			var light := OmniLight3D.new()
			light.name = "RoomFill"
			light.position = Vector3(spot[0].x, habitat_base_y + 2.45, spot[0].y)
			light.omni_range = float(spot[1])
			light.omni_attenuation = 1.15
			light.shadow_enabled = false
			light.light_energy = 0.0
			light.visible = false
			light.set_meta("room_key", key)
			light.set_meta("budget_exempt", true)
			# Softer now the ceiling lights do the main work.
			light.set_meta("full_energy", 1.1 if str(zone.kind) == "hydroponics" else .8)
			light.add_to_group("room_fill")
			root.add_child(light)

## Reflections (Medium and up): a probe per room, captured once, so metal,
## glass and the deck show the room around them instead of the sky.
func _add_reflection_probes() -> void:
	if str(MHGame.setting("reflections")) == "off": return
	for zone in zones:
		if not _is_habitat_zone(zone) or str(zone.kind) in ["airlock"]: continue
		habitat_base_y = BASES.zone_y(self, zone)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		if zone.has("outline"):
			for point in zone_outline(zone):
				lo = Vector2(minf(lo.x, point.x), minf(lo.y, point.y)); hi = Vector2(maxf(hi.x, point.x), maxf(hi.y, point.y))
		else:
			for cell in zone.get("cells", []):
				var c := Vector2(cell.x, cell.y) * CELL
				lo = Vector2(minf(lo.x, c.x - HALF_CELL), minf(lo.y, c.y - HALF_CELL)); hi = Vector2(maxf(hi.x, c.x + HALF_CELL), maxf(hi.y, c.y + HALF_CELL))
		if is_inf(lo.x): continue
		var probe := ReflectionProbe.new()
		probe.name = "RoomReflections"
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.interior = true
		probe.box_projection = true
		probe.size = Vector3(hi.x - lo.x, ROOM_HEIGHT, hi.y - lo.y)
		probe.position = Vector3((lo.x + hi.x) * .5, habitat_base_y + ROOM_HEIGHT * .5, (lo.y + hi.y) * .5)
		probe.max_distance = maxf(probe.size.x, probe.size.z)
		root.add_child(probe)

## Dust walked in from outside (Medium and up): a scuffed, dusty patch with
## boot prints on the airlock floor, and churned dust outside its door.
func _add_dust_decals() -> void:
	if not bool(MHGame.setting("decals")): return
	for zone in zones:
		if str(zone.get("kind", "")) != "airlock" or (zone.get("cells", []) as Array).is_empty(): continue
		var cell: Vector2i = zone.cells[0]
		var outward: Vector2i = zone.get("door_direction", Vector2i(0, -1))
		var inside := Vector3(cell.x * CELL, BASES.zone_y(self, zone), cell.y * CELL)
		_dust_decal(inside, Vector3(2.4, .8, 2.4), atan2(-outward.x, -outward.y), .75)
		var out := inside + Vector3(outward.x, 0, outward.y) * CELL * 1.05
		out.y = _terrain_height(out)
		_dust_decal(out, Vector3(3.2, 1.6, 3.6), atan2(-outward.x, -outward.y), 1.0)

func _dust_decal(at: Vector3, size: Vector3, yaw: float, strength: float) -> void:
	var decal := Decal.new()
	decal.name = "DustDecal"
	decal.size = size
	decal.position = at
	decal.rotation.y = yaw
	decal.texture_albedo = _dust_texture()
	decal.modulate = Color(1, 1, 1, strength)
	decal.albedo_mix = .85
	decal.upper_fade = .2
	decal.lower_fade = .2
	root.add_child(decal)

## A dusty patch with two rows of boot prints, drawn once (procedural, so no
## art file): reddish dust fading to the edges.
static var _dust_tex: ImageTexture
static func _dust_texture() -> ImageTexture:
	if _dust_tex != null: return _dust_tex
	var size := 256
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = .035
	var dust := Color("#9A6A48")
	for y in size:
		for x in size:
			var u := (float(x) / size - .5) * 2.0
			var v := (float(y) / size - .5) * 2.0
			var edge := clampf(1.0 - sqrt(u * u * .8 + v * v), 0.0, 1.0)
			var grain := noise.get_noise_2d(x, y) * .5 + .5
			image.set_pixel(x, y, Color(dust.r, dust.g, dust.b, clampf(edge * (.35 + grain * .5), 0.0, .7)))
	# Scuffed boot prints walking through: soft, faint and a little scattered.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 9:
		for side in [-1, 1]:
			var cx: float = size * .5 + side * 15.0 + rng.randf_range(-6.0, 6.0)
			var cy: float = size * (.1 + i * .095) + side * 9.0
			var tilt := rng.randf_range(-.3, .3)
			for dy in range(-11, 12):
				for dx in range(-6, 7):
					var rx := dx * cos(tilt) - dy * sin(tilt)
					var ry := dx * sin(tilt) + dy * cos(tilt)
					var d := (rx * rx) / 30.0 + (ry * ry) / 121.0
					if d > 1.0 or (ry > 2.0 and ry < 4.5): continue
					var px := int(cx + dx); var py := int(cy + dy)
					if px < 0 or py < 0 or px >= size or py >= size: continue
					var base := image.get_pixel(px, py)
					var strength := (1.0 - d) * .35 * rng.randf_range(.6, 1.0)
					image.set_pixel(px, py, Color(dust.r * .7, dust.g * .62, dust.b * .55, clampf(base.a + strength, 0.0, .55)))
	_dust_tex = ImageTexture.create_from_image(image)
	return _dust_tex

## The light state of a room right now ("on", "dim" or "off").
func room_light_state(key: String) -> String:
	if not grid_power_online(): return "off"
	return str(simulation().room_light_states(MHGame.sol_hour).get(key, "dim"))

## Sets every fill light and fixture to its room's state; fades changes.
func update_room_lights(force := false) -> void:
	if not is_inside_tree(): return
	var online := grid_power_online()
	var states: Dictionary = simulation().room_light_states(MHGame.sol_hour) if online else {}
	if not force and states == _last_light_states and online == _last_lights_online: return
	_last_light_states = states
	_last_lights_online = online
	for node in get_tree().get_nodes_in_group("room_fill"):
		var light := node as OmniLight3D
		var state := str(states.get(str(light.get_meta("room_key", "")), "off"))
		# Only lit rooms get a real light: in this renderer every light redraws
		# what it touches, so dim rooms are just their glowing night strips.
		var energy := float(light.get_meta("full_energy", 1.45)) * (.35 if bool(MHGame.setting("sdfgi")) else 1.0) if state == "on" else 0.0
		light.light_color = FILL_ON if state == "on" else FILL_DIM
		if energy > 0.0: light.visible = true
		var fade := light.create_tween()   # dies with the light if a rebuild removes it
		fade.tween_property(light, "light_energy", energy, .8 if not force else .01)
		if energy <= 0.0: fade.tween_callback(func() -> void: light.visible = false)
	# Each ceiling light's own downlight: full when the room's on, a faint
	# blue night strip when dim.
	for node in get_tree().get_nodes_in_group("room_fixture_light"):
		var spot := node as SpotLight3D
		var state := str(states.get(str(spot.get_meta("room_key", "")), "off"))
		spot.light_color = FILL_ON if state == "on" else FILL_DIM
		var target := float(spot.get_meta("full_energy", 2.4)) if state == "on" else (.12 if state == "dim" else 0.0)
		var ease_in := spot.create_tween()
		ease_in.tween_property(spot, "light_energy", target, .8 if not force else .01)
	for node in get_tree().get_nodes_in_group("room_fixture"):
		var mesh := node as MeshInstance3D
		var material := mesh.material_override as StandardMaterial3D
		if material == null: continue
		var state := str(states.get(str(mesh.get_meta("room_key", "")), "off"))
		material.emission_enabled = state != "off"
		material.albedo_color = Color("#F3E4C6") if state == "on" else (Color("#A9B6CC") if state == "dim" else Color("#293034"))
		material.emission = Color("#FFE7B2") if state == "on" else Color("#5E7FB8")
		material.emission_energy_multiplier = 1.7 if state == "on" else .45

var _last_light_states := {}
var _last_lights_online := false

func _merge_touching_same_type_rooms() -> void:
	# Rooms of the same purpose that share a wall are one continuous volume,
	# whatever their shape: grid rooms merge cell by cell, and a pair involving
	# a free-form room merges into one outline. A 3×3 Living Quarters drawn
	# against an angled Living Quarters becomes one room, one label, no wall.
	var merged_any := true
	while merged_any:
		merged_any = false
		for first_index in range(zones.size()):
			if merged_any: break
			var first: Dictionary = zones[first_index]
			# Corridors don't merge: one drawing is already one corridor, bends and all.
			if not _mergeable_room(first): continue
			for second_index in range(first_index + 1, zones.size()):
				var second: Dictionary = zones[second_index]
				if str(first.kind) != str(second.kind) or not _mergeable_room(second): continue
				if BASES.base_of(first) != BASES.base_of(second) or absf(BASES.zone_y(self, first) - BASES.zone_y(self, second)) > BASES.SAME: continue
				var combined := _merged_room(first, second)
				if combined.is_empty(): continue
				# Undo of the later placement restores the earlier room as it was.
				var restore := first.duplicate(true)
				combined["undo_restore"] = restore
				for step in _history:
					if step.get("zone") == second: step["zone"] = combined
					elif step.get("zone") == first: step["zone"] = restore
				zones[first_index] = combined
				zones.remove_at(second_index)
				merged_any = true
				break

func _is_grid_corridor(zone: Dictionary) -> bool:
	return str(zone.get("kind", "")) == "corridor" and not zone.has("angled_mount") and not zone.has("outline")

## The outline doors are found along: a room's own, or a vehicle bay's
## squares traced as if it were a room (zone_outline leaves bays out).
func _door_outline(zone: Dictionary) -> PackedVector2Array:
	if str(zone.get("kind", "")) == "vehicle_bay" and not zone.has("outline"):
		return zone_outline({"kind": "storage", "cells": zone.get("cells", [])})
	return zone_outline(zone)

## A room or vehicle bay that gets doors to its neighbours like any room.
func _doored_space(zone: Dictionary) -> bool:
	return _mergeable_room(zone) or (str(zone.get("kind", "")) == "vehicle_bay" and not zone.has("angled_mount"))

func _mergeable_room(zone: Dictionary) -> bool:
	return not zone.has("angled_mount") and _is_ordinary_room_kind(str(zone.get("kind", ""))) and _is_habitat_zone(zone)

## The single room two same-kind rooms become, or {} if they do not share a
## wall (or would enclose a courtyard, which one outline cannot describe).
func _merged_room(first: Dictionary, second: Dictionary) -> Dictionary:
	if not first.has("outline") and not second.has("outline"):
		if not _zones_touch(first, second): return {}
		var cells: Array = (first.get("cells", []) as Array).duplicate()
		for cell in second.get("cells", []):
			if cell not in cells: cells.append(cell)
		var grid_room := first.duplicate(true)
		grid_room.erase("undo_restore")
		grid_room["cells"] = cells
		grid_room["cost"] = int(first.cost) + int(second.cost)
		return grid_room
	var first_outline := zone_outline(first)
	var second_outline := zone_outline(second)
	var shared := 0.0
	for index in range(first_outline.size()):
		for interval in _collinear_overlaps(first_outline[index], first_outline[(index + 1) % first_outline.size()], second_outline):
			shared += interval.y - interval.x
	if shared < 1.0: return {}
	var union: Array = Geometry2D.merge_polygons(first_outline, second_outline)
	if union.size() != 1: return {}
	var outline := _clean_outline(union[0])
	if outline.size() < 3: return {}
	return {"kind": first.kind, "cells": _freeform_cells(outline), "outline": outline, "door_direction": first.get("door_direction", Vector2i(0, -1)), "cost": int(first.cost) + int(second.cost)}

## Outline with coordinates rounded to the centimetre, duplicate corners and
## straight-through corners removed, so merged walls run as single edges.
func _clean_outline(points: PackedVector2Array) -> PackedVector2Array:
	var rounded := PackedVector2Array()
	for point in points:
		var snapped := Vector2(snappedf(point.x, .01), snappedf(point.y, .01))
		if rounded.is_empty() or rounded[rounded.size() - 1].distance_to(snapped) > .01: rounded.append(snapped)
	if rounded.size() > 1 and rounded[0].distance_to(rounded[rounded.size() - 1]) < .01: rounded.remove_at(rounded.size() - 1)
	var changed := true
	while changed and rounded.size() > 3:
		changed = false
		for index in range(rounded.size()):
			var before := rounded[posmod(index - 1, rounded.size())]
			var after := rounded[(index + 1) % rounded.size()]
			if absf((rounded[index] - before).cross(after - rounded[index])) < .001:
				rounded.remove_at(index)
				changed = true
				break
	return rounded

func _zones_touch(first: Dictionary, second: Dictionary) -> bool:
	for cell in first.get("cells", []):
		for side in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
			if cell + side in second.get("cells", []):
				return true
	return false

func _zone_surfaces(zone: Dictionary) -> void:
	var cells:Array=zone.cells
	var zone_kind:=str(zone.kind)
	if zone_kind in SITE_MACHINES: return
	var colour:Color=ZONE_TYPES[zone_kind].colour
	var min_x: int=cells[0].x; var max_x: int=cells[0].x; var min_z: int=cells[0].y; var max_z: int=cells[0].y
	for cell in cells:
		min_x=mini(min_x,cell.x); max_x=maxi(max_x,cell.x); min_z=mini(min_z,cell.y); max_z=maxi(max_z,cell.y)
	var size_x:=float(max_x-min_x+1)*CELL
	var size_z:=float(max_z-min_z+1)*CELL
	var centre:=Vector3((float(min_x+max_x)*.5)*CELL,0,(float(min_z+max_z)*.5)*CELL)
	# Corridors use the same complete structural floor and roof as rooms.  Their
	# former presentation-only kit left the deck underside and outside walls bare.
	var show_generated_surface := true
	# A drag rectangle is one continuous interior slab and one continuous roof.
	# For a future irregular paint shape, individual cells remain a safe fallback.
	if _zone_is_rectangle(zone):
		_add_box(centre+Vector3(0,habitat_base_y-.1,0),Vector3(size_x,.2,size_z),colour.darkened(.48),true,"habitat_floor",show_generated_surface)
		_add_box(centre+Vector3(0,habitat_base_y+2.9,0),Vector3(size_x,.15,size_z),MHStyle.STRUCTURAL_WHITE.darkened(.08),true,"habitat_roof",show_generated_surface)
		if zone_kind!="corridor" and zone_kind!="airlock":
			for corner in [Vector2i(min_x,min_z),Vector2i(max_x+1,min_z),Vector2i(max_x+1,max_z+1),Vector2i(min_x,max_z+1)]:
				_add_showcase(SHOWCASE_CORNER,Vector3(corner.x*CELL-CELL*.5,habitat_base_y,corner.y*CELL-CELL*.5))
		if zone_kind=="corridor":
			_add_corridor_understructure(cells)
	else:
		for cell in cells:
			var local_centre:=Vector3(cell.x*CELL,0,cell.y*CELL)
			_add_box(local_centre+Vector3(0,habitat_base_y-.1,0),Vector3(CELL,.2,CELL),colour.darkened(.48),true,"habitat_floor")
			_add_box(local_centre+Vector3(0,habitat_base_y+2.9,0),Vector3(CELL,.15,CELL),MHStyle.STRUCTURAL_WHITE.darkened(.08),true,"habitat_roof")
		if zone_kind=="corridor":
			_add_corridor_understructure(cells)
	_add_zone_lighting(zone)
	_add_zone_roof_accessory(zone)

func _build_freeform_zone(zone: Dictionary) -> void:
	# The floor/roof are deliberately separate from the outline wall kit so a
	# future editor can replace one without touching the other.
	var outline := zone_outline(zone)
	if outline.size() < 3: return
	var colour: Color = ZONE_TYPES[str(zone.get("kind", "living"))].colour
	_add_freeform_slab(outline, habitat_base_y - .1, .2, colour.darkened(.48), "habitat_floor")
	_add_freeform_slab(outline, habitat_base_y + 2.9, .15, MHStyle.STRUCTURAL_WHITE.darkened(.08), "habitat_roof")
	_add_freeform_plan_polygon(outline, colour, str(zone.get("kind", "room")))

func _angled_mount_basis(mount: Dictionary) -> Basis:
	var tangent: Vector2 = mount.get("tangent", Vector2.RIGHT)
	var outward: Vector2 = mount.get("outward", Vector2.UP)
	var tangent_3d := Vector3(tangent.x, 0, tangent.y).normalized()
	var basis := Basis(tangent_3d, Vector3.UP, tangent_3d.cross(Vector3.UP))
	var outward_3d := Vector3(outward.x, 0, outward.y).normalized()
	if (-basis.z).dot(outward_3d) < 0.0:
		tangent_3d = -tangent_3d
		basis = Basis(tangent_3d, Vector3.UP, tangent_3d.cross(Vector3.UP))
	return basis

func _build_angled_outline_connector(zone: Dictionary) -> void:
	var mount: Dictionary = zone.get("angled_mount", {})
	var position: Vector2 = mount.get("position", Vector2.ZERO)
	var outward: Vector2 = mount.get("outward", Vector2.UP)
	var tangent: Vector2 = mount.get("tangent", Vector2.RIGHT)
	var basis := _angled_mount_basis(mount)
	var length := float(mount.get("length", CELL))
	var centre_2d := position + outward * length * .5
	var centre := Vector3(centre_2d.x, habitat_base_y, centre_2d.y)
	var zone_kind := str(zone.get("kind", "corridor"))
	var colour: Color = ZONE_TYPES[zone_kind].colour
	_add_rotated_box(centre + Vector3.UP * -.1, Vector3(CELL, .2, length), basis, colour.darkened(.48), true, "habitat_floor")
	_add_rotated_box(centre + Vector3.UP * 2.9, Vector3(CELL, .15, length), basis, MHStyle.STRUCTURAL_WHITE.darkened(.08), true, "habitat_roof")
	# The two long sides use the same detailed wall kit as rooms; the two ends
	# stay open so the host-wall hatch and outer/corridor end own the thresholds.
	var travel: Vector3 = Vector3(outward.x, 0, outward.y).normalized()
	var side_basis: Basis = Basis(travel, Vector3.UP, travel.cross(Vector3.UP))
	for raw_sign_value in [-1.0, 1.0]:
		var sign_value: float = float(raw_sign_value)
		var side_position: Vector3 = centre + Vector3(tangent.x, 0, tangent.y) * (CELL * .5 * sign_value)
		# Panel bays of about 3 m, like room walls, rather than one stretched panel.
		var bay_count := maxi(1, roundi(length / CELL))
		for bay_index in range(bay_count):
			var bay_centre := side_position + travel * (length * ((float(bay_index) + .5) / float(bay_count) - .5))
			_add_showcase_basis(SHOWCASE_WALL, Vector3(bay_centre.x, habitat_base_y, bay_centre.z), side_basis, Vector3(length / float(bay_count) / CELL, 1.0, 1.0))
		_add_rotated_box(side_position - Vector3(tangent.x, 0, tangent.y) * (.035 * sign_value) + Vector3.UP * (ROOM_HEIGHT * .5), Vector3(length, ROOM_HEIGHT, .16), side_basis, MHStyle.STRUCTURAL_WHITE, true, "habitat_wall")
	if zone_kind == "airlock":
		# The host-room hatch faces back into the room; the exterior hatch faces
		# Mars. Reusing the exterior basis for both made the inner frame appear as
		# a detached, outward-facing panel.
		var inner_basis: Basis = basis.rotated(Vector3.UP, PI)
		# Give the inner frame a tiny overlap into the 3 m wall opening. This hides
		# the hairline light seam without closing the doorway itself.
		var inner := _add_angled_door(Vector3(position.x, habitat_base_y, position.y), inner_basis, "INNER", false, 2.84)
		var outer_position := position + outward * length
		var outer := _add_angled_door(Vector3(outer_position.x, habitat_base_y, outer_position.y), basis, "OUTER", true)
		inner.set_partner(outer)
		outer.set_partner(inner)
	else:
		# The imported corridor bay includes its own shell and clashes with the
		# angled side panels. The generated shell above is clean and modular.
		# A far end that lands on another room's wall stays open into that room.
		if _angled_far_end_target(mount).is_empty():
			var end_position := position + outward * length
			_add_showcase_basis(SHOWCASE_WALL, Vector3(end_position.x, habitat_base_y, end_position.y), basis, Vector3.ONE)
			_add_rotated_box(Vector3(end_position.x, habitat_base_y + ROOM_HEIGHT * .5, end_position.y) - Vector3(outward.x * .035, 0, outward.y * .035), Vector3(CELL, ROOM_HEIGHT, .16), basis, MHStyle.STRUCTURAL_WHITE, true, "habitat_wall")
		# Ceiling strips along the run, like grid corridors (one per ~6 m).
		var light_count := maxi(1, roundi(length / 6.0))
		for light_index in range(light_count):
			var at := position + outward * (length * (float(light_index) + .5) / float(light_count))
			_add_powered_fixture(Vector3(at.x, habitat_base_y + 2.81, at.y), zone_kind, basis)
	_add_outline_connector_plan(centre_2d, basis, plan_colour(zone_kind), zone_kind, length)

func _add_angled_door(position: Vector3, basis: Basis, door_name: String, show_surround: bool, shutter_width := 2.64) -> AirlockDoor:
	if show_surround: _add_showcase_basis(SHOWCASE_AIRLOCK, position, basis, Vector3.ONE)
	var door := AIRLOCK_DOOR.new()
	door.transform = Transform3D(basis, position)
	root.add_child(door)
	door.setup(door_name, not show_surround, shutter_width)
	_add_door_plan_marker(door, door_name, shutter_width - .2)
	return door

func _add_outline_connector_plan(centre: Vector2, basis: Basis, colour: Color, zone_kind: String, length := CELL) -> void:
	var tile := MeshInstance3D.new()
	var mesh := BoxMesh.new(); mesh.size = Vector3(CELL - .08, .035, length - .08); tile.mesh = mesh
	var material := StandardMaterial3D.new(); material.albedo_color = colour.darkened(PLAN_TILE_SHADE); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tile.material_override = material
	tile.transform = Transform3D(basis, Vector3(centre.x, habitat_base_y + .12, centre.y))
	tile.add_to_group("habitat_plan")
	tile.set_meta("zone_kind", zone_kind)
	root.add_child(tile)

func _build_outline_walls(zone: Dictionary) -> void:
	var outline := zone_outline(zone)
	if outline.size() < 3: return
	var zone_index := zones.find(zone)
	# Doorways, plus stretches another structure already walls: a grid zone
	# owns any cell face it shares, and of two free-form rooms sharing a wall
	# the earlier one builds it. Both leave a gap in this room's own wall kit.
	var doorways := _outline_wall_doorways(zone)
	var gaps := doorways + _outline_wall_owned_elsewhere(zone_index, outline)
	var passages: Array = doorways.duplicate()
	for gap in gaps:
		if bool(gap.get("open", false)): passages.append(gap)
	var support_points: Dictionary = {}
	for index in range(outline.size()):
		var start := outline[index]
		var finish := outline[(index + 1) % outline.size()]
		var edge := finish - start
		var length := edge.length()
		if length < .01: continue
		var tangent := edge / length
		# Decide outward by testing which side is inside the room. Winding order
		# is unreliable here (it put every exterior light inside the room).
		var outward := _outline_outward_at(outline, start + edge * .5, tangent)
		if outward == Vector2.ZERO: outward = Vector2(tangent.y, -tangent.x)
		var along := Vector3(tangent.x, 0, tangent.y)
		# Local X runs along the edge, local Y up, and local -Z faces Mars,
		# whichever direction the room was drawn in.
		var x_axis := along if (-along.cross(Vector3.UP)).dot(Vector3(outward.x, 0, outward.y)) > 0.0 else -along
		var basis := Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP))
		for piece in _outline_wall_pieces(length, gaps, index):
			var piece_start: float = float(piece.get("start", 0.0))
			var piece_end: float = float(piece.get("end", 0.0))
			var piece_length: float = piece_end - piece_start
			if piece_length < .01: continue
			var bay_count := maxi(1, ceili(piece_length / CELL - .01))
			var bay_length := piece_length / float(bay_count)
			for bay_index in range(bay_count):
				var centre_2d := start + tangent * (piece_start + (float(bay_index) + .5) * bay_length)
				var wall_centre := Vector3(centre_2d.x, habitat_base_y + ROOM_HEIGHT * .5, centre_2d.y)
				var faces_mars := not _is_habitat_zone(_zone_at_point(centre_2d + outward * .4))
				if faces_mars and _hull_bay_can_glaze(str(zone.kind)) and _register_hull_bay(centre_2d, tangent, outward, bay_length, str(zone.kind)):
					_add_outline_safety_light(Vector3(centre_2d.x, 0, centre_2d.y), outward, basis)
					continue
				# The wall GLB is 3 m wide on its local X axis. Scaling only X
				# preserves panel height, thickness and the imported details.
				_add_showcase_basis(SHOWCASE_WALL, Vector3(centre_2d.x, habitat_base_y, centre_2d.y), basis, Vector3(bay_length / CELL, 1.0, 1.0))
				# Match the grid kit exactly: the backing is 0.16 m thick and sits 0.035 m
				# inside the detailed panel. It may overlap ordinary bay joins, but never a
				# doorway edge: that leaves the full 3 m opening free of hidden collision.
				var overlap_before := .0 if bay_index == 0 and piece_start > .01 else .07
				var overlap_after := .0 if bay_index == bay_count - 1 and piece_end < length - .01 else .07
				var backing_centre := wall_centre + along * ((overlap_after - overlap_before) * .5) - Vector3(outward.x * .035, 0, outward.y * .035)
				_add_rotated_box(backing_centre, Vector3(bay_length + overlap_before + overlap_after, ROOM_HEIGHT, .16), basis, MHStyle.STRUCTURAL_WHITE, true, "habitat_wall")
				# Outdoor flood lights only on bays that actually face Mars.
				if faces_mars:
					_add_outline_safety_light(Vector3(centre_2d.x, 0, centre_2d.y), outward, basis)
		var vertex_key := Vector2i(roundi(start.x * 100.0), roundi(start.y * 100.0))
		support_points[vertex_key] = start
		var support_steps := maxi(1, ceili(length / 6.0))
		for step in range(1, support_steps):
			var support_point := start + tangent * (length * float(step) / float(support_steps))
			support_points[Vector2i(roundi(support_point.x * 100.0), roundi(support_point.y * 100.0))] = support_point
	for index in range(outline.size()):
		# A corner post where a doorway meets the corner would stand in the
		# opening as a walk-through visual, so leave it out there.
		if not _passage_touches_vertex(outline, index, passages):
			_add_showcase(SHOWCASE_CORNER, Vector3(outline[index].x, habitat_base_y, outline[index].y))
	for point in support_points.values():
		var support_position := Vector3(point.x, 0, point.y)
		var ground := _terrain_height(support_position)
		if habitat_base_y - ground > .42: _add_support(support_position, ground)

func _passage_touches_vertex(outline: PackedVector2Array, vertex: int, passages: Array) -> bool:
	var previous := posmod(vertex - 1, outline.size())
	var previous_length := outline[previous].distance_to(outline[vertex])
	for passage in passages:
		var edge := int(passage.get("edge_index", -1))
		if edge == vertex and float(passage.get("opening_start", 1.0)) < .05: return true
		if edge == previous and float(passage.get("opening_end", 0.0)) > previous_length - .05: return true
	return false

## Stretches of a free-form room's outline that something else walls, as
## {edge_index, opening_start, opening_end} gaps in this room's own wall kit.
func _outline_wall_owned_elsewhere(zone_index: int, outline: PackedVector2Array) -> Array:
	var gaps: Array = []
	for index in range(outline.size()):
		var start := outline[index]
		var finish := outline[(index + 1) % outline.size()]
		var length := start.distance_to(finish)
		if length < .01: continue
		var tangent := (finish - start) / length
		# Grid zones own every 3 m cell face they share with this wall.
		var axis_aligned := absf(tangent.x) < .001 or absf(tangent.y) < .001
		var line := start.x if absf(tangent.x) < .001 else start.y
		if axis_aligned and _is_cell_face_line(line) and _is_cell_face_line(start.x if absf(tangent.y) < .001 else start.y):
			var outward := _outline_outward_at(outline, start + tangent * minf(HALF_CELL, length * .5), tangent)
			for chunk in range(roundi(length / CELL)):
				var middle := start + tangent * ((float(chunk) + .5) * CELL)
				var outside := middle + outward * HALF_CELL
				var grid_cell := Vector2i(roundi(outside.x / CELL), roundi(outside.y / CELL))
				if _is_habitat_zone(_zone_at(grid_cell)):
					# "open" when the grid side leaves a passage (corridor end, airlock
					# inner hatch or interior door) rather than a wall.
					var toward_room := Vector2i(roundi(-outward.x), roundi(-outward.y))
					gaps.append({"edge_index": index, "opening_start": float(chunk) * CELL, "opening_end": float(chunk + 1) * CELL, "open": not _should_build_wall(grid_cell, toward_room)})
		# Of two free-form rooms sharing a wall, the earlier one builds it.
		for other_index in range(zone_index):
			var other: Dictionary = zones[other_index]
			if not other.has("outline"): continue
			for interval in _collinear_overlaps(start, finish, zone_outline(other)):
				gaps.append({"edge_index": index, "opening_start": interval.x, "opening_end": interval.y})
	return gaps

## Distances along start→finish that lie on a collinear edge of `outline`.
func _collinear_overlaps(start: Vector2, finish: Vector2, outline: PackedVector2Array) -> Array:
	var out: Array = []
	var length := start.distance_to(finish)
	if length < .01: return out
	var tangent := (finish - start) / length
	for index in range(outline.size()):
		var a := outline[index]
		var b := outline[(index + 1) % outline.size()]
		if absf(tangent.cross(b - a)) > .01 * a.distance_to(b) + .001: continue
		if absf(tangent.cross(a - start)) > .02: continue
		var from := clampf(minf((a - start).dot(tangent), (b - start).dot(tangent)), 0.0, length)
		var to := clampf(maxf((a - start).dot(tangent), (b - start).dot(tangent)), 0.0, length)
		if to - from > .05: out.append(Vector2(from, to))
	return out

func _outline_airlock_doorways(outline_zone: Dictionary) -> Array:
	var doorways: Array = []
	var outline_zone_index := zones.find(outline_zone)
	for structure in zones:
		if str(structure.get("kind", "")) != "airlock": continue
		if structure.has("angled_mount"): continue
		var cells: Array = structure.get("cells", [])
		if cells.is_empty(): continue
		var outside := _airlock_side(structure)
		var inner := _airlock_end(cells, outside, false)
		var attachment := _outline_attachment_for_face(inner, -outside)
		if bool(attachment.get("valid", false)) and int(attachment.get("zone_index", -1)) == outline_zone_index:
			doorways.append(attachment)
	return doorways

func _outline_wall_doorways(outline_zone: Dictionary) -> Array:
	var doorways := _outline_airlock_doorways(outline_zone)
	var outline_zone_index := zones.find(outline_zone)
	for connector in zones:
		if not connector.has("angled_mount"): continue
		var mount: Dictionary = connector.get("angled_mount", {})
		if int(mount.get("host_zone", -1)) != outline_zone_index: continue
		doorways.append({"edge_index": int(mount.get("edge_index", -1)), "opening_start": float(mount.get("opening_start", 0.0)), "opening_end": float(mount.get("opening_end", 0.0))})
	# Angled corridors whose far end arrives on one of this room's walls.
	for connector in zones:
		if not connector.has("angled_mount") or str(connector.get("kind", "")) != "corridor": continue
		var target := _angled_far_end_target(connector.get("angled_mount", {}))
		if int(target.get("zone_index", -1)) == outline_zone_index: doorways.append(target)
	var outline := zone_outline(outline_zone)
	for door_data in interior_doors:
		if door_data.has("wall_a"):
			for edge_index in range(outline.size()):
				for interval in _collinear_overlaps(outline[edge_index], outline[(edge_index + 1) % outline.size()], PackedVector2Array([door_data.wall_a, door_data.wall_b])):
					doorways.append({"edge_index": edge_index, "opening_start": interval.x, "opening_end": interval.y})
			continue
		if not door_data.has("outline_grid_cell"): continue
		var grid_cell: Vector2i = door_data.get("outline_grid_cell", Vector2i.ZERO)
		var grid_side: Vector2i = door_data.get("outline_grid_side", Vector2i.ZERO)
		var attachment := _outline_attachment_for_face(grid_cell, grid_side)
		if bool(attachment.get("valid", false)) and int(attachment.get("zone_index", -1)) == outline_zone_index:
			doorways.append(attachment)
	return doorways

func _prune_angled_outline_connectors() -> void:
	for index in range(zones.size() - 1, -1, -1):
		var zone: Dictionary = zones[index]
		if not zone.has("angled_mount"): continue
		# Find the host wall by position every rebuild. Stored indices go stale
		# as soon as an earlier zone is removed.
		var mount := _resolve_angled_host(zone.get("angled_mount", {}))
		if mount.is_empty():
			zones.remove_at(index)
			continue
		zone["angled_mount"] = mount
		var host_index := int(mount.host_zone)
		var edge_index := int(mount.edge_index)
		var outline := zone_outline(zones[host_index])
		var start: Vector2 = outline[edge_index]
		var finish: Vector2 = outline[(edge_index + 1) % outline.size()]
		var edge_length := start.distance_to(finish)
		var opening_start := float(mount.get("opening_start", 0.0))
		var opening_end := float(mount.get("opening_end", 0.0))
		if opening_start < ANGLED_CORNER_CLEARANCE or opening_end > edge_length - ANGLED_CORNER_CLEARANCE:
			zones.remove_at(index)
			continue
		var correct := _outline_outward_at(outline, mount.get("position", Vector2.ZERO), mount.get("tangent", Vector2.RIGHT))
		if correct == Vector2.ZERO:
			zones.remove_at(index)
		elif correct.dot(mount.get("outward", correct)) < 0.0:
			mount["outward"] = correct
			zone["angled_mount"] = mount
			zones[index] = zone

func _outline_wall_pieces(edge_length: float, doorways: Array, edge_index: int) -> Array:
	var openings: Array = []
	for doorway in doorways:
		if int(doorway.get("edge_index", -1)) == edge_index:
			openings.append(doorway)
	openings.sort_custom(func(first: Dictionary, second: Dictionary) -> bool: return float(first.get("opening_start", 0.0)) < float(second.get("opening_start", 0.0)))
	var pieces: Array = []
	var cursor := 0.0
	for opening in openings:
		var opening_start := clampf(float(opening.get("opening_start", 0.0)), 0.0, edge_length)
		var opening_end := clampf(float(opening.get("opening_end", 0.0)), 0.0, edge_length)
		if opening_start > cursor + .01: pieces.append({"start": cursor, "end": opening_start})
		cursor = maxf(cursor, opening_end)
	if cursor < edge_length - .01: pieces.append({"start": cursor, "end": edge_length})
	return pieces

func _add_rotated_box(position: Vector3, size: Vector3, basis: Basis, colour: Color, solid: bool, group := "") -> void:
	var body := StaticBody3D.new()
	body.transform = Transform3D(basis, position)
	body.collision_layer = 1
	body.collision_mask = 1
	if not group.is_empty(): body.add_to_group(group)
	root.add_child(body)
	var visual := MeshInstance3D.new(); var mesh := BoxMesh.new(); mesh.size = size; visual.mesh = mesh
	var material := StandardMaterial3D.new(); material.albedo_color = colour; material.roughness = .70; visual.material_override = material
	body.add_child(visual)
	if solid:
		var collision := CollisionShape3D.new(); var shape := BoxShape3D.new(); shape.size = size; collision.shape = shape; body.add_child(collision)

func _add_outline_safety_light(wall_centre: Vector3, outward: Vector2, basis: Basis) -> void:
	var fixture := Node3D.new()
	fixture.name = "OutlineExteriorSafetyLight"
	# wall_centre is on the wall line itself; match the grid lamp offset from its face.
	fixture.transform = Transform3D(basis, wall_centre + Vector3(outward.x * .06, habitat_base_y + 2.36, outward.y * .06))
	root.add_child(fixture)
	var lens := MeshInstance3D.new(); var lens_mesh := BoxMesh.new(); lens_mesh.size = Vector3(.50, .16, .07); lens.mesh = lens_mesh
	var lens_material := StandardMaterial3D.new(); lens_material.albedo_color = Color("#F6E6B9"); lens_material.emission_enabled = true; lens_material.emission = Color("#FFE7AC"); lens_material.emission_energy_multiplier = 2.0; lens.material_override = lens_material
	lens.add_to_group("build_hidden_light_fixture"); lens.add_to_group("grid_powered_light"); lens.set_meta("grid_emission_on", Color("#FFE7AC")); lens.set_meta("grid_emission_off", Color("#293034")); fixture.add_child(lens)
	var flood := OmniLight3D.new(); flood.light_color = Color("#FFE2A1"); flood.light_energy = 2.2; flood.omni_range = 5.4; flood.shadow_enabled = false
	flood.add_to_group("grid_powered_light"); flood.set_meta("grid_light_energy", 2.2); fixture.add_child(flood)

# Verifies the same transform used by both the kit and its rotated backing.
# Run with `godot --headless --path . --script res://tests/outline_wall_layout_test.gd`.
func run_outline_wall_layout_self_test() -> bool:
	var angles: PackedFloat32Array = PackedFloat32Array([0.0, 30.0, 45.0, 60.0, 90.0, 120.0, 135.0, 180.0, 225.0, 270.0, 315.0])
	var passed := true
	for degrees in angles:
		var edge_angle: float = deg_to_rad(degrees)
		var tangent_2d := Vector2(cos(edge_angle), sin(edge_angle))
		var tangent := Vector3(tangent_2d.x, 0, tangent_2d.y)
		var wall_basis := Basis(tangent, Vector3.UP, tangent.cross(Vector3.UP))
		var transformed_x := (wall_basis * Vector3.RIGHT).normalized()
		var transformed_negative_z := (wall_basis * Vector3.FORWARD).normalized()
		# _add_rotated_box uses this exact same basis; its long dimension is local X.
		var backing_long_axis := (wall_basis * Vector3.RIGHT).normalized()
		var x_matches_edge := transformed_x.is_equal_approx(tangent)
		var negative_z_perpendicular := absf(transformed_negative_z.dot(tangent)) < .0001
		var backing_matches_edge := backing_long_axis.is_equal_approx(tangent)
		var angle_passed := x_matches_edge and negative_z_perpendicular and backing_matches_edge
		passed = passed and angle_passed
		print("outline wall transform · %3d° | local X=%s edge=%s backing X=%s | %s" % [roundi(degrees), transformed_x, tangent, backing_long_axis, "PASS" if angle_passed else "FAIL"])
	if not passed:
		push_error("outline wall transform self-test FAILED")
		assert(false, "Free-form wall transform must keep local X and the backing long axis along the edge")
	print("outline wall transform self-test: PASS")
	return true

func _toggle_backing_debug_visibility() -> void:
	_debug_backings_visible = not _debug_backings_visible
	for backing in get_tree().get_nodes_in_group("habitat_wall"):
		_set_visual_children(backing, _debug_backings_visible)
	_flash_notice("info", "Wall backing debug", "Backing boxes %s · Ctrl+F9 toggles them." % ["visible" if _debug_backings_visible else "hidden"])

func _add_showcase_basis(scene: PackedScene, position: Vector3, basis: Basis, model_scale: Vector3) -> Node3D:
	var asset := scene.instantiate() as Node3D
	# Scale the model along its own axes (stretch along the wall). Basis.scaled()
	# scales along world axes instead, which skews any panel not facing N/S/E/W.
	asset.transform = Transform3D(Basis(basis.x * model_scale.x, basis.y * model_scale.y, basis.z * model_scale.z), position)
	asset.add_to_group("habitat_showcase_visual")
	MHGame.apply_kit_materials(asset)
	root.add_child(asset)
	return asset

func _add_freeform_slab(outline: PackedVector2Array, y: float, thickness: float, colour: Color, group: String) -> void:
	var triangles := Geometry2D.triangulate_polygon(outline)
	if triangles.is_empty(): return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var top_y := y + thickness * .5
	var bottom_y := y - thickness * .5
	for index in range(0, triangles.size(), 3):
		var a := Vector3(outline[triangles[index]].x, top_y, outline[triangles[index]].y)
		var b := Vector3(outline[triangles[index + 1]].x, top_y, outline[triangles[index + 1]].y)
		var c := Vector3(outline[triangles[index + 2]].x, top_y, outline[triangles[index + 2]].y)
		var below_a := Vector3(a.x, bottom_y, a.z); var below_b := Vector3(b.x, bottom_y, b.z); var below_c := Vector3(c.x, bottom_y, c.z)
		surface.add_vertex(a); surface.add_vertex(b); surface.add_vertex(c); surface.add_vertex(below_c); surface.add_vertex(below_b); surface.add_vertex(below_a)
		faces.append_array([a, b, c, below_c, below_b, below_a])
	for index in range(outline.size()):
		var next := (index + 1) % outline.size()
		var top_a := Vector3(outline[index].x, top_y, outline[index].y); var top_b := Vector3(outline[next].x, top_y, outline[next].y)
		var bottom_a := Vector3(top_a.x, bottom_y, top_a.z); var bottom_b := Vector3(top_b.x, bottom_y, top_b.z)
		surface.add_vertex(top_a); surface.add_vertex(bottom_a); surface.add_vertex(bottom_b); surface.add_vertex(top_a); surface.add_vertex(bottom_b); surface.add_vertex(top_b)
		faces.append_array([top_a, bottom_a, bottom_b, top_a, bottom_b, top_b])
	var mesh := surface.commit()
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 1; body.add_to_group(group); root.add_child(body)
	var visual := MeshInstance3D.new(); visual.mesh = mesh
	var material: StandardMaterial3D
	match group:
		"habitat_floor": material = _deck_material(colour).duplicate()
		"habitat_roof": material = _ceiling_material().duplicate()
		_: material = StandardMaterial3D.new(); material.albedo_color = colour; material.roughness = .70
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	visual.material_override = material; body.add_child(visual)
	var collision := CollisionShape3D.new(); var shape := ConcavePolygonShape3D.new(); shape.set_faces(faces); collision.shape = shape; body.add_child(collision)

func _add_freeform_plan_polygon(outline: PackedVector2Array, colour: Color, zone_kind: String) -> void:
	var triangles := Geometry2D.triangulate_polygon(outline)
	if triangles.is_empty(): return
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new(); material.albedo_color = colour.darkened(PLAN_TILE_SHADE); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for index in triangles: mesh.surface_add_vertex(Vector3(outline[index].x, habitat_base_y + .025, outline[index].y))
	mesh.surface_end()
	var visual := MeshInstance3D.new(); visual.mesh = mesh; visual.name = zone_kind + "PlanPolygon"; visual.add_to_group("habitat_plan"); visual.visible = build_mode; visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(visual)

# Roof fittings give each room family a readable silhouette without becoming a
# second construction system. They are separate children of the generated
# shell and carry explicit metadata: when upper-storey construction arrives it
# can simply omit or remove these nodes rather than editing model geometry.
func _add_zone_roof_accessory(zone: Dictionary) -> void:
	var zone_kind := str(zone.get("kind", ""))
	if not ROOF_ACCESSORY_SCENES.has(zone_kind) or _zone_has_upper_storey(zone):
		return
	var cells: Array = _fitout_cells(zone)
	if cells.is_empty():
		return
	# Tiny single-cell spaces retain a clean roof. Larger connected rooms get a
	# small number of evenly spaced fittings, each snapped to a real roof cell.
	# Using the old average position could put a fitting over the missing square
	# in an L-shaped room.
	if cells.size() < 2:
		return
	var fitting_count := clampi(ceili(float(cells.size()) / 6.0), 1, 3)
	var used_indices: Dictionary = {}
	for fitting_index in range(fitting_count):
		var cell_index := clampi(roundi((float(fitting_index) + .5) * float(cells.size()) / float(fitting_count) - .5), 0, cells.size() - 1)
		while used_indices.has(cell_index) and cell_index < cells.size() - 1:
			cell_index += 1
		used_indices[cell_index] = true
		var roof_cell: Vector2i = cells[cell_index]
		var accessory := Node3D.new()
		accessory.name = "RemovableRoofAccessory_%s_%d" % [zone_kind, fitting_index + 1]
		accessory.position = Vector3(roof_cell.x * CELL, habitat_base_y + 2.98, roof_cell.y * CELL)
		accessory.set_meta("mh_roof_accessory", true)
		accessory.set_meta("remove_before_upper_storey", true)
		accessory.set_meta("zone_kind", zone_kind)
		root.add_child(accessory)
		var model: Node3D = (ROOF_ACCESSORY_SCENES[zone_kind] as PackedScene).instantiate()
		model.name = "%sRoofFitting" % zone_kind.capitalize()
		MHPalette.apply(model)   # house materials (docs/house-style.md)
		accessory.add_child(model)
		_seat_roof_accessory_on_roof(model)

func _seat_roof_accessory_on_roof(model: Node3D) -> void:
	# Blender assets do not all share the same origin. Find the lowest visible
	# point and place it on the roof, instead of assuming the origin is the base.
	var lowest := INF
	for raw_mesh in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := raw_mesh as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var bounds := mesh_instance.mesh.get_aabb()
		for x in [bounds.position.x, bounds.end.x]:
			for y in [bounds.position.y, bounds.end.y]:
				for z in [bounds.position.z, bounds.end.z]:
					var point := model.to_local(mesh_instance.to_global(Vector3(x, y, z)))
					lowest = minf(lowest, point.y)
	if lowest != INF:
		model.position.y -= lowest - .01

func _zone_has_upper_storey(zone: Dictionary) -> bool:
	# Storeys are not buildable yet, but persisting this rule now makes roof
	# accessories forward-compatible. Any future zone one storey above an
	# overlapping footprint owns the roof and suppresses the removable fitting.
	var storey := int(zone.get("storey", 0))
	for other in zones:
		if other == zone or int(other.get("storey", 0)) <= storey:
			continue
		for cell in zone.get("cells", []):
			if cell in other.get("cells", []):
				return true
	return false

func _add_corridor_understructure(cells: Array) -> void:
	# A continuous dark service pan beneath the corridor makes the raised deck
	# read as a supported pressurised passage even on the flat landing pad.
	for cell in cells:
		var centre := Vector3(cell.x * CELL, habitat_base_y - .22, cell.y * CELL)
		_add_box(centre, Vector3(CELL - .14, .24, CELL - .14), MHStyle.SEAL_DARK, true, "corridor_understructure")

func _add_zone_lighting(zone: Dictionary) -> void:
	# Fixed ceiling strips are ordinary grid-powered consumers. Equipment placed
	# later can use the same group/meta contract and will switch with this bus.
	var zone_kind := str(zone.kind)
	if zone_kind == "solar":
		return
	var cells: Array = _fitout_cells(zone)
	# A small or narrow free-form room may have no cell well clear of its walls;
	# light it from the middle of its floor instead.
	if cells.is_empty() and zone.has("outline"):
		var middle := _outline_centroid(zone_outline(zone))
		if Geometry2D.is_point_in_polygon(middle, zone_outline(zone)):
			_add_powered_fixture(Vector3(middle.x, habitat_base_y + 2.81, middle.y), zone_kind)
		return
	for index in range(0, cells.size(), 2):
		var cell: Vector2i = cells[index]
		# The fixture housing is recessed into the roof slab rather than hovering
		# below it as a free-floating light strip.
		_add_powered_fixture(Vector3(cell.x * CELL, habitat_base_y + 2.81, cell.y * CELL), zone_kind)

## Cells whose centres sit well inside a zone, for ceiling lights and roof
## fittings. A free-form diagonal can pass straight through a cell centre.
func _fitout_cells(zone: Dictionary) -> Array:
	var cells: Array = zone.get("cells", [])
	if not zone.has("outline"): return cells
	var outline := zone_outline(zone)
	var clear_cells: Array = []
	for cell in cells:
		var centre := Vector2(cell.x * CELL, cell.y * CELL)
		if not Geometry2D.is_point_in_polygon(centre, outline): continue
		var clear := true
		for index in range(outline.size()):
			if centre.distance_to(Geometry2D.get_closest_point_to_segment(centre, outline[index], outline[(index + 1) % outline.size()])) < 1.0:
				clear = false
				break
		if clear: clear_cells.append(cell)
	return clear_cells

func _outline_centroid(outline: PackedVector2Array) -> Vector2:
	var middle := Vector2.ZERO
	for point in outline: middle += point
	return middle / maxf(1.0, float(outline.size()))

func _add_powered_fixture(position: Vector3, zone_kind: String, basis := Basis.IDENTITY) -> void:
	var fixture := Node3D.new()
	fixture.name = "CeilingLight"
	fixture.transform = Transform3D(basis, position)
	root.add_child(fixture)
	var housing := MeshInstance3D.new()
	var housing_mesh := BoxMesh.new()
	housing_mesh.size = Vector3(1.08, .14, .38)
	housing.mesh = housing_mesh
	var housing_material := StandardMaterial3D.new()
	housing_material.albedo_color = MHStyle.SEAL_DARK.lightened(.08)
	housing_material.metallic = .45
	housing_material.roughness = .42
	housing.material_override = housing_material
	fixture.add_child(housing)
	var diffuser := MeshInstance3D.new()
	var diffuser_mesh := BoxMesh.new()
	diffuser_mesh.size = Vector3(.84, .035, .18)
	diffuser.mesh = diffuser_mesh
	diffuser.position.y = -.08
	var diffuser_material := StandardMaterial3D.new()
	diffuser_material.albedo_color = Color("#F3E4C6")
	diffuser_material.emission_enabled = true
	diffuser_material.emission = Color("#FFE7B2")
	diffuser_material.emission_energy_multiplier = 1.7
	diffuser.material_override = diffuser_material
	# Lit by its room's state (update_room_lights).
	diffuser.add_to_group("room_fixture")
	diffuser.set_meta("room_key", _room_key_at(Vector2(position.x, position.z)))
	fixture.add_child(diffuser)
	# Its own downlight: a pool of warm light under every fixture.
	var spot := SpotLight3D.new()
	spot.name = "FixtureLight"
	spot.position = Vector3(0, -.12, 0)
	spot.rotation.x = -PI * .5
	spot.spot_range = ROOM_HEIGHT + 1.6
	spot.spot_angle = 64.0
	spot.spot_angle_attenuation = .7
	spot.spot_attenuation = .9
	spot.light_energy = 0.0
	spot.light_color = FILL_ON
	spot.shadow_enabled = false
	spot.shadow_bias = .04
	spot.light_specular = .35
	spot.set_meta("full_energy", 4.0 if zone_kind == "hydroponics" else 3.2)
	spot.set_meta("room_key", _room_key_at(Vector2(position.x, position.z)))
	spot.add_to_group("room_fixture_light")
	fixture.add_child(spot)

func _cell_walls(cell: Vector2i,zone: Dictionary) -> void:
	var zone_kind:=str(zone.kind); var colour:Color=ZONE_TYPES[zone_kind].colour; var centre:=Vector3(cell.x*CELL,0,cell.y*CELL)
	_add_plan_tile(centre,plan_colour(zone_kind),zone_kind)
	for side in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
		# Shared walls between two habitat spaces get no outdoor flood light.
		if _should_build_wall(cell,side): _add_exterior_wall(centre,side,zone_kind,zone,not _is_habitat_zone(_zone_across(cell,side)))

## The habitat on the far side of a grid cell face: the grid zone in the next
## cell, or a free-form room whose straight wall runs along that whole face.
## Every grid wall, corridor end and bay door decision goes through this, so
## angled rooms connect exactly like grid rooms do.
func _zone_across(cell: Vector2i, side: Vector2i) -> Dictionary:
	var grid_zone := _zone_at(cell + side)
	if not grid_zone.is_empty(): return grid_zone
	var attachment := _outline_attachment_for_face(cell, side)
	if bool(attachment.get("valid", false)): return zones[int(attachment.zone_index)]
	return {}

func _should_build_wall(cell: Vector2i,side: Vector2i) -> bool:
	# The airlock owns its inner threshold. This must win regardless of whether
	# the attached room, corridor or the airlock itself was placed first.
	if _is_airlock_inner_doorway(cell,side): return false
	# This also covers a grid room's deliberate doorway into a free-form room.
	if _has_interior_door(cell, side): return false
	# A corridor is a sealed tube until an end reaches another habitat space.
	# When that happens, remove the wall on both sides of that one end only;
	# every other face of it stays solid.
	if _corridor_end_connects(cell, side): return false
	var current_zone := _zone_at(cell)
	var neighbour_zone := _zone_across(cell, side)
	if not _is_habitat_zone(neighbour_zone):
		return true
	# A corridor's cells join only along its path, so two legs side by side keep their wall.
	if current_zone == neighbour_zone and not _corridor_cells_join(current_zone, cell, cell + side):
		return _is_canonical_shared_edge(cell, side)
	# A free-form room never builds wall bays along a face that a grid zone
	# owns, so the grid side always draws this shared wall.
	if neighbour_zone.has("outline"):
		return true
	# Cells painted as part of one room remain a single open interior volume.
	if current_zone == neighbour_zone or (str(current_zone.get("kind", "")) == str(neighbour_zone.get("kind", "")) and _footprint_zone_is_editable(current_zone) and _footprint_zone_is_editable(neighbour_zone)):
		return false
	# Different room volumes are sealed. Render the shared wall exactly once so
	# two coplanar wall kits cannot fight each other visually.
	return _is_canonical_shared_edge(cell, side)

func _corridor_end_connects(cell: Vector2i, side: Vector2i) -> bool:
	var current_zone := _zone_at(cell)
	var neighbour_zone := _zone_across(cell, side)
	if _is_grid_corridor(current_zone):
		if side in _corridor_end_faces(current_zone, cell) and _is_habitat_zone(neighbour_zone) and neighbour_zone != current_zone:
			return true
	if _is_grid_corridor(neighbour_zone):
		if -side in _corridor_end_faces(neighbour_zone, cell + side) and not current_zone.is_empty() and current_zone != neighbour_zone:
			return true
	return false

## Whether two cells of one zone are open to each other: always in a room; in
## a corridor only when they're next to each other along its path.
func _corridor_cells_join(zone: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	if not _is_grid_corridor(zone) or not _corridor_in_path_order(zone): return true
	var cells: Array = zone.cells
	return absi(cells.find(a) - cells.find(b)) == 1

func _is_canonical_shared_edge(cell: Vector2i, side: Vector2i) -> bool:
	var neighbour := cell + side
	return cell.x < neighbour.x or (cell.x == neighbour.x and cell.y < neighbour.y)

func _canonical_interior_door(cell: Vector2i, side: Vector2i) -> Dictionary:
	if side.x < 0 or side.y < 0:
		return {"cell": cell + side, "side": -side}
	return {"cell": cell, "side": side}

func _has_interior_door(cell: Vector2i, side: Vector2i) -> bool:
	var canonical := _canonical_interior_door(cell, side)
	for data in interior_doors:
		if data.has("outline_grid_cell") and data.get("outline_grid_cell", Vector2i.ZERO) == cell and data.get("outline_grid_side", Vector2i.ZERO) == side:
			return true
		if data.get("cell", Vector2i.ZERO) == canonical.cell and data.get("side", Vector2i.ZERO) == canonical.side:
			return true
	return false

func _zone_is_rectangle(zone: Dictionary) -> bool:
	var cells: Array = zone.get("cells", [])
	if cells.is_empty(): return false
	var min_x: int = cells[0].x
	var max_x: int = cells[0].x
	var min_z: int = cells[0].y
	var max_z: int = cells[0].y
	for cell in cells:
		min_x = mini(min_x, cell.x); max_x = maxi(max_x, cell.x)
		min_z = mini(min_z, cell.y); max_z = maxi(max_z, cell.y)
	return cells.size() == (max_x - min_x + 1) * (max_z - min_z + 1)

## Interior door targets come in three shapes: {"cell","side"} between grid
## zones (or a grid room and a free-form wall), and {"wall_a","wall_b"} for a
## 3 m opening on a wall shared by two free-form rooms. The interior builder
## only ever passes these dictionaries around.
func interior_door_target_invalid_reason(target: Dictionary) -> String:
	if target.has("wall_a"):
		if target.has("invalid"): return str(target.invalid)
		var middle: Vector2 = (target.wall_a + target.wall_b) * .5
		for data in interior_doors:
			if data.has("wall_a") and middle.distance_to((data.wall_a + data.wall_b) * .5) < CELL - .05: return "Interior door already installed"
		return ""
	if target.is_empty(): return "Aim at a shared room wall"
	return interior_door_invalid_reason(target.get("cell", Vector2i.ZERO), target.get("side", Vector2i.ZERO))

func place_interior_door_target(target: Dictionary) -> bool:
	if not interior_door_target_invalid_reason(target).is_empty(): return false
	if target.has("wall_a"):
		interior_doors.append({"wall_a": target.wall_a, "wall_b": target.wall_b})
		_rebuild()
		return true
	return place_interior_door(target.get("cell", Vector2i.ZERO), target.get("side", Vector2i.ZERO))

## Centre of a target's opening at deck level, with local X along the wall.
func interior_door_target_transform(target: Dictionary) -> Transform3D:
	if target.has("wall_a"):
		var a: Vector2 = target.wall_a
		var b: Vector2 = target.wall_b
		var along := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
		return Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), Vector3((a.x + b.x) * .5, habitat_base_y, (a.y + b.y) * .5))
	var cell: Vector2i = target.get("cell", Vector2i.ZERO)
	var side: Vector2i = target.get("side", Vector2i.ZERO)
	var x_axis := Vector3(0, 0, 1) if side.x != 0 else Vector3(1, 0, 0)
	return Transform3D(Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP)), Vector3(cell.x * CELL + side.x * HALF_CELL, habitat_base_y, cell.y * CELL + side.y * HALF_CELL))

## A 3 m doorway centred as near `point` as fits on a wall shared by two
## free-form rooms, as {"wall_a","wall_b"} (plus "invalid" when it cannot
## fit); empty when no shared free-form wall is there.
func _shared_outline_wall_at(point: Vector2) -> Dictionary:
	for first_index in range(zones.size()):
		if not zones[first_index].has("outline"): continue
		var outline := zone_outline(zones[first_index])
		for edge_index in range(outline.size()):
			var a := outline[edge_index]
			var b := outline[(edge_index + 1) % outline.size()]
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)) > .35: continue
			var length := a.distance_to(b)
			var tangent := (b - a) / length
			var along := (point - a).dot(tangent)
			for second_index in range(first_index + 1, zones.size()):
				if not zones[second_index].has("outline"): continue
				for interval in _collinear_overlaps(a, b, zone_outline(zones[second_index])):
					if along < interval.x - .05 or along > interval.y + .05: continue
					if interval.y - interval.x < CELL - .01:
						return {"wall_a": a + tangent * interval.x, "wall_b": a + tangent * interval.y, "invalid": "Shared wall is too short for a 3 m doorway"}
					# Snap to the 1.5 m wall grid (doors line up with cells and panels).
					var offset := a.dot(tangent)
					var snapped := roundf((along + offset) / HALF_CELL) * HALF_CELL - offset
					var centre := clampf(snapped, interval.x + HALF_CELL, interval.y - HALF_CELL)
					return {"wall_a": a + tangent * (centre - HALF_CELL), "wall_b": a + tangent * (centre + HALF_CELL)}
	return {}

func interior_door_invalid_reason(cell: Vector2i, side: Vector2i) -> String:
	if abs(side.x) + abs(side.y) != 1:
		return "Aim at a shared room wall"
	var first := _zone_at(cell)
	var outline_attachment := _outline_attachment_for_face(cell, side)
	if not first.is_empty() and (_is_ordinary_room_kind(str(first.kind)) or str(first.kind) == "vehicle_bay") and bool(outline_attachment.get("valid", false)):
		if _has_interior_door(cell, side): return "Interior door already installed"
		return ""
	var neighbour := cell + side
	var second := _zone_at(neighbour)
	if first.is_empty() or second.is_empty() or not _is_habitat_zone(first) or not _is_habitat_zone(second):
		return "Doorways join two completed rooms"
	if first == second:
		return "This is already part of one room"
	if str(first.kind) == "airlock" or str(second.kind) == "airlock":
		return "Use an airlock hatch here"
	if _has_interior_door(cell, side) and not is_open_wall(cell, side):
		return "Interior door already installed"
	return ""

func place_interior_door(cell: Vector2i, side: Vector2i) -> bool:
	if not interior_door_invalid_reason(cell, side).is_empty():
		return false
	if is_open_wall(cell, side): (interior_doors[_door_index_at(cell, side)] as Dictionary).erase("open")   # a door back in the gap
	else: _store_interior_door({"cell": cell, "side": side})
	_rebuild()
	return true

# ---------- open walls ----------
# The wall between two spaces taken out (1 Nov), so a corridor can run
# straight into a room, or two rooms share one floor and one air. Stored as
# an interior door with "open": nothing is built in the gap.

func _door_index_at(cell: Vector2i, side: Vector2i) -> int:
	var canonical := _canonical_interior_door(cell, side)
	for index in range(interior_doors.size()):
		var data: Dictionary = interior_doors[index]
		if data.has("cell") and data.get("cell") == canonical.cell and data.get("side") == canonical.side: return index
	return -1

func is_open_wall(cell: Vector2i, side: Vector2i) -> bool:
	var index := _door_index_at(cell, side)
	return index >= 0 and bool(interior_doors[index].get("open", false))

func open_wall_invalid_reason(target: Dictionary) -> String:
	if target.is_empty(): return "Aim at a shared wall"
	if target.has("wall_a") or target.has("invalid"): return "Open walls go on square-grid walls"
	var cell: Vector2i = target.get("cell", Vector2i.ZERO)
	var side: Vector2i = target.get("side", Vector2i.ZERO)
	if _zone_at(cell).is_empty() or _zone_at(cell + side).is_empty(): return "Open walls go on square-grid walls"
	var index := _door_index_at(cell, side)
	if index >= 0: return "Already open" if bool(interior_doors[index].get("open", false)) else ""
	var reason := interior_door_invalid_reason(cell, side)
	if not reason.is_empty(): return reason
	if "vehicle_bay" in [str(_zone_at(cell).kind), str(_zone_at(cell + side).kind)]: return "The vehicle bay keeps its hatch"
	return ""

## Opens the wall, or turns a door already there into an opening.
func place_open_wall(target: Dictionary) -> bool:
	if not open_wall_invalid_reason(target).is_empty(): return false
	var cell: Vector2i = target.get("cell", Vector2i.ZERO)
	var side: Vector2i = target.get("side", Vector2i.ZERO)
	var index := _door_index_at(cell, side)
	if index >= 0: interior_doors[index]["open"] = true
	else:
		var record := _canonical_interior_door(cell, side)
		record["open"] = true
		interior_doors.append(record)
	_rebuild()
	return true

# ---------- hull windows ----------

func _hull_bay_can_glaze(zone_kind: String) -> bool:
	# Rooms and corridors take windows; airlocks and vehicle bays stay solid.
	return zone_kind not in ["airlock", "vehicle_bay"] + SITE_MACHINES

## Inner windows (31 Oct): on a wall shared by two rooms (or a room and a
## corridor), never an airlock's or the vehicle bay's. They look into the next
## room, so they lose no heat and don't count as a view of Mars.
func _inner_bay_can_glaze(kind: String, other: String) -> bool:
	return _hull_bay_can_glaze(kind) and _hull_bay_can_glaze(other) and not other.is_empty()

func _register_inner_bay(mid: Vector2, tangent: Vector2, across: Vector2, length: float) -> bool:
	var dir := _canonical_wall_dir(tangent)
	_inner_bays.append({"mid": mid, "dir": dir, "tangent": tangent.normalized(), "outward": across.normalized(), "length": length, "inner": true})
	var index := _window_index_at(mid, dir)
	if index < 0: return false
	_windows_built[index] = true
	hull_windows[index].inner = true   # a room built against an outside window keeps it, now looking into that room
	_add_window_bay(mid, tangent.normalized(), across.normalized(), length)
	return true

## Same direction for a wall whichever way it was walked.
static func _canonical_wall_dir(tangent: Vector2) -> Vector2:
	var t := tangent.normalized()
	return t if t.x > .001 or (absf(t.x) <= .001 and t.y > 0.0) else -t

func _window_index_at(mid: Vector2, dir: Vector2) -> int:
	for index in range(hull_windows.size()):
		var data: Dictionary = hull_windows[index]
		if (data.mid as Vector2).distance_to(mid) < .6 and absf((data.dir as Vector2).dot(dir)) > .99: return index
	return -1

## Record a Mars-facing bay and, if it is glazed, build the window there.
## Returns true when a window was built (the caller then skips its wall).
func _register_hull_bay(mid: Vector2, tangent: Vector2, outward: Vector2, length: float, zone_kind: String) -> bool:
	var dir := _canonical_wall_dir(tangent)
	_hull_bays.append({"mid": mid, "dir": dir, "tangent": tangent.normalized(), "outward": outward.normalized(), "length": length, "zone_kind": zone_kind})
	var index := _window_index_at(mid, dir)
	if index < 0: return false
	_windows_built[index] = true
	(hull_windows[index] as Dictionary).erase("inner")   # the room beyond it went: it faces Mars again
	_add_window_bay(mid, tangent.normalized(), outward.normalized(), length)
	return true

## Wall-bay transform: local X along the wall, Y up, -Z facing Mars.
func _bay_basis(tangent: Vector2, outward: Vector2) -> Basis:
	var along := Vector3(tangent.x, 0, tangent.y)
	var x_axis := along if (-along.cross(Vector3.UP)).dot(Vector3(outward.x, 0, outward.y)) > 0.0 else -along
	return Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP))

var _window_glass_material: StandardMaterial3D
## Placeholder window bay: solid lower panel and header, two jambs and a
## glazed band from WINDOW_SILL to WINDOW_HEAD. Every part collides, so the
## hull stays sealed; real art can replace it bay for bay later.
func _add_window_bay(mid: Vector2, tangent: Vector2, outward: Vector2, length: float) -> void:
	var basis := _bay_basis(tangent, outward)
	var inset := Vector3(outward.x, 0, outward.y) * -.035
	var base := Vector3(mid.x, habitat_base_y, mid.y) + inset
	var along := basis.x
	var frame := MHStyle.STRUCTURAL_WHITE
	var glass_height := WINDOW_HEAD - WINDOW_SILL
	_add_rotated_box(base + Vector3.UP * WINDOW_SILL * .5, Vector3(length + .07, WINDOW_SILL, .2), basis, frame.darkened(.06), true, "habitat_wall")
	_add_rotated_box(base + Vector3.UP * (WINDOW_HEAD + (ROOM_HEIGHT - WINDOW_HEAD) * .5), Vector3(length + .07, ROOM_HEIGHT - WINDOW_HEAD, .2), basis, frame, true, "habitat_wall")
	for side in [-1.0, 1.0]:
		_add_rotated_box(base + along * (side * (length * .5 - .14)) + Vector3.UP * (WINDOW_SILL + glass_height * .5), Vector3(.28, glass_height, .24), basis, MHStyle.FRAME_STEEL, true, "habitat_wall")
	# Sill and head trims in the colony accent, so windows read from outside.
	for height in [WINDOW_SILL, WINDOW_HEAD]:
		var trim := MeshInstance3D.new(); var trim_mesh := BoxMesh.new(); trim_mesh.size = Vector3(length - .3, .06, .3); trim.mesh = trim_mesh
		trim.material_override = MHGame.accent_material()
		trim.transform = Transform3D(basis, base + Vector3.UP * height)
		root.add_child(trim)
	if _window_glass_material == null:
		_window_glass_material = StandardMaterial3D.new()
		_window_glass_material.albedo_color = Color(.62, .78, .86, .22)
		_window_glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_window_glass_material.roughness = .05
		_window_glass_material.metallic = .3
		_window_glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glass := StaticBody3D.new()
	glass.name = "WindowGlass"
	glass.transform = Transform3D(basis, base + Vector3.UP * (WINDOW_SILL + glass_height * .5))
	glass.add_to_group("habitat_wall")
	glass.add_to_group("hull_window_glass")
	root.add_child(glass)
	var pane := MeshInstance3D.new(); var pane_mesh := BoxMesh.new(); pane_mesh.size = Vector3(length - .5, glass_height, .04); pane.mesh = pane_mesh
	pane.material_override = _window_glass_material
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.add_child(pane)
	var collision := CollisionShape3D.new(); var shape := BoxShape3D.new(); shape.size = Vector3(length - .5, glass_height, .06); collision.shape = shape
	glass.add_child(collision)
	# Site plan: the window symbol (scripts/floor_plan.gd).
	FLOOR_PLAN.window(self, mid, basis, length)

## Windows whose wall bay no longer faces Mars (room removed, wall now
## shared or opened) are taken out and their cargo refunded.
func _prune_hull_windows() -> void:
	var refund := 0
	for index in range(hull_windows.size() - 1, -1, -1):
		if _windows_built.has(index): continue
		hull_windows.remove_at(index)
		refund += window_cargo()
	if refund > 0:
		_windows_built = {}
		for bay_index in range(hull_windows.size()): _windows_built[bay_index] = true
		_flash_notice("info", "Windows removed", "+%s cargo returned · their wall no longer faces Mars." % MHStyle.kg(refund), false)

## The Mars-facing wall bay a first-person aim point is on; {} if none.
## With `inner`, a wall shared by two rooms counts too (windows only).
func window_target_at(point: Vector3, inner := false) -> Dictionary:
	if point.y < habitat_base_y or point.y > habitat_base_y + ROOM_HEIGHT: return {}
	var flat := Vector2(point.x, point.z)
	for bay in (_hull_bays + _inner_bays if inner else _hull_bays):
		var half_length: float = float(bay.length) * .5
		var relative: Vector2 = flat - (bay.mid as Vector2)
		if absf(relative.dot(bay.tangent)) <= half_length and absf(relative.dot(bay.outward)) < .45: return bay
	return {}

func window_invalid_reason(target: Dictionary) -> String:
	if target.is_empty(): return "Aim at a wall of a room or corridor"
	if _window_index_at(target.mid, target.dir) >= 0: return "This wall bay already has a window"
	if WALL_UPGRADES.index_at(self, "regolith", target) >= 0: return "This wall bay is shielded"
	if _used_cargo() + window_cargo() > MHGame.cargo_budget(): return short_note()
	return ""

## Centre of a bay's wall at mid-height, local X along the wall.
func window_target_transform(target: Dictionary) -> Transform3D:
	return Transform3D(_bay_basis(target.tangent, target.outward), Vector3(target.mid.x, habitat_base_y + ROOM_HEIGHT * .5, target.mid.y))

func place_window(target: Dictionary) -> bool:
	if not window_invalid_reason(target).is_empty(): return false
	var data := {"mid": target.mid, "dir": target.dir}
	if bool(target.get("inner", false)): data.inner = true
	hull_windows.append(data)
	_history.append({"type": "window", "window": data})
	_rebuild()
	return true

# ---------- wall and roof upgrades (scripts/wall_upgrades.gd) ----------

func upgrade_target_at(upgrade: String, point: Vector3, normal: Vector3) -> Dictionary: return WALL_UPGRADES.target_at(self, upgrade, point, normal)
func upgrade_invalid_reason(upgrade: String, target: Dictionary) -> String: return WALL_UPGRADES.invalid_reason(self, upgrade, target)
func place_upgrade(upgrade: String, target: Dictionary) -> bool: return WALL_UPGRADES.place(self, upgrade, target)
func upgrade_index_near(point: Vector3, normal: Vector3) -> int: return WALL_UPGRADES.index_near(self, point, normal)
func remove_upgrade(index: int) -> void: WALL_UPGRADES.remove(self, index)

## The legend's north arrow turns with the camera; its scale bar shows 5 m.
func _update_plan_legend() -> void:
	if plan_legend == null or not plan_legend.visible or camera == null: return
	var focus := Vector3(pivot.position.x, habitat_base_y, pivot.position.z)
	var at := camera.unproject_position(focus)
	var right := camera.global_transform.basis.x
	right.y = 0.0
	var five := camera.unproject_position(focus + right.normalized() * 5.0).distance_to(at)
	var north := camera.unproject_position(focus + Vector3(0, 0, -5)) - at
	plan_legend.update(Vector2(0, -1).angle_to(north) if north.length() > 1.0 else 0.0, five)

# ---------- site machines placed freely ----------

var free_yaw := PI
var _free_yaw_set := false
var _free_ghost: Node3D
var _free_ghost_key := ""
var _free_ghost_label: Label3D

func _turn_free_site(by: float) -> void:
	if kind in CELL_SITE_KINDS:
		free_yaw = wrapf(roundf(free_yaw / (PI * .5)) * PI * .5 + signf(by) * PI * .5, -PI, PI)
		_free_yaw_set = true
		return
	free_yaw = wrapf(free_yaw + by, -PI, PI)
	_free_yaw_set = true

## Where the selected machine would go: {at, roof} ({} off the map). Solar
## goes on a room's roof when the cursor is over one.
func _free_site_target() -> Dictionary:
	if kind == "solar" and not zones.is_empty():
		var high := _world_point_at_mouse(habitat_base_y + ROOF_TOP)
		if not is_inf(high.x):
			var under := _zone_at_point(Vector2(high.x, high.z))
			if not under.is_empty() and _is_habitat_zone(under): return {"at": _site_spot(Vector2(high.x, high.z)), "roof": true}
	var low := _world_point_at_mouse(_plan_plane_y())
	if is_inf(low.x): return {}
	return {"at": _site_spot(Vector2(low.x, low.z)), "roof": false}

## Cell machines sit in the middle of the cell under the cursor.
func _site_spot(point: Vector2) -> Vector2:
	if not kind in CELL_SITE_KINDS: return point
	return Vector2(roundi(point.x / CELL), roundi(point.y / CELL)) * CELL

func _free_site_reason(target: Dictionary) -> String:
	if target.is_empty(): return "Point at the ground"
	var at: Vector2 = target.at
	var radius := float(FREE_SITE_KINDS[kind])
	var cell := Vector2i(roundi(at.x / CELL), roundi(at.y / CELL))
	if not zone_offered(kind): return "No longer made"
	if not MHChapterOne.zone_reason(kind, self).is_empty(): return MHChapterOne.zone_reason(kind, self)
	# Its corners, turned with it.
	var turn := free_yaw if (kind == "solar" or _free_yaw_set) else 0.0
	var corners: Array = []
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(at + (corner * radius * .7).rotated(-turn))
	for zone in zones:
		if kind in CELL_SITE_KINDS and not bool(target.roof) and not bool(zone.get("roof", false)) and str(zone.kind) in SITE_MACHINES and (zone.get("cells", []) as Array).has(cell): return "This cell already has the %s" % str(ZONE_TYPES[str(zone.kind)].label)
		if not zone.has("at") or bool(zone.get("roof", false)) != bool(target.roof): continue
		if (zone.at as Vector2).distance_to(at) < radius + float(FREE_SITE_KINDS.get(str(zone.kind), 1.2)) - .2: return "Too close to the %s" % str(ZONE_TYPES[str(zone.kind)].label)
	if target.roof:
		for corner in corners:
			var under := _zone_at_point(corner)
			if under.is_empty() or not _is_habitat_zone(under): return "Hangs over the roof edge"
		for roof_cell in [cell] + corners.map(func(c): return Vector2i(roundi(c.x / CELL), roundi(c.y / CELL))):
			if WALL_UPGRADES.index_at(self, "roof", {"cells": [roof_cell]}) >= 0: return "This roof is shielded: solar needs a bare roof"
		for record in wall_upgrades:
			if str(record.kind) == "ladder" and (record.mid as Vector2).distance_to(at) < radius + .6: return "Too close to the roof ladder"
	else:
		var site_reason := BASES.cell_reason(self, cell)
		if not site_reason.is_empty(): return site_reason
		if lander != null and lander.keeps_clear(at, radius): return "Too close to the lander"
		for point in [at] + corners:
			var under := _zone_at_point(point)
			if not under.is_empty() and not under.has("at"): return "Overlaps the habitat"
		if kind=="ice_extractor" and not _extractor_ice_reason(at).is_empty(): return _extractor_ice_reason(at)
		var player := world.get_node_or_null("Player") as Node3D
		if player != null and Vector2(player.global_position.x, player.global_position.z).distance_to(at) < radius + .5: return "Move clear of the player before building"
	if _used_cargo()+earth_cost(_zone_cost([cell]), zone_printable(kind))>MHGame.cargo_budget(): return short_note()
	return ""

## A ghost of the machine at the cursor, turned as it will stand, with its
## solar output or ice reading over it; returns why it can't go there.
func _free_site_preview() -> String:
	var target := _free_site_target()
	var reason := _free_site_reason(target)
	_ensure_preview_materials()
	if _free_ghost == null or not is_instance_valid(_free_ghost) or _free_ghost_key != kind:
		_hide_free_ghost()
		if _free_ghost != null and is_instance_valid(_free_ghost): _free_ghost.queue_free()
		_free_ghost_key = kind
		_free_ghost = Node3D.new()
		add_child(_free_ghost)
		var size: Vector3 = {"solar": Vector3(2.4, 1.6, 1.6), "reactor": Vector3(2.1, 2.25, 2.1), "ice_extractor": Vector3(1.7, 1.6, 1.7), "regolith_intake": Vector3(2.0, 1.2, 2.4), "atmosphere_processor": Vector3(2.0, 1.2, 2.4)}[kind]
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new(); box.size = size
		mesh.mesh = box; mesh.position.y = size.y * .5
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_free_ghost.add_child(mesh)
		# An arrow along the way it faces.
		var arrow := MeshInstance3D.new()
		var tip := BoxMesh.new(); tip.size = Vector3(.18, .06, 1.0)
		arrow.mesh = tip; arrow.position = Vector3(0, .1, -size.z * .5 - .5)
		_free_ghost.add_child(arrow)
		_free_ghost_label = _label3d("", 44, MHStyle.TEXT_PRIMARY)
		_free_ghost_label.position.y = size.y + .7
		_free_ghost.add_child(_free_ghost_label)
	_free_ghost.visible = not target.is_empty()
	if target.is_empty(): return reason
	var at: Vector2 = target.at
	var y := habitat_base_y + ROOF_TOP if target.roof else _terrain_height(Vector3(at.x, 0, at.y))
	_free_ghost.global_transform = Transform3D(Basis(Vector3.UP, free_yaw if (kind == "solar" or _free_yaw_set) else 0.0), Vector3(at.x, y, at.y))
	for child in _free_ghost.get_children():
		if child is MeshInstance3D: (child as MeshInstance3D).material_override = _preview_valid_material if reason.is_empty() else _preview_invalid_material
	match kind:
		"solar": _free_ghost_label.text = "%sSOLAR %d%% AT NOON" % ["ON THE ROOF · " if target.roof else "", roundi(_solar_efficiency(Vector2(sin(free_yaw), -cos(free_yaw)), Vector2(0, 1)) * 100.0)]
		"ice_extractor":
			if RODWELL.on():
				var pure := RODWELL.purity_at(at)
				var near := not is_inf(RODWELL.hose_end(self, {"at": at, "cells": [Vector2i(roundi(at.x / CELL), roundi(at.y / CELL))]}).x)
				_free_ghost_label.text = "NO CORED ICE HERE" if pure <= 0.0 else "%d%% PURE · ≈ %d L A SOL · %s" % [roundi(pure * 100.0), roundi(RODWELL.LITRES * pure), "HOSE TO THE BASE" if near else "ITS OWN TANK"]
			else:
				var ice := _ice_richness_at_point(at)
				_free_ghost_label.text = "NO DRILLABLE ICE" if ice < .12 else "%d%% ICE · ≈ %d L a sol" % [roundi(ice * 100.0), _ice_yield_at_point(at)]
		_: _free_ghost_label.text = "R TURNS"
	return reason

func _place_free_site() -> void:
	var target := _free_site_target()
	var reason := _free_site_reason(target)
	if not reason.is_empty():
		_flash_notice("invalid", "Can't place here", reason + ".")
		MHAudio.sfx("invalid")
		return
	_place_free_site_at(target)

func _place_free_site_at(target: Dictionary) -> void:
	var at: Vector2 = target.at
	var cell := Vector2i(roundi(at.x / CELL), roundi(at.y / CELL))
	if zones.is_empty(): habitat_base_y = _proposed_base_y([cell])
	var zone := {"kind": kind, "cells": [cell], "at": at, "door_direction": airlock_direction, "cost": _zone_cost([cell])}
	if kind == "solar" or _free_yaw_set: zone["yaw"] = free_yaw
	if target.roof: zone["roof"] = true
	zones.append(zone); _history.append({"type": "zone", "zone": zone}); _learn(kind)
	_rebuild()
	MHAudio.sfx("place")

# ---------- machines placed outside in first person (6 Dec playtest) ----------
# The site plan is for the hab's shape now; solar arrays, the reactor, the
# Rodwell, the regolith intake and the atmosphere processor are placed from
# the outside B wheel (scripts/surface_build_controller.gd), on the ground.
# These run the site plan's own checks for a machine of `k` turned `yaw`.

func _as_machine(k: String, yaw: float, job: Callable) -> Variant:
	var was := [kind, free_yaw, _free_yaw_set]
	kind = k; free_yaw = yaw; _free_yaw_set = true
	var out: Variant = job.call()
	kind = was[0]; free_yaw = was[1]; _free_yaw_set = was[2]
	return out

## Why a machine can't stand here ("" if it can). `roof`: a solar array on a
## room's roof (you've climbed the ladder and aim at it).
func machine_reason(k: String, at: Vector2, yaw: float, roof := false) -> String:
	if roof and k != "solar": return "Only solar arrays go on a roof"
	return str(_as_machine(k, yaw, func() -> String: return _free_site_reason({"at": at, "roof": roof})))

## Whether an aim point is on a room's roof.
func roof_at(point: Vector3) -> bool:
	return _roof_under(Vector2(point.x, point.z)) and point.y > habitat_base_y + ROOF_TOP - .4

## What the ghost says over it: a solar array's noon output, the Rodwell's ice.
func machine_readout(k: String, at: Vector2, yaw: float, roof := false) -> String:
	match k:
		"solar": return "%sSOLAR %d%% AT NOON" % ["ON THE ROOF · " if roof else "", roundi(_solar_efficiency(Vector2(sin(yaw), -cos(yaw)), Vector2(0, 1)) * 100.0)]
		"ice_extractor":
			if RODWELL.on():
				var pure := RODWELL.purity_at(at)
				if pure <= 0.0: return "NO CORED ICE HERE"
				var near := not is_inf(RODWELL.hose_end(self, {"at": at, "cells": [Vector2i(roundi(at.x / CELL), roundi(at.y / CELL))]}).x)
				return "%d%% PURE · ≈ %d L A SOL · %s" % [roundi(pure * 100.0), roundi(RODWELL.LITRES * pure), "HOSE TO THE BASE" if near else "ITS OWN TANK"]
			var ice := _ice_richness_at_point(at)
			return "NO DRILLABLE ICE" if ice < .12 else "%d%% ICE · ≈ %d L A SOL" % [roundi(ice * 100.0), _ice_yield_at_point(at)]
	return ""

## Places it; false (and nothing placed) if it can't go there.
func place_machine(k: String, at: Vector2, yaw: float, roof := false) -> bool:
	if not machine_reason(k, at, yaw, roof).is_empty(): return false
	_as_machine(k, yaw, func() -> bool: _place_free_site_at({"at": at, "roof": roof}); return true)
	return true

## The machine at this aim point ({} if none): on the ground, or a roof's solar
## when the point's up on the roof.
func machine_at(point: Vector2, on_roof := false) -> Dictionary:
	for zone in zones:
		if not str(zone.get("kind", "")) in FREE_SITE_KINDS or bool(zone.get("roof", false)) != on_roof: continue
		if site_point(zone).distance_to(point) <= float(FREE_SITE_KINDS[str(zone.kind)]) + .3: return zone
	return {}

# The roof ladder from outside (6 Dec playtest): aim at an outside wall, then
# climb it (E, scripts/roof_ladder.gd) to set solar arrays on the roof. Paid in
# regolith from the store like the rest of the hab (settle_regolith), so
# taking it down gives that back.
func ladder_cost_line() -> String:
	return "%s regolith" % MHStyle.kg(WALL_UPGRADES.target_cargo("ladder", {})) if MHChapterOne.on() else ""

## The outside wall bay nearest an aim point ({} if none within reach).
func ladder_target_at(point: Vector3) -> Dictionary:
	var best := {}
	var nearest := 1.6
	for bay in _hull_bays:
		var gap := (bay.mid as Vector2).distance_to(Vector2(point.x, point.z))
		if gap < nearest:
			nearest = gap
			best = {"mid": bay.mid, "dir": bay.dir, "outward": bay.outward, "length": bay.length, "tangent": bay.tangent}
	return best

func ladder_reason(target: Dictionary) -> String:
	if target.is_empty(): return "Aim at an outside wall of a room"
	var reason := upgrade_invalid_reason("ladder", target)
	return "Not enough regolith in the store" if reason == "Not enough cargo left" and MHChapterOne.on() else reason

func place_ladder_at(target: Dictionary) -> bool:
	return ladder_reason(target).is_empty() and place_upgrade("ladder", target)

## The ladder at an aim point, -1 if none.
func ladder_index_at(point: Vector3) -> int:
	for index in wall_upgrades.size():
		var record: Dictionary = wall_upgrades[index]
		if str(record.kind) == "ladder" and (record.mid as Vector2).distance_to(Vector2(point.x, point.z)) < 1.0: return index
	return -1

func remove_ladder(index: int) -> void:
	remove_upgrade(index)

## A ghost of the ladder on that wall bay (world space).
func ladder_visual(target: Dictionary) -> Node3D:
	var holder := Node3D.new()
	holder.name = "LadderGhost"
	var outward: Vector2 = target.outward
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new(); box.size = Vector3(.7, 3.9, .2)
	mesh.mesh = box
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mesh)
	holder.transform = Transform3D(_bay_basis(Vector2(-outward.y, outward.x), outward), Vector3(target.mid.x, habitat_base_y + 1.95, target.mid.y) + Vector3(outward.x, 0, outward.y) * .32)
	return holder

## Takes a machine down (what it cost comes back through settle: the caller's
## removed_note says what). False for the crew's pad or one not placed.
func remove_machine(zone: Dictionary) -> bool:
	var index := zones.find(zone)
	if index < 0: return false
	zones.remove_at(index)
	_prune_equipment()
	_rebuild()
	return true

## A ghost of the machine: its own model, untouched by the world (no scripts,
## no collision).
func machine_visual(k: String, yaw: float) -> Node3D:
	var holder := Node3D.new()
	holder.name = "MachineGhost_%s" % k
	holder.rotation.y = yaw
	var model: Node3D = null
	if k == "solar": model = SHOWCASE_SOLAR.instantiate() as Node3D
	else:
		var path := str(EquipmentCatalog.get_entry(str(MHChapterOne.ZONE_STOCK.get(k, k))).get("asset_scene", ""))
		if not path.is_empty() and ResourceLoader.exists(path): model = (load(path) as PackedScene).instantiate() as Node3D
	if model == null:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new(); box.size = Vector3(2.0, 1.4, 2.0)
		mesh.mesh = box; mesh.position.y = .7
		model = mesh
	holder.add_child(model)
	for child in holder.find_children("*", "", true, false):
		if child.get_script() != null: child.set_script(null)
		if child is CollisionObject3D: (child as CollisionObject3D).collision_layer = 0
	return holder

func _roof_under(point: Vector2) -> bool:
	var under := _zone_at_point(point)
	return not under.is_empty() and _is_habitat_zone(under)

## True when a machine of this radius at this point reaches into the cell.
func _cell_reaches(cell: Vector2i, point: Vector2, radius: float) -> bool:
	var centre := Vector2(cell.x * CELL, cell.y * CELL)
	var nearest := Vector2(clampf(point.x, centre.x - CELL * .5, centre.x + CELL * .5), clampf(point.y, centre.y - CELL * .5, centre.y + CELL * .5))
	return nearest.distance_to(point) < radius * .8

func _hide_free_ghost() -> void:
	if _free_ghost != null and is_instance_valid(_free_ghost): _free_ghost.visible = false

# ---------- roof ladders on the site plan ----------

var _ladder_ghost: Node3D
var _ladder_ghost_key := ""

## What the selected Site plan upgrade card would go on: the outside wall bay
## nearest the cursor, or for roof shielding the room under it ({} if none).
func _ladder_target() -> Dictionary:
	var at := _world_point_at_mouse(habitat_base_y)
	if is_inf(at.x): return {}
	if SITE_UPGRADES.get(kind, "") == "roof":
		var zone := _zone_at_point(Vector2(at.x, at.z))
		if zone.is_empty() or not _is_habitat_zone(zone) or (zone.get("cells", []) as Array).is_empty(): return {}
		return {"cells": (zone.cells as Array).duplicate(), "zone": zone}
	var best := {}
	var nearest := 1.6
	for bay in _hull_bays:
		var gap := (bay.mid as Vector2).distance_to(Vector2(at.x, at.z))
		if gap < nearest:
			nearest = gap
			best = {"mid": bay.mid, "dir": bay.dir, "outward": bay.outward, "length": bay.length, "tangent": bay.tangent}
	return best

func _site_upgrade_reason(target: Dictionary) -> String:
	var upgrade := str(SITE_UPGRADES.get(kind, "ladder"))
	if target.is_empty(): return "Point at a room" if upgrade == "roof" else "Point at an outside wall"
	return upgrade_invalid_reason(upgrade, target)

## A ghost of the upgrade on the wall or roof under the cursor; returns why it
## can't go there.
func _ladder_preview() -> String:
	var target := _ladder_target()
	var reason := _site_upgrade_reason(target)
	var upgrade := str(SITE_UPGRADES.get(kind, "ladder"))
	var key := upgrade + str(target.get("mid", target.get("cells", "")))
	if _ladder_ghost == null or not is_instance_valid(_ladder_ghost) or key != _ladder_ghost_key:
		_ensure_preview_materials()
		if _ladder_ghost != null and is_instance_valid(_ladder_ghost): _ladder_ghost.queue_free()
		_ladder_ghost_key = key
		_ladder_ghost = Node3D.new()
		add_child(_ladder_ghost)
		var slabs: Array = []
		if upgrade == "roof":
			for cell in target.get("cells", []): slabs.append([Vector3(cell.x * CELL, habitat_base_y + ROOM_HEIGHT + .25, cell.y * CELL), Vector3(CELL - .1, .3, CELL - .1), Basis.IDENTITY])
		elif not target.is_empty():
			var outward: Vector2 = target.outward
			var basis := _bay_basis(Vector2(-outward.y, outward.x), outward)
			if upgrade == "ladder":
				slabs.append([Vector3(target.mid.x, habitat_base_y + 1.95, target.mid.y) + Vector3(outward.x, 0, outward.y) * .32, Vector3(.7, 3.9, .2), basis])
			else:
				slabs.append([Vector3(target.mid.x, habitat_base_y + 1.45, target.mid.y) + Vector3(outward.x, 0, outward.y) * .3, Vector3(float(target.length) - .1, 2.9, .4), basis])
		for slab in slabs:
			var mesh := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = slab[1]
			mesh.mesh = box
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.transform = Transform3D(slab[2], slab[0])
			_ladder_ghost.add_child(mesh)
	_ladder_ghost.visible = not target.is_empty()
	for mesh in _ladder_ghost.get_children():
		(mesh as MeshInstance3D).material_override = _preview_valid_material if reason.is_empty() else _preview_invalid_material
	return reason

func _place_ladder() -> void:
	var target := _ladder_target()
	var reason := _site_upgrade_reason(target)
	if not reason.is_empty():
		_flash_notice("invalid", "Can't place here", reason + ".")
		MHAudio.sfx("invalid")
		return
	place_upgrade(str(SITE_UPGRADES.get(kind, "ladder")), target)
	MHAudio.sfx("place")

func _hide_ladder_ghost() -> void:
	if _ladder_ghost != null and is_instance_valid(_ladder_ghost): _ladder_ghost.visible = false

## Index of the window an aim point is on; -1 if none.
func window_index_near(point: Vector3) -> int:
	var bay := window_target_at(point, true)
	return -1 if bay.is_empty() else _window_index_at(bay.mid, bay.dir)

func remove_window(index: int) -> void:
	if index < 0 or index >= hull_windows.size(): return
	hull_windows.remove_at(index)
	_rebuild()

## Take back a piece of furniture placed in Interior mode (if it's still there).
func _undo_interior(step: Dictionary) -> bool:
	var id := ""
	for item in placed_interior:
		if str(item.get("placement_id", "")) == str(step.placement_id): id = str(item.get("id", ""))
	if id.is_empty(): return false
	remove_free_interior_equipment(str(step.placement_id))
	_flash_notice("info", "Undone", "%s removed · +%s cargo returned." % [str(EquipmentCatalog.get_entry(id).get("label", id)), MHStyle.kg(int(EquipmentCatalog.get_entry(id).get("cargo_cost", 0)))])
	return true

## Undo the most recent Interior change (Ctrl+Z in Interior mode): furniture,
## partitions and windows, leaving rooms alone.
func undo_last_structure() -> bool:
	for step_index in range(_history.size() - 1, -1, -1):
		var step: Dictionary = _history[step_index]
		if str(step.get("type", "")) == "interior":
			_history.remove_at(step_index)
			if _undo_interior(step): return true
			continue
		if str(step.get("type", "")) == "partition":
			_history.remove_at(step_index)
			var index := partition_index(step.segment)
			if index < 0: continue
			if step.has("was_door"):   # a changed panel goes back
				partitions[index].door = bool(step.was_door)
				partitions[index].glass = bool(step.get("was_glass", false))
				partitions[index].half = bool(step.get("was_half", false))
			else: partitions.remove_at(index)   # a new panel is removed
			_rebuild()
			_flash_notice("info", "Undone", "Partition change undone.")
			return true
		if str(step.get("type", "")) != "window": continue
		_history.remove_at(step_index)
		var index := _window_index_at(step.window.mid, step.window.dir)
		if index < 0: continue
		hull_windows.remove_at(index)
		_rebuild()
		_flash_notice("info", "Undone", "Window removed · +%s cargo returned." % MHStyle.kg(window_cargo()))
		return true
	_flash_notice("info", "Nothing to undo", "Ctrl+Z takes back furniture, partitions and windows placed since loading.")
	return false

# ---------- interior partition walls ----------

static func partition_cargo() -> int:
	return regolith_kg(int(MHResources.setting("partition_cargo_kg", 60.0)))

## The 1.5 m partition segment nearest a floor point: on the half-cell grid,
## along whichever grid line is closest. {a, b} on the ground plane.
func partition_segment_at(point: Vector3, angled := false) -> Dictionary:
	var p := Vector2(point.x, point.z)
	var step := PARTITION_STEP
	if angled:
		# A 45° panel across one 1.5 m grid square: whichever diagonal is nearer.
		var x0 := floorf(p.x / step) * step
		var z0 := floorf(p.y / step) * step
		var u := (p.x - x0) / step
		var v := (p.y - z0) / step
		if absf(u - v) < absf(u + v - 1.0):
			return {"a": Vector2(x0, z0), "b": Vector2(x0 + step, z0 + step)}
		return {"a": Vector2(x0 + step, z0), "b": Vector2(x0, z0 + step)}
	var gx := roundf(p.x / step) * step
	var gz := roundf(p.y / step) * step
	if absf(p.x - gx) < absf(p.y - gz):
		var z0 := floorf(p.y / step) * step
		return {"a": Vector2(gx, z0), "b": Vector2(gx, z0 + step)}
	var x0 := floorf(p.x / step) * step
	return {"a": Vector2(x0, gz), "b": Vector2(x0 + step, gz)}

func partition_index(segment: Dictionary) -> int:
	if segment.is_empty(): return -1
	for index in range(partitions.size()):
		var other: Dictionary = partitions[index]
		var a: Vector2 = other.a
		var b: Vector2 = other.b
		if (a.is_equal_approx(segment.a) and b.is_equal_approx(segment.b)) or (a.is_equal_approx(segment.b) and b.is_equal_approx(segment.a)): return index
	return -1

## The room a segment sits inside, or {} if it runs along an outer wall,
## crosses into another room or isn't in a room at all.
func _partition_room(segment: Dictionary) -> Dictionary:
	var a: Vector2 = segment.a
	var b: Vector2 = segment.b
	var mid := (a + b) * .5
	var along := (b - a).normalized()
	var normal := Vector2(-along.y, along.x)
	var first := _zone_at_point(mid + normal * .4)
	var second := _zone_at_point(mid - normal * .4)
	if first.is_empty() or not is_same(first, second): return {}
	# Both ends must be in the same room too (not poking through a wall).
	for end in [a + along * .3, b - along * .3]:
		if not is_same(_zone_at_point(end + normal * .2), first): return {}
	return first

func partition_invalid_reason(segment: Dictionary, door := false, glass := false, half := false) -> String:
	if segment.is_empty(): return "Aim at the floor of a room"
	var room := _partition_room(segment)
	if room.is_empty(): return "Partitions go inside a room, not along its outer walls"
	if not _is_habitat_zone(room) or str(room.kind) in ["corridor", "airlock", "vehicle_bay"]: return "Partitions go in rooms, not corridors, airlocks or the vehicle bay"
	var index := partition_index(segment)
	if index >= 0:
		if bool(partitions[index].door) == door and bool(partitions[index].get("glass", false)) == glass and bool(partitions[index].get("half", false)) == half: return "There's already a %s here" % ("door" if door else ("glass panel" if glass else ("half-glass panel" if half else "wall")))
		return ""   # a panel changes type (wall, glass or door)
	# Floor-standing equipment in the way.
	for item in placed_interior:
		var entry := EquipmentCatalog.get_entry(str(item.get("id", "")))
		if str(entry.get("placement", "floor")) == "wall": continue
		if str(entry.get("placement", "floor")) == "ceiling": continue
		var at: Vector3 = item.get("position", Vector3.ZERO)
		var a: Vector2 = segment.a
		var b: Vector2 = segment.b
		var mid := (a + b) * .5
		if _interior_footprints_overlap(at, _free_interior_size(entry), float(item.get("rotation_y", 0.0)), Vector3(mid.x, 0, mid.y), Vector3((b - a).length(), 0, PARTITION_THICKNESS), -atan2((b - a).y, (b - a).x)):
			return "Blocked by the %s" % str(entry.get("label", "equipment")).to_lower()
	if _used_cargo() + earth_cost(partition_cargo(), true) > MHGame.cargo_budget(): return short_note()
	return ""

## Add a wall, glass or door segment (or change a panel's type). Undo with Ctrl+Z.
## half: solid to waist height, glass above (not a door).
func place_partition(segment: Dictionary, door := false, glass := false, half := false) -> bool:
	half = half and not door and not glass
	if not partition_invalid_reason(segment, door, glass, half).is_empty(): return false
	var index := partition_index(segment)
	if index >= 0:
		_history.append({"type": "partition", "segment": {"a": segment.a, "b": segment.b}, "was_door": bool(partitions[index].door), "was_glass": bool(partitions[index].get("glass", false)), "was_half": bool(partitions[index].get("half", false))})
		partitions[index].door = door
		partitions[index].glass = glass
		partitions[index].half = half
	else:
		partitions.append({"a": segment.a, "b": segment.b, "door": door, "glass": glass, "half": half})
		_history.append({"type": "partition", "segment": {"a": segment.a, "b": segment.b}})
	_rebuild()
	habitat_changed.emit()
	return true

func remove_partition(index: int) -> void:
	if index < 0 or index >= partitions.size(): return
	# Anything hung on this panel comes down with it.
	var segment: Dictionary = partitions[index]
	for item in placed_interior.duplicate():
		if str(EquipmentCatalog.get_entry(str(item.get("id", ""))).get("placement", "floor")) != "wall": continue
		var at: Vector3 = item.get("position", Vector3.ZERO)
		var flat := Vector2(at.x, at.z)
		if Geometry2D.get_closest_point_to_segment(flat, segment.a, segment.b).distance_to(flat) < .2:
			remove_free_interior_equipment(str(item.get("placement_id", "")))
	partitions.remove_at(index)
	_rebuild()
	habitat_changed.emit()
	_flash_notice("valid", "Removed", "Partition removed · +%s cargo returned." % MHStyle.kg(partition_cargo()))

## The partition segment a world point is on or next to, or -1.
func partition_index_near(point: Vector3) -> int:
	var p := Vector2(point.x, point.z)
	for index in range(partitions.size()):
		var segment: Dictionary = partitions[index]
		if Geometry2D.get_closest_point_to_segment(p, segment.a, segment.b).distance_to(p) < .2: return index
	return -1

## Standing transform for a segment's wall: centred on it, facing across it.
func partition_transform(segment: Dictionary) -> Transform3D:
	var a: Vector2 = segment.a
	var b: Vector2 = segment.b
	var mid := (a + b) * .5
	var along := b - a
	return Transform3D(Basis(Vector3.UP, -atan2(along.y, along.x)), Vector3(mid.x, BASES.floor_at(self, mid), mid.y))

## Partitions whose room has gone (or changed shape) are removed.
func _prune_partitions() -> void:
	for index in range(partitions.size() - 1, -1, -1):
		var room := _partition_room(partitions[index])
		if room.is_empty() or str(room.kind) in ["corridor", "airlock", "vehicle_bay"]: partitions.remove_at(index)

func _build_partitions() -> void:
	var height := ROOM_HEIGHT - .12
	var panel := StandardMaterial3D.new(); panel.albedo_color = Color("#E6E4DC"); panel.roughness = .82
	var trim := StandardMaterial3D.new(); trim.albedo_color = Color("#2F3639"); trim.roughness = .6
	var accent := StandardMaterial3D.new(); accent.albedo_color = MHStyle.accent; accent.roughness = .5
	var frame := StandardMaterial3D.new(); frame.albedo_color = Color("#9AA3A8"); frame.metallic = .8; frame.roughness = .35
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(.72, .88, .95, .22)
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.roughness = .05
	glass_material.metallic_specular = .9
	glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for index in range(partitions.size()):
		var segment: Dictionary = partitions[index]
		var holder := Node3D.new()
		holder.name = "Partition_%d" % index
		holder.transform = partition_transform(segment)
		root.add_child(holder)
		var length := (segment.a as Vector2).distance_to(segment.b) + .02
		if bool(segment.get("glass", false)) and not bool(segment.door):
			# Glass: a brushed metal frame (posts, sill, head and a mid rail) round
			# two panes. Still solid to walk into.
			var frame_w := .06
			for side in [-1.0, 1.0]:
				_partition_box(holder, Vector3(frame_w, height, PARTITION_THICKNESS + .02), Vector3(side * (length - frame_w) * .5, height * .5, 0), frame, index, false)
			for rail_y in [.05, 1.0, height - .03]:
				_partition_box(holder, Vector3(length, .06 if rail_y > .1 else .1, PARTITION_THICKNESS + .02), Vector3(0, rail_y, 0), frame, index, false)
			_partition_box(holder, Vector3(length - frame_w * 2.0, height - .1, .03), Vector3(0, height * .5, 0), glass_material, index, true)
		elif bool(segment.get("half", false)) and not bool(segment.door):
			# Half and half: a solid panel to waist height with a sill, glass
			# above in the same brushed frame as the glass panel.
			var frame_w := .06
			var sill := 1.05
			_partition_box(holder, Vector3(length, sill, PARTITION_THICKNESS), Vector3(0, sill * .5, 0), panel, index, true)
			_partition_box(holder, Vector3(length, .12, PARTITION_THICKNESS + .02), Vector3(0, .06, 0), trim, index, false)
			_partition_box(holder, Vector3(length, .06, PARTITION_THICKNESS + .06), Vector3(0, sill + .03, 0), frame, index, false)
			for side in [-1.0, 1.0]:
				_partition_box(holder, Vector3(frame_w, height - sill, PARTITION_THICKNESS + .02), Vector3(side * (length - frame_w) * .5, sill + (height - sill) * .5, 0), frame, index, false)
			_partition_box(holder, Vector3(length, .06, PARTITION_THICKNESS + .02), Vector3(0, height - .03, 0), frame, index, false)
			_partition_box(holder, Vector3(length - frame_w * 2.0, height - sill - .1, .03), Vector3(0, sill + (height - sill) * .5, 0), glass_material, index, true)
		elif not bool(segment.door):
			_partition_box(holder, Vector3(length, height, PARTITION_THICKNESS), Vector3(0, height * .5, 0), panel, index, true)
			_partition_box(holder, Vector3(length, .12, PARTITION_THICKNESS + .02), Vector3(0, .06, 0), trim, index, false)
		else:
			# Door: two thin posts, a header, and a leaf that swings on its hinge.
			var post := .1
			var opening := length - post * 2.0
			for side in [-1.0, 1.0]:
				_partition_box(holder, Vector3(post, height, PARTITION_THICKNESS + .02), Vector3(side * (length - post) * .5, height * .5, 0), trim, index, true)
			_partition_box(holder, Vector3(opening, height - 2.1, PARTITION_THICKNESS), Vector3(0, 2.1 + (height - 2.1) * .5, 0), panel, index, true)
			var door := Node3D.new()
			door.set_script(PARTITION_DOOR_SCRIPT)
			door.position = Vector3(-opening * .5, 0, 0)   # hinge at one post
			holder.add_child(door)
			var leaf := Node3D.new()
			door.add_child(leaf)
			door.call("setup", leaf)
			var leaf_body: Node3D
			if bool(segment.get("glass", false)):
				# Glass door: a slim metal frame round one pane (the pane is what you click).
				var w := opening - .02
				for x in [.03, w - .03]:
					_partition_box(leaf, Vector3(.06, 2.06, .06), Vector3(x, 1.03, 0), frame, index, false)
				for y in [.03, 1.0, 2.03]:
					_partition_box(leaf, Vector3(w, .06, .06), Vector3(w * .5, y, 0), frame, index, false)
				leaf_body = _partition_box(leaf, Vector3(w - .08, 1.98, .03), Vector3(w * .5, 1.03, 0), glass_material, index, true)
			else:
				leaf_body = _partition_box(leaf, Vector3(opening - .02, 2.06, .05), Vector3(opening * .5, 1.04, 0), panel, index, true)
			leaf_body.set_meta("interaction_target", door)
			_partition_box(leaf, Vector3(.04, .3, .09), Vector3(opening - .12, 1.0, 0), accent, index, false)
		# Site plan: a dark line (orange for doors).
		var plan := MeshInstance3D.new()
		var plan_mesh := BoxMesh.new(); plan_mesh.size = Vector3(length, .04, .14); plan.mesh = plan_mesh
		var plan_material := StandardMaterial3D.new(); plan_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		plan_material.albedo_color = MHStyle.accent if bool(segment.door) else Color("#0E1417")
		plan.material_override = plan_material
		plan.position = Vector3(0, .12, 0)
		plan.add_to_group("habitat_plan")
		plan.visible = build_mode
		holder.add_child(plan)

func _partition_box(parent: Node3D, size: Vector3, at: Vector3, material: Material, index: int, solid: bool) -> Node3D:
	var body: Node3D = StaticBody3D.new() if solid else Node3D.new()
	body.position = at
	body.set_meta("partition_index", index)
	parent.add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new(); box.size = size; mesh.mesh = box
	mesh.material_override = material
	body.add_child(mesh)
	if solid:
		(body as StaticBody3D).collision_layer = 1
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new(); box_shape.size = size; shape.shape = box_shape
		body.add_child(shape)
	return body

## Record a valid door target in the shape the rebuild understands.
func _store_interior_door(target: Dictionary) -> void:
	if target.has("wall_a"):
		interior_doors.append({"wall_a": target.wall_a, "wall_b": target.wall_b})
		return
	var cell: Vector2i = target.get("cell", Vector2i.ZERO)
	var side: Vector2i = target.get("side", Vector2i.ZERO)
	if bool(_outline_attachment_for_face(cell, side).get("valid", false)):
		interior_doors.append({"outline_grid_cell": cell, "outline_grid_side": side})
	else:
		interior_doors.append(_canonical_interior_door(cell, side))

## Centre of a stored interior door on the ground plane.
func _interior_door_centre(data: Dictionary) -> Vector2:
	if data.has("wall_a"): return (data.wall_a + data.wall_b) * .5
	var cell: Vector2i = data.get("outline_grid_cell", data.get("cell", Vector2i.ZERO))
	var side: Vector2i = data.get("outline_grid_side", data.get("side", Vector2i.ZERO))
	return Vector2(cell.x * CELL + side.x * HALF_CELL, cell.y * CELL + side.y * HALF_CELL)

## Index of the interior door whose opening is within reach of a world
## point (aiming at the hatch or the wall right beside it); -1 if none.
func interior_door_index_near(point: Vector3) -> int:
	if point.y > habitat_base_y + ROOM_HEIGHT: return -1
	for index in range(interior_doors.size()):
		if _interior_door_centre(interior_doors[index]).distance_to(Vector2(point.x, point.z)) < 1.6: return index
	return -1

func remove_interior_door(index: int) -> void:
	if index < 0 or index >= interior_doors.size(): return
	interior_doors.remove_at(index)
	_rebuild()

## True when an interior door already joins rooms `first` and `second`.
func _rooms_have_door(first: Dictionary, second: Dictionary) -> bool:
	for data in interior_doors:
		var centre := _interior_door_centre(data)
		var touches_first := false
		var touches_second := false
		for offset in [Vector2(.6, 0), Vector2(-.6, 0), Vector2(0, .6), Vector2(0, -.6), Vector2(.45, .45), Vector2(-.45, -.45), Vector2(.45, -.45), Vector2(-.45, .45)]:
			var zone := _zone_at_point(centre + offset)
			if zone == first: touches_first = true
			elif zone == second: touches_second = true
		if touches_first and touches_second: return true
	return false

## After a room is placed: every room of a different purpose it now touches
## gets one door in the middle of their longest shared wall, so a new layout
## works without a trip to Interior mode. Returns the labels of rooms joined.
## Runs only on placement, so a door the player removes stays removed.
func _add_doors_for_new_room(zone: Dictionary) -> Array:
	# One door to get a new room connected: none if it already has a door to
	# something, otherwise the best neighbour (a corridor first, then the
	# longest shared wall). Any more doors are the player's choice (the
	# Interior door tool), as is moving this one (remove it, place another).
	var joined: Array = []
	if zones.find(zone) < 0 or not _doored_space(zone): return joined
	var mine := _door_outline(zone)
	var best := {}
	var best_score := -1.0
	for other in zones:
		if other == zone or not _doored_space(other) or str(other.kind) == str(zone.kind): continue
		if _rooms_have_door(zone, other): return joined
		var theirs := _door_outline(other)
		var best_length := 0.0
		var best_from := Vector2.ZERO
		var best_to := Vector2.ZERO
		for index in range(mine.size()):
			var a := mine[index]
			var b := mine[(index + 1) % mine.size()]
			var tangent := (b - a).normalized()
			for interval in _collinear_overlaps(a, b, theirs):
				if interval.y - interval.x > best_length:
					best_length = interval.y - interval.x
					best_from = a + tangent * interval.x
					best_to = a + tangent * interval.y
		if best_length < CELL - .01: continue
		var target := _door_target_on_wall(best_from, best_to)
		if target.is_empty(): continue
		if best_length > best_score:
			best_score = best_length
			best = {"target": target, "label": str(ZONE_TYPES[str(other.kind)].label)}
	if not best.is_empty():
		_store_interior_door(best.target)
		joined.append(best.label)
	return joined

## A valid 3 m door target on a shared wall from→to, as near its middle as
## the wall's cells allow; {} if none fits.
func _door_target_on_wall(from: Vector2, to: Vector2) -> Dictionary:
	var length := from.distance_to(to)
	var tangent := (to - from) / length
	var normal := Vector2(-tangent.y, tangent.x)
	var offsets: Array = [0.0]
	for step in range(1, ceili(length / CELL) + 1):
		offsets.append(step * CELL)
		offsets.append(-step * CELL)
	for offset in offsets:
		var along := length * .5 + float(offset)
		if along < HALF_CELL - .01 or along > length - HALF_CELL + .01: continue
		var point := from + tangent * along
		for face in [normal, -normal]:
			var on_face: Vector2 = point + face * .08
			var target := interior_door_from_world_point(Vector3(on_face.x, habitat_base_y + 1.4, on_face.y), Vector3(face.x, 0, face.y))
			if not target.is_empty() and interior_door_target_invalid_reason(target).is_empty(): return target
	return {}

## Placement follow-up: join the newest room to different neighbours.
func _after_room_placed() -> void:
	if _history.is_empty(): return
	var placed: Dictionary = _history.back().get("zone", {})
	# 6 Dec: only felt-need rooms bring their key machine; the rest come empty (room_types.gd).
	if MHRoomTypes.free_key(str(placed.get("kind", ""))): _place_key_piece(placed)
	_play_build_moment(placed)
	var joined := _hatch_corridor_ends(placed)
	for label in _add_doors_for_new_room(placed):
		if not joined.has(label): joined.append(label)
	if joined.is_empty(): return
	_rebuild()
	_flash_notice("info", "Door added", "Joined to %s. Remove it in Interior mode (X) if you want this wall sealed." % ", ".join(joined), false)

func interior_door_from_world_point(point: Vector3, normal: Vector3) -> Dictionary:
	var shared := _shared_outline_wall_at(Vector2(point.x, point.z))
	if not shared.is_empty(): return shared
	# Aiming at the floor by an open threshold (a corridor's open end, say):
	# the nearest cell edge within 0.7 m is the doorway.
	if normal.y > .7:
		var floor_cell := Vector2i(roundi(point.x / CELL), roundi(point.z / CELL))
		var offset := Vector2(point.x, point.z) - Vector2(floor_cell) * CELL
		var floor_side := Vector2i.ZERO
		if absf(offset.x) >= absf(offset.y) and absf(offset.x) > HALF_CELL - .7: floor_side = Vector2i(signi(roundi(signf(offset.x))), 0)
		elif absf(offset.y) > HALF_CELL - .7: floor_side = Vector2i(0, signi(roundi(signf(offset.y))))
		if floor_side == Vector2i.ZERO: return {}
		if floor_side.x < 0 or floor_side.y < 0: return {"cell": floor_cell + floor_side, "side": -floor_side}
		return {"cell": floor_cell, "side": floor_side}
	# A rendered wall has thickness, so its two faces return slightly different
	# hit positions. Use the hit face normal to identify the room-side cell first,
	# then canonicalise it; this makes aiming from either room target one opening.
	var hit_cell := Vector2i(roundi(point.x / CELL), roundi(point.z / CELL))
	if absf(normal.x) >= absf(normal.z):
		if normal.x > 0.0:
			return _grid_face_of({"cell": hit_cell + Vector2i(-1, 0), "side": Vector2i(1, 0)})
		return _grid_face_of({"cell": hit_cell, "side": Vector2i(1, 0)})
	if normal.z > 0.0:
		return _grid_face_of({"cell": hit_cell + Vector2i(0, -1), "side": Vector2i(0, 1)})
	return _grid_face_of({"cell": hit_cell, "side": Vector2i(0, 1)})

## A wall between a free-form room and a grid room (or vehicle bay) is the
## grid square's face toward the free-form room, whichever side it's on.
func _grid_face_of(target: Dictionary) -> Dictionary:
	var cell: Vector2i = target.cell
	var side: Vector2i = target.side
	if not _zone_at(cell).is_empty() or _zone_at(cell + side).is_empty(): return target
	if bool(_outline_attachment_for_face(cell + side, -side).get("valid", false)):
		return {"cell": cell + side, "side": -side}
	return target

func _prune_interior_doors() -> void:
	for index in range(interior_doors.size() - 1, -1, -1):
		var data := interior_doors[index] as Dictionary
		if data.has("wall_a"):
			var still_shared := _shared_outline_wall_at((data.wall_a + data.wall_b) * .5)
			if still_shared.is_empty() or still_shared.has("invalid"): interior_doors.remove_at(index)
			continue
		if data.has("outline_grid_cell"):
			var grid_cell: Vector2i = data.get("outline_grid_cell", Vector2i.ZERO)
			var grid_side: Vector2i = data.get("outline_grid_side", Vector2i.ZERO)
			var grid_zone := _zone_at(grid_cell)
			var attachment := _outline_attachment_for_face(grid_cell, grid_side)
			if grid_zone.is_empty() or not (_is_ordinary_room_kind(str(grid_zone.kind)) or str(grid_zone.kind) == "vehicle_bay") or not bool(attachment.get("valid", false)):
				interior_doors.remove_at(index)
			continue
		var cell: Vector2i = data.get("cell", Vector2i.ZERO)
		var side: Vector2i = data.get("side", Vector2i.ZERO)
		var first := _zone_at(cell)
		var second := _zone_at(cell + side)
		if first.is_empty() or second.is_empty() or not _is_habitat_zone(first) or not _is_habitat_zone(second) or first == second or str(first.kind) == "airlock" or str(second.kind) == "airlock":
			interior_doors.remove_at(index)

func _is_airlock_inner_doorway(cell: Vector2i,side: Vector2i) -> bool:
	for zone in zones:
		if str(zone.kind)!="airlock": continue
		if zone.has("angled_mount"): continue
		var outside:=_airlock_side(zone)
		var inner_cell:=_airlock_end(zone.cells,outside,false)
		# Check both directions so it remains correct even if construction order
		# or rendering order changes in the future.
		if cell==inner_cell-outside and side==outside: return true
		if cell==inner_cell and side==-outside: return true
	return false

func _build_airlock_zone(zone: Dictionary) -> void:
	var outside:=_airlock_side(zone)
	var cells:Array=zone.cells
	var outer_cell:=_airlock_end(cells,outside,true)
	var inner_cell:=_airlock_end(cells,outside,false)
	# Only the exterior threshold gets the showcase portal. The far end is a
	# compact framed inner hatch; together they form a sealed chamber up to 3 cells long.
	var outer_door:=_add_door(Vector3(outer_cell.x*CELL,0,outer_cell.y*CELL),outside,"OUTER",true)
	var inner_door:=_add_door(Vector3(inner_cell.x*CELL,0,inner_cell.y*CELL),-outside,"INNER",false)
	_airlock_inner_doors[zones.find(zone)] = {"door": inner_door, "into": inner_cell - outside}
	outer_door.set_partner(inner_door)
	inner_door.set_partner(outer_door)
	for cell in cells:
		var centre:=Vector3(cell.x*CELL,0,cell.y*CELL)
		_add_plan_tile(centre,ZONE_TYPES["airlock"].colour,"airlock")
		for side in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if side!=outside and side!=-outside: _add_exterior_wall(centre,side,"airlock",zone,not _is_habitat_zone(_zone_across(cell,side)))

func _build_vehicle_bay(zone: Dictionary) -> void:
	var outside:=_airlock_side(zone)
	var cells:Array=zone.cells
	# Find real zone-to-zone edges first.  Edges between cells in this same bay
	# are just its interior floorplan, never connections and never doors.
	var bay_doors: Array[AirlockDoor] = []
	for cell in zone.cells:
		var centre:=Vector3(cell.x*CELL,0,cell.y*CELL)
		_add_plan_tile(centre,ZONE_TYPES["vehicle_bay"].colour,"vehicle_bay")
		for side in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if side==outside: continue # The sealed, opening hangar door owns this face.
			if cell+side in cells: continue
			# An airlock's inner hatch opens straight into the bay.
			if _is_airlock_inner_doorway(cell, side): continue
			# Doors into the habitat are sealed personnel hatches, interlocked
			# with the hangar: a recorded door (placed automatically like any
			# room's, or by the player), or a corridor end meeting the bay.
			if _has_interior_door(cell, side) or _corridor_end_connects(cell, side):
				bay_doors.append(_add_door(centre,side,"BAY",true))
				continue
			# Shared walls are drawn once, by whichever side owns the edge,
			# exactly as between two rooms.
			if _should_build_wall(cell, side):
				_add_exterior_wall(centre,side,"vehicle_bay",zone,not _is_habitat_zone(_zone_across(cell,side)))
	var face:=_zone_face(zone,outside)
	var hangar:=AIRLOCK_DOOR.new(); hangar.position=face.position; hangar.rotation.y=_direction_yaw(outside); root.add_child(hangar)
	# The wide exterior hatch is interlocked with every internal bay door.
	# Internal doors may share the pressurised habitat, but all must close before
	# the hangar can open to Mars.
	hangar.setup("HANGAR",true,face.width,2.58); _add_door_plan_marker(hangar,"HANGAR",face.width-.4)
	_add_bay_ramp(face, outside)
	_bay_hangars.append({"zone": zone, "hangar": hangar})
	for bay_door in bay_doors:
		hangar.add_partner(bay_door)
		bay_door.add_partner(hangar)

func _build_solar(zone: Dictionary) -> void:
	var position := _site_ground(zone)
	var asset := _add_showcase(SHOWCASE_SOLAR,position,site_yaw(zone))
	# Dust and frost on the cells (weather_wear.gd), and a slab over the panels
	# to look at and brush clean.
	var overlay := WEATHER_WEAR.panel_material()
	for mesh in asset.find_children("Solar photovoltaic surface*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = overlay
	var slab := SOLAR_ARRAY_INTERACTABLE.new()
	slab.name = "SolarArray"
	slab.collision_layer = 1
	slab.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.9, .35, 1.15)
	shape.shape = box
	shape.position = Vector3(0, 1.45, .05)
	shape.rotation.x = -.6
	slab.add_child(shape)
	asset.add_child(slab)
	slab.setup(self, simulation()._room_key(zone), overlay)
	slab.set_meta("mk2_zone", str(zone.get("placement_id", "")))   # 6 Dec: E upgrades it to Mk II (scripts/machine_tiers.gd)
	# The visual comes from Blender; this small base prevents the player walking
	# through the mast without giving the solar panel an oversized collider. A
	# larger pad also makes its ground contact clear on uneven Mars terrain.
	_add_box(position+Vector3(0,.08,0),Vector3(1.75,.16,1.45),MHStyle.SEAL_DARK,true,"solar_base",true)
	_add_site_plan_tile(zone)

func _build_reactor(zone: Dictionary) -> void:
	_add_site_machine(zone, "surface_reactor", _site_ground(zone), Vector3(2.3, 2.1, 1.7))
	_add_site_plan_tile(zone)

func _build_ice_extractor(zone: Dictionary) -> void:
	_add_site_machine(zone, "ice_drill", _site_ground(zone), Vector3(2.2, 2.6, 1.5))
	_add_site_plan_tile(zone)
	if RODWELL.on(): _build_hose(zone)

## The Rodwell's heated hose to the base, along the ground (6 Dec).
func _build_hose(zone: Dictionary) -> void:
	var end := RODWELL.hose_end(self, zone)
	if is_inf(end.x): return
	var from2: Vector2 = site_point(zone)
	var from := Vector3(from2.x, 0, from2.y)
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(.12, .12, .13)
	mat.roughness = .8
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
	var steps := maxi(2, ceili(from.distance_to(end) / 2.0))
	for i in steps + 1:
		var p := from.lerp(end, float(i) / float(steps))
		mesh.surface_add_vertex(Vector3(p.x, _terrain_height(p) + .06, p.z))
	mesh.surface_end()
	var line := MeshInstance3D.new()
	line.name = "Hose"
	line.mesh = mesh
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(line)

func _build_regolith_intake(zone: Dictionary) -> void:
	_add_site_machine(zone, "regolith_intake", _site_ground(zone), Vector3(1.61, .62, 2.57))   # the chunk 3 intake, unfolded
	_add_site_plan_tile(zone)

## Its model is the regolith intake's until the air batch is modelled
## (docs/archive/design-notes/survival-systems.md §9).
func _build_atmosphere_processor(zone: Dictionary) -> void:
	_add_site_machine(zone, "atmosphere_processor", _site_ground(zone), Vector3(2.0, 1.2, 2.4))
	_add_site_plan_tile(zone)

## Where a site machine stands: its free position (on the ground, or on a
## roof), or the centre of its cell in older saves.
func site_point(zone: Dictionary) -> Vector2:
	if zone.has("at"): return zone.at
	var cell: Vector2i = zone.cells[0]
	return Vector2(cell.x * CELL, cell.y * CELL)

func _site_ground(zone: Dictionary) -> Vector3:
	var point := site_point(zone)
	var y := habitat_base_y + ROOF_TOP if zone.get("roof", false) else _terrain_height(Vector3(point.x, 0, point.y))
	return Vector3(point.x, y, point.y)

## A site machine's turn: free placements keep any angle; older ones face
## one of the four grid directions.
func site_yaw(zone: Dictionary) -> float:
	return float(zone.yaw) if zone.has("yaw") else _direction_yaw(_airlock_side(zone))

## The way a solar array faces, as a ground direction (for its output).
func solar_facing(zone: Dictionary) -> Vector2:
	if not zone.has("yaw"): return Vector2(_airlock_side(zone))
	return Vector2(sin(float(zone.yaw)), -cos(float(zone.yaw)))

func _add_site_plan_tile(zone: Dictionary) -> void:
	var point := site_point(zone)
	var size := float(FREE_SITE_KINDS.get(str(zone.kind), 1.4)) * 1.6 if zone.has("at") else CELL - .28
	var tile:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=Vector3(size,.045,size); tile.mesh=mesh
	var material:=StandardMaterial3D.new(); material.albedo_color=(ZONE_TYPES[str(zone.kind)].colour as Color).darkened(PLAN_TILE_SHADE); material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tile.material_override=material; tile.position=Vector3(point.x,habitat_base_y+(.2 if zone.get("roof", false) else .025),point.y); tile.rotation.y=site_yaw(zone) if zone.has("yaw") else 0.0
	tile.name=str(zone.kind)+"PlanTile"; tile.add_to_group("habitat_plan"); tile.visible=build_mode; root.add_child(tile)

## A reactor or ice extractor model on its cell, with a solid box to walk
## around and its interaction rig (switch state saved in the zone).
func _add_site_machine(zone: Dictionary, model_id: String, position: Vector3, size: Vector3) -> void:
	if not zone.has("placement_id"):
		var spot: Vector2i = Vector2i((site_point(zone) * 10.0).round()) if zone.has("at") else zone.cells[0]
		zone["placement_id"] = "zone_%s_%d_%d" % [str(zone.kind), spot.x, spot.y]
	var holder := Node3D.new()
	holder.name = "SiteMachine_%s" % model_id
	holder.position = position
	# Controls on the front (-Z) face the habitat, where the crew walk out from.
	var centre := Vector2.ZERO
	var count := 0
	for other in zones:
		if not _is_habitat_zone(other): continue
		for cell in other.get("cells", []):
			centre += Vector2(cell.x * CELL, cell.y * CELL); count += 1
	if count > 0:
		var towards := centre / count - Vector2(position.x, position.z)
		if towards.length() > .1: holder.rotation.y = atan2(-towards.x, -towards.y)
	if zone.has("yaw"): holder.rotation.y = float(zone.yaw)
	holder.set_meta("zone_placement_id", str(zone.placement_id))
	root.add_child(holder)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.add_to_group(str(zone.kind))
	holder.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new(); shape.size = size
	collision.shape = shape; collision.position.y = size.y * .5
	body.add_child(collision)
	var path := str(EquipmentCatalog.get_entry(model_id).get("asset_scene", ""))
	# The Rodwell's own well head (docs/archive/design-notes/asset-brief-water-food.md), once it's in.
	if str(zone.kind) == "ice_extractor" and RODWELL.on() and ResourceLoader.exists(RODWELL_MODEL): path = RODWELL_MODEL
	if not path.is_empty() and ResourceLoader.exists(path):
		var model := (load(path) as PackedScene).instantiate() as Node3D
		model.name = "Model"
		MHPalette.apply(model)   # house materials (docs/house-style.md)
		holder.add_child(model)
		if model.has_method("interaction_prompt"): body.set_meta("interaction_target", model)
	# 6 Dec: an ice extractor with nothing to say for itself still names itself,
	# so a Mk II upgrade (scripts/machine_tiers.gd) can be offered on it.
	if str(zone.kind) == "ice_extractor" and RODWELL.on():
		body.set_script(preload("res://scripts/rodwell_body.gd"))
		body.set("builder", self)
		body.set("zone", zone)
		body.set_meta("interaction_target", body)
	elif str(zone.kind) == "ice_extractor" and not body.has_meta("interaction_target"):
		body.set_script(preload("res://scripts/site_machine_body.gd"))
		body.set("label_text", "Ice extractor" + (" Mk II" if bool((zone.get("state", {}) as Dictionary).get("mk2", false)) else ""))

func _add_power_field_visual(cell: Vector2i, radius: float, connected: bool, parent: Node3D) -> void:
	# Visible only in build mode: a light, readable field boundary rather than a
	# physical cable. Existing source fields and the placement preview share it.
	var field := Node3D.new()
	field.name = "PowerField"
	field.position = Vector3(cell.x * CELL, _terrain_height(Vector3(cell.x * CELL, 0, cell.y * CELL)) + .11, cell.y * CELL)
	field.add_to_group("power_field_visual")
	field.visible = build_mode
	var tone := MHStyle.HOLO_VALID if connected else MHStyle.HOLO_INVALID
	var ring_mesh := ImmediateMesh.new()
	var ring_material := _holo_material(tone,.72)
	ring_mesh.surface_begin(Mesh.PRIMITIVE_LINES,ring_material)
	var segments := 72
	for index in range(segments):
		var a0 := TAU * float(index) / segments
		var a1 := TAU * float(index + 1) / segments
		ring_mesh.surface_add_vertex(Vector3(cos(a0) * radius,0,sin(a0) * radius))
		ring_mesh.surface_add_vertex(Vector3(cos(a1) * radius,0,sin(a1) * radius))
	ring_mesh.surface_end()
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.add_child(ring)
	var label := _label3d("POWER FIELD · %dm" % roundi(radius),20,tone,600)
	label.position = Vector3(0,.15,-radius)
	field.add_child(label)
	parent.add_child(field)

func _airlock_end(cells: Array,direction: Vector2i,outside: bool) -> Vector2i:
	var chosen:Vector2i=cells[0]
	for cell in cells:
		var dot: int=cell.x*direction.x+cell.y*direction.y
		var chosen_dot: int=chosen.x*direction.x+chosen.y*direction.y
		if (outside and dot>chosen_dot) or (not outside and dot<chosen_dot): chosen=cell
	return chosen

func _face_preview_cell(cells: Array,direction: Vector2i) -> Vector2i:
	return _airlock_end(cells,direction,true)

var _bay_hangars: Array = []          # {zone, hangar} for each vehicle bay this rebuild
var _airlock_inner_doors: Dictionary = {}   # airlock zone index -> {door, into: the cell it opens into}

## Each vehicle bay gets one door to a neighbour, once, like a newly placed
## room: new bays, and bays in older saves (which opened through a hatch that
## wasn't recorded, so the room next door could still build its wall over it).
## Marked on the zone, so a door the player removes stays removed.
func _ensure_bay_doors() -> void:
	for zone in zones:
		if str(zone.get("kind", "")) != "vehicle_bay" or bool(zone.get("doors_checked", false)): continue
		zone["doors_checked"] = true
		_add_doors_for_new_room(zone)

## The bay is an airlock to Mars: every hatch into it, including an airlock's
## inner hatch, is interlocked with its hangar door.
func _link_bay_airlocks() -> void:
	for entry in _bay_hangars:
		var cells: Array = (entry.zone as Dictionary).get("cells", [])
		for index in _airlock_inner_doors:
			var inner: Dictionary = _airlock_inner_doors[index]
			if not cells.has(inner.into): continue
			(entry.hangar as AirlockDoor).add_partner(inner.door)
			(inner.door as AirlockDoor).add_partner(entry.hangar)

## A plated ramp from the hangar door down to the ground, so the crew rover
## (scripts/crew_rover.gd) can drive in and out. Orange edge strips mark it.
func _add_bay_ramp(face: Dictionary, outside: Vector2i) -> void:
	var out := Vector3(outside.x, 0, outside.y)
	var top: Vector3 = face.position
	var far := top + out * 3.2
	far.y = _terrain_height(Vector3(far.x, 0, far.z)) - .02
	if top.y - far.y < .04: return
	var along := (top - far).normalized()
	var across := Vector3.UP.cross(along).normalized()
	var normal := along.cross(across).normalized()
	if normal.y < 0: normal = -normal
	var basis := Basis(across, normal, along)
	var width := float(face.width) - .2
	var length := top.distance_to(far)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.add_to_group("vehicle_bay_ramp")
	body.transform = Transform3D(basis, (top + far) * .5 - normal * .07)
	root.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, .14, length + .1)
	shape.shape = box
	body.add_child(shape)
	var deck := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = box.size
	deck.mesh = deck_mesh
	deck.material_override = MHGame.kit_material("seal")
	body.add_child(deck)
	var stripe_material := StandardMaterial3D.new()
	stripe_material.albedo_color = MHStyle.SAFETY_ORANGE
	stripe_material.roughness = .5
	for side in [-1.0, 1.0]:
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(.12, .02, length)
		stripe.mesh = stripe_mesh
		stripe.material_override = stripe_material
		stripe.position = Vector3(side * (width * .5 - .1), .08, 0)
		body.add_child(stripe)
	# Raised treads, so it reads as a ramp and not a slab.
	var tread_material := StandardMaterial3D.new()
	tread_material.albedo_color = MHStyle.FRAME_STEEL
	tread_material.metallic = .5
	tread_material.roughness = .4
	var count := int(length / .45)
	for i in count:
		var tread := MeshInstance3D.new()
		var tread_mesh := BoxMesh.new()
		tread_mesh.size = Vector3(width - .5, .025, .05)
		tread.mesh = tread_mesh
		tread.material_override = tread_material
		tread.position = Vector3(0, .08, -length * .5 + (i + .5) * length / count)
		body.add_child(tread)

func _zone_face(zone: Dictionary,direction: Vector2i) -> Dictionary:
	var cells:Array=zone.cells; var min_x: int=cells[0].x; var max_x: int=cells[0].x; var min_z: int=cells[0].y; var max_z: int=cells[0].y
	for cell in cells:
		min_x=mini(min_x,cell.x); max_x=maxi(max_x,cell.x); min_z=mini(min_z,cell.y); max_z=maxi(max_z,cell.y)
	if direction.x!=0:
		return {"position":Vector3((max_x if direction.x>0 else min_x)*CELL+direction.x*CELL*.5,habitat_base_y,(float(min_z+max_z)*.5)*CELL),"width":float(max_z-min_z+1)*CELL-.28}
	return {"position":Vector3((float(min_x+max_x)*.5)*CELL,habitat_base_y,(max_z if direction.y>0 else min_z)*CELL+direction.y*CELL*.5),"width":float(max_x-min_x+1)*CELL-.28}

func _add_exterior_wall(centre: Vector3,side: Vector2i,zone_kind: String,zone: Dictionary,facing_mars := true) -> void:
	if facing_mars and _hull_bay_can_glaze(zone_kind):
		var mid := Vector2(centre.x + side.x * HALF_CELL, centre.z + side.y * HALF_CELL)
		if _register_hull_bay(mid, Vector2(-side.y, side.x), Vector2(side.x, side.y), CELL, zone_kind):
			_add_exterior_safety_light(centre, side)
			return
	if not facing_mars and _inner_bay_can_glaze(zone_kind, str(_zone_across(Vector2i(roundi(centre.x / CELL), roundi(centre.z / CELL)), side).get("kind", ""))):
		var mid := Vector2(centre.x + side.x * HALF_CELL, centre.z + side.y * HALF_CELL)
		if _register_inner_bay(mid, Vector2(-side.y, side.x), Vector2(side.x, side.y), CELL):
			return
	var wall_position:=centre+Vector3(side.x*CELL*.5,habitat_base_y+1.45,side.y*CELL*.5)
	var wall_size:=Vector3(.16,2.9,CELL) if side.x!=0 else Vector3(CELL,2.9,.16)
	# The collision box is centred at half wall height, while the Blender wall
	# kit is exported with its base at y=0.  Giving both the same position was
	# lifting the visible panel by 1.45 m above its collision and the roof.
	# Corridors need the same exterior panel bays as rooms.  Skipping them was
	# leaving their long outer faces as untextured backing boxes.
	_add_showcase(SHOWCASE_WALL,Vector3(wall_position.x,habitat_base_y,wall_position.z),_wall_yaw(side))
	# A slightly-overlapping backing closes the tiny seams between independently
	# placed wall bays. It sits behind the kit surface, so panels and windows stay
	# visible while there is never a line of exposed Mars through the hull.
	var backing_size:=wall_size
	if side.x!=0: backing_size.z+=.14
	else: backing_size.x+=.14
	var backing_position:=wall_position-Vector3(side.x*.035,0,side.y*.035)
	_add_box(backing_position,backing_size,MHStyle.STRUCTURAL_WHITE,true,"habitat_wall",true)
	if facing_mars: _add_exterior_safety_light(centre, side)

func _add_exterior_safety_light(centre: Vector3, side: Vector2i) -> void:
	# A modest no-shadow flood on every exposed wall bay gives an even perimeter
	# wash. The earlier alternating pattern made light look direction-dependent.
	var fixture := Node3D.new()
	fixture.name = "ExteriorSafetyLight"
	fixture.position = centre + Vector3(side.x * (CELL * .5 + .06), habitat_base_y + 2.36, side.y * (CELL * .5 + .06))
	root.add_child(fixture)
	var lens := MeshInstance3D.new()
	var lens_mesh := BoxMesh.new()
	lens_mesh.size = Vector3(.50, .16, .07) if side.x == 0 else Vector3(.07, .16, .50)
	lens.mesh = lens_mesh
	var lens_material := StandardMaterial3D.new()
	lens_material.albedo_color = Color("#F6E6B9")
	lens_material.emission_enabled = true
	lens_material.emission = Color("#FFE7AC")
	lens_material.emission_energy_multiplier = 2.0
	lens.material_override = lens_material
	# The physical fixture is useful in exploration but reads as noisy loose
	# rectangles in the blueprint view. Keep the actual OmniLight active while
	# hiding only this visible lens in build mode.
	lens.add_to_group("build_hidden_light_fixture")
	lens.add_to_group("grid_powered_light")
	lens.set_meta("grid_emission_on", Color("#FFE7AC"))
	lens.set_meta("grid_emission_off", Color("#293034"))
	fixture.add_child(lens)
	var flood := OmniLight3D.new()
	flood.light_color = Color("#FFE2A1")
	flood.light_energy = 2.2
	flood.omni_range = 5.4
	flood.shadow_enabled = false
	flood.add_to_group("grid_powered_light")
	flood.set_meta("grid_light_energy", flood.light_energy)
	fixture.add_child(flood)

func _airlock_side(zone: Dictionary) -> Vector2i:
	return zone.get("door_direction",Vector2i(0,-1))

## A short bar across the wall at every door, shown only on the site plan, so
## the plan says which spaces connect.
func _add_door_plan_marker(door: Node3D, door_name: String, width := CELL - .6) -> void:
	FLOOR_PLAN.door(self, door, door_name, width)

func _add_door(centre: Vector3,side: Vector2i,door_name := "AIRLOCK",show_surround := true) -> AirlockDoor:
	var position:=centre+Vector3(side.x*CELL*.5,habitat_base_y,side.y*CELL*.5)
	if show_surround: _add_showcase(SHOWCASE_AIRLOCK,position,_direction_yaw(side))
	var door:=AIRLOCK_DOOR.new(); door.position=position; door.rotation.y=_direction_yaw(side); root.add_child(door)
	# The exterior has the Blender surround. Give the far/inner threshold a
	# compact frame of its own so it is visibly an actual hatch, not a panel.
	door.setup(door_name,not show_surround)
	_add_door_plan_marker(door, door_name)
	return door

func _corridor_yaw(zone: Dictionary) -> float:
	# The imported corridor kit opens at its local front/back (north/south when
	# yaw is zero). A one-cell run has no drag axis, so it deliberately uses the
	# selected R-facing stored on the zone; longer runs still infer their axis.
	return PI*.5 if _corridor_axis(zone).x != 0 else 0.0

func _corridor_axis(zone: Dictionary) -> Vector2i:
	var cells: Array = zone.cells
	if cells.size()>1:
		return Vector2i(1,0) if cells[0].x != cells[cells.size()-1].x else Vector2i(0,1)
	var direction: Vector2i = zone.get("door_direction", Vector2i(0,-1))
	return Vector2i(1,0) if direction.x != 0 else Vector2i(0,1)

## A corridor's cells are kept in path order (an older save's straight run
## already is), so its ends are its first and last cells.
func _corridor_in_path_order(zone: Dictionary) -> bool:
	var cells: Array = zone.get("cells", [])
	for index in range(1, cells.size()):
		var step: Vector2i = cells[index] - cells[index - 1]
		if absi(step.x) + absi(step.y) != 1: return false
	return true

## The faces of this cell that are a corridor end: the far face of an end
## cell, along the path. A one-cell corridor opens both ways along its facing.
func _corridor_end_faces(zone: Dictionary, cell: Vector2i) -> Array:
	var cells: Array = zone.get("cells", [])
	var index := cells.find(cell)
	if index < 0: return []
	if cells.size() == 1 or not _corridor_in_path_order(zone):
		# Older pieces out of path order keep the old rule: open along the run.
		var axis := _corridor_axis(zone)
		return [axis, -axis]
	var faces: Array = []
	if index == 0: faces.append(cells[0] - cells[1])
	if index == cells.size() - 1: faces.append(cells[index] - cells[index - 1])
	return faces

## Both ends of a corridor: [[cell, side], ...].
func _corridor_ends(zone: Dictionary) -> Array:
	var out: Array = []
	var cells: Array = zone.get("cells", [])
	if cells.is_empty(): return out
	for cell in ([cells[0]] if cells.size() == 1 else [cells[0], cells.back()]):
		for side in _corridor_end_faces(zone, cell): out.append([cell, side])
	return out

## Whether the wall on this face is open: a corridor end, a door or an
## airlock's inner doorway (the site plan's floor plan leaves these undrawn).
func face_is_open(cell: Vector2i, side: Vector2i) -> bool:
	return _corridor_end_connects(cell, side) or _has_interior_door(cell, side) or _is_airlock_inner_doorway(cell, side)

func _corridor_touches_airlock(cells: Array) -> bool:
	for cell in cells:
		for side in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if _is_airlock_inner_doorway(cell,side): return true
	return false

func _wall_yaw(side: Vector2i) -> float:
	# The Blender wall has an exterior face. Opposite boundaries need an actual
	# 180-degree reversal, not merely the same yaw, or half the base shows its
	# plain interior back panel.
	if side==Vector2i(0,-1): return 0.0
	if side==Vector2i(1,0): return PI*.5
	if side==Vector2i(0,1): return PI
	return -PI*.5

func _add_showcase(scene: PackedScene,position: Vector3,yaw := 0.0,model_scale := Vector3.ONE) -> Node3D:
	var asset:=scene.instantiate() as Node3D
	asset.position=position
	asset.rotation.y=yaw
	asset.scale=model_scale
	asset.add_to_group("habitat_showcase_visual")
	MHGame.apply_kit_materials(asset)
	root.add_child(asset)
	return asset

func _add_plan_tile(centre: Vector3,colour: Color,zone_kind: String) -> void:
	var tile:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=Vector3(CELL-.28,.045,CELL-.28); tile.mesh=mesh
	var material:=StandardMaterial3D.new(); material.albedo_color=colour.darkened(PLAN_TILE_SHADE); material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tile.material_override=material; tile.position=centre+Vector3(0,habitat_base_y+.025,0); tile.name=zone_kind+"PlanTile"; tile.add_to_group("habitat_plan"); tile.visible=build_mode; root.add_child(tile)

func _add_box(position: Vector3,size: Vector3,colour: Color,solid: bool,group := "",show_visual := true) -> void:
	var body:=StaticBody3D.new(); body.position=position; body.collision_layer=1; body.collision_mask=1; if not group.is_empty(): body.add_to_group(group); root.add_child(body)
	if show_visual:
		var visual:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=size; visual.mesh=mesh
		var material: StandardMaterial3D
		match group:
			"habitat_floor": material = _deck_material(colour)
			"habitat_roof": material = _ceiling_material()
			_: material = StandardMaterial3D.new(); material.albedo_color=colour; material.roughness=.70
		visual.material_override=material; body.add_child(visual)
	if solid: var collision:=CollisionShape3D.new(); var shape:=BoxShape3D.new(); shape.size=size; collision.shape=shape; body.add_child(collision)


# ---------- house-style floor and ceiling (docs/house-style.md) ----------
# A graphite deck in 1.5 m plates with a hint of the room's colour, and a white
# ceiling in panels: both drawn by a small tiling texture in world space, so
# seams line up across rooms. Shared per colour.
static var _decks := {}
static var _ceiling: StandardMaterial3D
static var _plate_texture: ImageTexture

static func _plate_lines() -> ImageTexture:
	if _plate_texture != null: return _plate_texture
	var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
	image.fill(Color(1, 1, 1))
	for i in 64:
		for edge in [0, 1, 63]:
			image.set_pixel(i, edge, Color(.72, .72, .72)); image.set_pixel(edge, i, Color(.72, .72, .72))
	# Small fixings near each corner.
	for c in [Vector2i(5, 5), Vector2i(58, 5), Vector2i(5, 58), Vector2i(58, 58)]:
		image.set_pixelv(c, Color(.8, .8, .8))
	image.generate_mipmaps()
	_plate_texture = ImageTexture.create_from_image(image)
	return _plate_texture

static func _deck_material(room_colour: Color) -> StandardMaterial3D:
	var key := room_colour.to_html(false)
	if _decks.has(key): return _decks[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#5A666C").lerp(room_colour, .16)
	m.albedo_texture = _plate_lines()
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(1, 1, 1) / 1.5
	m.roughness = .62
	m.metallic = .1
	_decks[key] = m
	return m

static func _ceiling_material() -> StandardMaterial3D:
	if _ceiling != null: return _ceiling
	_ceiling = StandardMaterial3D.new()
	_ceiling.albedo_color = Color("#E3E7E5")
	_ceiling.albedo_texture = _plate_lines()
	_ceiling.uv1_triplanar = true
	_ceiling.uv1_world_triplanar = true
	_ceiling.uv1_scale = Vector3(1, 1, 1) / 1.5
	_ceiling.roughness = .58
	return _ceiling

func _add_glass_box(position: Vector3,size: Vector3,colour: Color,solid: bool,group := "") -> void:
	var body:=StaticBody3D.new(); body.position=position; body.collision_layer=1; if not group.is_empty(): body.add_to_group(group); root.add_child(body)
	var visual:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=size; visual.mesh=mesh; var material:=StandardMaterial3D.new(); material.albedo_color=colour; material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; material.roughness=.18; material.metallic=.15; visual.material_override=material; body.add_child(visual)
	if solid: var collision:=CollisionShape3D.new(); var shape:=BoxShape3D.new(); shape.size=size; collision.shape=shape; body.add_child(collision)

func _add_zone_label(zone: Dictionary) -> void:
	var cells:Array=zone.cells; var centre:=Vector3.ZERO
	if zone.has("angled_mount"):
		var mount: Dictionary = zone.get("angled_mount", {})
		var mount_position: Vector2 = mount.get("position", Vector2.ZERO)
		var outward: Vector2 = mount.get("outward", Vector2.UP)
		var run := float(mount.get("length", CELL)) * .5
		centre = Vector3(mount_position.x + outward.x * run, 0, mount_position.y + outward.y * run)
	elif zone.has("outline"):
		var outline := zone_outline(zone)
		for point in outline: centre += Vector3(point.x, 0, point.y)
		centre /= outline.size()
	elif zone.has("at"):
		var spot := site_point(zone)
		centre = Vector3(spot.x, ROOF_TOP if zone.get("roof", false) else 0.0, spot.y)
	else:
		for cell in cells: centre+=Vector3(cell.x*CELL,0,cell.y*CELL)
		centre/=cells.size()
	var label:=_label3d(str(ZONE_TYPES[zone.kind].label).to_upper(),40,MHStyle.INK_100); label.position=centre+Vector3(0,habitat_base_y+.4,0); label.offset=Vector2(0,22); label.visible=build_mode; label.add_to_group("zone_label"); root.add_child(label)
	var size_text := "%d CELLS" % cells.size() if not zone.has("angled_mount") else "ANGLED · %.1f m" % float(zone.angled_mount.get("length", CELL))
	if zone.has("at"): size_text = "ON THE ROOF" if zone.get("roof", false) else "%d°" % posmod(roundi(rad_to_deg(site_yaw(zone))), 360)
	var detail:=_label3d("%s · %s" % [size_text,MHStyle.kg(int(zone.cost))],28,plan_colour(str(zone.kind)).lightened(.35),600); detail.font=MHStyle.font(600,true,1); detail.position=centre+Vector3(0,habitat_base_y+.4,0); detail.offset=Vector2(0,-24); detail.visible=build_mode; detail.add_to_group("zone_label"); root.add_child(detail)
	# 6 Dec: an empty room says what it's missing (scripts/room_types.gd missing_key).
	var missing := MHRoomTypes.missing_key(str(zone.kind), self, zone)
	if not missing.is_empty():
		var warn:=_label3d("NO %s YET" % MHRoomTypes.key_label(str(zone.kind)).to_upper(),24,MHStyle.WARN,600); warn.position=centre+Vector3(0,habitat_base_y+.4,0); warn.offset=Vector2(0,-60); warn.visible=build_mode; warn.add_to_group("zone_label"); root.add_child(warn)

## 6 Dec: inside a room with no key machine, a faint footprint where it would
## stand (the spot _place_key_piece would pick), till you place one.
func _add_key_outlines() -> void:
	for old in get_tree().get_nodes_in_group("key_outline"): old.queue_free()
	if display_only or not MHRoomTypes.gated(): return
	for zone in zones:
		var kind := str(zone.get("kind", ""))
		if MHRoomTypes.missing_key(kind, self, zone).is_empty(): continue
		var id := MHRoomTypes.key_of(kind)
		var entry := EquipmentCatalog.get_entry(id)
		if entry.is_empty(): continue
		var spot := _key_spot(zone, id, str(entry.get("placement", "floor")) == "floor_wall")
		if spot.is_empty(): continue
		var size := _free_interior_size(entry)
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(size.x, .012, size.z)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(MHStyle.INFO, .16)
		box.material = mat
		mesh.mesh = box
		mesh.position = (spot.position as Vector3) + Vector3(0, .02, 0)
		mesh.rotation.y = float(spot.yaw)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.add_to_group("key_outline")
		root.add_child(mesh)

func _set_build_view(show_plan: bool) -> void:
	# Exterior build is deliberately schematic. Hide every rendered habitat,
	# interior-equipment and surface-prop visual first; only plan layers below
	# are allowed back in. This avoids slowly accumulating exceptions such as
	# wall lamps, supports, doors or imported model parts leaking into the map.
	for visual_root in [root, furnishing, surface_furnishing]:
		_set_visual_children(visual_root, not show_plan)
	for plan in get_tree().get_nodes_in_group("habitat_plan"):
		plan.visible=show_plan
		_set_visual_children(plan,show_plan)
	for label in get_tree().get_nodes_in_group("zone_label"): label.visible=show_plan
	for field in get_tree().get_nodes_in_group("power_field_visual"): field.visible=show_plan
	for overlay in get_tree().get_nodes_in_group("site_plan_overlay"): overlay.visible=show_plan

func _set_visual_children(node: Node,visible: bool) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).visible=visible
	for child in node.get_children():
		_set_visual_children(child,visible)

func _proposed_base_y(cells: Array) -> float:
	# The first painted area sets the level datum. We use its highest sampled
	# point, then later validate additions against that datum.
	if not is_inside_tree():
		return .35
	# A first room in a trench stands on its floor.
	if cells.all(func(c): return TRENCHES.in_trench(trenches, c)): return -TRENCHES.DEPTH + .35
	var highest := -INF   # (not -0.5: ground below zero is real, 2 Dec playtest)
	for cell in cells:
		highest=maxf(highest,_cell_highest_terrain(cell))
	if is_inf(highest): return .35
	return highest+.35

func _cell_highest_terrain(cell: Vector2i) -> float:
	var highest := -INF   # (not -0.5: ground below zero is real, 2 Dec playtest)
	var centre := Vector3(cell.x*CELL,0,cell.y*CELL)
	# A 4×4 grid (about 0.9 m apart) plus the centre: the ground's points are
	# 2 m apart, so five samples could miss one rising through the floor (29 Nov).
	highest = maxf(highest, _terrain_height(centre))
	for ix in 4:
		for iz in 4:
			highest = maxf(highest, _terrain_height(centre + Vector3(-1.32 + ix * .88, 0, -1.32 + iz * .88)))
	return highest

func _terrain_height(point: Vector3) -> float:
	# The site ground is generated from MHSiteTerrain's height function, so
	# read it directly: exact, and never fooled by placed equipment or by a
	# ray slipping through a mesh vertex.
	return MHSiteTerrain.height(point.x, point.z)

func _build_foundation_supports() -> void:
	# Purposeful pylons only at exposed outer corners, rather than a post under
	# every cell. They appear only where the raised platform needs them.
	# 6 Dec playtest: only rooms and corridors stand on a raised floor. Machines
	# (solar, the regolith intake...) sit on the ground, and their cells once got
	# a pier at each corner, built up to the hab's floor height.
	var points:Dictionary={}
	for zone in zones:
		if zone.has("outline") or not BASES.is_room(zone): continue
		for cell in zone.cells:
			for x_sign in [-1,1]:
				for z_sign in [-1,1]: points[Vector2i(cell.x*2+x_sign,cell.y*2+z_sign)]=true
	for key in points:
		var point:Vector2i=key
		var low_x:=floori(float(point.x)/2.0); var high_x:=ceili(float(point.x)/2.0)
		var low_z:=floori(float(point.y)/2.0); var high_z:=ceili(float(point.y)/2.0)
		var around=[Vector2i(low_x,low_z),Vector2i(low_x,high_z),Vector2i(high_x,low_z),Vector2i(high_x,high_z)]
		var count:=0
		for cell in around:
			if BASES.is_room(_zone_at(cell)): count+=1
		if count==1 or count==3:
			var position:=Vector3(point.x*CELL*.5,0,point.y*CELL*.5)
			var ground:=_terrain_height(position)
			habitat_base_y = -INF
			for cell in around:
				var over := _zone_at(cell)
				if BASES.is_room(over) and not over.has("rise"): habitat_base_y = maxf(habitat_base_y, BASES.zone_y(self, over))
			if is_inf(habitat_base_y): continue
			if habitat_base_y-ground>.42: _add_support(position,ground)

func _add_support(point: Vector3,ground: float) -> void:
	var height:=habitat_base_y-ground
	var support:=StaticBody3D.new()
	support.position=Vector3(point.x,ground+height*.5,point.z)
	support.collision_layer=1
	root.add_child(support)
	var pylon:=CylinderMesh.new(); pylon.top_radius=.17; pylon.bottom_radius=.30; pylon.height=height
	var visual:=MeshInstance3D.new(); visual.mesh=pylon
	var material:=StandardMaterial3D.new(); material.albedo_color=MHStyle.FRAME_STEEL; material.metallic=.65; material.roughness=.38; visual.material_override=material; support.add_child(visual)
	var collision:=CollisionShape3D.new(); var shape:=CylinderShape3D.new(); shape.radius=.30; shape.height=height; collision.shape=shape; support.add_child(collision)
	_add_box(Vector3(point.x,habitat_base_y-.17,point.z),Vector3(.78,.12,.78),MHStyle.SEAL_DARK,true,"habitat_support")
	_add_box(Vector3(point.x,ground+.08,point.z),Vector3(.62,.16,.62),MHStyle.SEAL_DARK.darkened(.3),true,"habitat_support")

func _remove_at(cell: Vector2i) -> void:
	# A roof ladder or wall shielding by the outside wall under the cursor.
	var at_mouse := _world_point_at_mouse(habitat_base_y)
	if not is_inf(at_mouse.x):
		for index in range(wall_upgrades.size()):
			var record: Dictionary = wall_upgrades[index]
			if str(record.kind) in ["ladder", "regolith", "water"] and (record.mid as Vector2).distance_to(Vector2(at_mouse.x, at_mouse.z)) < (1.3 if str(record.kind) == "ladder" else .8):
				var spec: Dictionary = WALL_UPGRADES.spec(str(record.kind))
				remove_upgrade(index)
				_flash_notice("valid", "Removed", "%s · +%s cargo returned." % [str(spec.label), MHStyle.kg(int(spec.cargo))])
				return
	# Solar on a roof, under the cursor at roof height.
	var at_roof := _world_point_at_mouse(habitat_base_y + ROOF_TOP)
	if not is_inf(at_roof.x):
		for index in range(zones.size() - 1, -1, -1):
			var roof_zone: Dictionary = zones[index]
			if roof_zone.get("roof", false) and (roof_zone.at as Vector2).distance_to(Vector2(at_roof.x, at_roof.z)) <= float(FREE_SITE_KINDS.solar):
				var refund := int(roof_zone.cost)
				zones.remove_at(index)
				_rebuild()
				_flash_notice("valid", "Removed", "Roof solar array · +%s cargo returned." % MHStyle.kg(refund))
				return
	# Furniture comes out before the room around it.
	var item:=remove_equipment_at(cell)
	if not item.is_empty():
		var entry:=EquipmentCatalog.get_entry(str(item.id))
		_flash_notice("valid","Removed","%s · +%s cargo returned." % [entry.get("label",item.id),MHStyle.kg(int(entry.get("cargo_cost",0)))])
		return
	var mouse_point := _world_point_at_mouse(habitat_base_y)
	var selected_zone := _zone_at_point(Vector2(mouse_point.x, mouse_point.z)) if not is_inf(mouse_point.x) else _zone_at(cell)
	for index in range(zones.size()-1,-1,-1):
		if zones[index] == selected_zone:
			if bool(zones[index].get("carried", false)) and BUILD_RULES.stage(self) != "set_down":
				_take_core_down(index)
				return
			# In the story game the pad's not on the bar (build_rules.gd offered),
			# so one placed before that rule can still be taken up (23 Nov).
			if str(zones[index].kind) == "landing_pad" and bool(zones[index].get("down", false)) and not BUILD_RULES.slice(self):
				_flash_notice("invalid", "The pad stays", "The crew's landing pad is down: this is the main base.")
				return
			var refund:=int(zones[index].cost)
			zones.remove_at(index)
			if zones.is_empty(): habitat_base_y=.35
			refund+=_prune_equipment()
			_rebuild()
			_flash_notice("valid","Removed","+%s cargo returned." % MHStyle.kg(refund))
			return
	# An empty trench (or its ramp) is filled back in.
	for index in range(trenches.size() - 1, -1, -1):
		var trench: Dictionary = trenches[index]
		if not ((trench.cells as Array).has(cell) or TRENCHES.ramp_cells(trench).has(cell)): continue
		if zones.any(func(z): return (z.get("cells", []) as Array).any(func(c): return (trench.cells as Array).has(c))):
			_flash_notice("invalid", "Can't fill it in", "Remove the rooms in the trench first.")
			return
		trenches.remove_at(index)
		_rebuild()
		_flash_notice("valid", "Trench filled in", "The ground is back as it was.")
		return

func _undo() -> void:
	if BUILD_RULES.stage(self)=="set_down": lesson_done["door"]=true
	# Walk back through placements, skipping any already removed by hand.
	while not _history.is_empty():
		var step:Dictionary=_history.pop_back()
		if step.type=="trench":
			if not trenches.has(step.trench): continue
			if zones.any(func(z): return (z.get("cells", []) as Array).any(func(c): return (step.trench.cells as Array).has(c))): continue
			trenches.erase(step.trench)
			_rebuild()
			_flash_notice("info","Undone","Trench filled in.")
			return
		if step.type=="window":
			var window_index:=_window_index_at(step.window.mid,step.window.dir)
			if window_index<0: continue
			hull_windows.remove_at(window_index)
			_rebuild()
			_flash_notice("info","Undone","Window removed · +%s cargo returned." % MHStyle.kg(window_cargo()))
			return
		if step.type=="equipment":
			var item:=equipment_at(step.cell)
			if item.is_empty() or str(item.id)!=str(step.id): continue
			remove_equipment_at(step.cell)
			var entry:=EquipmentCatalog.get_entry(str(step.id))
			_flash_notice("info","Undone","%s removed · +%s cargo returned." % [entry.get("label",step.id),MHStyle.kg(int(entry.get("cargo_cost",0)))])
			return
		if step.type=="interior":
			if _undo_interior(step): return
			continue
		if step.type=="reassign":
			if not zones.has(step.zone): continue
			var was_label:=str(ZONE_TYPES[str(step.zone.kind)].label)
			step.zone.kind=str(step.was)
			step.zone.cost=int(step.was_cost)
			_rebuild()
			_flash_notice("info","Undone","%s is %s again (anything that didn't fit stays removed)." % [was_label, str(ZONE_TYPES[str(step.was)].label)])
			return
		if step.type=="partition":
			# Drawn in Interior mode, undone here too, in order.
			var panel:=partition_index(step.segment)
			if panel<0: continue
			if step.has("was_door"):   # a changed panel goes back
				partitions[panel].door=bool(step.was_door)
				partitions[panel].glass=bool(step.get("was_glass",false))
				partitions[panel].half=bool(step.get("was_half",false))
			else: partitions.remove_at(panel)   # a new panel is removed
			_rebuild()
			_flash_notice("info","Undone","Partition change undone.")
			return
		if not step.has("zone"): continue   # nothing this undo knows how to take back
		var index:=zones.find(step.zone)
		if index<0: continue
		_undo_zone(index)
		return
	# Only what you built since loading is undone; never rooms you didn't just
	# place (it used to take the last room, starting rooms and saved ones too).
	_flash_notice("info","Nothing to undo","Ctrl+Z takes back what you've built since loading. Use Remove (X) for older rooms.")

func _undo_zone(index: int) -> void:
	var zone:Dictionary=zones[index]
	if zone.has("undo_restore"):
		# This room grew by merging; undo returns it to its earlier shape.
		var restored: Dictionary = zone.undo_restore
		zones[index] = restored
		var merge_refund := int(zone.cost) - int(restored.cost)
		_rebuild()
		_flash_notice("info","Undone","%s returned to its earlier shape · +%s cargo returned." % [ZONE_TYPES[zone.kind].label,MHStyle.kg(merge_refund)])
		return
	zones.remove_at(index)
	if zones.is_empty(): habitat_base_y=.35
	var refund:=int(zone.cost)+_prune_equipment()
	_rebuild()
	_flash_notice("info","Undone","%s removed · +%s cargo returned." % [ZONE_TYPES[zone.kind].label,MHStyle.kg(refund)])

func _zone_cost(cells: Array) -> int:
	var rules_cost := BUILD_RULES.cost(self, kind)
	return rules_cost if rules_cost >= 0 else cell_cost(kind)*cells.size()

## Landed cargo (kg) for one 3 x 3 m cell of a room type, or one solar array,
## reactor or ice extractor, from the balance spreadsheet.
func cell_cost(zone_kind: String) -> int:
	if zone_kind == "trench": return 0   # dug on site, nothing from Earth
	if zone_kind == "landing_pad": return regolith_kg(int(ZONE_TYPES.landing_pad.cost))   # printed regolith, a little Earth binder
	if zone_kind in SITE_UPGRADES: return regolith_kg(int(WALL_UPGRADES.spec(str(SITE_UPGRADES[zone_kind])).cargo))
	var site_item: String = {"solar": "solar_array", "reactor": "surface_reactor", "ice_extractor": "ice_drill", "regolith_intake": "regolith_intake", "atmosphere_processor": "atmosphere_processor"}.get(zone_kind, "")
	if not site_item.is_empty(): return int(MHResources.item_value(site_item, "cargo_kg", 300.0))
	return regolith_kg(int(MHResources.room(zone_kind).get("cargo_kg_per_cell", 800.0)))

## 23 Nov: under chapter rules the site plan is paid in regolith from the
## intake, not Earth cargo: a room cell is about 25 kg (800 kg of cargo
## before), so building the base never holds you back. Iron and salvage pay
## for what goes inside (the Print Shop). Other rules keep the cargo numbers.
const REGOLITH_PER_CARGO_KG := 25.0 / 800.0
static func regolith_kg(cargo: int) -> int:
	if cargo <= 0 or not MHChapterOne.on(): return cargo
	return maxi(1, roundi(cargo * REGOLITH_PER_CARGO_KG))

## Furniture and equipment: under chapter rules they cost iron and salvage
## at the Print Shop (or come from stock), never site-plan regolith.
func item_earth_cost(id: String) -> int:
	if MHChapterOne.on(): return 0
	return earth_cost(int(EquipmentCatalog.get_entry(id).get("cargo_cost", 0)), item_printable(id))

## Why the site plan can't afford it.
static func short_note() -> String:
	return "Not enough regolith: the intake makes more" if MHChapterOne.on() else "Not enough cargo left"

static func window_cargo() -> int:
	return regolith_kg(int(MHResources.setting("window_cargo_kg", 150.0)))

## A saved zone's cargo at today's balance numbers (older saves used other costs).
func _recompute_zone_cost(zone: Dictionary) -> void:
	var zone_kind := str(zone.get("kind", ""))
	if bool(zone.get("carried", false)) or bool(zone.get("kit", false)): zone["cost"] = 0; return   # the walker's module came whole (and A6's first Quarters liner)
	if zone.has("angled_mount"):
		zone["cost"] = cell_cost(zone_kind) * (_angled_corridor_bays(float(zone.angled_mount.get("length", CELL))) if zone_kind == "corridor" else 1)
	elif zone.has("outline") and (zone.outline as Array).size() >= 3:
		zone["cost"] = ceili(_freeform_area(PackedVector2Array(zone.outline)) * cell_cost(zone_kind) / (CELL * CELL))
	else:
		zone["cost"] = cell_cost(zone_kind) * (zone.get("cells", []) as Array).size()
## Earth cargo in use. Mars-made (printed) material pays for printable
## things first, so it never needs tracking per item: removing a printed
## wall simply frees the material again.
func _used_cargo() -> int:
	return _total_cargo() - mars_made_used()

## Mars-made material made so far (printed by regolith printers).
func mars_made_total() -> int:
	if MHChapterOne.on(): return 0   # chapter rules: one regolith store pays for the site plan
	return int(simulation().printed_kg)

## The cost of everything printable that's placed: room shells, corridors,
## partitions and printable furniture.
func printable_cargo() -> int:
	var total := 0
	for zone in zones:
		if not str(zone.kind) in PRINTABLE_ZONE_EXCLUDES: total += int(zone.cost)
	var stocked := {}
	for item in placed_interior:
		var entry := EquipmentCatalog.get_entry(str(item.get("id", "")))
		if bool(entry.get("printable", false)) and not _from_stock(str(item.get("id", "")), stocked): total += int(entry.get("cargo_cost", 0))
	total += partitions.size() * partition_cargo()
	total += WALL_UPGRADES.cargo(self, true)
	return total

func mars_made_used() -> int: return mini(mars_made_total(), printable_cargo())
func mars_made_left() -> int: return mars_made_total() - mars_made_used()

## How much Earth cargo a new thing costing `cost` would take.
func earth_cost(cost: int, printable: bool) -> int:
	if not printable and MHChapterOne.on(): return 0   # stock, not cargo (scripts/chapter_one.gd)
	return maxi(0, cost - mars_made_left()) if printable else cost

## Chapter one: the first copies of an item, up to what's in stock (a kit
## piece, an unpacked crate's), are already here: no cargo, printable or not.
## `seen` counts the copies looked at so far in one pass.
func _from_stock(id: String, seen: Dictionary) -> bool:
	if not MHChapterOne.on(): return false
	seen[id] = int(seen.get(id, 0)) + 1
	return int(seen[id]) <= int(MHChapterOne.stock.get(id, 0))

## A new copy of `id` would come from stock.
func _stock_covers(id: String) -> bool:
	if _placing_key: return true   # a room's key piece arrives with it
	return MHChapterOne.on() and MHChapterOne.available(id, self) > 0

# ---------- the room model (scripts/room_types.gd) ----------

var _placing_key := false

## A new room's key piece arrives with it, in a sensible spot: a bunk or
## counter against a wall, a bench or planter near the middle. It's free (the
## room brought it: zone.key_piece); remove it and it waits on the Unpacked
## tab, to put back wherever you like. The room's bonus works while it's in.
func _place_key_piece(zone: Dictionary) -> void:
	var id := MHRoomTypes.key_of(str(zone.get("kind", "")))
	if id.is_empty() or display_only: return
	zone["key_piece"] = true
	# The opening slice: it goes on your build list and you put it where you
	# want it (22 Nov playtest: the Quarters came with a bunk facing away).
	if BUILD_RULES.slice(self):
		MHNotices.post("valid", "%s planned" % str(ZONE_TYPES.get(str(zone.get("kind", "")), {}).get("label", "Room")), "Its %s is on your build list: stand in the room and press B to place it." % str(EquipmentCatalog.get_entry(id).get("label", id)).to_lower(), "log")
		return
	var entry := EquipmentCatalog.get_entry(id)
	if entry.is_empty(): return
	var spot := _key_spot(zone, id, str(entry.get("placement", "floor")) == "floor_wall")
	if spot.is_empty(): return
	var at: Vector3 = spot.position
	_placing_key = true
	place_free_interior_equipment(id, at, float(spot.yaw), Vector2i(roundi(at.x / CELL), roundi(at.z / CELL)), free_interior_visual(id, at, float(spot.yaw)))
	_placing_key = false

## {position, yaw} for a key piece in the room, or {} when nothing fits.
func _key_spot(zone: Dictionary, id: String, against_wall: bool) -> Dictionary:
	var outline := zone_outline(zone)
	if outline.size() < 3: return {}
	if against_wall:
		var on_wall := _wall_spot(zone, id, outline)
		if not on_wall.is_empty(): return on_wall
	var centre := Vector2.ZERO
	for p in outline: centre += p
	centre /= float(outline.size())
	var points: Array = []
	for cell in zone.get("cells", []):
		for ox in [-.75, 0.0, .75]:
			for oz in [-.75, 0.0, .75]:
				var p := Vector2(cell) * CELL + Vector2(ox, oz)
				var edge := INF
				for i in outline.size():
					edge = minf(edge, p.distance_to(Geometry2D.get_closest_point_to_segment(p, outline[i], outline[(i + 1) % outline.size()])))
				points.append({"p": p, "score": edge if against_wall else p.distance_to(centre)})
	points.sort_custom(func(a, b): return float(a.score) < float(b.score))
	_placing_key = true
	var found := {}
	for point in points:
		var p: Vector2 = point.p
		for yaw in [0.0, PI * .5, PI, -PI * .5]:
			if free_interior_invalid_reason(id, Vector3(p.x, habitat_base_y, p.y), Vector3.UP, yaw).is_empty():
				found = {"position": Vector3(p.x, habitat_base_y, p.y), "yaw": yaw}
				break
		if not found.is_empty(): break
	_placing_key = false
	return found

## 7 Dec playtest: back to a wall, front to the room. Walks each wall of the
## outline (middles first) and stands the item a hand's width off it, its
## front (-Z) facing in. {} if nowhere along a wall fits.
func _wall_spot(zone: Dictionary, id: String, outline: PackedVector2Array) -> Dictionary:
	var entry := EquipmentCatalog.get_entry(id)
	var size := _free_interior_size(entry)
	var turn := float(entry.get("model_rotation_y", 0.0))
	var points: Array = []
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var length := a.distance_to(b)
		if length < size.x + .4: continue
		var along := (b - a) / length
		var inward := Vector2(-along.y, along.x)
		if not Geometry2D.is_point_in_polygon((a + b) * .5 + inward * .3, outline): inward = -inward
		var steps := maxi(1, floori((length - size.x - .4) / .4))
		for s in steps + 1:
			var t := .5 + (float(s) / steps - .5) if steps > 0 else .5
			var on := a.lerp(b, clampf(t, (size.x * .5 + .2) / length, 1.0 - (size.x * .5 + .2) / length))
			for gap in [.12, .3, .5]:
				var p: Vector2 = on + inward * (size.z * .5 + gap)
				points.append({"p": p, "yaw": atan2(-inward.x, -inward.y) + turn, "score": absf(t - .5) + gap})
	points.sort_custom(func(x, y): return float(x.score) < float(y.score))
	_placing_key = true
	var found := {}
	for point in points:
		var at := Vector3(point.p.x, habitat_base_y, point.p.y)
		if free_interior_invalid_reason(id, at, Vector3.UP, float(point.yaw)).is_empty():
			found = {"position": at, "yaw": float(point.yaw)}
			break
	_placing_key = false
	return found

## The liner inflates and the crawler lays the shell: a few seconds, for show.
func _play_build_moment(zone: Dictionary) -> void:
	if display_only or not is_inside_tree() or not MHRoomTypes.ROOMS.has(str(zone.get("kind", ""))): return
	if str(zone.kind) == "vehicle_bay": return   # a hangar, not a liner
	root.add_child(ROOM_BUILD_MOMENT.new().setup(zone_outline(zone), habitat_base_y, ROOM_HEIGHT))

func zone_printable(zone_kind: String) -> bool: return not zone_kind in PRINTABLE_ZONE_EXCLUDES
func item_printable(id: String) -> bool: return bool(EquipmentCatalog.get_entry(id).get("printable", false))

func _total_cargo() -> int:
	var total:=0
	# Chapter one: equipment and site parts come from stock, not Earth cargo.
	var stock_rules := MHChapterOne.on()
	for zone in zones:
		if not (stock_rules and not zone_printable(str(zone.kind))): total+=int(zone.cost)
	var stocked := {}
	for item in placed_equipment + placed_interior:
		var id := str(item.get("id", ""))
		if stock_rules: continue   # chapter rules: iron and salvage, paid at the Print Shop
		if not _from_stock(id, stocked): total += int(EquipmentCatalog.get_entry(id).get("cargo_cost", 0))
	total += hull_windows.size() * window_cargo()
	total += partitions.size() * partition_cargo()
	total += WALL_UPGRADES.cargo(self)
	return total

func _airlock_connected_cells() -> Dictionary:
	var reachable:Dictionary={}; var pending:Array=[]
	for zone in zones:
		if str(zone.kind)=="airlock":
			for cell in zone.cells: reachable[cell]=true; pending.append(cell)
	while not pending.is_empty():
		var cell:Vector2i=pending.pop_front()
		for side in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var next_cell: Vector2i=cell+side
			if _is_habitat_cell(next_cell) and not reachable.has(next_cell): reachable[next_cell]=true; pending.append(next_cell)
	return reachable

func _update_budget() -> void:
	if cargo_meter==null: return
	if MHGame.cargo_unlimited():
		# Sandbox (or the debug cheat): show what is used, not a limit.
		cargo_meter.value=cargo_meter.max_value
		cargo_meter.value_label="Unlimited · %s used" % MHStyle.kg(_used_cargo())
		cargo_meter.tone="info"
		return
	var remaining:=MHGame.cargo_budget()-_used_cargo()
	cargo_meter.max_value=maxi(1, MHGame.cargo_budget())
	cargo_meter.value_label=("%s of %s held" % [MHStyle.kg(maxi(0, remaining)), MHStyle.kg(roundi(MHStores.cap("regolith")))]) if MHChapterOne.on() else ""
	cargo_meter.label_text="REGOLITH" if MHChapterOne.on() else "CARGO REMAINING"
	if chapter_label != null:
		chapter_label.visible = MHChapterOne.on()
		if chapter_label.visible:
			var ready: int = MHChapterOne.ready_to_place(self).values().reduce(func(a, b): return a + b, 0)
			chapter_label.text = "UNPACKED %d · %s" % [ready, MHMaterials.store_line().to_upper()]
	cargo_meter.value=remaining
	cargo_meter.tone="accent" if remaining>MHGame.cargo_budget()*.1 else "warn"
	if mars_made_label != null:
		var printed := mars_made_total()
		mars_made_label.visible = printed > 0 or simulation().print_rate(simulation().inventory()) > 0.0
		mars_made_label.text = "MARS-MADE  %s in stock · %s used" % [MHStyle.kg(mars_made_left()), MHStyle.kg(mars_made_used())]

func _update_summary() -> void:
	if ready_badge_slot==null: return
	for child in ready_badge_slot.get_children(): child.queue_free()
	var total:=readiness().size()
	var met:=readiness_met()
	ready_badge_slot.add_child(MHStyle.badge("%d / %d ready" % [met,total],"valid" if met==total else "warn",true))

func _systems() -> Dictionary:
	var counts:Dictionary={}
	for id in ZONE_TYPES: counts[id]=0
	for zone in zones:
		counts[str(zone.kind)] += 1 if zone.has("angled_mount") else zone.cells.size()
	var equipment := _equipment_effects()
	# Zones are empty shells: they establish the maximum a player *can* support.
	# Furnishings are what actually provide berths, food and research output.
	# Every three 3×3 m Living cells make room for two crew members.
	var crew_capacity:int=ceili(float(counts.living)*2.0/3.0)
	# The mission starts with six crew, but building room for more people is a
	# commitment: food, water and oxygen requirements grow with that capacity.
	var crew_requirement:int=maxi(CREW_TARGET,crew_capacity)
	var berths:int=mini(crew_capacity,int(equipment.berths))
	var crew:int=mini(crew_requirement,berths)
	var food_capacity:int=counts.hydroponics*5
	var food:int=mini(food_capacity,int(equipment.food))
	var life_capacity:int=counts.life_support*4
	var life_support:int=mini(life_capacity,int(equipment.life))
	var research_capacity:int=counts.science*4
	var research:int=mini(research_capacity,int(equipment.research))
	var generation:=0.0
	for zone in zones:
		if str(zone.kind)=="solar" and _power_source_connected(zone): generation+=SOLAR_OUTPUT*_solar_efficiency(solar_facing(zone))*MHGame.solar_irradiance(MHGame.sol_hour)
		elif str(zone.kind)=="reactor" and _power_source_connected(zone) and _zone_running(zone): generation+=REACTOR_OUTPUT
	var draw:int=counts.living+counts.storage+counts.corridor+counts.airlock*2+counts.hydroponics*5+counts.life_support*3+counts.engineering*4+counts.science*5+counts.vehicle_bay*4+counts.galley*3+counts.hygiene*2+counts.medical*3+counts.waste_management*3+counts.general*3+counts.communications*2+counts.survey*2+counts.ice_extractor*8+int(equipment.power_draw)
	for zone in zones:
		if str(zone.kind)=="ice_extractor" and not _zone_running(zone): draw -= 8 # a stopped drill draws nothing
	var heated_cells := 0
	for zone in zones:
		if not _is_habitat_zone(zone): continue
		if zone.has("angled_mount"): heated_cells += _angled_corridor_bays(float(zone.angled_mount.get("length", CELL))) if str(zone.kind) == "corridor" else 1
		else: heated_cells += (zone.cells as Array).size()
	# Each window leaks heat like WINDOW_HEAT_LOSS_CELLS cells of hull.
	var outer_windows := hull_windows.filter(func(w): return not bool(w.get("inner", false))).size()
	var heating := roundi((float(heated_cells) + outer_windows * WINDOW_HEAT_LOSS_CELLS) * maxf(0.0, HABITAT_TEMPERATURE_C - MHGame.outside_temperature_c) * HEATING_PER_CELL_DEGREE)
	draw += heating
	# A distribution cabinet's main isolator switched off cuts the habitat off
	# from its generators: nothing reaches the grid until it is switched back on.
	var isolated := false
	for item in placed_interior:
		var isolator := EquipmentCatalog.grid_isolator_key(str(item.get("id", "")))
		if not isolator.is_empty() and not bool((item.get("state", {}) as Dictionary).get(isolator, true)): isolated = true
	if isolated: generation = 0.0
	if MHGame.debug_free_power: generation = maxf(generation, float(draw) + 1000.0)
	# Dynamic non-catalogue devices can opt into the grid by joining this group
	# and setting power_draw metadata. Catalogue equipment is already counted
	# above, so it must not also join this group.
	for consumer in get_tree().get_nodes_in_group("grid_power_consumer"):
		draw += maxi(0, int(consumer.get_meta("power_draw", 0)))
	# Extracting and melting buried ice takes power. An underpowered base may
	# still show the deposit survey, but its drills do not supply water until the
	# available generation can cover the complete load.
	var water := 0
	if generation > 0.0 and generation >= draw:
		for zone in zones:
			if str(zone.kind)=="ice_extractor" and _zone_running(zone): water += _ice_yield_at_point(site_point(zone))
	return {"crew":crew,"crew_requirement":crew_requirement,"crew_capacity":crew_capacity,"berths":berths,"food":food,"food_capacity":food_capacity,"life":life_support,"life_capacity":life_capacity,"water":water,"research":research,"research_capacity":research_capacity,"happiness":int(equipment.happiness),"water_draw":int(equipment.water_draw),"generation":roundi(generation),"draw":draw,"heating":heating,"isolated":isolated}

## The reactor's master isolator / the ice extractor's run switch (saved in
## the zone's state; both start on).
func _zone_running(zone: Dictionary) -> bool:
	var key: String = {"reactor": "isolator", "regolith_intake": "intake", "atmosphere_processor": "intake"}.get(str(zone.get("kind", "")), "drill")
	return bool((zone.get("state", {}) as Dictionary).get(key, true))

func grid_power_online() -> bool:
	if not MHGame.simulation_on(): return true
	# The General Module's own power (3c, scripts/module_life.gd).
	var module: Node = world.get("module_life") if world != null else null
	if world != null and world.has_method("core_here") and world.core_here() != null: module = world.core_here()   # A4: the base you're at
	if module != null and module.running(): return module.lit()
	return simulation().tier_powered(HABITAT_SIM.TIER_LIGHT, MHGame.sol_hour)

var _last_power_key := ""
func refresh_power_grid() -> void:
	# Public hook for the day/night cycle and future equipment after it joins
	# the power groups.
	_apply_grid_power()
	var key := str(grid_power_online()) + str((simulation().last.get("tiers", {}) as Dictionary).values())
	if key != _last_power_key:
		_last_power_key = key
		if not display_only: _update_systems(); _update_summary()
		power_changed.emit()

func _apply_grid_power() -> void:
	var online := grid_power_online()
	MHGame.set_habitat_lights_online(online)
	for device in get_tree().get_nodes_in_group("grid_powered_light"):
		if device is Light3D:
			(device as Light3D).light_energy = float(device.get_meta("grid_light_energy", 0.0)) if online else 0.0
		elif device is MeshInstance3D:
			var material := (device as MeshInstance3D).material_override as StandardMaterial3D
			if material == null:
				continue
			material.emission_enabled = online
			material.albedo_color = Color("#F3E4C6") if online else Color("#293034")
			material.emission = device.get_meta("grid_emission_on", Color.WHITE) if online else device.get_meta("grid_emission_off", Color("#293034"))
	update_room_lights()

func _solar_efficiency(direction: Variant, sun_heading := Vector2.INF) -> float:
	# Panels catch most light facing the sun. It crosses the southern sky, so a
	# south-facing panel peaks at noon; east and west favour morning and evening.
	var heading := MHGame.sun_heading(MHGame.sol_hour) if is_inf(sun_heading.x) else sun_heading
	return .55 + .45 * Vector2(direction).dot(heading)

# ---------- save / restore ----------
# Only simulation records are serialised.  Meshes, colliders and HUD are rebuilt
# from those records so saves remain valid when presentation assets are updated.
func surface_entry(id: String) -> Dictionary:
	return SURFACE_EQUIPMENT.get(id, {}) as Dictionary

## 6 Dec playtest: "Even in subnautica, decorative stuff takes resources."
## Each outdoor prop takes iron and salvage as you place it (under the
## material rules), and gives them back when you take it back.
const SURFACE_COST := {
	"cargo_crate_small": {"metal_kg": 2.0}, "cargo_crate_large": {"metal_kg": 4.0},
	"equipment_pallet": {"metal_kg": 6.0}, "exterior_workbench": {"metal_kg": 8.0, "salvage_kg": 2.0},
	"high_light_post": {"metal_kg": 5.0, "salvage_kg": 2.0}, "portable_work_light": {"metal_kg": 3.0, "salvage_kg": 2.0},
	"solar_floodlight": {"metal_kg": 4.0, "salvage_kg": 3.0}, "path_beacon": {"metal_kg": 1.0, "salvage_kg": 1.0},
	"comms_antenna": {"metal_kg": 10.0, "salvage_kg": 6.0}, "camera_mast": {"metal_kg": 8.0, "salvage_kg": 5.0},
	"safety_barrier": {"metal_kg": 3.0}, "hazard_bollard": {"metal_kg": 1.0},
}
func surface_cost(id: String) -> Dictionary:
	if not MHMaterials.on(): return {}
	if bool(surface_entry(id).get("print_stock", false)): return {} # Chapter One settles printed copies.
	return SURFACE_COST.get(id, {"metal_kg": 2.0})

func surface_invalid_reason(id: String, position: Vector3) -> String:
	var entry := surface_entry(id)
	if entry.is_empty(): return "Unknown surface equipment"
	if bool(entry.get("print_stock", false)):
		var stock_reason := MHChapterOne.item_reason(id, self)
		if not stock_reason.is_empty(): return stock_reason
	var short := MHMaterials.short_of(surface_cost(id))
	if not short.is_empty(): return short
	if is_inside(position): return "Keep surface equipment outside the habitat"
	if id == "camera_mast" and placed_surface.filter(func(s): return str(s.get("id", "")) == "camera_mast").size() >= 4: return "Up to 4 camera masts per base"
	if lander != null and lander.keeps_clear(Vector2(position.x, position.z), float(entry.get("radius", .6))): return "Too close to the lander"
	var radius := float(entry.get("radius", .6))
	# Off the ground: crates only, on a pallet, a workbench or another crate.
	if position.y > _terrain_height(position) + .2:
		if not bool(entry.get("stackable", false)): return "Place this on level ground"
		if surface_stack_support(id, position).is_empty(): return "Set this on a pallet, workbench or crate"
	for item in placed_surface:
		var other: Dictionary = item as Dictionary
		var other_entry := surface_entry(str(other.get("id", "")))
		var other_position: Vector3 = other.get("position", Vector3.ZERO)
		# Stacked: one sits on top of the other, so their heights don't meet.
		var other_top := float(other_entry.get("top", other_entry.get("height", 1.2)))
		if position.y >= other_position.y + other_top - .03 or position.y + float(entry.get("height", 1.2)) <= other_position.y + .03:
			continue
		if Vector2(position.x, position.z).distance_to(Vector2(other_position.x, other_position.z)) < radius + float(other_entry.get("radius", .6)) + .25:
			return "Too close to surface equipment"
	return ""

## The pallet, workbench or crate an outdoor crate would rest on here, or {}.
func surface_stack_support(id: String, position: Vector3) -> Dictionary:
	if not bool(surface_entry(id).get("stackable", false)): return {}
	for item in placed_surface:
		var other_entry := surface_entry(str(item.get("id", "")))
		var at: Vector3 = item.get("position", Vector3.ZERO)
		if not other_entry.has("top") or absf(at.y + float(other_entry.top) - position.y) > .05: continue
		if Vector2(position.x - at.x, position.z - at.z).length() <= float(other_entry.get("top_radius", .3)):
			return item
	return {}

func surface_visual(id: String, position: Vector3, rotation_y: float) -> Node3D:
	var entry := surface_entry(id)
	var holder := Node3D.new()
	holder.name = "Surface_%s" % id
	holder.position = position
	holder.rotation.y = rotation_y
	var path := str(entry.get("asset", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		var scene := load(path)
		if scene is PackedScene:
			var model := (scene as PackedScene).instantiate() as Node3D
			if model != null:
				model.name = "Model"
				MHPalette.apply(model)   # house materials (docs/house-style.md)
				holder.add_child(model)
	var collision_body := StaticBody3D.new()
	collision_body.name = "SurfaceCollision"
	collision_body.collision_layer = 1
	var rig := holder.get_node_or_null("Model")
	if rig != null and rig.has_method("interaction_prompt"): collision_body.set_meta("interaction_target", rig)
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = float(entry.get("radius", .6))
	shape.height = float(entry.get("height", 1.2))
	collision.shape = shape
	collision.position.y = shape.height * .5
	collision_body.add_child(collision)
	holder.add_child(collision_body)
	set_draw_distance(holder, SURFACE_DRAW_DISTANCE)
	return holder

func place_surface_equipment(id: String, position: Vector3, rotation_y: float, visual: Node3D) -> bool:
	if not surface_invalid_reason(id, position).is_empty() or visual == null:
		return false
	var placement_id := "surface_%d" % Time.get_ticks_usec()
	placed_surface.append({"placement_id": placement_id, "id": id, "position": position, "rotation_y": rotation_y})
	MHMaterials.pay(surface_cost(id))
	if bool(surface_entry(id).get("print_stock", false)): MHChapterOne.settle(self)
	visual.name = "Surface_%s" % placement_id
	visual.set_meta("surface_placement_id", placement_id)
	visual.set_meta("surface_equipment_id", id)
	surface_furnishing.add_child(visual)
	habitat_changed.emit()
	return true

func remove_surface_equipment(placement_id: String) -> bool:
	for index in range(placed_surface.size() - 1, -1, -1):
		var item: Dictionary = placed_surface[index]
		if str(item.get("placement_id", "")) != placement_id:
			continue
		# Crates stacked on it come off with it.
		var top := float(surface_entry(str(item.get("id", ""))).get("top", 0.0))
		var reach := float(surface_entry(str(item.get("id", ""))).get("top_radius", .3))
		var at: Vector3 = item.get("position", Vector3.ZERO)
		for other in placed_surface.duplicate():
			var other_at: Vector3 = other.get("position", Vector3.ZERO)
			if top > 0.0 and other != item and absf(at.y + top - other_at.y) < .05 and Vector2(other_at.x - at.x, other_at.z - at.z).length() <= reach:
				remove_surface_equipment(str(other.get("placement_id", "")))
		placed_surface.remove_at(placed_surface.find(item))
		if bool(surface_entry(str(item.get("id", ""))).get("print_stock", false)): MHChapterOne.settle(self)
		MHMaterials.pay(surface_cost(str(item.get("id", ""))), -1.0)   # back to the stores
		for child in surface_furnishing.get_children():
			if str(child.get_meta("surface_placement_id", "")) == placement_id:
				child.queue_free()
		habitat_changed.emit()
		return true
	return false

func export_habitat_state() -> Dictionary:
	return {
		"zones": zones.duplicate(true),
		"placed_equipment": placed_equipment.duplicate(true),
		"placed_interior": placed_interior.duplicate(true),
		"interior_doors": interior_doors.duplicate(true),
		"hull_windows": hull_windows.duplicate(true),
		"wall_upgrades": wall_upgrades.duplicate(true),
		"trenches": trenches.duplicate(true),
		"partitions": partitions.duplicate(true),
		"placed_surface": placed_surface.duplicate(true),
		"simulation": simulation().save(),
		"habitat_base_y": BASES.base_y(self, BASES.FIRST),
		"bases": BASES.export_state(self),
		"main_base": main_base,
		"traces": traces.duplicate(true),
		"kind": kind,
		"airlock_direction": airlock_direction
	}

func restore_habitat_state(state: Dictionary) -> void:
	for child in root.get_children(): child.free()
	for child in furnishing.get_children(): child.free()
	for child in surface_furnishing.get_children(): child.free()
	zones = (state.get("zones", []) as Array).duplicate(true)
	# Older saves or hand-authored test records may not carry display fields.
	# Recreate only those derivable fields; never change a valid saved layout.
	for index in range(zones.size()):
		var saved_zone: Dictionary = zones[index] as Dictionary
		# Glass Greenhouse has been retired: Mars-facing transparent walls are not
		# credible pressure-habitat construction. Preserve a player's layout by
		# turning older saves into sealed Greenhouse instead of dropping cells.
		if str(saved_zone.get("kind", "")) == "glass_room":
			saved_zone["kind"] = "hydroponics"
		# Cut room types (Waste Management on 31 Oct, Life Support, Hygiene
		# and Mission Operations on 14 Nov) become the room their kit moved to.
		if CUT_ROOMS.has(str(saved_zone.get("kind", ""))):
			saved_zone["kind"] = CUT_ROOMS[str(saved_zone.kind)]
		if not saved_zone.has("door_direction"):
			saved_zone["door_direction"] = Vector2i(0, -1)
		_recompute_zone_cost(saved_zone)
		zones[index] = saved_zone
	placed_equipment = (state.get("placed_equipment", []) as Array).duplicate(true)
	placed_interior.clear()
	interior_doors = (state.get("interior_doors", []) as Array).duplicate(true)
	hull_windows = (state.get("hull_windows", []) as Array).duplicate(true)
	wall_upgrades = (state.get("wall_upgrades", []) as Array).duplicate(true)
	trenches = (state.get("trenches", []) as Array).duplicate(true)
	MHSiteTerrain.trench_areas = TRENCHES.areas(trenches)
	partitions = (state.get("partitions", []) as Array).duplicate(true)
	# Older saves may contain the retired room_shape_modifiers key. It is
	# deliberately ignored so those saves load as ordinary modular rooms.
	placed_surface.clear()
	habitat_base_y = float(state.get("habitat_base_y", habitat_base_y))
	# Several bases (A4): an older save is one base, Walker 1's, at its one floor.
	if state.has("bases"): BASES.load_state(self, state.get("bases", {}) as Dictionary)
	else:
		bases.clear()
		BASES.ensure(self)
		for saved_zone in zones:
			if not saved_zone.has("base"): saved_zone["base"] = BASES.FIRST
			if not saved_zone.has("y"): saved_zone["y"] = habitat_base_y
	main_base = str(state.get("main_base", ""))
	traces = (state.get("traces", []) as Array).duplicate(true)
	kind = str(state.get("kind", kind))
	airlock_direction = state.get("airlock_direction", airlock_direction) as Vector2i
	for raw_item in state.get("placed_interior", []) as Array:
		var item: Dictionary = raw_item as Dictionary
		var item_id := str(item.get("id", ""))
		var position: Vector3 = item.get("position", Vector3.ZERO) as Vector3
		var visual := free_interior_visual(item_id, position, float(item.get("rotation_y", 0.0)))
		visual.name = "Interior_%s" % str(item.get("placement_id", item_id))
		visual.set_meta("equipment_id", item_id)
		visual.set_meta("interior_placement_id", str(item.get("placement_id", "")))
		# Record first, so an interaction rig can read its saved state on _ready.
		var record := item.duplicate(true)
		# Kit an older save put where it's no longer allowed (room changes,
		# 31 Oct) stays, marked, so a later reassign can't carry more in.
		var standing_in := str(_zone_at_point(Vector2(position.x, position.z)).get("kind", ""))
		if not (EquipmentCatalog.get_entry(item_id).get("valid_zones", []) as Array).has(standing_in) and (LEGACY_ROOM_ITEMS.get(standing_in, []) as Array).has(item_id):
			record["legacy"] = true
		placed_interior.append(record)
		furnishing.add_child(visual)
	for raw_item in state.get("placed_surface", []) as Array:
		var surface_item: Dictionary = raw_item as Dictionary
		var surface_id := str(surface_item.get("id", ""))
		var surface_visual_instance := surface_visual(surface_id, surface_item.get("position", Vector3.ZERO) as Vector3, float(surface_item.get("rotation_y", 0.0)))
		if surface_entry(surface_id).is_empty():
			surface_visual_instance.queue_free()
			continue
		surface_visual_instance.name = "Surface_%s" % str(surface_item.get("placement_id", surface_id))
		surface_visual_instance.set_meta("surface_placement_id", str(surface_item.get("placement_id", "")))
		# Record first, so its interaction rig reads the saved switches on _ready.
		placed_surface.append(surface_item.duplicate(true))
		surface_furnishing.add_child(surface_visual_instance)
	_history.clear()
	_sim = HABITAT_SIM.new(self)
	simulation().load(state.get("simulation", {}) as Dictionary)
	_rebuild()
	# Shield blocks used to stand in rooms: they become wall upgrades now.
	if WALL_UPGRADES.convert_old_blocks(self) > 0: _rebuild()

func _update_systems() -> void:
	simulation().invalidate()
	_update_summary()
	_refresh_catalogue()

# ---------- readiness (Mission Control, explore HUD) ----------
# Simple aggregate checks for the target crew; game-balance estimates only.
func readiness() -> Array:
	var systems:=_systems()
	var habitat_cells:=0; var airlock_cells:=0; var reachable:=0
	var route:=_airlock_connected_cells()
	for zone in zones:
		if str(zone.kind) in SITE_MACHINES: continue
		habitat_cells+=zone.cells.size()
		if str(zone.kind)=="airlock": airlock_cells+=zone.cells.size()
		for cell in zone.cells:
			if route.has(cell): reachable+=1
	var shelter_status:="unmet"; var shelter_detail:="No airlock"
	if airlock_cells>0 and habitat_cells>airlock_cells:
		shelter_status="met" if reachable==habitat_cells else "partial"
		shelter_detail="Connected" if reachable==habitat_cells else "%d / %d cells" % [reachable,habitat_cells]
	elif airlock_cells>0: shelter_status="partial"; shelter_detail="No rooms yet"
	var items:Array=[{"id":"shelter","label":"Shelter + airlock","detail":shelter_detail,"status":shelter_status,"icon":"door-closed"}]
	# Life support from the simulation's numbers (docs/archive/design-notes/resource-model.md).
	var flows: Dictionary = simulation().daily_flows()
	var crew := int(flows.crew)
	var sim: RefCounted = simulation()
	items.append(_ratio_item("beds", "Crew bunks", float(flows.berths), float(crew), "bed-double", "%d / %d bunks" % [int(flows.berths), crew]))
	var air_ok := minf(float(flows.co2_removed) / maxf(.01, float(flows.co2_made)), float(flows.o2_made) / maxf(.01, float(flows.o2_need)))
	items.append(_ratio_item("life", "Air", air_ok, 1.0, "wind", "CO₂ %d/%d · O₂ %d/%d kg" % [roundi(flows.co2_removed), roundi(flows.co2_made), roundi(flows.o2_made), roundi(flows.o2_need)]))
	items.append(_ratio_item("water", "Water", float(flows.water_made), float(flows.water_used), "droplets", "%d L made / %d L used a sol" % [roundi(flows.water_made), roundi(flows.water_used)]))
	var food_sols := float(sim.food_kg) / maxf(.01, float(flows.food_eaten) - float(flows.food_grown))
	var food_detail := "Grows %.1f of %.1f kg a sol" % [flows.food_grown, flows.food_eaten] + (" · %d sols stored" % floori(food_sols) if float(sim.food_kg) > 0.0 and float(flows.food_grown) < float(flows.food_eaten) else "")
	items.append({"id": "food", "label": "Food", "detail": food_detail, "status": "met" if food_sols >= 30.0 or float(flows.food_grown) >= float(flows.food_eaten) else ("partial" if float(sim.food_kg) > 0.0 or float(flows.food_grown) > 0.0 else "unmet"), "icon": "wheat"})
	var rooms: Array = sim.crewed_rooms()
	var habitat_c := float(sim.habitat_temp)
	var warm := not rooms.is_empty() and habitat_c >= 18.0
	items.append({"id": "heat", "label": "Heating", "detail": ("Habitat %d °C (comfortable 18–24 °C)" % roundi(habitat_c)) if MHGame.simulation_on() else "Off in Creative", "status": "met" if warm else ("partial" if habitat_c >= MHResources.setting("cold_c", 12.0) else "unmet"), "icon": "sun"})
	if MHSamples.on():
		# Chapter rules: science is samples analysed at a Science Workbench (step 5).
		var benches := MHSamples.benches(self).size()
		items.append({"id": "research", "label": "Science", "detail": ("%d discoveries · %d bench%s" % [MHSamples.found.size(), benches, "" if benches == 1 else "es"]) if benches > 0 else "Build a Lab with a Science Workbench to analyse samples", "status": "met" if benches > 0 else "partial", "icon": "flask-conical"})
	else: items.append(_fitted_target_item("research","Research capability",int(systems.research),int(systems.research_capacity),RESEARCH_TARGET,"flask-conical"))
	var power_status := "met"
	var power_detail := "Unlimited in Creative"
	if MHGame.simulation_on():
		var last: Dictionary = sim.last if not sim.last.is_empty() else {}
		var capacity_kwh := float(sim.inventory().capacity.kwh)
		var tiers: Dictionary = last.get("tiers", {})
		power_status = "met" if bool(tiers.get(4, false)) else ("partial" if bool(tiers.get(1, false)) else "unmet")
		power_detail = "%.1f kW made · %.1f kW used" % [float(last.get("generation_kw", 0.0)), float(last.get("demand_kw", last.get("load_kw", 0.0)))] + (" · battery %d%%" % roundi(100.0 * float(sim.battery_kwh) / capacity_kwh) if capacity_kwh > 0.0 else " · no battery")
	items.append({"id":"power","label":"Power","detail":power_detail,"status":power_status,"icon":"zap"})
	return items

func _ratio_item(id: String, item_label: String, have: float, need: float, icon_name: String, detail: String) -> Dictionary:
	var status := "met" if have >= need - .001 and need > 0.0 else ("partial" if have > 0.0 else "unmet")
	return {"id": id, "label": item_label, "detail": detail, "status": status, "icon": icon_name}

func _target_item(id: String,item_label: String,value: int,icon_name: String,detail_format: String) -> Dictionary:
	var status:="met" if value>=CREW_TARGET else ("partial" if value>0 else "unmet")
	return {"id":id,"label":item_label,"detail":detail_format % [value,CREW_TARGET],"status":status,"icon":icon_name}

func _fitted_item(id: String, item_label: String, output: int, room_capacity: int, icon_name: String) -> Dictionary:
	return _fitted_target_item(id,item_label,output,room_capacity,CREW_TARGET,icon_name)

func _fitted_target_item(id: String, item_label: String, output: int, room_capacity: int, target: int, icon_name: String) -> Dictionary:
	var status := "met" if output >= target else ("partial" if output > 0 else "unmet")
	return {"id":id,"label":item_label,"detail":"%d / %d equipped · room for %d" % [output, target, room_capacity],"status":status,"icon":icon_name}

func _demand_item(id: String,item_label: String,value: int,demand: int,icon_name: String,detail_format: String) -> Dictionary:
	if demand<=0: return {"id":id,"label":item_label,"detail":"Not needed yet","status":"met","icon":icon_name}
	var status := "met" if value>=demand else ("partial" if value>0 else "unmet")
	return {"id":id,"label":item_label,"detail":detail_format % [value,demand],"status":status,"icon":icon_name}

func counts_of(zone_kind: String) -> int:
	var total := 0
	for zone in zones:
		if str(zone.kind)==zone_kind: total += 1 if zone.has("angled_mount") else zone.cells.size()
	return total

func readiness_met() -> int:
	var met:=0
	for item in readiness():
		if item.status=="met": met+=1
	return met

func suggestion() -> String:
	var left:=MHStyle.kg(MHGame.cargo_budget()-_used_cargo())
	for item in readiness():
		if item.status=="met": continue
		match str(item.id):
			"shelter":
				if item.status=="unmet": return "Add an Airlock beside a room. Its inner end must touch the room and its outer end must face Mars. You have %s left." % left
				return "Some rooms aren't connected to an airlock. Join them with a Corridor. You have %s left." % left
			"beds": return "Build enough Quarters (or the core, for two), then add Sleep Stations from the Interior tab. You have %s left." % left
			"food": return "Build a Greenhouse, then add Grow Trays from the Interior tab to produce food. You have %s left." % left
			"water": return "Choose Ice Extractor in Resources, then place it over a blue subsurface-ice survey area. You have %s left." % left
			"life": return "Build Life Support, then add an Air Recycler from the Interior tab. You have %s left." % left
			"research": return "Build a Lab, then add a Science Workbench from the Interior tab. You have %s left." % left
			"power": return "Add Solar Arrays on open ground. Aim them north (R) for full output. You have %s left." % left
	return "Every system is ready for a crew of %d. Spend spare cargo on science or storage — %s left." % [CREW_TARGET,left]

func cargo_by_category() -> Dictionary:
	var out:={"rooms":0,"structure":0,"power":0,"equipment":0}
	for zone in zones: out[str(ZONE_INFO[zone.kind].cat)]+=int(zone.cost)
	for item in placed_equipment: out.equipment+=int(EquipmentCatalog.get_entry(str(item.get("id",""))).get("cargo_cost",0))
	for item in placed_interior: out.equipment+=int(EquipmentCatalog.get_entry(str(item.get("id",""))).get("cargo_cost",0))
	out.structure+=hull_windows.size()*window_cargo()+partitions.size()*partition_cargo()+WALL_UPGRADES.cargo(self)
	return out

func used_cargo() -> int: return _used_cargo()
func total_cargo() -> int: return _total_cargo()

## Every built piece's footprint (site metres, a little over its walls),
## for taking the scattered rocks off them (29 Nov playtest).
func _rock_free_areas() -> Array:
	var out: Array = []
	for zone in zones:
		var cells: Array = zone.get("cells", [])
		for cell in cells:
			out.append(Rect2(Vector2(cell.x, cell.y) * CELL - Vector2.ONE * (CELL * .5 + .4), Vector2.ONE * (CELL + .8)))
		if not cells.is_empty(): continue
		if zone.has("at"):
			out.append(Rect2((zone.at as Vector2) - Vector2.ONE * 3.0, Vector2.ONE * 6.0))
			continue
		var outline := zone_outline(zone)
		if outline.is_empty(): continue
		var box := Rect2(outline[0], Vector2.ZERO)
		for p in outline: box = box.expand(p)
		out.append(box.grow(.4))
	return out

func zone_outline(zone: Dictionary) -> PackedVector2Array:
	# Future room tools may store an explicit outline. Use it exactly as saved;
	# ordinary rooms without one build their outline from their occupied cells.
	var saved_outline: Variant = zone.get("outline", null)
	if saved_outline != null:
		var supplied := PackedVector2Array()
		for raw_point in saved_outline:
			if raw_point is Vector2:
				supplied.append(raw_point as Vector2)
		return supplied
	var zone_kind := str(zone.get("kind", ""))
	if zone_kind in NON_ROOM_KINDS:
		return PackedVector2Array()
	var edges: Dictionary = {}
	for raw_cell in zone.get("cells", []):
		var cell := raw_cell as Vector2i
		var top_left := Vector2i(cell.x * 2 - 1, cell.y * 2 - 1)
		var top_right := Vector2i(cell.x * 2 + 1, cell.y * 2 - 1)
		var bottom_right := Vector2i(cell.x * 2 + 1, cell.y * 2 + 1)
		var bottom_left := Vector2i(cell.x * 2 - 1, cell.y * 2 + 1)
		for edge in [[top_left, top_right], [top_right, bottom_right], [bottom_right, bottom_left], [bottom_left, top_left]]:
			var start: Vector2i = edge[0]
			var finish: Vector2i = edge[1]
			var forward_key := "%d,%d>%d,%d" % [start.x, start.y, finish.x, finish.y]
			var reverse_key := "%d,%d>%d,%d" % [finish.x, finish.y, start.x, start.y]
			if edges.has(reverse_key):
				edges.erase(reverse_key)
			else:
				edges[forward_key] = {"start": start, "finish": finish}
	if edges.is_empty():
		return PackedVector2Array()
	var first_start := Vector2i(2147483647, 2147483647)
	for raw_edge in edges.values():
		var start: Vector2i = (raw_edge as Dictionary).get("start", Vector2i.ZERO)
		if start.y < first_start.y or (start.y == first_start.y and start.x < first_start.x):
			first_start = start
	var outline := PackedVector2Array()
	var current := first_start
	var remaining := edges.size() + 1
	while remaining > 0:
		outline.append(Vector2(current.x * HALF_CELL, current.y * HALF_CELL))
		var next_edge: Dictionary = {}
		for raw_edge in edges.values():
			var edge: Dictionary = raw_edge as Dictionary
			if edge.get("start", Vector2i.ZERO) == current:
				next_edge = edge
				break
		if next_edge.is_empty():
			break
		current = next_edge.get("finish", current) as Vector2i
		if current == first_start:
			break
		remaining -= 1
	return outline

# True when a world point is on the deck of a habitat zone (drives the interior hum).
func is_inside(point: Vector3) -> bool:
	var cell:=Vector2i(roundi(point.x/CELL),roundi(point.z/CELL))
	for zone in zones:
		var zone_kind := str(zone.kind)
		if bool(zone.get("arriving", false)) or zone_kind == "landing_pad": continue
		var within := false
		if zone.has("angled_mount"):
			within = _point_in_angled_mount(Vector2(point.x, point.z), zone.get("angled_mount", {}))
		elif zone_kind in NON_ROOM_KINDS:
			within = zone_kind not in SITE_MACHINES and cell in zone.cells
		else:
			within = Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), zone_outline(zone))
		if not within: continue
		# Each room at its own floor (A4); up on the roof is outside.
		var floor_y := BASES.corridor_point_y(self, zone, Vector2(point.x, point.z)) if zone.has("rise") else BASES.zone_y(self, zone)
		if point.y >= floor_y - .6 and point.y <= floor_y + ROOM_HEIGHT + .02: return true
	return false

func run_zone_outline_self_test() -> bool:
	var saved_zones: Array = zones
	var y := habitat_base_y + 1.0
	var rectangle := {"kind": "living", "cells": [Vector2i(0,0), Vector2i(1,0), Vector2i(2,0), Vector2i(0,1), Vector2i(1,1), Vector2i(2,1), Vector2i(0,2), Vector2i(1,2), Vector2i(2,2)]}
	zones = [rectangle]
	var rectangle_inside := is_inside(Vector3(3.0, y, 3.0))
	var rectangle_outside := not is_inside(Vector3(8.0, y, 3.0))
	print("zone_outline self-test · 3x3 inside: ", "PASS" if rectangle_inside else "FAIL")
	print("zone_outline self-test · 3x3 outside: ", "PASS" if rectangle_outside else "FAIL")
	var l_shape := {"kind": "living", "cells": [Vector2i(0,0), Vector2i(1,0), Vector2i(0,1)]}
	zones = [l_shape]
	var l_inside := is_inside(Vector3(0.0, y, 0.0))
	var l_outside := not is_inside(Vector3(3.0, y, 3.0))
	print("zone_outline self-test · L-shape inside: ", "PASS" if l_inside else "FAIL")
	print("zone_outline self-test · L-shape outside: ", "PASS" if l_outside else "FAIL")
	zones = saved_zones
	return rectangle_inside and rectangle_outside and l_inside and l_outside

# Logic-only coverage for the first free-form attachment step. It deliberately
# does not touch the world or rebuild meshes, so it is safe to run headlessly.
func run_outline_airlock_attachment_self_test() -> bool:
	var saved_zones: Array = zones
	var saved_direction := airlock_direction
	var outline := PackedVector2Array([Vector2(-1.5, -1.5), Vector2(4.5, -1.5), Vector2(4.5, 7.5), Vector2(-1.5, 7.5)])
	var airlock := {"kind": "airlock", "cells": [Vector2i(0, -1)], "door_direction": Vector2i(0, -1)}
	zones = [{"kind": "living", "cells": [], "outline": outline}, airlock]
	airlock_direction = Vector2i(0, -1)
	var attachment := _outline_attachment_for_face(Vector2i(0, -1), Vector2i(0, 1))
	var attached := bool(attachment.get("valid", false)) and _valid_airlock(airlock.cells)
	var doorway_clear := attached
	if attached:
		for piece in _outline_wall_pieces(6.0, [attachment], int(attachment.get("edge_index", -1))):
			var start: float = float(piece.get("start", 0.0))
			var finish: float = float(piece.get("end", 0.0))
			if start < float(attachment.get("opening_end", 0.0)) - .001 and finish > float(attachment.get("opening_start", 0.0)) + .001:
				doorway_clear = false
	var off_grid_outline := PackedVector2Array([Vector2(-1.5, -1.0), Vector2(4.5, -1.0), Vector2(4.5, 8.0), Vector2(-1.5, 8.0)])
	zones = [{"kind": "living", "cells": [], "outline": off_grid_outline}]
	var off_grid_reason := str(_outline_attachment_for_face(Vector2i(0, -1), Vector2i(0, 1)).get("reason", ""))
	var off_grid_rejected := off_grid_reason.contains("half a cell")
	zones = [{"kind": "living", "cells": [Vector2i(0, 0)]}]
	var grid_airlock_unchanged := _valid_airlock([Vector2i(0, -1)])
	print("outline airlock self-test · aligned attachment: ", "PASS" if attached else "FAIL")
	print("outline airlock self-test · doorway has no solid wall piece: ", "PASS" if doorway_clear else "FAIL")
	print("outline airlock self-test · off-grid wall message: ", "PASS" if off_grid_rejected else "FAIL")
	print("outline airlock self-test · grid airlock unchanged: ", "PASS" if grid_airlock_unchanged else "FAIL")
	zones = saved_zones
	airlock_direction = saved_direction
	return attached and doorway_clear and off_grid_rejected and grid_airlock_unchanged

func run_outline_grid_door_self_test() -> bool:
	var saved_zones: Array = zones
	var saved_doors: Array = interior_doors
	var outline := PackedVector2Array([Vector2(1.5, -1.5), Vector2(7.5, -1.5), Vector2(7.5, 1.5), Vector2(1.5, 1.5)])
	zones = [{"kind": "living", "cells": [Vector2i(0, 0)]}, {"kind": "science", "cells": [], "outline": outline}]
	interior_doors = []
	var grid_cell := Vector2i(0, 0)
	var side := Vector2i(1, 0)
	var attachment := _outline_attachment_for_face(grid_cell, side)
	var can_attach := bool(attachment.get("valid", false))
	var can_install_door := interior_door_invalid_reason(grid_cell, side).is_empty()
	interior_doors.append({"outline_grid_cell": grid_cell, "outline_grid_side": side})
	var grid_wall_removed := not _should_build_wall(grid_cell, side)
	var outline_opening := false
	for doorway in _outline_wall_doorways(zones[1]):
		if int(doorway.get("edge_index", -1)) == int(attachment.get("edge_index", -2)) and absf(float(doorway.get("opening_end", 0.0)) - float(doorway.get("opening_start", 0.0)) - CELL) < .01:
			outline_opening = true
	print("outline/grid door self-test · shared wall detected: ", "PASS" if can_attach else "FAIL")
	print("outline/grid door self-test · doorway accepted: ", "PASS" if can_install_door else "FAIL")
	print("outline/grid door self-test · grid wall removed: ", "PASS" if grid_wall_removed else "FAIL")
	print("outline/grid door self-test · outline opening supplied: ", "PASS" if outline_opening else "FAIL")
	zones = saved_zones
	interior_doors = saved_doors
	return can_attach and can_install_door and grid_wall_removed and outline_opening

func run_angled_outline_connector_self_test() -> bool:
	var saved_zones: Array = zones
	var saved_kind := kind
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(6, 6), Vector2(9, 3), Vector2(3, -3)])
	zones = [{"kind": "living", "cells": [], "outline": outline, "cost": 0}]
	kind = "airlock"
	var mount := _angled_outline_mount_at(Vector2(3, 3))
	var mount_valid := not mount.is_empty() and _angled_outline_mount_invalid_reason(mount).is_empty()
	var basis := _angled_mount_basis(mount)
	var outward: Vector2 = mount.get("outward", Vector2.UP)
	var axis_matches := (-basis.z).normalized().dot(Vector3(outward.x, 0, outward.y).normalized()) > .999
	var connector := {"kind": "airlock", "cells": [], "angled_mount": mount, "cost": CELL_COST}
	zones.append(connector)
	var doorway_present := false
	for doorway in _outline_wall_doorways(zones[0]):
		if absf(float(doorway.get("opening_end", 0.0)) - float(doorway.get("opening_start", 0.0)) - CELL) < .01: doorway_present = true
	var mount_position: Vector2 = mount.get("position", Vector2.ZERO)
	var inside_mount := _point_in_angled_mount(mount_position + outward * CELL * .5, mount)
	var outward_points_out := not Geometry2D.is_point_in_polygon(mount_position + outward * 1.0, outline) and Geometry2D.is_point_in_polygon(mount_position - outward * 1.0, outline)
	var corner_mount: Dictionary = mount.duplicate()
	corner_mount["opening_start"] = ANGLED_CORNER_CLEARANCE - .01
	var corner_rejected := _angled_outline_mount_invalid_reason(corner_mount) == "Too close to a corner"
	print("angled connector self-test · 45° edge selected: ", "PASS" if mount_valid else "FAIL")
	print("angled connector self-test · rotated outward axis: ", "PASS" if axis_matches else "FAIL")
	print("angled connector self-test · 3 m wall opening: ", "PASS" if doorway_present else "FAIL")
	print("angled connector self-test · interior hit area: ", "PASS" if inside_mount else "FAIL")
	print("angled connector self-test · outward points outside: ", "PASS" if outward_points_out else "FAIL")
	print("angled connector self-test · corner mount rejected: ", "PASS" if corner_rejected else "FAIL")
	zones = saved_zones
	kind = saved_kind
	return mount_valid and axis_matches and doorway_present and inside_mount and outward_points_out and corner_rejected

# Environmental readout for the explorer HUD. The outdoor baseline comes from
# the selected site; sealed rooms only become truly habitable once generated
# power can run Life Support. Future first-person equipment can add a local
# heat value here without changing the HUD or site data contracts.
func climate_at(point: Vector3) -> Dictionary:
	if lander != null and lander.cabin_contains(point):
		return {"temperature": 18.0, "radiation": "Sheltered", "context": "Lander cabin", "state": "climate"}
	var telemetry: Dictionary = MHGame.site().get("telemetry", {})
	var outside_temp := MHGame.outside_temperature_c if MHGame.outside_temperature_c != 0.0 else float(telemetry.get("outside_temp_c", -30.0))
	var cell := Vector2i(roundi(point.x / CELL), roundi(point.z / CELL))
	var zone_kind := ""
	var here: Dictionary = {}
	for zone in zones:
		if not str(zone.kind) in SITE_MACHINES and cell in zone.cells:
			zone_kind = str(zone.kind)
			here = zone
			break
	if zone_kind.is_empty() or point.y < habitat_base_y - .6 or point.y > habitat_base_y + 4.0:
		return {"temperature": outside_temp, "radiation": str(telemetry.get("radiation", "High")), "context": "Outside · EVA exposure", "state": "outside"}
	if MHGame.simulation_on() and not here.is_empty():
		var room_c: float = simulation().room_temperature(here)
		var room_label := str(ZONE_TYPES.get(zone_kind, {}).get("label", "Habitat"))
		var room_state := "climate" if room_c >= 18.0 else ("unheated" if room_c < 5.0 else "cool")
		return {"temperature": room_c, "radiation": "Sheltered", "context": "%s · %d °C" % [room_label, roundi(room_c)], "state": room_state}
	var systems := _systems()
	var powered := grid_power_online()
	var climate_controlled := powered and int(systems.life) > 0
	var temperature := outside_temp + 8.0 # A sealed but unheated shell slows heat loss.
	var context := str(ZONE_TYPES.get(zone_kind, {}).get("label", "Habitat"))
	var radiation := "Sheltered"
	var state := "unheated"
	if climate_controlled:
		var targets := {"hab": 20.0, "living": 20.0, "hydroponics": 24.0, "science": 21.0, "storage": 12.0, "engineering": 18.0, "galley": 20.0, "hygiene": 21.0, "medical": 21.0, "waste_management": 16.0, "communications": 20.0, "corridor": 16.0, "airlock": 8.0, "vehicle_bay": 6.0}
		temperature = float(targets.get(zone_kind, 18.0))
		state = "climate"
		context += " · climate control"
	elif powered:
		temperature = minf(outside_temp + 12.0, 4.0)
		state = "powered_shell"
		# Heaters warm their own room, up to a comfortable 20 degrees C.
		var warmth := _heater_warmth(here)
		if warmth > 0.0:
			temperature = minf(temperature + warmth, maxf(temperature, 20.0))
			state = "heater"
			context += " · heater running"
		else:
			context += " · powered, no heater"
	else:
		context += " · unheated shell"
	return {"temperature": temperature, "radiation": radiation, "context": context, "state": state}

# ---------- camera + grid ----------
func _camera() -> void:
	pivot=Node3D.new(); world.add_child(pivot); camera=Camera3D.new(); camera.rotation_degrees=Vector3(-50,0,0); camera.fov=55; pivot.add_child(camera); _zoom()
func _zoom() -> void: camera.position=Vector3(0,.77,.64).normalized()*zoom
## The core comes down (3 Dec playtest): once it's empty, a second click
## within 8 s packs the module into the store whole (place it again from the
## Rooms bar, free). Its life support stops; the rooms round it stay.
var _core_down_armed := -1.0
func _take_core_down(index: int) -> void:
	var zone: Dictionary = zones[index]
	var why := BUILD_RULES.core_down_reason(self, zone)
	if not why.is_empty():
		_flash_notice("invalid", "Empty it first", why + ".")
		return
	var now := Time.get_ticks_msec() / 1000.0
	if _core_down_armed < 0.0 or now > _core_down_armed:
		_core_down_armed = now + 8.0
		_flash_notice("warn", "Take the core down?", "Its air and power go with it, and the grow cabinet's packed away. Click it again to take it down; it goes into the store whole.")
		return
	_core_down_armed = -1.0
	var base := str(zone.get("base", "w1"))
	zones.remove_at(index)
	_history = _history.filter(func(step): return not (str(step.get("type", "")) == "zone" and is_same(step.zone, zone)))
	if bases.has(base): bases[base]["core_stowed"] = true
	if world.has_method("fold_core"): world.fold_core(base)
	var opening: Node = world.get("outposts")
	if opening != null and opening.has_method("core_taken_down"): opening.core_taken_down()
	_rebuild()
	MHAudio.sfx("place", -4.0)
	_flash_notice("valid", "Core down", "The module's packed into the store whole. Place it again from the Rooms bar, free, wherever you like.")

func _rotate_airlock() -> void: airlock_direction=Vector2i(-airlock_direction.y,airlock_direction.x); MHAudio.sfx("rotate"); lesson_done["door"]=true
func _direction_yaw(direction: Vector2i) -> float:
	if direction==Vector2i(0,-1): return 0.0
	if direction==Vector2i(1,0): return PI*.5
	if direction==Vector2i(0,1): return PI
	return -PI*.5

func _grid() -> void:
	# Blueprint grid: one line per 3 m cell face in cell-line blue, added on top
	# of the terrain and fading out around the camera target. Everything snaps
	# to these lines and their corners, so there are no finer guide lines.
	var immediate:=ImmediateMesh.new()
	immediate.surface_begin(Mesh.PRIMITIVE_LINES)
	var grid_limit := roundi(_site_build_limit())
	for n in range(-grid_limit,grid_limit):
		var at:=float(n)+.5
		if posmod(n-1,int(CELL))!=0: continue
		var colour:=Color(MHStyle.CELL_LINE,.55)
		for points in [[Vector3(at,.09,-grid_limit),Vector3(at,.09,grid_limit)],[Vector3(-grid_limit,.09,at),Vector3(grid_limit,.09,at)]]:
			immediate.surface_set_color(colour); immediate.surface_add_vertex(points[0])
			immediate.surface_set_color(colour); immediate.surface_add_vertex(points[1])
	immediate.surface_end()
	var shader:=Shader.new(); shader.code=GRID_SHADER
	var material:=ShaderMaterial.new(); material.shader=shader
	grid=MeshInstance3D.new(); grid.mesh=immediate; grid.material_override=material; grid.visible=false; grid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(grid)
	# Sit on the deck datum from the start (not only after the first room), or
	# the wash below the lines is hidden under a level build pad.
	grid.position.y=habitat_base_y+.09
	# Dark blueprint wash under the lines so the cyan grid reads against bright terrain.
	# It sits just above the deck datum but below the zone plan tiles (top at
	# +.0475), so it dims the ground without dimming the zones into it.
	var wash:=MeshInstance3D.new(); var plane:=PlaneMesh.new(); plane.size=Vector2(grid_limit*2.0,grid_limit*2.0); wash.mesh=plane; wash.position.y=-.08; wash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wash_shader:=Shader.new(); wash_shader.code=GRID_WASH_SHADER; var wash_material:=ShaderMaterial.new(); wash_material.shader=wash_shader; wash.material_override=wash_material; wash.name="BlueprintWash"; grid.add_child(wash)
	_add_unbuildable_overlay(grid_limit)

## Dark tint draped over every plan cell that cannot carry habitat (canyon
## walls, crater wall and mound), so the site's limits show before a click.
func _add_unbuildable_overlay(grid_limit: int) -> void:
	var vertices := PackedVector3Array()
	var cells := int(float(grid_limit) / CELL)
	for x in range(-cells, cells + 1):
		for z in range(-cells, cells + 1):
			if MHSiteTerrain.cell_unbuildable_reason(Vector2i(x, z), CELL).is_empty(): continue
			var corners: Array[Vector3] = []
			for offset in [Vector2(-HALF_CELL, -HALF_CELL), Vector2(HALF_CELL, -HALF_CELL), Vector2(HALF_CELL, HALF_CELL), Vector2(-HALF_CELL, HALF_CELL)]:
				var at: Vector2 = Vector2(x * CELL, z * CELL) + offset
				corners.append(Vector3(at.x, MHSiteTerrain.height(at.x, at.y) + .15, at.y))
			vertices.append_array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]])
	if vertices.is_empty(): return
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color("#1A0604", .55)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for vertex in vertices: mesh.surface_add_vertex(vertex)
	mesh.surface_end()
	var overlay := MeshInstance3D.new()
	overlay.name = "UnbuildableOverlay"
	overlay.mesh = mesh
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	overlay.visible = false
	overlay.add_to_group("site_plan_overlay")
	world.add_child(overlay)

# ---------- build HUD (shots 1e / 1f) ----------
func _ui() -> void:
	hud_layer=CanvasLayer.new(); hud_layer.name="BuildHUD"; hud_layer.layer=5; add_child(hud_layer)
	ui=Control.new(); ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.theme=MHStyle.theme(); ui.visible=false; hud_layer.add_child(ui)
	ui.add_child(MHStyle.hint_strip([[["LMB"],"Place · drag","accent"],[["R"],"Rotate"],[["RMB"],"Cancel"],[["X"],"Remove"],[["Ctrl","Z"],"Undo"],[["F"],"Footprint"],[["V"],"Room shape"],[["Q","E"],"Orbit"],[["Wheel"],"Zoom"],[["Tab"],"Catalogue"],[["B"],"Explore"]]))
	# Top-left: colony + cargo
	var left:=MHStyle.vbox(12); left.position=Vector2(32,32); left.size=Vector2(440,0); left.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.add_child(left)
	left.add_child(MHStyle.colony_chip(MHGame.site_name()))
	var cargo_panel:=MHStyle.hud_panel(20); cargo_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE; left.add_child(cargo_panel)
	var cargo_box:=MHStyle.vbox(12); cargo_panel.add_child(cargo_box)
	cargo_meter=MHWidgets.Meter.new().setup("Cargo remaining",MHGame.mission_cargo_budget(),MHGame.mission_cargo_budget(),"kg","accent",true); cargo_box.add_child(cargo_meter)
	mars_made_label=MHStyle.mono("",13,Color("#E0A070"),600); mars_made_label.visible=false; cargo_box.add_child(mars_made_label)
	chapter_label=MHStyle.mono("",13,MHStyle.TEXT_SECONDARY,600); chapter_label.visible=false; chapter_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; cargo_box.add_child(chapter_label)
	var placing_row:=MHStyle.hbox(8); cargo_box.add_child(placing_row)
	placing_label=MHStyle.mono("",14,MHStyle.TEXT_MUTED); placing_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL; placing_label.clip_text=true; placing_row.add_child(placing_label)
	placing_delta=MHStyle.mono("",14,MHStyle.accent,600); placing_row.add_child(placing_delta)
	_build_kit_panel(left)
	plan_legend=FLOOR_PLAN.Legend.new(); left.add_child(plan_legend)
	notice_column=MHStyle.vbox(12); notice_column.position=Vector2(32,0); notice_column.mouse_filter=Control.MOUSE_FILTER_IGNORE; left.add_child(notice_column)
	# Top-centre: Site plan | Interior | Explore switch over the free viewport
	_mode_switcher=MHStyle.build_mode_switcher("site","Site plan · rooms, corridors, airlocks and power",func() -> void: pass,_switch_to_interior,_toggle)
	(_mode_switcher.root as Control).offset_right=-472; ui.add_child(_mode_switcher.root)
	# Top-right: readiness + Mission Control
	var top_right:=MHStyle.hbox(12); top_right.anchor_left=1; top_right.anchor_right=1; top_right.offset_left=-620; top_right.offset_right=-32; top_right.offset_top=32; top_right.offset_bottom=84; top_right.alignment=BoxContainer.ALIGNMENT_END; top_right.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.add_child(top_right)
	ready_badge_slot=CenterContainer.new(); ready_badge_slot.mouse_filter=Control.MOUSE_FILTER_IGNORE; top_right.add_child(ready_badge_slot)
	var mc:=MHStyle.button("Mission Control","secondary","clipboard-check"); mc.focus_mode=Control.FOCUS_NONE; mc.pressed.connect(func() -> void: mission_control_requested.emit()); top_right.add_child(mc)
	_build_catalogue()
	_build_tool_bar()
	hologram_pill=Control.new(); hologram_pill.mouse_filter=Control.MOUSE_FILTER_IGNORE; hologram_pill.visible=false; ui.add_child(hologram_pill)
	_update_budget(); _update_summary(); _select_kind(kind)

## The kit drop (docs/archive/design-notes/first-base-kit.md): what's on Walker 1's cradle, how
## much of it your plan uses, and Build this, the one way to commit it.
var _kit_panel: PanelContainer
var _kit_label: Label
var _kit_build: Button
func _build_kit_panel(into: Control) -> void:
	_kit_panel=MHStyle.hud_panel(16); _kit_panel.visible=false; into.add_child(_kit_panel)
	var column:=MHStyle.vbox(10); _kit_panel.add_child(column)
	_kit_label=MHStyle.mono("",13,MHStyle.TEXT_SECONDARY,600); _kit_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; column.add_child(_kit_label)
	_lesson_rows=MHStyle.vbox(8); column.add_child(_lesson_rows)
	_kit_build=MHStyle.button("Build this","primary","check",44); _kit_build.focus_mode=Control.FOCUS_NONE; column.add_child(_kit_build)
	_kit_build.set_meta("tutorial_target","kit:build"); _kit_build.add_to_group("tutorial_target")
	_kit_build.pressed.connect(_build_this)

## The kit moment is the Site plan lesson (docs/archive/design-notes/first-base-kit.md): four
## steps that tick from what you do, Castle with each, the next thing pulsing.
const LESSON := [
	["look", "Find the levelled ground: the glowing square", [["W","A","S","D"],"Pan"], [["Q","E"],"Turn"], [["Wheel"],"Zoom"]],
	["place", "Place the hab: click for all 6 cells, or drag your own rectangle (4 to 6)", [["LMB"],"Place · drag"]],
	["door", "Face the door where you'll come and go", [["R"],"Turn the door"], [["Ctrl","Z"],"Undo, draw again"]],
	["build", "Build this: Walker 1 puts it together, airlock first", [["LMB"],"Build this"]],
]
var lesson_done := {}
var _lesson_key := ""
var _lesson_rows: VBoxContainer
var _lesson_guide: CanvasLayer
var _level_outline: Node3D

## The step you're on ("" when all done). Facing the door can come before or
## after placing; Build this waits for the hab.
func _lesson_step() -> String:
	if not BUILD_RULES.module_zone(self).is_empty(): lesson_done["place"] = true
	for step in LESSON:
		var id := str(step[0])
		if lesson_done.has(id): continue
		if id == "door" and not lesson_done.has("place"): continue
		return id
	return ""

func _update_kit_panel() -> void:
	if _kit_panel==null: return
	var line:=BUILD_RULES.tray_line(self)
	_kit_panel.visible=not line.is_empty()
	_update_level_outline(not line.is_empty() and build_mode)
	if line.is_empty():
		_solar_nudge()
		return
	var ready:=BUILD_RULES.ready_to_build(self)
	var step:=_lesson_step()
	_kit_label.text=line
	_kit_build.visible=ready
	var key:="%s|%s|%s" % [step, str(lesson_done.keys()), ready]
	if key==_lesson_key: return
	_lesson_key=key
	# A step done before Castle got to it: her line for it goes unsaid.
	var radio: Node = world.get("radio") if world!=null else null
	if radio!=null:
		for done_id in lesson_done: (radio.queue as Array).erase("oo_lesson_"+str(done_id))
	_draw_lesson(step)
	if _lesson_guide==null:
		_lesson_guide=GUIDE_OVERLAY.new(); add_child(_lesson_guide)
	match step:
		"place": _lesson_guide.set_highlight(["part:general"])
		"build": _lesson_guide.set_highlight(["kit:build"])
		_: _lesson_guide.set_highlight([])
	var opening: Node = world.get("outposts") if world!=null else null
	if opening!=null and opening.has_method("say_once") and not step.is_empty(): opening.say_once("oo_lesson_"+step)

## Part 2 of the lesson: your first printed solar array, the next time the
## plan's open: Castle says where it goes (outside, B, Machines).
func _solar_nudge() -> void:
	var want:=build_mode and BUILD_RULES.kit_drop(self) and not MHChapterOne.unpacked.has("lesson_solar") and MHChapterOne.placed_count("solar_array", self)==0 and int(MHChapterOne.stock.get("solar_array",0))>0
	if MHChapterOne.placed_count("solar_array", self)>0: MHChapterOne.unpacked["lesson_solar"]=true
	if _lesson_guide==null:
		if not want: return
		_lesson_guide=GUIDE_OVERLAY.new(); add_child(_lesson_guide)
	if not want:
		_lesson_guide.set_highlight([])
		return
	_lesson_guide.set_highlight([])   # it's placed outside with B now: Castle says so
	var opening: Node = world.get("outposts") if world!=null else null
	if opening!=null and opening.has_method("say_once"): opening.say_once("oo_lesson_solar")

func _draw_lesson(current: String) -> void:
	for child in _lesson_rows.get_children(): child.queue_free()
	for step in LESSON:
		var id:=str(step[0])
		var done:=lesson_done.has(id)
		var now:=id==current
		var row:=MHStyle.vbox(4); _lesson_rows.add_child(row)
		var mark:="✓  " if done else ("▸  " if now else "·  ")
		var title:=MHStyle.mono(mark+str(step[1]),13,MHStyle.VALID if done else (MHStyle.accent if now else MHStyle.TEXT_MUTED),600 if now else 400)
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; row.add_child(title)
		if now and not done:
			var keys:=MHStyle.hbox(8); row.add_child(keys)
			for pair in step.slice(2):
				for cap in pair[0]: keys.add_child(MHStyle.keycap(str(cap),true))
				keys.add_child(MHStyle.mono(str(pair[1]),12,MHStyle.TEXT_SECONDARY))

## The robots' levelled square, outlined on the plan while you place the hab.
func _update_level_outline(on: bool) -> void:
	if not on:
		if _level_outline!=null: _level_outline.visible=false
		return
	var middle:=BASES.centre(self, active_base)
	if is_inf(middle.x): return
	var square:=MHSiteTerrain.graded_square_near(middle.x, middle.y)
	if square.is_empty(): return
	var tag:=str(square.centre)
	if _level_outline==null or str(_level_outline.get_meta("square",""))!=tag:
		if _level_outline!=null: _level_outline.queue_free()
		_level_outline=Node3D.new(); _level_outline.set_meta("square",tag); world.add_child(_level_outline)
		var c: Vector2 = square.centre
		var h:=float(square.half)
		var material:=StandardMaterial3D.new(); material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; material.albedo_color=MHStyle.accent
		var y:=_plan_plane_y()+.2
		for side in [[Vector3(0,0,-h),Vector3(2*h,.08,.35)],[Vector3(0,0,h),Vector3(2*h,.08,.35)],[Vector3(-h,0,0),Vector3(.35,.08,2*h)],[Vector3(h,0,0),Vector3(.35,.08,2*h)]]:
			var bar:=MeshInstance3D.new(); var box:=BoxMesh.new(); box.size=side[1]; bar.mesh=box; bar.material_override=material
			bar.position=Vector3(c.x,y,c.y)+(side[0] as Vector3); bar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _level_outline.add_child(bar)
	_level_outline.visible=true

func _build_this() -> void:
	if not BUILD_RULES.ready_to_build(self): return
	MHAudio.sfx("ui_confirm",-4.0)
	if build_mode: _toggle()   # closing keeps the plan; then it's sent
	lesson_done["build"]=true
	if _lesson_guide!=null: _lesson_guide.set_highlight([])
	if BUILD_RULES.build_now(self):
		MHNotices.post("valid","Walker 1's building your hab","It walks the stack over and puts it together where you drew it: the airlock first. Shell you didn't use goes to the Print Shop as feedstock.","",1)

## Site plan build bar (same layout as furnishing): category tabs and picture
## cards along the bottom, details with a turning 3D preview on the right.
func _build_catalogue() -> void:
	catalogue=PanelContainer.new()
	catalogue.anchor_left=.5; catalogue.anchor_right=.5; catalogue.anchor_top=1; catalogue.anchor_bottom=1
	catalogue.offset_left=-780; catalogue.offset_right=780; catalogue.offset_top=-330; catalogue.offset_bottom=-92
	catalogue.add_theme_stylebox_override("panel",MHStyle.box(MHStyle.SURFACE_HUD_STRONG,MHStyle.BORDER_SUBTLE,8,1,Vector4(18,16,18,16)))
	catalogue.mouse_filter=Control.MOUSE_FILTER_STOP; MHStyle.add_rail(catalogue,28); ui.add_child(catalogue)
	var column:=MHStyle.vbox(12); catalogue.add_child(column)
	var head:=MHStyle.hbox(6); column.add_child(head)
	for entry in CATEGORIES:
		var tab:=Button.new(); tab.text="  "+str(entry[1]); tab.set_meta("label",tab.text); tab.icon=MHIcons.texture(entry[2],18); tab.custom_minimum_size=Vector2(0,40); tab.focus_mode=Control.FOCUS_NONE
		tab.add_theme_font_size_override("font_size",15); tab.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		tab.pressed.connect(func() -> void: category=str(entry[0]); MHAudio.sfx("ui_click",-6.0); _refresh_catalogue())
		tab.set_meta("tutorial_target","tab:"+str(entry[0])); tab.add_to_group("tutorial_target")
		head.add_child(tab); category_buttons[entry[0]]=tab
	head.add_child(MHStyle.spacer())
	catalogue_count=MHStyle.mono("",12,MHStyle.TEXT_MUTED); catalogue_count.size_flags_vertical=Control.SIZE_SHRINK_CENTER; head.add_child(catalogue_count)
	var hint:=MHStyle.mono("   1-9  PICK    TAB  HIDE",12,MHStyle.TEXT_SECONDARY); hint.size_flags_vertical=Control.SIZE_SHRINK_CENTER; head.add_child(hint)
	var scroll:=ScrollContainer.new(); scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; scroll.custom_minimum_size=Vector2(0,180); MHStyle.chunky_hscroll(scroll); column.add_child(scroll)
	catalogue_grid=HBoxContainer.new(); catalogue_grid.add_theme_constant_override("separation",10); scroll.add_child(catalogue_grid)
	equipment_list=MHStyle.vbox(12); equipment_list.visible=false; column.add_child(equipment_list)
	# Details: preview stage (model or blueprint tile), then text and numbers.
	catalogue_details=PanelContainer.new()
	catalogue_details.anchor_left=1; catalogue_details.anchor_right=1
	catalogue_details.offset_left=-470; catalogue_details.offset_right=-48; catalogue_details.offset_top=110; catalogue_details.offset_bottom=110
	catalogue_details.mouse_filter=Control.MOUSE_FILTER_PASS
	catalogue_details.add_theme_stylebox_override("panel",MHStyle.box(MHStyle.SURFACE_HUD,MHStyle.BORDER_SUBTLE,8,1,Vector4(18,18,18,18)))
	MHStyle.add_rail(catalogue_details,28); ui.add_child(catalogue_details)
	var details_column:=MHStyle.vbox(8); catalogue_details.add_child(details_column)
	catalogue_stage=PanelContainer.new(); catalogue_stage.custom_minimum_size=Vector2(0,200); catalogue_stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	details_column.add_child(catalogue_stage)
	catalogue_preview=MODEL_PREVIEW.new(); catalogue_stage.add_child(catalogue_preview)
	catalogue_detail=MHStyle.vbox(8); details_column.add_child(catalogue_detail)

func _set_catalogue_open(open: bool) -> void:
	catalogue.visible=open
	if catalogue_details!=null: catalogue_details.visible=open
	if open: _refresh_catalogue()

func _select_kind(id: String) -> void:
	# Solar panels start facing the noon sun (south); R still turns them.
	if id=="solar" and kind!="solar": airlock_direction=Vector2i(0,1)
	if id in FREE_SITE_KINDS and kind!=id: free_yaw = PI if id=="solar" else 0.0; _free_yaw_set = id=="solar"
	kind=id; equipment_id=""; dragging=false; category=str(ZONE_INFO[id].cat); _set_tool("place"); _preview_key=""
	if id.begins_with("shield") and build_mode: preload("res://scripts/feature_hints.gd").first(get_tree(), "shielding")
	if not id in SITE_UPGRADES: _hide_ladder_ghost()
	if not id in FREE_SITE_KINDS: _hide_free_ghost()
	if not _freeform_mode_available(): _cancel_freeform()
	_refresh_catalogue()

func _select_equipment(id: String) -> void:
	equipment_id=id; dragging=false; category="equipment"; _set_tool("place"); _preview_key=""
	_refresh_catalogue()

func _select_surface_equipment(id: String) -> void:
	if not SURFACE_EQUIPMENT.has(id):
		return
	# Ground props are selected in the familiar exterior catalogue, then placed
	# in first person on actual terrain rather than snapped to construction cells.
	surface_build_requested.emit(id)
	if build_mode:
		_toggle()

func _refresh_catalogue() -> void:
	if catalogue_grid==null: return
	for id in category_buttons:
		var tab:Button=category_buttons[id]; var active:bool=id==category
		var style:=MHStyle.box(MHStyle.tint(MHStyle.accent,.22) if active else MHStyle.SURFACE_CONTROL,MHStyle.accent if active else MHStyle.BORDER_SUBTLE,6,1,Vector4(14,6,16,6))
		for state in ["normal","pressed","hover_pressed","focus"]: tab.add_theme_stylebox_override(state,style)
		tab.add_theme_stylebox_override("hover",MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER,MHStyle.BORDER_STRONG,6,1,Vector4(14,6,16,6)))
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]: tab.add_theme_color_override(state,MHStyle.TEXT_PRIMARY if active else MHStyle.TEXT_SECONDARY)
	for child in catalogue_grid.get_children(): child.queue_free()
	for child in equipment_list.get_children(): child.queue_free()
	for child in catalogue_detail.get_children(): child.queue_free()
	var remaining:=MHGame.cargo_budget()-_used_cargo()
	catalogue_grid.visible=category!="equipment"; equipment_list.visible=category=="equipment"
	if category=="equipment":
		catalogue_count.text="%d items" % EquipmentCatalog.entries().size()
		_refresh_equipment_list(remaining)
	elif category=="surface":
		catalogue_count.text="%d PROPS" % SURFACE_EQUIPMENT.size()
		var index:=0
		for id in SURFACE_EQUIPMENT:
			index+=1
			catalogue_grid.add_child(_surface_equipment_card(id,index))
		_show_stage("")
		catalogue_detail.add_child(MHStyle.eyebrow("SURFACE GEAR",MHStyle.accent,12))
		catalogue_detail.add_child(MHStyle.title("Outdoor props",26))
		var surface_text:=MHStyle.body("Pick a prop, then place it freely from first person on open ground. Lights and markers switch on and off; they don't change the habitat's resources yet.",15); surface_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		catalogue_detail.add_child(surface_text)
		return
	else:
		var shown:=0
		# Never leave a retired part selected.
		if (not zone_offered(kind) or not BUILD_RULES.offered(self, kind)) and equipment_id.is_empty():
			for id in ZONE_TYPES:
				if str(ZONE_INFO[id].cat)==category and zone_offered(id) and BUILD_RULES.offered(self, id) and id!="ladder": kind=id; break
		# Rooms in alphabetical order; the other tabs keep their own order.
		var ids:=ZONE_TYPES.keys()
		if category=="rooms": ids.sort_custom(func(a,b): return str(ZONE_TYPES[a].label).naturalnocasecmp_to(str(ZONE_TYPES[b].label))<0)
		for id in ids:
			if str(ZONE_INFO[id].cat)!=category: continue
			if not zone_offered(id) or not BUILD_RULES.offered(self, id): continue
			if id=="ladder": continue   # 6 Dec playtest: put up from outside with B (surface_build_controller.gd)
			shown+=1
			var card:=_part_card(id,id==kind and equipment_id.is_empty(),remaining<earth_cost(cell_cost(id),zone_printable(id)))
			card.set_meta("pick_index",shown)
			(card.get_meta("number_label") as Label).text="%d  ·  %s" % [shown,str((card.get_meta("number_label") as Label).text)]
			catalogue_grid.add_child(card)
		catalogue_count.text="%d PARTS" % shown
	if not equipment_id.is_empty():
		_refresh_equipment_detail()
		return
	var info:Dictionary=ZONE_INFO[kind]
	_show_stage(kind)
	catalogue_detail.add_child(MHStyle.eyebrow(str({"rooms":"ROOM","structure":"STRUCTURE","power":"RESOURCES"}.get(str(info.cat),"PART")),MHStyle.accent,12))
	catalogue_detail.add_child(MHStyle.title(str(ZONE_TYPES[kind].label),26))
	var desc:=MHStyle.body(str(info.desc),15); desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; catalogue_detail.add_child(desc)
	var chips:=HFlowContainer.new(); chips.add_theme_constant_override("h_separation",6); chips.add_theme_constant_override("v_separation",6); catalogue_detail.add_child(chips)
	for chip in _part_chips(kind): chips.add_child(_chip(str(chip[0]),chip[1]))
	if _freeform_mode_available():
		var mode_button := MHStyle.button("Draw mode: %s  [V]" % ("Free-form" if room_draw_mode == "freeform" else "Rectangle"), "secondary", "pentagon", 40)
		mode_button.tooltip_text = "Rectangle: drag as usual. Free-form: click snapped points, Enter to close, Backspace to undo a point. Walls lock to straight or 45° angles."
		mode_button.pressed.connect(func() -> void:
			room_draw_mode = "freeform" if room_draw_mode == "rectangle" else "rectangle"
			_cancel_freeform()
			_refresh_catalogue())
		catalogue_detail.add_child(mode_button)

func _refresh_equipment_list(remaining: int) -> void:
	for group in EquipmentCatalog.groups():
		var ids:=EquipmentCatalog.ids_in_group(str(group.id))
		if ids.is_empty(): continue
		var head:=MHStyle.hbox(8); equipment_list.add_child(head)
		head.add_child(MHStyle.icon(str(group.get("icon","box")),16,MHStyle.TEXT_SECONDARY))
		var title:=MHStyle.eyebrow(str(group.label),MHStyle.TEXT_SECONDARY); head.add_child(title)
		head.add_child(MHStyle.spacer())
		# A section reads as "ready" once a room that accepts its items exists.
		var has_room:=false
		for id in ids:
			for zone_kind in EquipmentCatalog.get_entry(id).get("valid_zones",[]):
				if counts_of(str(zone_kind))>0: has_room=true
		head.add_child(MHStyle.mono("%d" % ids.size() if has_room else "No room yet",12,MHStyle.TEXT_MUTED))
		var grid:=GridContainer.new(); grid.columns=2; grid.add_theme_constant_override("h_separation",12); grid.add_theme_constant_override("v_separation",12); equipment_list.add_child(grid)
		for id in ids:
			grid.add_child(_equipment_card(id,id==equipment_id,remaining<int(EquipmentCatalog.get_entry(id).get("cargo_cost",0))))

func _equipment_card(id: String,selected: bool,unaffordable: bool) -> Button:
	var entry:=EquipmentCatalog.get_entry(id)
	var card:=Button.new(); card.custom_minimum_size=Vector2(196,128); card.focus_mode=Control.FOCUS_NONE; card.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var normal:=MHStyle.selected_box(0) if selected else MHStyle.control_box(0)
	for state in ["normal","pressed","hover_pressed","focus"]: card.add_theme_stylebox_override(state,normal)
	card.add_theme_stylebox_override("hover",normal if selected else MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER,MHStyle.BORDER_STRONG))
	card.pressed.connect(_select_equipment.bind(id))
	var colour:Color=ZONE_TYPES.get(str((entry.get("valid_zones",["storage"]) as Array)[0]),ZONE_TYPES.storage).colour
	var column:=MHStyle.vbox(0); column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); column.mouse_filter=Control.MOUSE_FILTER_IGNORE; card.add_child(column)
	var thumb:=PanelContainer.new(); var thumb_style:=MHStyle.box(MHStyle.BLUEPRINT.lerp(colour,.22),Color(0,0,0,0),MHStyle.RADIUS_MD,0); thumb_style.corner_radius_bottom_left=0; thumb_style.corner_radius_bottom_right=0
	thumb.add_theme_stylebox_override("panel",thumb_style); thumb.custom_minimum_size.y=52; thumb.mouse_filter=Control.MOUSE_FILTER_IGNORE; column.add_child(thumb)
	thumb.add_child(MHStyle.icon(str(entry.get("icon","box")),26,colour.lightened(.45)))
	var text:=MarginContainer.new(); text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for side in ["left","right"]: text.add_theme_constant_override("margin_"+side,12)
	text.add_theme_constant_override("margin_top",8); column.add_child(text)
	var lines:=MHStyle.vbox(4); text.add_child(lines)
	var name_label:=MHStyle.label(str(entry.get("label",id)),15,MHStyle.TEXT_PRIMARY,600); name_label.clip_text=true; lines.add_child(name_label)
	var row:=MHStyle.hbox(6); lines.add_child(row)
	var mass_colour:=MHStyle.DANGER if unaffordable else (MHStyle.accent if selected else MHStyle.TEXT_SECONDARY)
	row.add_child(MHStyle.mono(MHStyle.kg(int(entry.get("cargo_cost",0))),12,mass_colour,600)); row.add_child(MHStyle.spacer())
	var status:Array=EquipmentCatalog.STATUS_BADGES.get(str(entry.get("status","future")),EquipmentCatalog.STATUS_BADGES.future)
	row.add_child(MHStyle.mono(str(status[0]),11,MHStyle.tone_colour(str(status[1]))))
	return card

func _refresh_equipment_detail() -> void:
	var entry:=EquipmentCatalog.get_entry(equipment_id)
	var head:=MHStyle.hbox(8); catalogue_detail.add_child(head)
	var title:=MHStyle.title(str(entry.get("label",equipment_id)),20); title.clip_text=true; title.size_flags_horizontal=Control.SIZE_EXPAND_FILL; head.add_child(title)
	var cost:=MHStyle.mono(MHStyle.kg(int(entry.get("cargo_cost",0))),14,MHStyle.accent,600); cost.size_flags_vertical=Control.SIZE_SHRINK_CENTER; head.add_child(cost)
	var desc:=MHStyle.body(str(entry.get("description","")),15); desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; catalogue_detail.add_child(desc)
	var effects:=EquipmentCatalog.effects_text(equipment_id)
	catalogue_detail.add_child(MHStyle.mono(effects if not effects.is_empty() else str(entry.get("role","No resource effect")),13,MHStyle.VALID if not effects.is_empty() else MHStyle.TEXT_MUTED))
	var fits:=MHStyle.mono("Fits: %s" % _zone_list_text(entry.get("valid_zones",[])),12,MHStyle.TEXT_SECONDARY); fits.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; catalogue_detail.add_child(fits)
	var badges:=MHStyle.hbox(8); catalogue_detail.add_child(badges)
	var status:Array=EquipmentCatalog.STATUS_BADGES.get(str(entry.get("status","future")),EquipmentCatalog.STATUS_BADGES.future)
	if bool(entry.get("batch",false)): badges.add_child(MHStyle.badge("Batch 1","accent"))
	badges.add_child(MHStyle.badge(str(status[0]),str(status[1])))
	badges.add_child(MHStyle.badge("Facing: %s" % _facing_name(),"neutral"))

func _facing_name() -> String:
	return {Vector2i(0,-1):"North",Vector2i(1,0):"East",Vector2i(0,1):"South",Vector2i(-1,0):"West"}.get(airlock_direction,"North")

func _part_card(id: String,selected: bool,unaffordable: bool) -> Button:
	var card:=_bar_card(selected)
	card.set_meta("tutorial_target","part:"+id); card.add_to_group("tutorial_target")
	card.pressed.connect(func() -> void: MHAudio.sfx("ui_click",-6.0); _select_kind(id))
	var column:=card.get_meta("column") as VBoxContainer
	column.add_child(_part_picture(id))
	var name_label:=MHStyle.label(str(ZONE_TYPES[id].label),14,MHStyle.TEXT_PRIMARY,600); name_label.clip_text=true; name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS; column.add_child(name_label)
	var mass:=MHStyle.mono("No cargo" if id=="trench" else ("%s / cell" % MHStyle.kg(cell_cost(id))) if str(ZONE_INFO[id].cat)!="power" and (not id in SITE_UPGRADES or id=="shield_roof") else MHStyle.kg(cell_cost(id)),11,MHStyle.DANGER if unaffordable else MHStyle.TEXT_MUTED); column.add_child(mass)
	# Chapter one: site parts from stock show how many are ready, or what they need.
	if MHChapterOne.ZONE_STOCK.has(id) and MHChapterOne.on():
		mass.text = MHChapterOne.card_line(str(MHChapterOne.ZONE_STOCK[id]), self)
		if not MHChapterOne.zone_reason(id, self).is_empty():
			card.tooltip_text = MHChapterOne.zone_reason(id, self)
			mass.add_theme_color_override("font_color", MHStyle.TEXT_MUTED)
	# 6 Dec: any room can be planned; one whose key machine you haven't found says so (scripts/room_types.gd).
	if MHRoomTypes.ROOMS.has(id) and not MHRoomTypes.missing_key(id).is_empty() and not MHChapterOne.plan_known(MHRoomTypes.key_of(id)):
		mass.text = "NO %s YET" % MHRoomTypes.key_label(id).to_upper()
		card.tooltip_text = MHRoomTypes.missing_key(id)
		mass.add_theme_color_override("font_color", MHStyle.WARN)
	card.set_meta("number_label",mass)
	return card

## A card in the build bar: picture on top, then name and numbers.
func _bar_card(selected: bool) -> Button:
	var card:=Button.new(); card.custom_minimum_size=Vector2(186,164); card.focus_mode=Control.FOCUS_NONE; card.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("normal",MHStyle.box(MHStyle.tint(MHStyle.accent,.16) if selected else MHStyle.SURFACE_CONTROL,MHStyle.accent if selected else MHStyle.BORDER_SUBTLE,8,2 if selected else 1,Vector4(8,8,8,8)))
	card.add_theme_stylebox_override("hover",MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER,MHStyle.accent if selected else MHStyle.BORDER_STRONG,8,2 if selected else 1,Vector4(8,8,8,8)))
	card.add_theme_stylebox_override("pressed",card.get_theme_stylebox("hover"))
	var column:=MHStyle.vbox(4); column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); column.offset_left=8; column.offset_top=8; column.offset_right=-8; column.offset_bottom=-8; column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_child(column); card.set_meta("column",column)
	return card

## A part's picture: its real model where it has one, otherwise a blueprint
## tile in the part's plan colour with its icon.
func _part_picture(id: String) -> Control:
	var colour:Color=plan_colour(id)
	if PART_MODELS.has(id):
		var picture:=TextureRect.new(); picture.custom_minimum_size=Vector2(170,104); picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var part_ref: WeakRef=weakref(picture)   # the card may be rebuilt before its picture is ready
		ModelThumbnails.request(get_tree(),str(PART_MODELS[id]),func(texture: Texture2D) -> void:
			var shown:=part_ref.get_ref() as TextureRect
			if shown!=null: shown.texture=texture)
		return picture
	var tile:=PanelContainer.new(); tile.custom_minimum_size=Vector2(170,104); tile.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel",MHStyle.box(MHStyle.BLUEPRINT.lerp(colour,.32),colour.lightened(.1),6,1))
	var icon:=MHStyle.icon(str(ZONE_INFO[id].icon),46,colour.lightened(.5)); icon.size_flags_horizontal=Control.SIZE_SHRINK_CENTER; icon.size_flags_vertical=Control.SIZE_SHRINK_CENTER; tile.add_child(icon)
	return tile

## The details panel's top: a turning model, or the part's blueprint tile.
func _show_stage(id: String) -> void:
	if catalogue_stage==null: return
	for child in catalogue_stage.get_children():
		if child!=catalogue_preview: child.queue_free()
	var model:=str(PART_MODELS.get(id,""))
	catalogue_preview.visible=not model.is_empty()
	catalogue_stage.add_theme_stylebox_override("panel",MHStyle.box(Color(1,1,1,.035),Color(0,0,0,0),6,0))
	if not model.is_empty():
		catalogue_preview.show_item(model)
	elif not id.is_empty():
		var tile:=_part_picture(id); tile.size_flags_horizontal=Control.SIZE_FILL; catalogue_stage.add_child(tile)
	catalogue_stage.visible=not id.is_empty()

func _chip(text: String,colour: Color) -> PanelContainer:
	var pill:=PanelContainer.new(); pill.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel",MHStyle.box(MHStyle.tint(colour,.14),MHStyle.tint(colour,.45),12,1,Vector4(10,3,10,3)))
	pill.add_child(MHStyle.mono(text,12,colour,600))
	return pill

## A part's cost and what it does, from the balance spreadsheet.
func _part_chips(id: String) -> Array:
	var chips:Array=[[("%s / cell" % MHStyle.kg(cell_cost(id))) if str(ZONE_INFO[id].cat)!="power" and (not id in SITE_UPGRADES or id=="shield_roof") else MHStyle.kg(cell_cost(id)),MHStyle.TEXT_SECONDARY],[str(ZONE_INFO[id].rule),MHStyle.INFO]]
	match id:
		"solar": chips.append(["up to %s kW at noon" % str(int(MHResources.setting("solar_peak_kw",10.0))),MHStyle.VALID])
		"reactor": chips.append(["%s kW day and night" % str(int(MHResources.setting("reactor_kw",10.0))),MHStyle.VALID])
		"ice_extractor":
			chips.append(["up to %s L water a sol" % str(int(MHResources.setting("ice_drill_l",120.0))),MHStyle.VALID])
			chips.append(["-%s kW" % str(MHResources.item_value("ice_drill","power_kw",3.0)),MHStyle.WARN])
		"regolith_intake":
			chips.append(["feeds the regolith printer",MHStyle.VALID])
			chips.append(["-%s kW" % str(MHResources.item_value("regolith_intake","power_kw",1.5)),MHStyle.WARN])
		"atmosphere_processor":
			chips.append(["+%s kg oxygen a sol" % str(MHResources.item_value("atmosphere_processor","o2_kg",1.2)),MHStyle.VALID])
			chips.append(["-%s kW" % str(MHResources.item_value("atmosphere_processor","power_kw",2.5)),MHStyle.WARN])
	if id=="trench":
		chips[0]=["No cargo: dug on site",MHStyle.VALID]
		chips.append(["%.1f m deep" % TRENCHES.DEPTH,MHStyle.TEXT_SECONDARY])
		chips.append(["earth shields outside walls",MHStyle.VALID])
		chips.append(["Ramp facing %s" % _facing_name(),MHStyle.TEXT_SECONDARY])
		return chips
	if MHRoomTypes.ROOMS.has(id):
		chips.append(["Key piece: %s" % MHRoomTypes.key_label(id),MHStyle.INFO])
		var bonus := str(MHRoomTypes.ROOMS[id].bonus)
		if not bonus.is_empty(): chips.append([bonus,MHStyle.VALID])
		if not MHRoomTypes.missing_key(id).is_empty(): chips.append([MHRoomTypes.missing_key(id),MHStyle.WARN])
	if zone_printable(id) and str(ZONE_INFO[id].cat)!="power": chips.append(["can be printed",MHStyle.VALID])
	if id == "airlock": chips.append(["unheated",MHStyle.INFO])
	if id in ["airlock","vehicle_bay","solar","corridor"]: chips.append(["Facing %s" % _facing_name(),MHStyle.TEXT_SECONDARY])
	return chips

func _surface_equipment_card(id: String,index := 0) -> Button:
	var entry: Dictionary = SURFACE_EQUIPMENT[id]
	var card:=_bar_card(false)
	card.tooltip_text="%s\nPlace freely on outdoor ground in first person" % str(entry.label)
	var column:=card.get_meta("column") as VBoxContainer
	var picture:=TextureRect.new(); picture.custom_minimum_size=Vector2(170,104); picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picture.texture=MHIcons.texture(str(entry.icon),48); picture.modulate=Color(1,1,1,.35)
	var picture_ref: WeakRef=weakref(picture)   # the card may be rebuilt before its picture is ready
	ModelThumbnails.request(get_tree(),id,func(texture: Texture2D) -> void:
		var shown:=picture_ref.get_ref() as TextureRect
		if shown!=null and texture!=null:
			shown.texture=texture; shown.modulate=Color.WHITE)
	column.add_child(picture)
	var name_label:=MHStyle.label(str(entry.label),14,MHStyle.TEXT_PRIMARY,600); name_label.clip_text=true; name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS; column.add_child(name_label)
	column.add_child(MHStyle.mono("%d  ·  %s" % [index,MHStyle.kg(int(EquipmentCatalog.get_entry(id).get("cargo_cost",0)))],11,MHStyle.TEXT_MUTED))
	card.set_meta("pick_index",index)
	card.pressed.connect(func() -> void: MHAudio.sfx("ui_click",-6.0); _select_surface_equipment(id))
	return card

func _build_tool_bar() -> void:
	var band:=CenterContainer.new(); band.anchor_top=1; band.anchor_bottom=1; band.anchor_right=1; band.offset_top=-436; band.offset_bottom=-340; band.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.add_child(band)
	var bar:=PanelContainer.new(); bar.add_theme_stylebox_override("panel",MHStyle.box(MHStyle.SURFACE_HUD,MHStyle.BORDER_SUBTLE,MHStyle.RADIUS_MD,1,Vector4(8,8,8,8))); band.add_child(bar)
	var row:=MHStyle.hbox(8); bar.add_child(row)
	for entry in [["place","box","Place","LMB"],["footprint","git-branch","Footprint: click a room, then add or remove squares (F)","F"],["rotate","rotate-cw","Rotate","R"],["remove","trash-2","Remove","X"],["undo","undo-2","Undo","Ctrl Z"]]:
		var item:=MHStyle.vbox(6); item.alignment=BoxContainer.ALIGNMENT_CENTER; row.add_child(item)
		var b:=Button.new(); b.icon=MHIcons.texture(entry[1],22); b.tooltip_text=str(entry[2]); b.custom_minimum_size=Vector2(52,48); b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER; b.focus_mode=Control.FOCUS_NONE; b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		b.theme_type_variation="GhostButton"; item.add_child(b)
		# A key cap only for a real key; a tool with no key gets its name.
		var cap: Control = MHStyle.mono(str(entry[3]).trim_prefix("~"),11,MHStyle.TEXT_MUTED,600) if str(entry[3]).begins_with("~") else MHStyle.keycap(str(entry[3]),true)
		cap.size_flags_horizontal=Control.SIZE_SHRINK_CENTER; item.add_child(cap)
		match str(entry[0]):
			"place": b.pressed.connect(_set_tool.bind("place"))
			"footprint": b.pressed.connect(_set_tool.bind("footprint"))
			"reassign": b.pressed.connect(func() -> void:
				_set_tool("place" if tool=="reassign" else "reassign")
				if tool=="reassign" and str(ZONE_INFO[kind].cat)!="rooms": category="rooms"; _refresh_catalogue())
			"rotate": b.pressed.connect(func() -> void: _rotate_airlock(); _refresh_catalogue())
			"remove": b.pressed.connect(func() -> void: _set_tool("place" if tool=="remove" else "remove"))
			"undo": b.pressed.connect(_undo)
		tool_buttons[entry[0]]=b
	_set_tool(tool)

func _set_tool(next_tool: String) -> void:
	tool=next_tool; dragging=false
	if tool=="footprint":
		equipment_id=""
	else:
		footprint_zone_index=-1
	for id in tool_buttons:
		var active:bool=id==tool
		var b:Button=tool_buttons[id]
		b.theme_type_variation="SelectedButton" if active else "GhostButton"
		if id=="remove" and active: b.theme_type_variation="DangerButton"
	if is_inside_tree(): _refresh_footprint_selection_overlay()

func _update_hologram_ui(cells: Array,reason: String, angled_mount: Dictionary = {}) -> void:
	if hologram_pill==null: return
	var message:=""; var state:=""
	var placing_name:String=str(ZONE_TYPES[kind].label) if equipment_id.is_empty() else str(EquipmentCatalog.get_entry(equipment_id).get("label",equipment_id))
	if tool=="remove":
		state="remove"; message="Click equipment or a zone to remove it · full refund"
		placing_label.text="Remove tool"; placing_delta.text=""
	elif tool=="reassign":
		placing_label.text="Reassign to %s" % str(ZONE_TYPES[kind].label)
		placing_delta.text=""
		var target:=_zone_at(hover)
		var why:=reassign_reason(target)
		state="valid" if why.is_empty() else ("info" if target.is_empty() else "invalid")
		message=why if not why.is_empty() else "Click: %s becomes %s%s" % [str(ZONE_TYPES[str(target.kind)].label), str(ZONE_TYPES[kind].label), _reassign_losses(target)]
	elif tool=="footprint":
		placing_label.text="Edit room footprint"
		placing_delta.text=""
		if footprint_zone_index < 0 or footprint_zone_index >= zones.size():
			state="info"; message="Click an ordinary room to select it"
		else:
			var edit_zone: Dictionary = zones[footprint_zone_index]
			state="valid" if reason.is_empty() else "invalid"
			message="%s · click adjacent empty cells to add · Ctrl-click edge cells to remove" % str(ZONE_TYPES[str(edit_zone.kind)].label)
			if not reason.is_empty(): message=reason
	elif _pointer_over_ui():
		placing_label.text="Placing %s" % placing_name; placing_delta.text=""
	elif not equipment_id.is_empty():
		var item_cost:=0 if _stock_covers(equipment_id) else int(EquipmentCatalog.get_entry(equipment_id).get("cargo_cost",0))
		var left:=MHGame.cargo_budget()-_used_cargo()-earth_cost(item_cost, item_printable(equipment_id))
		placing_label.text="Placing %s" % placing_name
		placing_delta.text="−%s → %s" % [MHStyle.kg(item_cost),MHStyle.kg(left)] if not cells.is_empty() else ""
		placing_delta.add_theme_color_override("font_color",MHStyle.DANGER if left<0 else (MHStyle.WARN if left<MHGame.cargo_budget()*.1 else MHStyle.accent))
		if not reason.is_empty(): state="invalid"; message=reason
		elif not cells.is_empty():
			var effects:=EquipmentCatalog.effects_text(equipment_id)
			state="valid"; message="%s · %s" % [ZONE_TYPES[_zone_at(cells[0]).kind].label,effects if not effects.is_empty() else "no resource effect"]
	elif _freeform_active():
		var area := _freeform_area(freeform_points)
		var freeform_cost := _freeform_cost(freeform_points)
		var freeform_after := MHGame.cargo_budget() - _used_cargo() - earth_cost(freeform_cost, zone_printable(kind))
		placing_label.text = "Drawing %s" % ZONE_TYPES[kind].label
		placing_delta.text = "−%s → %s" % [MHStyle.kg(freeform_cost), MHStyle.kg(freeform_after)] if freeform_points.size() >= 3 else ""
		placing_delta.add_theme_color_override("font_color", MHStyle.DANGER if freeform_after < 0 else (MHStyle.WARN if freeform_after < MHGame.cargo_budget() * .1 else MHStyle.accent))
		state = "valid" if reason.is_empty() else "invalid"
		message = "%.1f m wall · %.1f m² · click first point or Enter to close" % [_freeform_current_wall_length(_freeform_cursor_point()), area]
		if not reason.is_empty(): message = reason
		# Too few corners yet is a step to take, not an error.
		if freeform_points.is_empty():
			state = "valid"; message = "Angled room · click a cell corner to start (V: rectangle)"
		elif freeform_points.size() < 3:
			state = "valid"; message = "%.1f m wall · click the next corner" % _freeform_current_wall_length(_freeform_cursor_point())
	elif not angled_mount.is_empty():
		var angled_length := float(angled_mount.get("length", CELL))
		var angled_cost := cell_cost(kind) * (_angled_corridor_bays(angled_length) if kind == "corridor" else 1)
		var angled_after := MHGame.cargo_budget() - _used_cargo() - earth_cost(angled_cost, zone_printable(kind))
		placing_label.text = "Placing %s · 45° wall" % placing_name
		placing_delta.text = "−%s → %s" % [MHStyle.kg(angled_cost), MHStyle.kg(angled_after)]
		placing_delta.add_theme_color_override("font_color", MHStyle.DANGER if angled_after < 0 else (MHStyle.WARN if angled_after < MHGame.cargo_budget() * .1 else MHStyle.accent))
		state = "valid" if reason.is_empty() else "invalid"
		message = "45° wall mount · drag outward for corridor length" if kind == "corridor" else "45° wall mount · connector will face outside · click from either side"
		if not reason.is_empty(): message = reason
	else:
		var cost:=_zone_cost(cells)
		var earth := earth_cost(cost, zone_printable(kind))
		var after:=MHGame.cargo_budget()-_used_cargo()-earth
		placing_label.text="Placing %s" % ZONE_TYPES[kind].label
		placing_delta.text=("−%s → %s" % [MHStyle.kg(earth),MHStyle.kg(after)] + ("  (%s printed)" % MHStyle.kg(cost - earth) if earth < cost else "")) if not cells.is_empty() else ""
		placing_delta.add_theme_color_override("font_color",MHStyle.DANGER if after<0 else (MHStyle.WARN if after<MHGame.cargo_budget()*.1 else MHStyle.accent))
		if not reason.is_empty(): state="invalid"; message=reason
		elif kind=="corridor" and corridor_diagonal:
			state="valid"; message="45° leg · click to place · T back to straight"
		elif kind=="corridor":
			state="valid"
			if not corridor_drawing: message="Click to start · start on a room to leave from it"; placing_delta.text=""
			elif corridor_diagonal: message="45° leg · click to place · T back to straight" if reason.is_empty() else reason
			elif cells.is_empty(): message="Click here to finish · right-click ends it"
			else: message="%d m · click to place this leg · R flips the bend · T for 45° · right-click ends" % (cells.size()*int(CELL))
		elif not cells.is_empty():
			var bounds:=_cell_bounds(cells)
			state="valid"; message="%d %s · %d × %d m" % [cells.size(),"cell" if cells.size()==1 else "cells",bounds.size.x*int(CELL),bounds.size.y*int(CELL)]
			if kind=="general" and BUILD_RULES.stage(self)=="set_down" and BUILD_RULES.kit_drop(self):
				message="Hab · %d of %d cells · %d × %d m · R turns the door" % [cells.size(),BUILD_RULES.KIT_CELLS,bounds.size.x*int(CELL),bounds.size.y*int(CELL)]
	var key:=state+message
	if key!=_last_reason:
		_last_reason=key
		for child in hologram_pill.get_children(): child.queue_free()
		if not state.is_empty(): hologram_pill.add_child(MHStyle.hologram_status(state,message))
	hologram_pill.visible=build_mode and not state.is_empty()
	if hologram_pill.visible:
		var mouse:=ui.get_local_mouse_position()
		var pill_width:=(hologram_pill.get_child(0) as Control).size.x if hologram_pill.get_child_count()>0 else 360.0
		var right_edge:=ui.size.x-(504.0 if catalogue.visible else 136.0)
		hologram_pill.position=Vector2(clampf(mouse.x+22,24,maxf(24.0,right_edge-pill_width)),clampf(mouse.y-64,24,ui.size.y))

## 24 Nov playtest: removing something should say what it gave back.
## Take resources_snapshot() before a removal, then removed_note() after it.
func resources_snapshot() -> Dictionary:
	return {"iron": MHMaterials.metal_kg, "salvage": MHMaterials.salvage_kg, "regolith": MHChapterOne.feedstock_kg, "cargo": total_cargo() if has_method("total_cargo") else 0}

func removed_note(what: String, before: Dictionary, id := "") -> void:
	if MHChapterOne.on():
		MHChapterOne.settle(self)
		MHChapterOne.settle_regolith(self)
	var back: Array = []
	for key in ["iron", "salvage", "regolith"]:
		var gained := float(resources_snapshot()[key]) - float(before.get(key, 0.0))
		if gained >= .5: back.append("+%s %s" % [MHStyle.kg(roundi(gained)), key])
	var text := ""
	if not back.is_empty(): text = ", ".join(back) + " returned to the store."
	elif not MHChapterOne.on():
		var cargo := int(before.get("cargo", 0)) - int(total_cargo()) if has_method("total_cargo") else 0
		text = "+%s cargo returned." % MHStyle.kg(cargo) if cargo > 0 else "Nothing to refund."
	elif not id.is_empty() and MHChapterOne.needs_stock(id) and MHChapterOne.available(id, self) > 0:
		text = "Back on the build bar: ×%d ready to place again." % MHChapterOne.available(id, self)
	else: text = "Nothing to refund: it cost nothing to place."
	_flash_notice("valid", "Removed: " + what, text)

func _flash_notice(tone: String,heading: String,text: String,play_sound := true) -> void:
	if notice_column==null: return
	# Each notice tone has its own sound; "valid" notices are removals.
	var sound:String={"invalid":"invalid","warn":"warn","valid":"remove","info":"undo"}.get(tone,"")
	if play_sound and not sound.is_empty(): MHAudio.sfx(sound)
	# Walking about, the build UI is hidden: the explore HUD shows it instead.
	var explore_hud:=get_tree().get_first_node_in_group("explore_hud") as CanvasLayer if is_inside_tree() else null
	if not notice_column.is_visible_in_tree() and explore_hud!=null and explore_hud.visible:
		explore_hud.call("flash_notice",tone,heading,text); return
	while notice_column.get_child_count()>=2: var oldest:=notice_column.get_child(0); notice_column.remove_child(oldest); oldest.queue_free()
	var item:=MHStyle.notice(tone,heading,text); notice_column.add_child(item)
	var fade:=item.create_tween(); fade.tween_interval(3.2); fade.tween_property(item,"modulate:a",0.0,.3); fade.tween_callback(item.queue_free)
