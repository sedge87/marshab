extends Node3D
const MHPack := preload("res://scripts/pack.gd")
const MHLocker := preload("res://scripts/locker.gd")
const MHItems := preload("res://scripts/items.gd")
const ITEM_FIELD := preload("res://scripts/item_field.gd")
const MHSaves := preload("res://scripts/saves.gd")   # named saves, one file per base

const WEATHER_SCRIPT := preload("res://scripts/weather.gd")
const SITE_WEATHER := preload("res://scripts/site_weather.gd")
const ALERTS_SCRIPT := preload("res://scripts/habitat_alerts.gd")
const MISSION_CONTROL_LINK := preload("res://scripts/mission_control_link.gd")
const GAR_Y_ORDERS := preload("res://scripts/gar_y_orders.gd")
const SLEEP := preload("res://scripts/sleep.gd")
const SLATE_CRADLE := preload("res://scripts/slate_cradle.gd")
const ORBITER_SKY := preload("res://scripts/orbiter_sky.gd")
const FIRST_STEP := preload("res://scripts/first_step.gd")
## Seconds after touchdown that the text from orbit lights the slate.
const SLATE_LIGHTS_AT := 10.0
const CARRY := preload("res://scripts/carry.gd")
const SUIT := preload("res://scripts/suit.gd")
const CABIN_LIFE := preload("res://scripts/lander_cabin_life.gd")
const BODY := preload("res://scripts/body.gd")
const KNOWN := preload("res://scripts/known_things.gd")
const NOTES := preload("res://scripts/notes.gd")
const PIT_SITE := preload("res://scripts/pit_site.gd")
const ROPE_ROUTES := preload("res://scripts/rope_routes.gd")
const RESCUE_REACH := preload("res://scripts/rescue_reach.gd")
const LIFEPOD := preload("res://scripts/lifepod.gd")
const WALKER := preload("res://scripts/walker.gd")
const MODULE_LIFE := preload("res://scripts/module_life.gd")
const DESCENT_SEEN := 450.0   # metres round the landing the descent cameras saw
const ORBITER_TEXTS := preload("res://scripts/orbiter_texts.gd")
const HABITAT_MONITOR := preload("res://scripts/habitat_monitor.gd")
const HABITAT_CAMERAS := preload("res://scripts/habitat_cameras.gd")
const SHOWCASE_SCRIPT := preload("res://scripts/showcase.gd")
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const MENU_SCENE := "res://scenes/main_menu.tscn"
const ORIGINAL_ENVIRONMENT_SCRIPT := preload("res://scripts/original_mars_environment.gd")
const BUILD_CONTROLLER_SCRIPT := preload("res://scripts/build_controller.gd")
const INTERIOR_BUILD_CONTROLLER_SCRIPT := preload("res://scripts/interior_build_controller.gd")
const SURFACE_BUILD_CONTROLLER_SCRIPT := preload("res://scripts/surface_build_controller.gd")
const DAY_NIGHT_SCRIPT := preload("res://scripts/site_day_night.gd")
const DEBUG_PANEL_SCRIPT := preload("res://scripts/debug_panel.gd")
const CREW_LANDER_SCRIPT := preload("res://scripts/crew_lander.gd")
const CARGO_LANDER_SCRIPT := preload("res://scripts/cargo_lander.gd")
## Chapter one (scripts/chapter_one.gd): the crates, the hand corer and the fabricator's screen.
const PRECURSOR_CRATE := preload("res://scripts/precursor_crate.gd")
const HAND_CORER := preload("res://scripts/hand_corer.gd")
const SURVEY_STAKES := preload("res://scripts/survey_stakes.gd")
const SAMPLE_TOOLS := preload("res://scripts/sample_tools.gd")
const JOURNAL_KEEPER := preload("res://scripts/journal_keeper.gd")
const LOCKER_KEEPER := preload("res://scripts/locker_keeper.gd")
const SLATE_CAMERA := preload("res://scripts/slate_camera.gd")
const LAB_SCREEN := preload("res://scripts/lab_screen.gd")
const FABRICATOR_SCREEN := preload("res://scripts/fabricator_screen.gd")
var hand_corer: Node
var field_kit: Node   # scripts/field_kit.gd: version 3's tools in hand, keys 1–4
var survey_stakes: Node3D   # scripts/survey_stakes.gd (chapter one): GAR-Y's readings as stakes, T + F pings them
var sample_tools: Node   # step 5: scoop, rock chips, the sample case
var journal_keeper: Node   # step 5: J, the bunk's notebook, sketches
var slate_camera: Node     # the slate's Camera app: photos into the journal
var slate_lens: Node       # C: the slate as a camera with lenses (phase 3, scripts/slate_lens.gd)
var corer_counter: Node    # the corer's neutron counter (phase 3, scripts/corer_counter.gd)
var _chapter_check := 0.0
var _chapter_hours := -1.0
const LANDING_PICKER_SCRIPT := preload("res://scripts/landing_picker.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const SCOUT_ROVER_SCENE_PATH := "res://scenes/mars_scout_rover.tscn"
# Optional companion feature. Set false to remove it without touching player,
# habitat or simulation code.
const SPAWN_SCOUT_ROVER := true

var environment
var builder: BuildController
var player: CharacterBody3D
var explore_hud: MHExploreHUD
var overlay_layer: CanvasLayer
var pause_menu: MHPauseMenu
var mission_control: MHMissionControl
var dust: CPUParticles3D
var weather: Node   # scripts/weather.gd: storm warnings, haze, dust and sound
## Each site's own weather (frost, fog, dust devils, quakes, twilight clouds).
var site_weather: Node3D
var alerts: Node    # scripts/habitat_alerts.gd: habitat alerts (backlog 26)
var earth_link: Node   # scripts/mission_control_link.gd: delayed messages from Earth
var _earth_link_state := {}
var sleep: Node   # scripts/sleep.gd: sleep at a bunk to pass the time
var carry: Node   # scripts/carry.gd: pick up small things and put them elsewhere
var suit: Node    # scripts/suit.gd: your suit's oxygen, power and scrubber (hold Alt for the wrist pad)
var _suit_state := {}
var cabin_life: Node   # scripts/lander_cabin_life.gd: the lander cabin on the new survival core
var _cabin_state := {}
var body: Node         # scripts/body.gd: the place you're in acts on you
var _body_state := {}
var known: Node        # scripts/known_things.gd: what you, GAR-Y and Earth know; the Map's fog and pins
var _known_state := {}
var notes: Node        # scripts/notes.gd: your inner voice, the slate's Notes app
var _notes_state := {}
var lifepod: Node3D     # scripts/lifepod.gd: the lifepod days (water, threads, salvage, the tiny printer)
var walker: Node3D      # scripts/walker.gd: Walker 1 and the General Module (step 3c)
var _walker_state := {}
var module_life: Node   # scripts/module_life.gd: the General Module's own life support (3c); Walker 1's core
var _module_life_state := {}
## Several bases (A4): each core's life support, by base id ("w1" is
## module_life), and the walkers after Walker 1 (C1 places them).
var cores: Dictionary = {}
var _cores_state := {}
var walkers: Dictionary = {}
var _walkers_state := {}
var pit_site: Node3D  # scripts/pit_site.gd: the Collapse pit's overhang, ice band and what the hammer and GAR-Y find there
var _pit_state := {}
const PLAYTEST_CHECKLIST := preload("res://scripts/playtest_checklist.gd")
var playtest_checklist: CanvasLayer   # scripts/playtest_checklist.gd: the Pit prototype's steps (H)
var _checklist_state := {}
var rope_routes: Node3D  # scripts/rope_routes.gd: anchors, ropes and your line kit
var _ropes_state := {}
var rescue_reach: Node3D  # scripts/rescue_reach.gd: can GAR-Y reach you, and what you dropped
var _reach_state := {}
var _pit_fresh := false   # a new Pit prototype game: place you by the pit (once)
var _first_step_state := {}
var first_step: Node             # the first step on Mars and its boot print (scripts/first_step.gd)
var _lifepod_state := {}
var _item_field_state := {}
var item_field: Node    # loop slice 1: materials round the lander, beacon stakes (scripts/item_field.gd)
var _saved_opening_version := 0   # 0: a new game
const SURVEY_LINE := preload("res://scripts/survey_line.gd")
var _survey: Node                 # survey lines (scripts/survey_line.gd), GAR-Y reading the ground
var _survey_state := {}
## The old scripted opening (opening_days.gd, opening_slice.gd) is gone (1 Dec;
## tag v0.4-old-opening). Kept null so callers that ask after it see "no opening".
var opening_days: Node = null
## GAR-Y is met at its pallet (or finds you) in revamp games; it's there from
## the start otherwise.
var gary_met := true
var orbiter_texts: Node  # scripts/orbiter_texts.gd: the orbiter crew's texts and photos (Comms)
const REPLIES := preload("res://scripts/replies.gd")
const RADIO := preload("res://scripts/radio.gd")
var radio: Node        # scripts/radio.gd: Castellanos and you (docs/radio.md)
var _radio_state := {}
## Which opening this game played. 1-3 were the old scripted openings (removed
## 1 Dec, tag v0.4-old-opening); a new game is NO_OPENING: you land, GAR-Y and
## Walker 1 are there and working, and you're free. The new opening (phase0
## assessment §2) will take its place. The field kit's slots gate from 3 up.
const NO_OPENING := 4
## The silent-outposts opening (docs/silent-outposts.md §14): land by the dark
## landing pad, light its beacon, Walker 1 comes in, choose a home site (scripts/outposts_opening.gd).
const OUTPOSTS_OPENING := 5
## What a new game plays: the main menu sets OUTPOSTS_OPENING; tests keep the old "land, then free".
static var new_game_opening := NO_OPENING   # the main menu picks OUTPOSTS_OPENING for a new game
const OUTPOSTS := preload("res://scripts/outposts_opening.gd")
const WAKE_UP := preload("res://scripts/wake_up.gd")
var outposts: Node     # scripts/outposts_opening.gd (version 5 games)
var _outposts_state := {}
var footprints: Node    # scripts/footprints.gd: boot prints and wheel tracks
var _footprints_state := {}
var _lens_state := {}
var vehicle_bench: Node   # loop slice 4: the Garage's vehicle bench (scripts/vehicle_bench.gd)
var equipment_bench: Node   # slice 8: the Workshop's equipment bench (scripts/equipment_bench.gd)
var suit_visor: Node        # slice 8: the visors' readouts and the UV head's glow (scripts/suit_visor.gd)
var _equip_state: Dictionary = {}
var machine_tiers: Node     # 6 Dec: Mk II upgrades (scripts/machine_tiers.gd); its state saves with chapter one
var survey: Node            # 6 Dec: the Survey room's console (scripts/survey_console.gd)
var _survey_room_state: Dictionary = {}
var _bench_state := {}
var _counter_state := {}
var opening_version := NO_OPENING
var replies: Node        # scripts/replies.gd: your short replies to ARDEN and the texts
var _replies_state := {}
var _texts_state := {}
var _danger_t := 0.0
var gar_y_orders: CanvasLayer   # scripts/gar_y_orders.gd: hold G to give GAR-Y orders
var monitor: Control            # the open live view (habitat_monitor.gd or habitat_cameras.gd)
var showcase: Node              # scripts/showcase.gd, in Showcase mode
var scout_rover: Node3D
## The vehicles (scripts/crew_rover.gd; A7, docs/bases-and-vehicles.md
## "As built (A7)"): the pressurised rover (crew_rover) and the scout buggy,
## and the scout drone (scripts/scout_drone.gd) with a drone dock at every
## Garage (scripts/drone_dock.gd). On a region site they're found as wrecks
## out in the land once the guided chapters are over (A7 test spawns; C1
## places the wrecks for real). Elsewhere the rover appears in the Garage
## (the old rule). All saved with the base.
const CREW_ROVER_SCRIPT := preload("res://scripts/crew_rover.gd")
const SCOUT_DRONE_SCRIPT := preload("res://scripts/scout_drone.gd")
const DRONE_DOCK_SCRIPT := preload("res://scripts/drone_dock.gd")
const VEHICLE_MODEL := preload("res://scripts/vehicle_model.gd")
const DROP_SHELL := preload("res://scripts/drop_shell.gd")
## 21 Nov (docs/intro-rework.md R3): what each vehicle came down in, set out at
## its wreck and kept after it's fixed. kind -> scripts/drop_shell.gd.
var drop_shells := {}
var _shell_spots := {}   # kind -> Vector3, from the save, set out on the next check
## A wreck joins the record only once you've seen it (its chute or capsule):
## this close, by kind.
const WRECK_SEEN := {"buggy": 350.0, "drone": 160.0, "rover": 260.0}
const RegionTerrain := preload("res://scripts/region_terrain.gd")
## A7 test spawns, from the lander: [kind, metres out, degrees off the way
## to the region's middle]. C1 moves them: the buggy into a ring 1 cargo
## wreck, the rover into a big wreck at the edge of ring 2.
const WRECK_SPAWNS := [["buggy", 2600.0, 40.0], ["rover", 2400.0, -10.0]]   # loop slice 4: the buggy's far out, a trike run (too far to walk on a bare suit's air)
var crew_rover: CharacterBody3D
var buggy: CharacterBody3D
var drone: Node3D
var _buggy_state := {}
var trike: CharacterBody3D     # loop slice 4: built at the Garage's bench (scripts/vehicle_bench.gd)
var _trike_state := {}
var _drone_state := {}
var _vehicle_check := 0.0
var debug_vehicles_now := false   # the debug panel: wrecks out now, chapters or not
var pda: MHPda   # the slate (scripts/pda.gd, docs/pda.md): Tab
var region_map: CanvasLayer   # scripts/region_map.gd (region sites only): Tab, and your trail since the airlock
var _crew_rover_state := {}
var interior_builder: MHInteriorBuildController
var surface_builder: MHSurfaceBuildController
var day_night: MHSiteDayNight
var debug_panel: CanvasLayer
var lander: Node3D
# New games start inside the lander: "inside" until the hatch opens, "open"
# until the player steps out, then "done".
var _start_in_lander := false
var _intro_stage := "done"
var _after_slate_done := false
var slate_cradle: Node3D   # your slate on the console at touchdown (scripts/slate_cradle.gd)
var _slate_state := {}     # the slate's key-label count (scripts/pda.gd)
const SOL_CARD := preload("res://scripts/sol_card.gd")
var sol_card_shown := 1     # the last sol whose card showed (scripts/sol_card.gd)
var _sol_check := 0.0
var _landing_miss := 0.0   # metres between the chosen target and the touchdown
## ARDEN's getting-started tutorial (scripts/tutorial.gd), when chosen.
const TUTORIAL_SCRIPT := preload("res://scripts/tutorial.gd")
var tutorial: CanvasLayer
var _tutorial_state := {}
## One-off things the tutorial watches for: crew_screen, saved.
var guide_flags := {}
# Only the nearest lights are on at once (the graphics preset's
# light_budget: 48 on Low up to 256 on Ultra), so a big base stays fast on a
# laptop; their glowing diffusers always show.
const LIGHT_RANGE := 40.0
var _budget_lights: Array = []
var _budget_dirty := true
# The cargo landers on site (chapter one's precursor cargo).
var cargo_landers: Array = []
# Survival and Freedom: resupply landers on compressed launch windows.
var resupply_landers: Array = []   # [{position, yaw}] for saving
var _resupply_check := 0.0

func _ready() -> void:
	add_to_group("habitat_world")
	MHGame.set_accent(MHGame.accent_index)
	# The outposts opening's home sites are graded flat (docs/silent-outposts.md
	# §17): the ground needs them before it's built.
	var outposts_game := MHGame.pending_save_state.has("outposts") or (MHGame.pending_save_state.is_empty() and new_game_opening == OUTPOSTS_OPENING)
	MHSiteTerrain.graded_sites = OUTPOSTS.graded_sites() if outposts_game else []
	_build_landscape()
	# Region sites (gameplay loop prototype): Tab shows the region map.
	if MHSiteTerrain.shape() == "region":
		region_map = preload("res://scripts/region_map.gd").new()
		region_map.setup(self, MHSiteTerrain.region_zone())
		add_child(region_map)
	lander = CREW_LANDER_SCRIPT.new()
	add_child(lander)
	_land_lander()
	_start_in_lander = MHGame.pending_save_state.is_empty()   # every new game opens in the lander
	_spawn_player()
	_spawn_scout_rover()
	builder = BUILD_CONTROLLER_SCRIPT.new()
	builder.lander = lander
	add_child(builder)
	if scout_rover != null: scout_rover.set("habitat", builder)   # it roams the rooms indoors
	builder.mission_control_requested.connect(_open_mission_control)
	builder.habitat_changed.connect(func() -> void: _budget_dirty = true)
	builder.habitat_changed.connect(_sync_crew_rover)
	builder.interior_build_requested.connect(_open_interior_build)
	builder.surface_build_requested.connect(_open_surface_build)
	interior_builder = INTERIOR_BUILD_CONTROLLER_SCRIPT.new()
	add_child(interior_builder)
	interior_builder.setup(player, builder)
	surface_builder = SURFACE_BUILD_CONTROLLER_SCRIPT.new()
	add_child(surface_builder)
	surface_builder.setup(player, builder)
	day_night = DAY_NIGHT_SCRIPT.new()
	add_child(day_night)
	day_night.setup(environment, builder)
	# A new game lands mid-morning, four hours after sunrise (playtest 14 Nov:
	# landing at 06:00, the three pallets were home by early afternoon and the
	# sunset talk was hours away), so day 1's walks end near dusk.
	if _start_in_lander: day_night.set_hour(float(MHGame.site().get("day_cycle", {}).get("sunrise_hour", 5.0)) + 4.0)
	_restore_pending_habitat()
	_land_precursor_cargo()
	_sync_crew_rover()
	configure_life()
	_build_hud()
	weather = WEATHER_SCRIPT.new()
	add_child(weather)
	weather.setup(self)
	site_weather = SITE_WEATHER.new()
	add_child(site_weather)
	site_weather.setup(self)
	alerts = ALERTS_SCRIPT.new()
	add_child(alerts)
	alerts.setup(self)
	# The revamp: Earth's link is lost at touchdown (the high-gain lost lock),
	# so Mission Control stays silent; the CAPCOMs come back as letters after
	# the comms repair (systems-and-items §10e+).
	if not MHChapterOne.new_rules():
		earth_link = MISSION_CONTROL_LINK.new()
		add_child(earth_link)
		earth_link.setup(self)
		earth_link.restore_state(_earth_link_state)
	sleep = SLEEP.new()
	add_child(sleep)
	sleep.setup(self)
	carry = CARRY.new()
	add_child(carry)
	carry.setup(self)
	suit = SUIT.new()
	add_child(suit)
	suit.setup(self)
	suit.restore_state(_suit_state)
	cabin_life = CABIN_LIFE.new()
	add_child(cabin_life)
	cabin_life.setup(self, _cabin_state)
	body = BODY.new()
	add_child(body)
	body.setup(self, _body_state)
	if region_map != null:
		known = KNOWN.new()
		known.setup(self, region_map.origin(), region_map.region_half())
		add_child(known)
		if not _known_state.is_empty(): known.load_state(_known_state)
		elif not _start_in_lander: known.from_trail(region_map.trail)   # a save from before the record
		if _start_in_lander and MHGame.game_mode == "creative": known.reveal_all()
		# What the lander's cameras saw on the way down (master-design §2).
		elif _start_in_lander and _known_state.is_empty() and lander != null:
			known.reveal(Vector2(lander.global_position.x, lander.global_position.z) + known.origin, DESCENT_SEEN)
	# Lights on pallets, airlocks and drone markers, seen as you get near (21 Nov).
	var beacons := preload("res://scripts/beacons.gd").new()
	beacons.setup(self)
	add_child(beacons)
	# Your boot prints and GAR-Y's tracks, which the wind takes back (1 Dec).
	footprints = preload("res://scripts/footprints.gd").new()
	add_child(footprints)
	footprints.setup(self, _footprints_state)
	notes = NOTES.new()
	add_child(notes)
	notes.setup(self, _notes_state, _start_in_lander)
	# Land, then free (1 Dec): Walker 1 stands ready beside the lander and GAR-Y
	# is out with you. The lifepod keeps the lander's food, water and bench.
	if MHChapterOne.new_rules() and not MHChapterOne.crates_landing and lander != null:
		opening_version = int(_saved_opening_version) if _saved_opening_version > 0 else new_game_opening
		first_step = FIRST_STEP.new()
		first_step.setup(self, _first_step_state)
		add_child(first_step)
		lifepod = LIFEPOD.new()
		add_child(lifepod)
		lifepod.setup(self, _lifepod_state)
		item_field = ITEM_FIELD.new().setup(self, _item_field_state)
		add_child(item_field)
		if opening_version == OUTPOSTS_OPENING:
			outposts = OUTPOSTS.new()
			add_child(outposts)
			outposts.setup(self, _outposts_state)
		for id in _walkers_state:
			var more: Node3D = add_walker(str(id), Vector3.INF, _walkers_state[id] as Dictionary)
			if str(more.state) == "done": start_core(str(id))
		if not _walker_state.is_empty() and not walkers.has("w1"):
			walker = WALKER.new()
			add_child(walker)
			walker.setup(self, _walker_state)
			walkers[str(walker.base_id)] = walker
			if str(walker.state) == "done": start_core(str(walker.base_id))
		if not walkers.has("w1"):
			if outposts != null: walkers["w1"] = add_walker("w1", Vector3.INF, outposts.new_walker_state())
			else: walkers["w1"] = add_walker("w1", _walker_one_spot())
		walker = walkers["w1"]
		if outposts != null: outposts.attach_walker(walker)
		_survey = SURVEY_LINE.new()
		add_child(_survey)
		_survey.setup(self, null, _survey_state)
		if _start_in_lander:
			# Your field kit from touchdown: corer and scoop, hammer, survey stakes.
			MHChapterOne.has_corer = true
			MHChapterOne.has_hammer = true
	if not MHSiteTerrain.region_zone().is_empty():
		pit_site = PIT_SITE.new()
		pit_site.setup(self, _pit_state)
		add_child(pit_site)
		if MHGame.pit_prototype:
			playtest_checklist = PLAYTEST_CHECKLIST.new()
			playtest_checklist.setup(self, _checklist_state)
			add_child(playtest_checklist)
	rope_routes = ROPE_ROUTES.new()
	rope_routes.setup(self, _ropes_state)
	add_child(rope_routes)
	if _start_in_lander and MHChapterOne.new_rules() and rope_routes.ropes == 0 and rope_routes.anchors == 0: rope_routes.add_line_kit()   # and one line kit
	rescue_reach = RESCUE_REACH.new()
	rescue_reach.setup(self, _reach_state)
	add_child(rescue_reach)
	if _pit_fresh: call_deferred("_pit_fresh_start")
	replies = REPLIES.new()
	replies.setup(self, _replies_state)
	add_child(replies)
	if MHChapterOne.new_rules():
		radio = RADIO.new()
		add_child(radio)
		radio.setup(self, _radio_state)
	if MHChapterOne.new_rules():
		orbiter_texts = ORBITER_TEXTS.new()
		add_child(orbiter_texts)
		orbiter_texts.setup(self, _texts_state)
	gar_y_orders = GAR_Y_ORDERS.new()
	add_child(gar_y_orders)
	gar_y_orders.setup(self)
	_begin_lander_intro()
	if MHChapterOne.on():
		hand_corer = HAND_CORER.new().setup(self)
		add_child(hand_corer)
		survey_stakes = SURVEY_STAKES.new().setup(self)
		add_child(survey_stakes)
		sample_tools = SAMPLE_TOOLS.new().setup(self)
		add_child(sample_tools)
		field_kit = preload("res://scripts/field_kit.gd").new()
		add_child(field_kit)
		field_kit.setup(self, MHGame.pending_save_state.get("field_kit", {}))
		add_child(LOCKER_KEEPER.new().setup(self))   # inventory step 2: E on a locker
		vehicle_bench = preload("res://scripts/vehicle_bench.gd").new().setup(self)
		vehicle_bench.load_state(_bench_state)
		add_child(vehicle_bench)
		equipment_bench = preload("res://scripts/equipment_bench.gd").new().setup(self)
		equipment_bench.load_state(_equip_state)
		add_child(equipment_bench)
		suit_visor = preload("res://scripts/suit_visor.gd").new().setup(self)
		add_child(suit_visor)
		machine_tiers = preload("res://scripts/machine_tiers.gd").new().setup(self)
		add_child(machine_tiers)
		survey = preload("res://scripts/survey_console.gd").new().setup(self)
		survey.load_state(_survey_room_state)
		add_child(survey)
		journal_keeper = JOURNAL_KEEPER.new().setup(self)
		add_child(journal_keeper)
		slate_camera = SLATE_CAMERA.new().setup(self)
		add_child(slate_camera)
		slate_lens = preload("res://scripts/slate_lens.gd").new().setup(self, _lens_state)
		add_child(slate_lens)
		corer_counter = preload("res://scripts/corer_counter.gd").new().setup(self, _counter_state)
		add_child(corer_counter)
	if str(_tutorial_state.get("mode", "off")) == "full" and not MHGame.showcase:
		tutorial = TUTORIAL_SCRIPT.new()
		tutorial.setup(self, _tutorial_state)
		add_child(tutorial)
	_apply_settings()
	_play_intro()
	MHAudio.music("surface")
	MHAudio.ambience("outside")
	MHAudio.build_layer(false)
	# Showcase: the base presents itself (scripts/showcase.gd).
	if MHGame.showcase:
		_intro_stage = "done"
		showcase = SHOWCASE_SCRIPT.new()
		add_child(showcase)
		showcase.setup.call_deferred(self)
	MHAudio.muffle(false)

func _unhandled_input(event: InputEvent) -> void:
	# Hidden debug tools for testing: Ctrl+Shift+F12.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12 and event.ctrl_pressed and event.shift_pressed:
		if debug_panel == null:
			debug_panel = DEBUG_PANEL_SCRIPT.new()
			debug_panel.setup(self)
			add_child(debug_panel)
		else:
			debug_panel.toggle()
		get_viewport().set_input_as_handled()
		return
	if monitor != null or showcase != null: return   # those handle their own keys
	# F5 quicksaves, F9 loads this base's last save (2 Dec playtest: crouch
	# plus walking backwards was Ctrl+S, and saved by accident; 3 Dec: F8 is
	# the Godot editor's stop key, so it quit the game when run from there).
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5:
		save_now()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9 and not event.ctrl_pressed:
		if not MHSaves.current_path.is_empty() and FileAccess.file_exists(MHSaves.current_path): _load_save(MHSaves.current_path)
		elif weather != null: weather.toast("Nothing to load", "This base hasn't been saved yet: F5 saves.")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or MHInput.pressed(event, "pause"):
		if pause_menu == null: _show_pause()
		else: _resume()
	elif event is InputEventJoypadButton and MHInput.pressed(event, "map") and pda != null and pda.can_open():
		pda.open("map")
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		# M raises the slate on Base. The new rules have no Mission Control to fall back on.
		if pda != null and pda.can_open(): pda.open("base")
		elif not MHChapterOne.new_rules(): _open_mission_control()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C and not event.ctrl_pressed and not bool(player.get_meta("build_mode_active", false)) and not bool(player.get_meta("driving", false)):
		# C raises the slate on Comms (the new rules: your crew's in orbit).
		if MHChapterOne.new_rules():
			if pda != null and pda.can_open(): pda.open("comms")
			return
		# The older rules: straight to the Crew screen (in Mission Control).
		_open_mission_control()
		if mission_control != null:
			mission_control.call_deferred("_show_crew")
			guide_flags["crew_screen"] = true

func _open_interior_build() -> void:
	if pause_menu != null or mission_control != null or interior_builder == null:
		return
	interior_builder.enter()

func _open_surface_build(id: String) -> void:
	if pause_menu != null or mission_control != null or surface_builder == null:
		return
	surface_builder.enter(id)

# Wind outside, life-support hum once the player is inside a habitat zone.
var _space_check := 0.0
var _autosave_in := AUTOSAVE_SECONDS
const AUTOSAVE_SECONDS := 600.0   # free play: every 10 minutes, once the base has a save

func _process(delta: float) -> void:
	_update_lander_intro()
	_vehicle_check -= delta
	if _vehicle_check <= 0.0:
		_vehicle_check = 2.0
		if builder != null and MHSiteTerrain.shape() == "region": _sync_region_vehicles()
	_sol_check -= delta
	if _sol_check <= 0.0:
		_sol_check = 1.0
		_check_sol_card()
	_danger_t -= delta
	if _danger_t <= 0.0:
		_danger_t = 1.0
		MHAudio.danger(danger_level())
	if not MHGame.showcase and not MHSaves.current_path.is_empty() and not get_tree().paused:
		_autosave_in -= delta
		if _autosave_in <= 0.0:
			_autosave_in = AUTOSAVE_SECONDS
			MHSaves.save_current(current_state(), null, save_details())
	_update_dynamic_resolution(delta)
	_resupply_check -= delta
	if _resupply_check <= 0.0:
		_resupply_check = 1.0
		_check_resupply()
	_chapter_check -= delta
	if _chapter_check <= 0.0:
		_chapter_check = .5
		_tick_chapter_one()
	_space_check -= delta
	if _space_check > 0.0: return
	_space_check = .3
	_apply_light_budget()
	var eye := get_viewport().get_camera_3d()
	if eye != null: builder.update_furniture_visibility(eye.global_position)
	# Room lights: the room you're in counts as occupied (like a motion sensor).
	var you_in := builder._room_key_at(Vector2(player.global_position.x, player.global_position.z)) if builder.is_inside(player.global_position) else ""
	if builder.simulation().player_room != you_in:
		builder.simulation().player_room = you_in
		builder.simulation().invalidate()
	builder.update_room_lights()
	# High and Ultra: the ceiling lights in the room you're in cast shadows.
	var room_shadows := bool(MHGame.setting("room_shadows"))
	for node in get_tree().get_nodes_in_group("room_fixture_light"):
		var spot := node as SpotLight3D
		var cast := room_shadows and not you_in.is_empty() and str(spot.get_meta("room_key", "")) == you_in and spot.light_energy > .5
		if spot.shadow_enabled != cast: spot.shadow_enabled = cast
	var inside: bool = not builder.build_mode and (builder.is_inside(player.global_position) or bool(lander.cabin_contains(player.global_position)))
	MHAudio.ambience("inside" if inside else "outside")
	# Interior fill light only while the habitat's own lights are on (not in
	# the lander, which keeps its own dim cabin lighting).
	var fill := not builder.build_mode and builder.is_inside(player.global_position) and builder.room_light_state(you_in) == "on"
	var in_cabin: bool = lander.cabin_contains(player.global_position) or cargo_landers.any(func(c): return c.hold_contains(player.global_position))
	var in_habitat: bool = not builder.build_mode and builder.is_inside(player.global_position)
	environment.cave_dark = MHCaves.darkness(player.global_position)
	if environment.interior_fill != fill or environment.cabin_dim != in_cabin or environment.inside_habitat != in_habitat:
		environment.interior_fill = fill
		environment.cabin_dim = in_cabin
		environment.inside_habitat = in_habitat
		environment.apply_daylight(MHGame.sunlight_fraction)

func _apply_light_budget() -> void:
	if _budget_dirty:
		_budget_dirty = false
		_budget_lights = find_children("*", "Light3D", true, false).filter(func(l): return not (l is DirectionalLight3D) and not player.is_ancestor_of(l) and not bool(l.get_meta("budget_exempt", false)))
		# Lights at the edge of the budget fade out with distance, not pop.
		for light in _budget_lights:
			# Small lamps inside furniture don't feed bounce light (SDFGI would
			# spread them through thin panels); ceiling lights and the sun do.
			if not (light as Node).is_in_group("room_fixture_light"): (light as Light3D).light_indirect_energy = 0.0
			(light as Light3D).distance_fade_enabled = true
			(light as Light3D).distance_fade_begin = LIGHT_RANGE - 10.0
			(light as Light3D).distance_fade_length = 8.0
	var camera := get_viewport().get_camera_3d()
	if camera == null: return
	var eye := camera.global_position
	var live: Array = _budget_lights.filter(func(l): return is_instance_valid(l) and l.is_inside_tree())
	if live.size() != _budget_lights.size(): _budget_dirty = true
	# Ceiling lights in dark rooms don't use up the budget.
	var dark := live.filter(func(l): return l.is_in_group("room_fixture_light") and (l as Light3D).light_energy < .01)
	for light in dark: (light as Light3D).visible = false
	live = live.filter(func(l): return not dark.has(l))
	live.sort_custom(func(a, b): return eye.distance_squared_to(a.global_position) < eye.distance_squared_to(b.global_position))
	var budget := int(MHGame.setting("light_budget"))
	for index in range(live.size()):
		var light: Light3D = live[index]
		# Never relight a lamp its owner switched off ("rig_on": a lamp's switch,
		# the rover's headlights, an equipment light).
		light.visible = index < budget and eye.distance_to(light.global_position) < LIGHT_RANGE and bool(light.get_meta("rig_on", true))

# ---------- resupply landers ----------

## When a launch window comes round, a resupply lander comes down near the
## crew lander, adds its cargo, and stays on site as a landmark.
func _check_resupply() -> void:
	if not MHGame.resupplies_on() or _intro_stage != "done": return
	if MHGame.resupply_due_in_hours(builder.simulation().hours_run) > 0.0: return
	var spot := _resupply_spot()
	MHGame.resupply_count += 1
	MHGame.resupply_kg += MHGame.resupply_size_kg()
	var record := {"position": spot.position, "yaw": float(spot.yaw)}
	resupply_landers.append(record)
	var cargo := _add_resupply_lander(spot.position, float(spot.yaw), MHGame.resupply_count)
	# Seen from wherever the player is: a burn, a slow descent, dust, touchdown.
	var ground: Vector3 = spot.position
	cargo.global_position = ground + Vector3.UP * 60.0
	cargo.set_ramp(false)
	cargo.set_burn(true)
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(cargo, "global_position", ground, 7.0)
	tween.tween_callback(func() -> void:
		cargo.set_burn(false)
		cargo.set_ramp(true, true)
		MHAudio.sfx("land", 0.0, 0.0))
	MHAudio.sfx("landing", -2.0, 0.0)
	explore_hud.show_equipment_note("Resupply %d landed" % MHGame.resupply_count, "A launch window came round: %s of cargo from Earth has landed near your lander. Next one in %s sols." % [MHStyle.kg(MHGame.resupply_size_kg()), str(snappedf(MHGame.resupply_interval_sols(), 0.5))])
	builder.habitat_changed.emit()

func _add_resupply_lander(at: Vector3, yaw: float, number: int) -> Node3D:
	var cargo: Node3D = CARGO_LANDER_SCRIPT.new()
	cargo.number = number
	cargo.name = "ResupplyLander%d" % number
	add_child(cargo)
	cargo.set_meta("landmark_label", "RESUPPLY %d" % number)
	cargo.global_position = at
	cargo.rotation.y = yaw
	cargo.set_ramp(true)
	return cargo

## Flat open ground 18–30 m from the crew lander, clear of the habitat and
## earlier landers.
func _resupply_spot() -> Dictionary:
	var centre := Vector2(lander.global_position.x, lander.global_position.z)
	var taken: Array = resupply_landers.map(func(r): return Vector2((r.position as Vector3).x, (r.position as Vector3).z))
	for radius in [18.0, 23.0, 28.0, 34.0]:
		for step in range(16):
			var a: float = TAU * (step + MHGame.resupply_count * 5) / 16.0
			var p: Vector2 = centre + Vector2(cos(a), sin(a)) * radius
			if not MHSiteTerrain.is_buildable(p): continue
			if not builder._zone_at_point(p).is_empty() or builder.is_inside(Vector3(p.x, builder.habitat_base_y + .5, p.y)): continue
			var clear := true
			for zone in builder.zones:
				for cell in zone.get("cells", []):
					if Vector2(cell.x * 3.0, cell.y * 3.0).distance_to(p) < 9.0: clear = false
			for other in taken:
				if (other as Vector2).distance_to(p) < 11.0: clear = false
			if not clear: continue
			return CARGO_LANDER_SCRIPT.spot_at(p, centre)
	var fallback := centre + Vector2(20, 0)
	return {"position": Vector3(fallback.x, MHSiteTerrain.height(fallback.x, fallback.y), fallback.y), "yaw": 0.0}

## Live play: named crew and the game's challenge options
## (docs/new-game-options.md).
func configure_life() -> void:
	var sim: RefCounted = builder.simulation()
	var life: RefCounted = sim.life
	var kinds: Array = []
	life.crew_on = MHGame.simulation_on()
	# Earth's landed crew (crew_plan.gd) join the crew list by name.
	if life.crew_on and MHChapterOne.on() and MHCrewPlan.solo:
		life.ensure_crew(sim.crew_count(), MHCrewPlan.names())
		life.set_names(MHCrewPlan.names())
	if MHGame.surprise_scale() > 0.0 and MHGame.simulation_on(): kinds = ["spe", "breach", "breakdowns"]
	life.live_scale = MHGame.surprise_scale()
	life.radiation_on = MHGame.challenge_on("radiation")
	life.live_injuries = MHGame.challenge_on("injuries")
	life.live_kinds = kinds

func _add_cargo_lander(number: int) -> Node3D:
	var cargo: Node3D = CARGO_LANDER_SCRIPT.new()
	cargo.number = number
	cargo.name = "CargoLander%d" % number
	add_child(cargo)
	cargo_landers.append(cargo)
	return cargo

var _saved_hatch_open := true   # a loaded game's hatch (older saves: open)

func _land_lander() -> void:
	var saved: Dictionary = MHGame.pending_save_state.get("lander", {})
	_saved_hatch_open = bool(saved.get("hatch_open", true))
	if not saved.is_empty():
		lander.place_exact(saved.get("position", Vector3.ZERO) as Vector3, float(saved.get("yaw", 0.0)))
	elif not MHGame.pending_save_state.is_empty() or is_inf(MHGame.landing_target.x):
		lander.place_on_site()
	else:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var landed: Vector2 = LANDING_PICKER_SCRIPT.touchdown(MHGame.landing_target, MHGame.game_mode, rng)
		_landing_miss = landed.distance_to(MHGame.landing_target)
		lander.place_at(landed)
	MHGame.landing_target = Vector2.INF

## How much danger you're in, 0 to 1, for the score (MHAudio.danger): only
## out on the ground in the suit. Low oxygen, past the turn-back point, a
## leak, flat suit power, or a storm on you.
## turn_back: whether being past the turn-back point counts (the music, yes;
## the radio, no: 21 Nov playtest, GAR-Y's meeting call waited till you were
## home because he's near the edge of your air).
func danger_level(turn_back := true) -> float:
	if suit == null or not suit.active() or str(suit.where) != "outside": return 0.0
	var level := 0.0
	var o2 := float(suit.o2)
	if o2 < .25: level = maxf(level, .5 + (.25 - o2) * 2.0)
	if turn_back and suit.turn_back_hours() <= 0.0 and o2 < .9: level = maxf(level, .6)
	if bool(suit.leak): level = maxf(level, .4)
	if float(suit.power) <= 0.0: level = maxf(level, .5)
	var weather_node: Variant = get("weather")
	if weather_node != null and weather_node.get("_level") != null: level = maxf(level, float(weather_node._level) * .6)
	return clampf(level, 0.0, 1.0)

func _begin_lander_intro() -> void:
	_place_cabin_panel.call_deferred()
	# The crew's orbiter, a moving point at twilight now and then (scripts/orbiter_sky.gd).
	if MHChapterOne.new_rules() and get_tree().get_first_node_in_group("orbiter_sky") == null:
		var sky := ORBITER_SKY.new()
		sky.setup(self)
		add_child(sky)
	if not _start_in_lander:
		# A loaded game: the hatch as it was saved (open in older saves). Shut,
		# it's sealed at once (a close in progress finishes).
		if _saved_hatch_open: lander.set_hatch(true)
		else: lander.sealed.emit()
		return
	_intro_stage = "inside"
	explore_hud.set_minimal(true)
	# The silent-outposts opening: you come to strapped into the landing seat
	# after a hard touchdown; Castle's call wakes you (scripts/wake_up.gd).
	# The slate lights when you unbuckle.
	var waking := MHChapterOne.new_rules() and opening_version == OUTPOSTS_OPENING
	if waking:
		var wake: CanvasLayer = WAKE_UP.new()
		wake.setup(self)
		add_child(wake)
	# The hatch vents first, and the first step is a moment (16 Nov).
	if MHChapterOne.new_rules():
		lander.first_open_vent = true
		if first_step != null: first_step.arm()
	# What the lander's cameras saw coming down is sharp on the Map (master-design §2).
	if known != null: known.reveal(Vector2(lander.global_position.x, lander.global_position.z) + known.origin, known.CAMERA_PATCH)
	# Your slate lies on the console; a text from orbit lights it up (docs/pda.md §8).
	_place_slate.call_deferred()
	# Touchdown in beats (opening review, 8 Nov): engines off and a few seconds'
	# quiet, ARDEN's link-lost line, then the slate lights with the text. Put
	# down, ARDEN explains the lander, then "air", then "parachute"
	# (_after_slate). The sunset wish waits for the afternoon (scripts/notes.gd).
	if not waking: get_tree().create_timer(SLATE_LIGHTS_AT).timeout.connect(_slate_lights_up)
	if pda != null: pda.lowered.connect(_after_slate, CONNECT_ONE_SHOT)
	if pda != null and replies != null: pda.lowered.connect(replies.slate_lowered)
	get_tree().create_timer(2.5 if not MHChapterOne.new_rules() else SLATE_LIGHTS_AT + 2.5).timeout.connect(func() -> void:
		if _intro_stage == "inside" and not waking:
			if pda != null and not pda.received: explore_hud.show_equipment_note("Touchdown", "Your slate is lighting up on the console. Look at it and press E to pick it up.")
			else: explore_hud.show_equipment_note("Touchdown", "You've landed on Mars. When you're ready, look at the hatch and press E to open it."))

## Where Walker 1 stands at touchdown: beside the lander, off the ramp's
## line, on the flattest ground near there.
func _walker_one_spot() -> Vector3:
	var best := Vector3.INF
	var best_slope := INF
	var ramp: Vector3 = lander.ramp_foot(6.0)
	for k in 12:
		var a := TAU * k / 12.0
		var q := Vector2(lander.global_position.x, lander.global_position.z) + Vector2(cos(a), sin(a)) * 16.0
		if Vector2(ramp.x, ramp.z).distance_to(q) < 9.0: continue
		var slope := 0.0
		for o in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
			slope = maxf(slope, absf(MHSiteTerrain.height(q.x + o.x, q.y + o.y) - MHSiteTerrain.height(q.x, q.y)))
		if slope < best_slope:
			best_slope = slope
			best = Vector3(q.x, MHSiteTerrain.height(q.x, q.y), q.y)
	return best

## The opening's three parts (docs/master-design.md §2; a working idea, never
## shown): 1 Down (sol 1), 2 the lifepod days (sol 2 until the walker moves),
## 3 Walker 1 (until the General Module's down), then 4.
func opening_part() -> int:
	return 4   # the old scripted opening is gone (1 Dec): always past it

## A new sol's card, once you're up and it's morning: "SOL 2".
func _check_sol_card() -> void:
	if notes == null or MHGame.showcase: return
	var sol := int(notes.call("_sol"))
	if sol_card_shown < 0: sol_card_shown = sol
	if sol <= sol_card_shown: return
	var sleep_node: Node = get("sleep")
	if sleep_node != null and bool(sleep_node.get("asleep")): return
	var cycle: Dictionary = MHGame.site().get("day_cycle", {})
	if MHGame.sol_hour < float(cycle.get("sunrise_hour", 5.0)) - 1.0: return
	sol_card_shown = sol
	var card := SOL_CARD.new()
	card.sol = sol
	add_child(card)

## The lander's status screen, on the side wall by the water dispenser (scripts/lander_panel.gd).
const LANDER_PANEL := preload("res://scripts/lander_panel.gd")
var cabin_panel: Node3D
func _place_cabin_panel() -> void:
	if lander == null or cabin_life == null or cabin_panel != null: return
	for child in lander.get_children():
		if str(child.name).begins_with("Cabin_mission_planning_console"):
			cabin_panel = LANDER_PANEL.new()
			cabin_panel.setup(self, child as Node3D)
			return

## The slate on the console's worktop, for a new game in the lander.
func _place_slate() -> void:
	if pda == null or pda.received or lander == null: return
	for child in lander.get_children():
		if str(child.name).begins_with("Cabin_mission_planning_console"):
			slate_cradle = SLATE_CRADLE.new()
			slate_cradle.setup(self, child as Node3D)
			# Version 2: Castle's call wakes you (scripts/wake_up.gd rings d1_relock).
			return
	# No console to lie on: ARDEN hands it over as before.
	get_tree().create_timer(9.0).timeout.connect(_hand_over_slate)

## After the slate's first look (lowered, or pocketed at the hatch): ARDEN
## says what the lander is for, then the air worry, then the parachute.
func _after_slate() -> void:
	if _after_slate_done: return
	_after_slate_done = true
	if MHChapterOne.new_rules():
		# K seals the helmet (scripts/suit.gd suit_up); then the hatch.
		get_tree().create_timer(5.0).timeout.connect(func() -> void:
			if _intro_stage == "inside" and suit != null and not bool(suit.seal_checked) and not bool(suit.helmet): MHNotices.hint("Helmet", "Press K to seal your helmet."))

## Ten seconds in: the text from orbit lights the slate up, and ARDEN says where it is.
func _slate_lights_up() -> void:
	if pda == null or pda.received: return
	if slate_cradle == null or not is_instance_valid(slate_cradle):
		_hand_over_slate()
		return
	slate_cradle.light_up()
	if notes != null: notes.think("slate")
	# Still on the console a while later: the reminder, once.
	get_tree().create_timer(14.0).timeout.connect(func() -> void:
		if _intro_stage == "inside" and pda != null and not pda.received:
			explore_hud.show_equipment_note("Your slate", "It's on the console, lit up. Look at it and press E."))

## ARDEN passes you the slate (retried while a menu or the cursor is in the way).
func _hand_over_slate() -> void:
	if pda == null or pda.received: return
	if pda.is_open or not _slate_ready():
		get_tree().create_timer(2.0).timeout.connect(_hand_over_slate)
		return
	pda.received = true   # can_open() needs it; hand_over() sets it again
	var ok: bool = pda.can_open()
	pda.received = false
	if ok: pda.hand_over()
	else: get_tree().create_timer(2.0).timeout.connect(_hand_over_slate)

func _slate_ready() -> bool:
	return not get_tree().paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

func _update_lander_intro() -> void:
	if _intro_stage == "inside" and lander.hatch_open():
		_intro_stage = "open"
		# Nobody leaves the lander without the slate: opening the hatch hands it over now.
		if slate_cradle != null and is_instance_valid(slate_cradle): slate_cradle.take(false)
		elif pda != null and not pda.received: pda.hand_over(false)
		# The suit checks its seals and shows you on the wrist pad (scripts/suit.gd).
		if suit != null: suit.seal_check()
		_after_slate()
	elif _intro_stage == "open" and not lander.cabin_contains(player.global_position):
		_intro_stage = "done"
		if pda != null: pda.received = true   # however they got out (a save, a skipped intro)
		explore_hud.set_minimal(false)
		if MHChapterOne.new_rules(): return   # Notes carry the opening now (scripts/notes.gd)
		var landing := "You touched down %d m from your target: that's the landing ellipse at work. " % roundi(_landing_miss) if _landing_miss >= 1.0 else ""
		# A base founded away from the cargo (the landing oval's centre): the walk to it.
		if not cargo_landers.is_empty():
			var middle := Vector3.ZERO
			for cargo in cargo_landers: middle += cargo.global_position / cargo_landers.size()
			var to := Vector2(middle.x - lander.global_position.x, middle.z - lander.global_position.z)
			if to.length() > 60.0:
				var sector := wrapi(roundi(fposmod(rad_to_deg(atan2(to.x, -to.y)), 360.0) / 45.0), 0, 8)
				landing += "The cargo is %d m %s. " % [roundi(to.length()), ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"][sector]]
		explore_hud.show_equipment_note(MHGame.site_name(), landing + "Welcome to Mars. Press B to open the site plan and design your habitat. The lander is always on your compass if you need shelter.")

func _build_landscape() -> void:
	environment = ORIGINAL_ENVIRONMENT_SCRIPT.new()
	environment.build()
	add_child(environment)

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.position = Vector3(6.0, 1.2, 10.0)
	player.rotation.y = deg_to_rad(-46.0)
	if _start_in_lander:
		var start: Dictionary = lander.cabin_start()
		player.position = start.position
		player.rotation.y = float(start.yaw)
	player.safe_position = player.position
	add_child(player)
	# A region's ground collision is built round the player, not the camera
	# (original_mars_environment.gd).
	var terrain := get_tree().get_first_node_in_group("region_terrain")
	if terrain != null: terrain.collision_target = player
	var camera := player.get_node("Head/Camera3D") as Camera3D
	camera.set_meta("first_person", true)
	# Dust motes drawn only near the camera (cheap on older laptops).
	dust = CPUParticles3D.new()
	dust.name = "NearDust"
	dust.amount = 140
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.local_coords = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(10, 3, 10)
	dust.direction = Vector3(1, .1, .3)
	dust.spread = 25.0
	dust.gravity = Vector3(0, -.02, 0)
	dust.initial_velocity_min = .15
	dust.initial_velocity_max = .5
	var mote := QuadMesh.new()
	mote.size = Vector2(.018, .018)
	var mote_material := StandardMaterial3D.new()
	mote_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mote_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_material.albedo_color = Color(MHStyle.DUST_200, .3)
	mote.material = mote_material
	dust.mesh = mote
	player.get_node("Head").add_child(dust)

func _spawn_scout_rover(meeting := false) -> void:

	if not SPAWN_SCOUT_ROVER:
		return
	# Revamp games: GAR-Y is out in the field until you meet it.
	if not meeting:
		var saved: Dictionary = MHGame.pending_save_state
		gary_met = bool(saved.get("gary_met", true)) if not saved.is_empty() else new_game_opening != OUTPOSTS_OPENING   # land, then free: he's with you; the outposts opening: he finds you
		if not gary_met: return
	var rover_scene := load(SCOUT_ROVER_SCENE_PATH) as PackedScene
	if rover_scene == null:
		push_warning("GAR-Y rover scene is unavailable; continuing without companion.")
		return
	scout_rover = rover_scene.instantiate() as Node3D
	add_child(scout_rover)
	scout_rover.global_position = lander.beside_ramp() if _start_in_lander else player.global_position + player.global_transform.basis.z * 2.4
	scout_rover.call("setup", player)

## Meeting GAR-Y: he's here from now on, at `at`.
func meet_gary(at: Vector3) -> Node3D:
	if scout_rover != null and is_instance_valid(scout_rover): return scout_rover
	gary_met = true
	_spawn_scout_rover(true)
	if scout_rover == null: return null
	scout_rover.global_position = at
	if builder != null: scout_rover.set("habitat", builder)
	return scout_rover

## The crew rover: a saved one comes back where it was left; otherwise it
## appears in the first vehicle bay, facing the hangar door.
func _sync_crew_rover() -> void:
	if builder == null: return
	_sync_drone_docks()
	if MHSiteTerrain.shape() == "region":
		_sync_region_vehicles()
		return
	if crew_rover != null: return
	var bay: Dictionary = {}
	for zone in builder.zones:
		if str(zone.get("kind", "")) == "vehicle_bay": bay = zone
	if bay.is_empty() and _crew_rover_state.is_empty(): return
	if _crew_rover_state.is_empty() and not MHChapterOne.rover_landed(): return   # chapter one: it comes with a later lander
	crew_rover = CREW_ROVER_SCRIPT.new()
	crew_rover.setup(builder)
	add_child(crew_rover)
	if not _crew_rover_state.is_empty():
		crew_rover.restore_state(_crew_rover_state)
		_crew_rover_state = {}
		return
	var centre := Vector2.ZERO
	for cell in bay.cells: centre += Vector2(cell) * BuildController.CELL
	centre /= float((bay.cells as Array).size())
	var outside: Vector2i = bay.get("door_direction", Vector2i(0, -1))
	crew_rover.global_position = Vector3(centre.x, builder.habitat_base_y + 0.05, centre.y)
	crew_rover.rotation.y = builder._direction_yaw(outside)
	if crew_rover._docks_outside(): crew_rover.park_at_home(false)   # the HabRover's pad, outside the door

## Region sites: the buggy, the rover and the drone, as wrecks out in the
## land (or, saved, where you left them). Not during the guided chapters.
## Creative: fixed, and parked by the lander.
func _sync_region_vehicles() -> void:
	# 21 Nov playtest: this can run before the opening's set up; "no opening
	# yet" isn't "chapters over" (the buggy and drone wrecks were on the compass on sol 1).
	var settling := opening_days == null and not is_node_ready()   # still setting up: wait for the next check
	var guided: bool = not debug_vehicles_now and (settling or (opening_days != null and opening_days.has_method("guided") and opening_days.guided()))
	var creative := not MHGame.simulation_on()
	if crew_rover == null and (not _crew_rover_state.is_empty() or not guided):
		crew_rover = _spawn_vehicle("rover", _crew_rover_state, creative)
		_crew_rover_state = {}
	if buggy == null and (not _buggy_state.is_empty() or not guided):
		buggy = _spawn_vehicle("buggy", _buggy_state, creative)
		_buggy_state = {}
	if trike == null and not _trike_state.is_empty():
		trike = _spawn_vehicle("trike", _trike_state, creative)
		_trike_state = {}
	if drone == null and (not _drone_state.is_empty() or not guided):
		drone = SCOUT_DRONE_SCRIPT.new()
		drone.setup(self)
		add_child(drone)
		if not _drone_state.is_empty():
			drone.restore_state(_drone_state)
			_drone_state = {}
		else:
			var spot := _drone_wreck_spot() if not creative else _flat_spot(Vector3(-14, 0, 8))
			drone.global_position = spot
			if creative: drone.interact()   # Creative: no wreck, it flies to a dock or waits
		drone.dock_built()
		if str(drone.state) == "wrecked": _add_shell("drone", drone.global_position)
	for kind in _shell_spots.keys():
		if not drop_shells.has(kind): _add_shell(str(kind), _shell_spots[kind])
	# The wrecks' pins, once you've seen them (21 Nov: not from the start: the
	# drop's pieces are "location unknown" until someone sees them).
	if known != null and player != null:
		var you: Vector3 = player.global_position
		for vehicle in [crew_rover, buggy]:
			if vehicle != null and vehicle.wrecked and not known.things.has("wreck:" + str(vehicle.kind)) and you.distance_to(vehicle.global_position) < float(WRECK_SEEN.get(str(vehicle.kind), 250.0)):
				_mark_wreck(str(vehicle.kind), vehicle.global_position, "HabRover's lander" if vehicle.kind == "rover" else ("Buggy in the Vehicle Yard" if str(vehicle.repair) == "battery" else "Buggy's shell"))
		if drone != null and str(drone.state) == "wrecked" and not known.things.has("wreck:drone") and you.distance_to(drone.global_position) < float(WRECK_SEEN.drone): _mark_wreck("drone", drone.global_position, "Drone capsule")

func _shells_saved() -> Dictionary:
	var out := {}
	for k in _shell_spots: out[k] = [_shell_spots[k].x, _shell_spots[k].y, _shell_spots[k].z]
	return out

func _add_shell(kind: String, spot: Vector3) -> void:
	if drop_shells.has(kind): return
	var shell: Node3D = DROP_SHELL.new()
	add_child(shell)
	shell.setup(self, kind, spot)
	drop_shells[kind] = shell
	_shell_spots[kind] = spot

func _spawn_vehicle(kind: String, saved: Dictionary, creative: bool) -> CharacterBody3D:
	var vehicle: CharacterBody3D = CREW_ROVER_SCRIPT.new()
	vehicle.setup(builder, kind)
	add_child(vehicle)
	if not saved.is_empty():
		vehicle.restore_state(saved)
		if bool(saved.get("wrecked", false)): _add_debris(kind, vehicle.global_position)
		return vehicle
	if creative:
		vehicle.global_position = _flat_spot(Vector3(12.0 if kind == "rover" else -10.0, 0, 14.0)) + Vector3.UP * .05
		return vehicle
	# Loop slice 4 (5 Dec): the buggy is parked flat in the Vehicle Yard's
	# hangar, its locator on the slate's Signal lens. No wreck, no shell.
	var yard: Dictionary = outposts.yard_spot() if outposts != null and outposts.has_method("yard_spot") else {}
	if kind == "buggy" and not yard.is_empty():
		vehicle.global_position = (yard.at as Vector3) + Vector3.UP * .05
		vehicle.rotation.y = float(yard.yaw)
		vehicle.park_flat()
		return vehicle
	for spawn in WRECK_SPAWNS:
		if str(spawn[0]) != kind: continue
		var spot := _wreck_spot(float(spawn[1]), float(spawn[2])) if kind != "rover" else _rover_wreck_spot(float(spawn[1]), float(spawn[2]))
		vehicle.global_position = spot + Vector3.UP * .05
		vehicle.rotation.y = fmod(spot.x * .37 + spot.z * .11, TAU)
		vehicle.make_wreck()
		_add_debris(kind, spot)
	return vehicle

## Loop slice 4: a vehicle built at the Garage's bench rolls out at `at`,
## charged. A built buggy takes the stripped wreck's place (its drop shell
## and scattered pieces stay out there).
func build_vehicle(kind: String, at: Vector3, yaw: float) -> CharacterBody3D:
	var old: Node = trike if kind == "trike" else (buggy if kind == "buggy" else null)
	if old != null and is_instance_valid(old):
		if old.get("wrecked") != true: return null   # one of each
		old.queue_free()
	var vehicle: CharacterBody3D = CREW_ROVER_SCRIPT.new()
	vehicle.setup(builder, kind)
	add_child(vehicle)
	vehicle.global_position = at + Vector3.UP * .05
	vehicle.rotation.y = yaw
	if kind == "trike": trike = vehicle
	elif kind == "buggy":
		buggy = vehicle
		if known != null: known.things.erase("wreck:buggy")
	return vehicle

## The wreck's scattered pieces beside it (they stay once it's fixed: a trace).
func _add_debris(kind: String, spot: Vector3) -> void:
	var debris := VEHICLE_MODEL.new()
	debris.kind = "wreck_big" if kind == "rover" else "wreck_small"
	add_child(debris)
	var at := spot + Vector3(6.0 if kind == "rover" else 4.0, 0, 4.0)
	debris.global_position = Vector3(at.x, MHSiteTerrain.height(at.x, at.z), at.z)
	_add_shell(kind, spot)

## A test spawn's spot: `metres` out from the lander, turned `degrees` off
## the way to the region's middle (so it stays inside the region).
func _wreck_spot(metres: float, degrees: float) -> Vector3:
	var origin := _region_origin()
	var inward := (-origin).normalized() if origin.length() > 1.0 else Vector2(1, 0)
	var way := inward.rotated(deg_to_rad(degrees)) * metres
	var half := float(RegionTerrain.meta().get("half", 3000.0)) - 250.0
	var region := (origin + way).clamp(Vector2(-half, -half), Vector2(half, half))
	return _flat_spot(Vector3(region.x - origin.x, 0, region.y - origin.y))

## The HabRover's heavy lander (21 Nov, R3): far out, but somewhere the lander
## can see, so its glint shows on the horizon from home at a low sun. Tries
## angles either side of the planned one and a few distances; the first with a
## clear line over the ground wins, else the planned spot.
func _rover_wreck_spot(metres: float, degrees: float) -> Vector3:
	var eye := Vector3(0, MHSiteTerrain.height(0, 0) + 1.8, 0)
	if lander != null: eye = Vector3(lander.global_position.x, MHSiteTerrain.height(lander.global_position.x, lander.global_position.z) + 1.8, lander.global_position.z)
	for turn in [0.0, 12.0, -12.0, 24.0, -24.0, 36.0, -36.0, 48.0, -48.0, 60.0, -60.0, 75.0, -75.0, 90.0, -90.0]:
		for far in [metres, metres * .8, metres * 1.1, metres * .65]:
			var spot := _wreck_spot(far, degrees + turn)
			if _clear_line(eye, spot + Vector3.UP * 3.0): return spot
	return _wreck_spot(metres, degrees)

func _clear_line(from: Vector3, to: Vector3) -> bool:
	var steps := maxi(int(Vector2(to.x - from.x, to.z - from.z).length() / 12.0), 1)
	for i in range(1, steps):
		var p := from.lerp(to, float(i) / float(steps))
		if MHSiteTerrain.height(p.x, p.z) > p.y + .3: return false
	return true

## The drone's wreck: region.json "drone_wreck", by the first yardang maze.
func _drone_wreck_spot() -> Vector3:
	var origin := _region_origin()
	var at: Array = RegionTerrain.meta().get("drone_wreck", [])
	if at.size() < 2: return _wreck_spot(1500.0, 20.0)
	return _flat_spot(Vector3(float(at[0]) - origin.x, 0, float(at[1]) - origin.y))

## Where the site's origin sits in the region (region metres).
func _region_origin() -> Vector2:
	var zone := MHSiteTerrain.region_zone()
	return Vector2(float(zone.centre[0]), float(zone.centre[1])) if not zone.is_empty() else Vector2.ZERO

## The nearest fairly flat ground to `near` (site metres), within about 80 m.
func _flat_spot(near: Vector3) -> Vector3:
	for ring in range(0, 9):
		var steps := maxi(1, ring * 6)
		for i in steps:
			var a := TAU * float(i) / float(steps)
			var p := Vector2(near.x, near.z) + Vector2(cos(a), sin(a)) * ring * 10.0
			var h := MHSiteTerrain.height(p.x, p.y)
			var rough := 0.0
			for d in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
				rough = maxf(rough, absf(MHSiteTerrain.height(p.x + d.x, p.y + d.y) - h))
			if rough < .5: return Vector3(p.x, h, p.y)
	return Vector3(near.x, MHSiteTerrain.height(near.x, near.z), near.z)

## The A7 test spawns are marked on the Map so a playtest can find them.
## (C1: found by seeing them, or from Castle's manifest for the rover.)
func _mark_wreck(kind: String, spot: Vector3, wreck_name: String) -> void:
	if known == null: return
	known.learn("wreck:" + kind, "pin", Vector2(spot.x, spot.z) + _region_origin(), wreck_name)

## Called by a vehicle once it's fixed: its wreck pin comes off the Map.
func vehicle_fixed(vehicle: Node) -> void:
	if known == null: return
	var id := "wreck:" + str(vehicle.get("kind"))
	if known.things.has(id):
		known.things.erase(id)
		known.changed.emit()

## Every Garage gets a drone dock, on the ground beside its hangar door.
func _sync_drone_docks() -> void:
	var wanted := {}
	for zone in builder.zones:
		if str(zone.get("kind", "")) != "vehicle_bay": continue
		var key := str((zone.cells as Array)[0])
		var outside: Vector2i = zone.get("door_direction", Vector2i(0, -1))
		var face: Dictionary = builder._zone_face(zone, outside)
		var door: Vector3 = face.position
		var out := Vector3(outside.x, 0, outside.y)
		var side := Vector3(-out.z, 0, out.x)
		var at := door + out * 4.0 + side * 6.0
		wanted[key] = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Vector3(at.x, MHSiteTerrain.height(at.x, at.z), at.z))
	var have := {}
	for dock in get_tree().get_nodes_in_group("drone_dock"):
		if not wanted.has(str(dock.zone_key)):
			dock.queue_free()
			continue
		have[str(dock.zone_key)] = dock
	var added := false
	for key in wanted:
		if have.has(key): continue
		var dock := DRONE_DOCK_SCRIPT.new()
		dock.zone_key = key
		add_child(dock)
		dock.global_transform = wanted[key]
		added = true
	if added and drone != null: drone.dock_built.call_deferred()

# ---------- chapter one (docs/start-and-chapter-one.md) ----------

## Two cargo landers beside the crew lander, with the crates not yet unpacked
## in front of their ramps.
func _land_precursor_cargo() -> void:
	if not MHChapterOne.on() or not MHChapterOne.crates_landing: return
	if MHChapterOne.lander_spots.is_empty():
		var centre := Vector2(lander.global_position.x, lander.global_position.z)
		var basis := Basis(Vector3.UP, lander.rotation.y)
		var drop := lander.global_position
		# On a region site the cargo came down at the landing oval's centre,
		# on level ground there (it may be a walk from the base).
		if not is_inf(MHGame.cargo_at.x) and MHGame.cargo_at.length() > 40.0:
			var zone := MHSiteTerrain.region_zone()
			var origin := Vector2(float(zone.centre[0]), float(zone.centre[1]))
			var region := MHBaseSite.nearest_valid(MHGame.cargo_at.x + origin.x, MHGame.cargo_at.y + origin.y, 200.0, 20.0)
			var site := (region - origin) if not is_inf(region.x) else MHGame.cargo_at
			drop = Vector3(site.x, MHSiteTerrain.height(site.x, site.y), site.y)
			basis = Basis(Vector3.UP, atan2(-site.x, -site.y))   # their ramps face the base
		for offset in [Vector3(-16, 0, 9), Vector3(16, 0, 9)]:
			var at: Vector3 = drop + basis * offset
			var spot := CARGO_LANDER_SCRIPT.spot_at(Vector2(at.x, at.z), centre)
			MHChapterOne.lander_spots.append({"position": spot.position, "yaw": float(spot.yaw)})
		MHGame.cargo_at = Vector2.INF
	for index in MHChapterOne.lander_spots.size():
		var saved: Dictionary = MHChapterOne.lander_spots[index]
		var cargo := _add_cargo_lander(index + 1)
		cargo.global_position = saved.position as Vector3
		cargo.rotation.y = float(saved.yaw)
		cargo.set_ramp(true)
		var row: Array = MHChapterOne.crates().filter(func(c): return int(c.get("lander", 1)) == index + 1)
		for slot in row.size():
			if MHChapterOne.unpacked.has(str(row[slot].id)): continue
			var crate: Node3D = PRECURSOR_CRATE.new().setup(str(row[slot].id))
			add_child(crate)
			var local := Vector3((slot - (row.size() - 1) * .5) * 3.0, 0, -8.5)
			var at: Vector3 = cargo.to_global(local)
			at.y = MHSiteTerrain.height(at.x, at.z)
			crate.global_position = at
			crate.rotation.y = cargo.rotation.y

## Chapter one's clock: the fabricator, recycling, plans, the steps and the stores.
func _tick_chapter_one() -> void:
	if not MHChapterOne.on() or builder == null or get_tree().paused: return
	var now := float(builder.simulation().hours_run)
	if _chapter_hours < 0.0: _chapter_hours = now
	var hours := now - _chapter_hours
	_chapter_hours = now
	var messages := MHChapterOne.tick(hours, builder)
	if not MHSamples.science_open and opening_part() >= 4 and _science_build():
		MHSamples.science_open = true
		if notes != null: notes.answer("module_plans")
		for learned in MHChapterOne.learn_after("science_open"): messages.append(MHChapterOne._plan_message(learned))   # the core's Lab services (scripts/room_types.gd)
		# The game opens up: the four goals arrive (docs/opening-days.md).
		if orbiter_texts != null:
			orbiter_texts.send("science_open", "castellanos", "Water of your own. Houston's whole floor cheered. The science teams have been waiting for this: Life, Climate, Geology and Humans. Anything odd you find out there, a rock, a reading, a hollow, put it on the bench and send it up. Discoveries is on your slate.")
	messages.append_array(MHSamples.tick(hours, builder))
	var sol := floori(now / 24.0) + 1
	if now < 24.0: MHJournal.write("landed", sol, {"where": MHSamples.unit_label(MHSiteTerrain.geology_unit(0.0, 0.0)) if not MHSiteTerrain.geology_unit(0.0, 0.0).is_empty() else "red rock and dust"})
	if not builder.is_inside(player.global_position) and not bool(lander.cabin_contains(player.global_position)):
		MHJournal.write("first_walk", sol)
		for learned in MHChapterOne.learn_after("first_walk"): messages.append(MHChapterOne._plan_message(learned))
		# 5 Dec (a weaker start): the bare suit's air is short; the spare bottle's the way out.
		if suit != null and suit.has_method("has_addon") and not suit.has_addon("air_pack") and not suit.has_addon("big_bottle") and notes != null:
			notes.think("air_short")
	show_chapter_messages(messages)

## Something of your own built past the General Module, its airlock and the
## fit-out kit: a room or site part, any equipment, or furniture beyond the kit.
## What opens science: in the opening, the ice extractor (the module's
## plans; docs/opening-days.md). Without the opening (Creative, older saves),
## anything of your own.
func _science_build() -> bool:
	if walker == null: return _built_own()
	if builder == null: return false
	for zone in builder.zones:
		if str(zone.get("kind", "")) == "ice_extractor": return true
	return false

func _built_own() -> bool:
	if builder == null: return false
	for zone in builder.zones:
		if not bool(zone.get("carried", false)) and str(zone.get("kind", "")) != "airlock": return true
	if not (builder.placed_equipment as Array).is_empty(): return true
	var counted := {}
	for item in builder.placed_interior:
		var id := str(item.get("id", ""))
		counted[id] = int(counted.get(id, 0)) + 1
		if int(counted[id]) > int(MHChapterOne.stock.get(id, 0)): return true
	return false

## Chapter-one news: the notice line, and the slate's Goals app.
func show_chapter_messages(messages: Array) -> void:
	if not messages.is_empty() and builder != null: MHJournal.from_messages(messages, floori(float(builder.simulation().hours_run) / 24.0) + 1)
	var app := "goals" if tutorial != null else "log"   # the Goals app only runs with the old checklist
	# The opening is just you, ARDEN, the orbiter and GAR-Y: Mission Control's
	# science (leads, discoveries, replies, new plans) goes to the Log alone
	# until the General Module is down (playthrough, 8 Nov).
	var quiet := opening_part() < 4
	for message in messages:
		if message.has("mark") and known != null:
			known.learn("mark_" + str(message.get("discovery", "")), "find", message.mark.at as Vector2, str(message.mark.name), "you", "lab")
		var science := str(message.get("id", "")) in ["lead", "discovery", "reply", "plan"]
		MHNotices.post(str(message.get("tone", "info")), str(message.title), str(message.text), app, -1, not (quiet and science) and not bool(message.get("in_report", false)))   # a lab report shows its own
	if not messages.is_empty(): MHAudio.sfx("undo")
	if not messages.is_empty(): builder._update_budget()

## The comms terminal (the Communications Station, or the lander's Mission
## Planning Console): Mission Control's station screen, with the Monitor,
## Cameras, Crew and Dossier (docs/pda.md §6).
## A Site plan terminal (docs/opening-slice.md, building rule): the planner.
func open_site_plan() -> void:
	if builder != null: builder.open_from_terminal()

func open_terminal() -> void:
	_open_mission_control()

## The lander console's comms: Castle's texts and the orbit photos, on the
## slate (the same Comms page). Before you've picked the slate up, the
## console's only the radio she calls you on.
func open_lander_comms() -> void:
	if pda != null and bool(pda.get("received")):
		pda.open("comms")
		return
	var note := "Castle's on the relay. She calls when she has something: answer her on the suit's talk switch."
	if radio != null and not bool(radio.in_contact()): note = "Castle's ship is behind Mars. She's back at %s." % radio.clock(radio.los_window().y)
	get_tree().call_group("explore_hud", "show_equipment_note", "Comms", note)

func open_fabricator(printer := "") -> void:
	_open_live_view(FABRICATOR_SCREEN.new().setup(self, printer))

## The lander's tiny printer and its suit rack (playtest 14 Nov: menus).
func open_tiny_printer() -> void:
	_open_live_view(load("res://scripts/tiny_printer_screen.gd").new().setup(self))

## Loop slice 4: the Garage's vehicle bench (scripts/vehicle_bench_screen.gd).
func open_vehicle_bench() -> void:
	_open_live_view(load("res://scripts/vehicle_bench_screen.gd").new().setup(self))

## 6 Dec: the Survey room's console (scripts/survey_screen.gd).
func open_survey() -> void:
	_open_live_view(load("res://scripts/survey_screen.gd").new().setup(self))

## 6 Dec: name a beacon as you plant it, or E on it later (scripts/beacon_name_screen.gd).
func open_beacon_namer(index: int) -> void:
	if pda != null and bool(pda.is_open): pda.close()
	_open_live_view(load("res://scripts/beacon_name_screen.gd").new().setup(self).for_beacon(index))

## Slice 8: the Workshop's equipment bench (scripts/equipment_bench_screen.gd).
func open_equipment_bench() -> void:
	_open_live_view(load("res://scripts/equipment_bench_screen.gd").new().setup(self))

func open_suit_rack() -> void:
	_open_live_view(load("res://scripts/suit_rack_screen.gd").new().setup(self))

## The EVA station's screen (chunk 3, scripts/eva_station_screen.gd).
func open_eva_station() -> void:
	_open_live_view(load("res://scripts/eva_station_screen.gd").new().setup(self))

## The lab screen for one Science Workbench (its placement id).
func open_lab(bench: String) -> void:
	_open_live_view(LAB_SCREEN.new().setup(self, bench))

func _build_hud() -> void:
	MHNotices.attach(self)
	explore_hud = MHExploreHUD.new()
	explore_hud.setup(player, builder)
	add_child(explore_hud)
	pda = MHPda.new().setup(self)
	player.get_node("Head/Camera3D").add_child(pda)
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 20
	overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay_layer)

func _apply_settings() -> void:
	MHGame.apply_settings(get_viewport(), environment.world_environment.environment, environment.sun, [player.get_node("Head/Camera3D")])
	_dynamic_scale = float(MHGame.setting("render_scale"))
	# Reflection probes and decals are built with the rooms: rebuild if they changed.
	var built := "%s|%s" % [MHGame.setting("reflections"), MHGame.setting("decals")]
	if not _built_graphics.is_empty() and built != _built_graphics and builder != null: builder._rebuild()
	_built_graphics = built
	_budget_dirty = true
	if explore_hud != null: explore_hud.apply_hud_style()
	if alerts != null: alerts._refresh_icons()

var _built_graphics := ""
## Dynamic resolution: below 30 frames a second the picture is drawn a little
## smaller (upscaled back), and grows back towards the setting when there's
## room again. Checked once a second; the setting itself isn't changed.
var _dynamic_scale := 1.0
var _fps_check := 1.0
func _update_dynamic_resolution(delta: float) -> void:
	_fps_check -= delta
	if _fps_check > 0.0: return
	_fps_check = 1.0
	if not bool(MHGame.setting("dynamic_resolution")) or get_tree().paused: return
	var fps := Engine.get_frames_per_second()
	var target := float(MHGame.setting("render_scale"))
	var scale := _dynamic_scale
	if fps < 30.0 and scale > .5: scale = maxf(.5, scale - .05)
	elif fps > 48.0 and scale < target: scale = minf(target, scale + .05)
	if is_equal_approx(scale, _dynamic_scale): return
	_dynamic_scale = scale
	var viewport := get_viewport()
	viewport.scaling_3d_scale = scale
	if scale < .99 and viewport.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR:
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if bool(MHGame.setting("fsr2")) else Viewport.SCALING_3D_MODE_FSR
	dust.emitting = bool(MHGame.setting("dust"))
	dust.visible = dust.emitting

# ---------- overlays ----------
func _open_mission_control() -> void:
	if mission_control != null: return
	if pause_menu != null: _close_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	MHAudio.muffle(true)
	mission_control = MHMissionControl.new().setup(builder)
	preload("res://scripts/feature_hints.gd").first(get_tree(), "mission_control")
	mission_control.closed.connect(func() -> void:
		mission_control = null
		_unpause())
	overlay_layer.add_child(mission_control)

## The habitat monitor: live, so the game keeps running while you read it
## (you stand still). From Mission Control's header or the Mission Planning
## Console in the base.
func open_monitor() -> void:
	_open_live_view(HABITAT_MONITOR.new().setup(self))

## The outside cameras, live like the monitor (pressing E on a mast opens it on that mast).
func open_cameras(mast: Node = null) -> void:
	_open_live_view(HABITAT_CAMERAS.new().setup(self, mast))

## A full-screen live view (monitor or cameras): the game keeps running and you stand still.
func _open_live_view(view: Control) -> void:
	if monitor != null:
		view.queue_free()
		return
	if mission_control != null: mission_control._close()
	if pause_menu != null: _close_pause()
	get_tree().paused = false
	MHAudio.muffle(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.set_meta("ui_freeze", true)
	monitor = view
	monitor.closed.connect(func() -> void:
		monitor = null
		player.set_meta("ui_freeze", false)
		_unpause())
	overlay_layer.add_child(monitor)

func _show_pause() -> void:
	if mission_control != null: return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	MHAudio.muffle(true)
	MHAudio.pause_voice(true)
	MHAudio.sfx("ui_back", 0.0, 0.0)
	pause_menu = MHPauseMenu.new()
	pause_menu.resumed.connect(_resume)
	pause_menu.mission_control.connect(_pause_comms)
	pause_menu.settings.connect(_open_settings)
	pause_menu.save_requested.connect(save_now)
	pause_menu.save_copy_requested.connect(save_copy)
	pause_menu.load_requested.connect(_load_save)
	pause_menu.exit_to_menu.connect(_return_menu)
	overlay_layer.add_child(pause_menu)

func _open_settings() -> void:
	var panel := MHSettingsPanel.new()
	panel.applied.connect(_apply_settings)
	pause_menu.add_child(panel)

## The pause menu's M row: the slate on Base (the base at a glance).
func _pause_comms() -> void:
	if pda == null:
		_open_mission_control()
		return
	_resume()
	if pda.can_open(): pda.open("base")

func _close_pause() -> void:
	if pause_menu != null:
		pause_menu.queue_free()
		pause_menu = null

func _resume() -> void:
	_close_pause()
	_unpause()

func _unpause() -> void:
	get_tree().paused = false
	MHAudio.muffle(false)
	MHAudio.pause_voice(false)
	var needs_cursor: bool = builder.build_mode or (interior_builder != null and interior_builder.wants_cursor()) or (surface_builder != null and surface_builder.wants_cursor())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if needs_cursor else Input.MOUSE_MODE_CAPTURED

# ---------- saving (scripts/saves.gd) ----------

## Who made this base: kept from the save it was loaded from, so a base
## carried to another computer still says who built it.
var made_by := {}

## The extra things a save card shows: crew, sols, cargo.
func save_details() -> Dictionary:
	var sim: RefCounted = builder.simulation()
	var details := {"crew": int(sim.crew_count()), "sols": int(float(sim.hours_run) / 24.0) + 1, "cargo_kg": int(builder._used_cargo())}
	return details

## A picture of the base for its save card, with the menus and HUD hidden
## for a moment.
func capture_picture() -> Image:
	var hidden: Array[CanvasLayer] = []
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if (layer as CanvasLayer).visible:
			(layer as CanvasLayer).visible = false
			hidden.append(layer)
	for i in 2: await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	for layer in hidden:
		if is_instance_valid(layer): layer.visible = true
	return picture

## Save (pause screen or F5): updates this base's file, or makes it.
func save_now() -> void:
	if builder == null or MHGame.showcase: return
	var picture: Image = await capture_picture()
	var path: String = MHSaves.save_current(current_state(), picture, save_details())
	if not path.is_empty(): guide_flags["saved"] = true
	MHAudio.sfx("ui_confirm" if not path.is_empty() else "invalid", 0.0, 0.0)
	var name := str(MHSaves.read_header(path).get("name", MHGame.colony_name))
	if pause_menu != null:
		if path.is_empty(): pause_menu.show_save_status("invalid", "Couldn't save: is the Documents folder available?")
		else: pause_menu.show_save_status("valid", "Saved \"%s\"." % name)
	elif weather != null:
		weather.toast("Saved", name if not path.is_empty() else "Couldn't save: is the Documents folder available?")

## Save a copy: a separate named save; you carry on with this one.
func save_copy(copy_name: String) -> void:
	if builder == null or MHGame.showcase: return
	var picture: Image = await capture_picture()
	var path: String = MHSaves.save_copy(copy_name if not copy_name.strip_edges().is_empty() else MHGame.colony_name + " copy", current_state(), picture, save_details())
	MHAudio.sfx("ui_confirm" if not path.is_empty() else "invalid", 0.0, 0.0)
	if pause_menu != null:
		if path.is_empty(): pause_menu.show_save_status("invalid", "Couldn't save a copy: is the Documents folder available?")
		else: pause_menu.show_save_status("valid", "Saved a copy as \"%s\". You're still playing the original." % str(MHSaves.read_header(path).get("name", copy_name)))

func _load_save(path: String) -> void:
	if not MHSaves.prepare_load(path): return
	get_tree().paused = false
	get_tree().reload_current_scene()

func _return_menu() -> void:
	get_tree().paused = false
	MHAudio.muffle(false)
	MHAudio.build_layer(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MENU_SCENE)

# ---------- three-slot habitat saves ----------
## Everything a save (or a debug site reload) needs to rebuild this colony.
func current_state() -> Dictionary:
	# Whatever you're carrying goes back first, so it's never lost from a save.
	if carry != null: carry.put_back()
	return {
		"site_id": MHGame.site_id,
		"pit_prototype": MHGame.pit_prototype,
		"base_site": MHGame.base_site,   # where the base was founded (empty: the site's named zone)
		"site_name": MHGame.site_name(),
		"colony_name": MHGame.colony_name,
		"mission_statement": MHGame.mission_statement,
		"emblem": MHGame.emblem,
		"habitat_name": MHGame.habitat_name,
		"accent_index": MHGame.accent_index,
		"game_mode": MHGame.game_mode,
		"challenge": MHGame.export_challenge(),
		"rules": MHGame.current_rules(),
		"builder": builder.export_habitat_state(),
		"lander": {"position": lander.global_position, "yaw": lander.rotation.y, "hatch_open": lander.hatch_open()},
		"player_position": player.global_position,
		"player_rotation_y": player.rotation.y,
		"day_night": day_night.export_state() if day_night != null else {},
		"chapter_one": MHChapterOne.export_state(),
		"samples": MHSamples.export_state(),
		"pack": MHPack.export_state(),
		"lockers": MHLocker.export_state(),
		"journal": MHJournal.export_state(),
		"resupply": {"kg": MHGame.resupply_kg, "count": MHGame.resupply_count, "landers": resupply_landers.duplicate(true)},
		"mission_control": earth_link.export_state() if earth_link != null else _earth_link_state,
		"gary": scout_rover.call("export_state") if scout_rover != null and scout_rover.has_method("export_state") else {},
		"crew_rover": crew_rover.export_state() if crew_rover != null else {},
		"buggy": buggy.export_state() if buggy != null else _buggy_state,
		"trike": trike.export_state() if trike != null else _trike_state,
		"drone": drone.export_state() if drone != null else _drone_state,
		"drop_shells": _shells_saved(),
		"suit": suit.export_state() if suit != null else {},
		"slate": {"hint_uses": pda.hint_uses, "sol_card": sol_card_shown} if pda != null else {},
		"cabin": cabin_life.export_state() if cabin_life != null else {},
		"body": body.export_state() if body != null else {},
		"trail": region_map.trail if region_map != null else PackedVector2Array(),
		"known": known.export_state() if known != null else {},
		"notes": notes.export_state() if notes != null else {},
		"pit_site": pit_site.export_state() if pit_site != null else _pit_state,
		"playtest_checklist": playtest_checklist.export_state() if playtest_checklist != null else _checklist_state,
		"rope_routes": rope_routes.export_state() if rope_routes != null else _ropes_state,
		"rescue_reach": rescue_reach.export_state() if rescue_reach != null else _reach_state,
		"first_step": first_step.export_state() if first_step != null else {},
		"lifepod": lifepod.export_state() if lifepod != null else {},
		"item_field": item_field.export_state() if item_field != null else {},
		"items": MHItems.export_state(),
		"walker": walker.export_state() if walker != null else {},
		"opening_days": {"version": opening_version},
		"outposts": outposts.export_state() if outposts != null else _outposts_state,
		"footprints": footprints.export_state() if footprints != null else _footprints_state,
		"lens": slate_lens.export_state() if slate_lens != null else _lens_state,
		"vehicle_bench": vehicle_bench.export_state() if vehicle_bench != null else _bench_state,
		"equipment_bench": equipment_bench.export_state() if equipment_bench != null else _equip_state,
		"survey": survey.export_state() if survey != null else _survey_room_state,
		"corer_counter": corer_counter.export_state() if corer_counter != null else _counter_state,
		"survey_line": _survey.export_state() if _survey != null else _survey_state,
		"module_life": module_life.export_state() if module_life != null else {},
		"field_kit": field_kit.export_state() if field_kit != null else {},
		"cores": _export_cores(),
		"walkers": _export_walkers(),
		"gary_met": gary_met,
		"orbiter_texts": orbiter_texts.export_state() if orbiter_texts != null else {},
		"replies": replies.export_state() if replies != null else {},
		"radio": radio.export_state() if radio != null else {},
		"made_by": made_by if not made_by.is_empty() else MHGame.maker(),
		"tutorial": tutorial.export_state() if tutorial != null else {"mode": str(_tutorial_state.get("mode", "off"))}
	}

## A new Pit prototype game: you and GAR-Y out on the plain about 70 m west
## of the Collapse pit (not in sight of a marker: you find it), suited, in
## the morning, with one line kit; then the first save, so a failed rescue
## always has something to load (pit-prototype §6).
func _pit_fresh_start() -> void:
	_pit_fresh = false
	for i in 5: await get_tree().physics_frame
	if pit_site == null or is_inf(pit_site.centre.x): return
	var c: Vector2 = pit_site.centre
	var at := c + Vector2(-70.0, 6.0)
	player.global_position = Vector3(at.x, MHSiteTerrain.height(at.x, at.y) + 1.0, at.y)
	player.rotation.y = -PI * .5   # facing east, towards it
	player.safe_position = player.global_position
	player.velocity = Vector3.ZERO
	if suit != null:
		suit.helmet = true
		suit.o2 = 1.0
	if scout_rover != null:
		var g: Vector2 = at + Vector2(-3.0, 3.0)
		scout_rover.global_position = Vector3(g.x, MHSiteTerrain.height(g.x, g.y) + .4, g.y)
		scout_rover.staying = false
		scout_rover.returning = false
		scout_rover.task = ""
		scout_rover.task_goal = Vector3.INF
		scout_rover.reserve = 1.0
		scout_rover.docked = false
		scout_rover.napping = false
	if rope_routes != null and rope_routes.ropes == 0: rope_routes.add_line_kit()
	if day_night != null: day_night.set_hour(9.0)
	await get_tree().create_timer(2.0).timeout
	MHSaves.save_current(current_state(), null, save_details())
	if explore_hud != null: explore_hud.show_equipment_note("Pit prototype", "Somewhere east of here, out on the plain, the ground's been giving way. GAR-Y's with you. You've a line kit (40 m, two anchors: key 6) and the hammer (key 2).")

## From Settings: turn this game's tutorial to Full, Hints only or Off.
## Full again picks up from the step it was on.
func set_tutorial_mode(mode: String) -> void:
	MHGame.tutorial_mode = mode
	if tutorial != null: _tutorial_state = tutorial.export_state()
	_tutorial_state["mode"] = mode
	if mode == "full" and tutorial == null:
		tutorial = TUTORIAL_SCRIPT.new()
		tutorial.setup(self, _tutorial_state)
		add_child(tutorial)
	elif mode != "full" and tutorial != null:
		tutorial.queue_free()
		tutorial = null

func _save_habitat(slot: int) -> void:
	if builder == null or player == null:
		return
	var state := current_state()
	# Saving happens from the pause screen, so report the result there (the
	# build HUD is hidden in Explore mode and frozen while paused).
	var saved := MHGame.save_habitat(slot, state) == OK
	if saved: guide_flags["saved"] = true
	MHAudio.sfx("ui_confirm" if saved else "invalid", 0.0, 0.0)
	if pause_menu != null:
		if saved: pause_menu.show_save_status("valid", "Saved %s to slot %d." % [MHGame.colony_name, slot])
		else: pause_menu.show_save_status("invalid", "Save failed: slot %d could not be written." % slot)

func _load_habitat(slot: int) -> void:
	if not MHGame.prepare_habitat_load(slot):
		return
	get_tree().paused = false
	get_tree().reload_current_scene()

func _restore_pending_habitat() -> void:
	if MHGame.pending_save_state.is_empty():
		_tutorial_state = {"mode": MHGame.tutorial_mode}
		MHGame.resupply_kg = 0
		MHGame.resupply_count = 0
		return
	var resupply: Dictionary = MHGame.pending_save_state.get("resupply", {})
	MHGame.resupply_kg = int(resupply.get("kg", 0))
	MHGame.resupply_count = int(resupply.get("count", 0))
	for saved in resupply.get("landers", []):
		_add_resupply_lander(saved.position as Vector3, float(saved.yaw), resupply_landers.size() + 1)
		resupply_landers.append(saved)
	var state := MHGame.pending_save_state
	MHGame.pending_save_state = {}
	MHChapterOne.load_state(state.get("chapter_one", {}) as Dictionary, state.has("chapter_one"))
	MHSamples.load_state(state.get("samples", {}) as Dictionary)
	MHLocker.load_state(state.get("lockers", {}) as Dictionary)
	MHPack.load_state(state.get("pack", {}) as Dictionary)   # an old save: its case, parts and rock go in where they fit
	MHJournal.load_state(state.get("journal", {}) as Dictionary)
	# Older saves have no tutorial: first-time hints as before.
	_tutorial_state = state.get("tutorial", {"mode": "hints"}) as Dictionary
	MHGame.tutorial_mode = str(_tutorial_state.get("mode", "hints"))
	# Before the builder: its restore can run the vehicle sync, which would
	# spawn fresh wrecks if the saved vehicles weren't known yet (22 Nov: buggy lost on load).
	_crew_rover_state = state.get("crew_rover", {}) as Dictionary
	_buggy_state = state.get("buggy", {}) as Dictionary
	_trike_state = state.get("trike", {}) as Dictionary
	_drone_state = state.get("drone", {}) as Dictionary
	builder.restore_habitat_state(state.get("builder", {}) as Dictionary)
	_earth_link_state = state.get("mission_control", {}) as Dictionary
	if scout_rover != null and scout_rover.has_method("restore_state"): scout_rover.call("restore_state", state.get("gary", {}) as Dictionary)
	for k in (state.get("drop_shells", {}) as Dictionary):
		var s: Array = state.drop_shells[k]
		_shell_spots[str(k)] = Vector3(float(s[0]), float(s[1]), float(s[2]))
	_suit_state = state.get("suit", {}) as Dictionary
	_slate_state = state.get("slate", {}) as Dictionary
	# A save from before the sol cards: no card for the sol it's on.
	sol_card_shown = int(_slate_state.get("sol_card", -1))
	_cabin_state = state.get("cabin", {}) as Dictionary
	_body_state = state.get("body", {}) as Dictionary
	_known_state = state.get("known", {}) as Dictionary
	_notes_state = state.get("notes", {}) as Dictionary
	_pit_state = state.get("pit_site", {}) as Dictionary
	_checklist_state = state.get("playtest_checklist", {}) as Dictionary
	_ropes_state = state.get("rope_routes", {}) as Dictionary
	_reach_state = state.get("rescue_reach", {}) as Dictionary
	MHGame.pit_prototype = bool(state.get("pit_prototype", false))
	_pit_fresh = bool(state.get("pit_fresh", false))
	_first_step_state = state.get("first_step", {}) as Dictionary
	_lifepod_state = state.get("lifepod", {}) as Dictionary
	_item_field_state = state.get("item_field", {}) as Dictionary
	MHItems.load_state(state.get("items", {}) as Dictionary)
	_walker_state = state.get("walker", {}) as Dictionary
	_saved_opening_version = int((state.get("opening_days", {}) as Dictionary).get("version", 1))
	_outposts_state = state.get("outposts", {}) as Dictionary
	_footprints_state = state.get("footprints", {}) as Dictionary
	_lens_state = state.get("lens", {}) as Dictionary
	_bench_state = state.get("vehicle_bench", {}) as Dictionary
	_equip_state = state.get("equipment_bench", {}) as Dictionary
	_survey_room_state = state.get("survey", {}) as Dictionary
	_counter_state = state.get("corer_counter", {}) as Dictionary
	_survey_state = state.get("survey_line", {}) as Dictionary
	_module_life_state = state.get("module_life", {}) as Dictionary
	_cores_state = (state.get("cores", {}) as Dictionary).duplicate(true)
	_walkers_state = (state.get("walkers", {}) as Dictionary).duplicate(true)
	_texts_state = state.get("orbiter_texts", {}) as Dictionary
	_replies_state = state.get("replies", {}) as Dictionary
	_radio_state = state.get("radio", {}) as Dictionary
	if region_map != null: region_map.trail = PackedVector2Array(state.get("trail", PackedVector2Array()))
	made_by = (state.get("made_by", {}) as Dictionary).duplicate()
	player.global_position = state.get("player_position", player.global_position) as Vector3
	player.rotation.y = float(state.get("player_rotation_y", player.rotation.y))
	player.safe_position = player.global_position
	if day_night != null:
		day_night.restore_state(state.get("day_night", {}) as Dictionary)

# Letterbox bars from the landing screen animate away into first person (360 ms).
func _play_intro() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var bars := []
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = MHStyle.INK_950
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1
		if top:
			bar.offset_bottom = 104
		else:
			bar.anchor_top = 1
			bar.anchor_bottom = 1
			bar.offset_top = -150
		layer.add_child(bar)
		bars.append(bar)
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(bars[0], "position:y", -110.0, .36).set_delay(.35)
	tween.tween_property(bars[1], "position:y", get_viewport().get_visible_rect().size.y + 10.0, .36).set_delay(.35)
	tween.chain().tween_callback(layer.queue_free)

## The General Module is down (scripts/walker.gd): its own life support starts.
func start_module_life() -> void:
	start_core("w1")

## A base's core is down: its own life support starts (or carries on where
## it was when it was refolded).
func start_core(id: String) -> void:
	if cores.has(id) and is_instance_valid(cores[id]): return
	var life: Node = MODULE_LIFE.new()
	life.base_id = id
	add_child(life)
	var saved: Dictionary = _cores_state.get(id, _module_life_state if id == "w1" else {}) as Dictionary
	life.setup(self, saved)
	cores[id] = life
	if id == "w1": module_life = life

## Refolded: its life support packs away with it, its state kept.
func fold_core(id: String) -> void:
	var life: Node = cores.get(id)
	if life == null or not is_instance_valid(life): return
	_cores_state[id] = life.export_state()
	if id == "w1": _module_life_state = _cores_state[id]
	cores.erase(id)
	if is_same(life, module_life): module_life = null
	life.queue_free()

## The core of the base you're at (or nearest), or null.
func core_here() -> Node:
	if builder == null: return module_life
	var life: Node = cores.get(str(builder.active_base))
	return life if life != null and is_instance_valid(life) else null

## The core whose rooms hold a point, or null.
func core_at(point: Vector3) -> Node:
	if builder == null or not builder.is_inside(point): return null
	var zone: Dictionary = builder._zone_at_point(Vector2(point.x, point.z))
	var life: Node = cores.get(str(zone.get("base", "w1")))
	return life if life != null and is_instance_valid(life) else null

## Another walker (C1 lays out Walkers 2–4; tests and Creative use this).
func add_walker(id: String, at: Vector3, saved: Dictionary = {}) -> Node3D:
	var more: Node3D = WALKER.new()
	more.base_id = id
	more.walker_name = "Walker %s" % id.trim_prefix("w")
	add_child(more)
	var state := saved.duplicate(true)
	if state.is_empty():
		state = {"state": "ready", "calibrated": true, "seen": true, "base_id": id, "name": more.walker_name}
		if not is_inf(at.x): state["at"] = [at.x, at.y, at.z]
	more.setup(self, state)
	walkers[id] = more
	return more

func _export_cores() -> Dictionary:
	var out := _cores_state.duplicate(true)
	for id in cores:
		if is_instance_valid(cores[id]): out[id] = cores[id].export_state()
	return out

func _export_walkers() -> Dictionary:
	var out := {}
	for id in walkers:
		if is_same(walkers[id], walker) or not is_instance_valid(walkers[id]): continue
		out[id] = walkers[id].export_state()
	return out
