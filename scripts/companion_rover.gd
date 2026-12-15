class_name MHCompanionRover
extends CharacterBody3D
const MHPalette := preload("res://scripts/mh_palette.gd")

## GAR-Y, the Geological Analysis Rover, Y-Class: the crew's companion.
##
## A small routine with a personality, and a life of its own:
## - Indoors it roams the habitat room to room, opening interior and vehicle
##   bay doors (never airlocks) and closing them behind it, lingering in a
##   room before moving on; now and then it comes to visit you.
## - It comes through an airlock with you: a ping (E) means "come with me"
##   and it follows you closely for a while. Since 21 Nov it also cycles an
##   empty airlock by itself, one bulkhead hatch at a time: out to join you
##   by day, home at dusk or in a storm, and for orders on the other side of
##   the hull. It waits while you're in or at the airlock.
## - Outdoors by day it roams near you (or near the airlock if you've gone
##   in) and now and then surveys: it scans the ground, plants a flag where
##   there's buried ice, or scoops a regolith sample.
## - Indoors it also potters about. Every few minutes it tidies: one of your
##   odds and ends from the floor onto a free table, desk or shelf (now and
##   then it rearranges one from surface to surface instead). It nudges the
##   plush to make it squeak, and worries out loud when the grid is down.
## - It reacts to the habitat (playtest, 25 Oct): when an alert goes up it
##   goes to look at the trouble (the battery for power, life support for the
##   air, the shelter in a solar storm), chirps happily when it clears, and
##   comes over to look at new things you place nearby.
## - At night it heads for its dock if the habitat has one (or naps where it
##   is); during a dust storm outside it frets.
## - Its eyes show its mood, its lamp only comes on in the dark, and E pings
##   it (ping it three times quickly for a spin).
## Settings → GAR-Y autonomy turns the wandering off. It owns no player or
## habitat state beyond its flags and tallies (saved with the base), and the
## world spawns it only when MarsWorld.SPAWN_SCOUT_ROVER is true.

@export var follow_distance := 4.4
@export var stop_distance := 2.4
@export var catch_up_distance := 11.0
@export var walk_speed := 2.15
@export var sprint_speed := 3.65
@export var step_height := 0.34
@export var wheel_radius := 0.165

const NAME := "GAR-Y"
const HOW_IT_WORKS := preload("res://scripts/how_it_works.gd")
const ICE_KNOWLEDGE := preload("res://scripts/ice_knowledge.gd")
const MHResources := preload("res://scripts/mh_resources.gd")
const FULL_NAME := "Geological Analysis Rover, Y-Class"
const ABOUT := "GAR-Y is a multipurpose rover designed for geological surveys, surface sample collection, terrain mapping and identifying potential water-ice deposits."
## Eye colour and brightness for each mood.
const MOODS := {
	"curious": [Color("#7FE6FF"), 1.0], "busy": [Color("#FFB347"), 1.0], "happy": [Color("#8CF5A0"), 1.2],
	"sleepy": [Color("#5A7DFF"), .35], "worried": [Color("#FF5A61"), 1.0]
}
## Arm poses: shoulder, elbow and wrist pitch in degrees (forward is positive).
const POSES := {"stow": Vector3(0, 150, 30), "reach": Vector3(110, 40, 30), "carry": Vector3(40, 60, -10), "scoop": Vector3(108, 42, 70)}
## How often things happen (real seconds), so the autonomy stays rare.
const SURVEY_EVERY := Vector2(150.0, 300.0)
const MISCHIEF_EVERY := Vector2(150.0, 300.0)   # tidying (it used to wait 20-30 minutes and rarely found anything)
## How often a tidy-up rearranges a surface instead (when the floor is clear).
const REARRANGE_CHANCE := .3
const PLUSH_EVERY := Vector2(500.0, 900.0)
const WORRY_EVERY := Vector2(240.0, 420.0)
const NAP_AFTER := 25.0
const TASK_STOP := .75
const MAX_FLAGS := 12
## How far away a zone GAR-Y is sent to from the Tab map can be (m).
const REMOTE_SURVEY_M := 300.0
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
## The same pull as the player (scripts/player.gd), not Godot's Earth default
## (28 Nov step 0: it fell at 9.8 while you fell at 5.5).
const GRAVITY: float = preload("res://scripts/player.gd").GRAVITY
## 6 Dec playtest (GAR-Y "677892 m away"): the ground only has collision about
## 500 m round you (Terrain3D dynamic, 256 vertices), so GAR-Y left further out
## than that fell through the world for good. Out there he's held on the
## surface instead, and if he's ever well under it (not in a cave) he's put back.
const SOLID_GROUND_M := 400.0
const UNDER_GROUND_M := 3.0
## Chapter one: ice surveys stay on the build pad, where an extractor can go.
const OFF_PAD := "That's outside the build site: GAR-Y surveys for ice where you can build."
const ESCORT_MS := 90000
## GAR-Y's rock collection: now and then a survey turns up a special rock,
## which GAR-Y names and keeps beside its charger. Each is a real kind of
## Mars rock: [name, kind, what it tells us, colour]. Gerald always comes first.
const ROCKS := [
	["Gerald", "Basalt", "Dark volcanic rock. Most of the surface of Mars is made of it.", Color("#4A4440")],
	["Blueberry", "Hematite concretion", "A little iron-rich ball that formed in water. Opportunity found thousands of them.", Color("#5B4A55")],
	["Olive", "Olivine basalt", "Green crystals that break down quickly in water, so this spot has been dry for a very long time.", Color("#6E7448")],
	["Sparkles", "Gypsum vein", "A white mineral left behind by water trickling through cracks in the rock.", Color("#E6E1D6")],
	["Swiss", "Vesicular basalt", "Full of holes made by gas bubbles as the lava cooled.", Color("#5E5650")],
	["Pebbles", "River conglomerate", "Smooth, rounded stones cemented together: an ancient riverbed, like the one Curiosity found.", Color("#8A6A50")],
	["Professor Crumbles", "Mudstone", "Fine layers of mud from an old lake. Good places to look for signs of ancient life.", Color("#9A7660")],
	["Sue", "Sulfur crystals", "Bright yellow. In 2024 Curiosity drove over a rock, cracked it open and found pure sulfur inside.", Color("#D8C25A")],
	["Clay-ton", "Clay-rich rock", "Clay forms in water that is not too acidic or salty: water that life could have used.", Color("#A0705A")],
	["Visitor", "Iron meteorite", "A lump of iron and nickel from space. Rovers have found several lying on Mars.", Color("#6A6A6E")],
	["Rusty", "Dust-coated rock", "Mars dust is mostly rusty iron oxide, finer than flour. It coats everything orange.", Color("#B5653A")],
	["Salty", "Perchlorate salt crust", "Salts in the soil that are harmful to people. It's why the crew clean dust off their suits.", Color("#D9CDB8")],
]
const ROCK_CHANCE := .35
const OWN_DOORS := ["INTERIOR", "BAY"]   # never OUTER, INNER or HANGAR: airlocks are yours to cycle

var target: Node3D
## The habitat builder (rooms, placed items, the simulation).
var habitat: Node

# ---- what it's up to ----
var task := ""                 # "", "survey", "fetch", "deliver", "plush", "charge"
var task_goal := Vector3.INF
var task_data := {}
var napping := false
var docked := false
var mood := "curious"
var ice_found := 0
var samples := 0
var rocks: Array = []          # ROCKS indices found, in order (saved)
## Slice 7: the outcrops its rock surveys have marked (saved), and when the
## last one ran (hours run), for the spectrometer's recharge.
var rock_marks: Array = []
var rock_survey_at := -1000.0
const ROCK_REACH := 400.0      # a rock survey reads outcrops this far round you
const ROCK_RECHARGE_H := 1.0
const ROCK_LOOP_M := 40.0
const ROCK_ORDER := ["basalt", "salt", "silica", "gypsum", "clay", "magnetite", "ore"]   # haematite last: it's the one the compass tracks
## Every spot surveyed: Vector3(x, z, ice richness measured) (saved). The
## maps and the site plan's ice overlay show these (scripts/ice_knowledge.gd).
var ice_samples: Array = []
const MAX_SAMPLES := 80
var flags: Array = []          # flag positions (Vector3), saved
## Orders (hold G, or the Mission Control map): see order().
var staying := false           # "Stay": waits here until told otherwise
var has_core := false          # carrying a core sample for the Lab (saved)
var _core_spot := Vector2.INF   # where it was drilled (step 5's sample record)
## Step 5: each of GAR-Y's named rocks as a sample's rock type (data/discoveries.json).
const ROCK_TYPES := ["basalt", "hematite", "olivine", "gypsum", "vesicular", "conglomerate", "mudstone", "sulfur", "clay", "meteorite", "dusty", "perchlorate_crust"]
var surveys_ordered := 0
## The work reserve (pit-prototype §3): driving and following are free;
## heavy jobs draw on it, and he always keeps a rescue share. Refills in
## sunlight over a few game hours, quickly on his dock. Saved.
const RESCUE_SHARE := .3
const COSTS := {"winch": .2, "tow": .25, "deep_radar": .15}
const SUN_REFILL_HOURS := 4.0   # empty to full in sunlight
const DOCK_REFILL_HOURS := .75
var reserve := 1.0
var _reserve_hour := -1.0
var _bar: Array = []            # the light bar's segments on his deck
var _rope_next := {}           # a rope route his errand needs next (rope_routes.gd route_between)
var _winching := false
var _edge_hold := false         # no way to a goal on another level: holding, not arrived
var observations := 0
var tube_profiled := false     # he has run the Collapse pit tube (saved)          # "Look there" pins dropped (pit-prototype §2)
var _held_pins: Array = []     # observation ids made out of link, told to you on relink
var rescues := 0               # times it has dragged you home (saved)
var rescuing := false          # scripts/gar_y_rescue.gd is moving it
var _stay_point := Vector3.INF
var _ordered := false          # the current errand was an order: more time, always reports back
var _core_check := 0.0
var _told_no_lab := false
var _mood_override := ""
var _mood_timer := 0.0
var _busy := false             # mid-animation: stand still
var _task_age := 0.0
var _survey_timer := 0.0
var _mischief_timer := 0.0
var _plush_timer := 0.0
var _worry_timer := 0.0
var _pings: Array = []
var _was_storm := false
var _carried: Node3D
var _rest_until := 0         # a nap or dock lasts at least until this (msec)
var _escort_until := 0       # "come with me": following you closely until this (msec)
var _route: Array = []       # waypoints through doors to where it's heading
var _route_dest := Vector3.INF
var _linger := 0.0           # how long it potters where it is before moving on
var _stop := 2.4             # how close it stops to the current point
var _door_timer := 0.0
var _opened: Array = []      # doors it opened, to close behind it
var _door_wait := 0.0
## GAR-Y cycles an empty airlock by itself (21 Nov, docs/archive/design-notes/habitat-look.md):
## one hatch at a time, through the 1.2 m bulkhead hatches, so it goes out and
## comes in on its own. It waits while you're in or by the airlock.
const LOCK_CYCLE := 2.6        # s it waits in the chamber while it pumps
const TRIP_LIMIT := 60.0       # s: a trip that can't finish gives up
const APART_OUT := 40.0        # s you've been out (in daylight) before it comes to join you
const APART_IN := 60.0         # s you've been in before it comes home
var _trip: Array = []          # the airlock trip's steps, in order
var _penned := 0.0             # s shut in an airlock chamber without you
var _trip_age := 0.0
var _trip_opened: Array = []   # hatches it opened, to shut if the trip is cut short
var _trip_clock := 0.0
var _apart := 0.0              # s it's been on the other side of the hull from you

# ---- movement (as before) ----
var _roam_goal := Vector3.INF
var _roam_timer := 0.0
# Outdoors (docs/archive/design-notes/pit-prototype.md §1): he keeps 3-6 m off your shoulder and
# drives a planned path over the ground (scripts/gar_y_route.gd).
const GAR_Y_ROUTE := preload("res://scripts/gar_y_route.gd")
const GAR_Y_LOOK := preload("res://scripts/gar_y_look.gd")
const ACCOMPANY := Vector2(3.0, 6.0)   # m from you he's happy to sit at
const HULL_CLEAR := [Vector2.ZERO, Vector2(2.5, 0), Vector2(-2.5, 0), Vector2(0, 2.5), Vector2(0, -2.5), Vector2(1.8, 1.8), Vector2(-1.8, 1.8), Vector2(1.8, -1.8), Vector2(-1.8, -1.8)]   # his body plus the hull's skin
const DASH := 2.1                       # times his sprint when well behind you outdoors
const DASH_AFTER := 10.0                # m of way left before he dashes
const LOST_AFTER := 20.0               # s without getting closer, out of your sight, before the safety net
var _path := PackedVector2Array()      # waypoints (site x, z) to where he's heading outdoors
var _path_goal := Vector3.INF
var _path_partial := false             # the plan stops short (a far goal): plan on from its end
var _replan := 0.0
var _no_path := false
var _ahead := 0.0                      # path left beyond the current waypoint (m), for his speed
var _heading := Vector3.ZERO           # the way you last walked
var _side := 1.0                       # which shoulder: 1 your right, -1 your left
var _strikes := 0                      # stuck outdoors on this errand (re-planned each time)
var _lost_timer := 0.0
var _lost_best := INF
var _snags: Array = []                 # [Vector4(x, 0, z, r), until msec]: where he got stuck on something the map doesn't know
# Radio link (pit-prototype §1): line of sight over the ground between his
# mast and your suit. Out of link he finishes his errand, drives back to
# where he last had a link and reports then; nothing is said by script.
const LINK_EVERY := .5                 # s between checks
const CAVE_LINK_M := 32.0              # underground, a link carries about this far down the passage
const MAST_HEIGHT := 1.0               # his mast above his origin (m)
const SUIT_HEIGHT := .6                # your helmet above yours (m)
var linked := true
var force_link: Variant = null         # tests only: true or false overrides the check
var _link_timer := 0.0
var _last_link := Vector3.INF          # where he last had a link outdoors
var returning := false                 # driving back into link after an errand out of it
var _held: Array = []                  # reports waiting for the link: [title, text, tone]
var _waiting_for_you := false          # leading you ("Show me") and stopped till you catch up
var safety_net_uses := 0               # times the safety net put him back by you (a bug if it happens)
var _stuck_timer := 0.0
var _idle_time := 0.0
var _scan_time := 0.0
var _wander_phase := 0.0
var _chirp_timer := 0.0
var _met := false            # the GAR-Y card has had its chance this session

# ---- the body ----
var _visual: Node3D
var _wheels: Array[Node3D] = []
var _mast: Node3D
var _head: Node3D
## The fold (asset_packs/gar_y_v1/source/build_gar_y.py): how it ships in
## pallet 4. See set_fold.
var _body: Node3D
var _panel: Node3D
var _legs: Array[Node3D] = []   # left, right
var _mast_hinge: Node3D
var _body_y := 0.0
var _panel_y := 0.0
var _eyes: Array[Node3D] = []
var _eye_material: StandardMaterial3D
var _arm: Array[Node3D] = []   # shoulder, elbow, wrist
var _grip: Node3D
var _lamp: SpotLight3D
var _blink_timer := 3.0
var _flag_root: Node3D
var _rock_root: Node3D
var _rocks_shown := false

func setup(follow_target: Node3D) -> MHCompanionRover:
	target = follow_target
	return self

func _ready() -> void:
	add_to_group("gar_y")
	floor_snap_length = step_height + .20
	floor_max_angle = deg_to_rad(54.0)
	safe_margin = .04
	_wander_phase = randf() * TAU
	_chirp_timer = randf_range(4.0, 8.0)
	_survey_timer = randf_range(60.0, 120.0)
	_mischief_timer = randf_range(MISCHIEF_EVERY.x, MISCHIEF_EVERY.y)
	_plush_timer = randf_range(PLUSH_EVERY.x, PLUSH_EVERY.y)
	_worry_timer = randf_range(WORRY_EVERY.x, WORRY_EVERY.y)
	_visual = get_node_or_null("RoverVisual") as Node3D
	MHPalette.apply(self)   # house materials, like the rest of the base
	for i in range(1, 7):
		var wheel := find_child("Wheel_%d" % i, true, false) as Node3D
		if wheel != null: _wheels.append(wheel)
	_mast = find_child("Mast", true, false) as Node3D
	_body = find_child("Body", true, false) as Node3D
	_panel = find_child("SolarPanel", true, false) as Node3D
	_mast_hinge = find_child("MastHinge", true, false) as Node3D
	for leg_name in ["Leg_L", "Leg_R"]:
		var leg := find_child(leg_name, true, false) as Node3D
		if leg != null: _legs.append(leg)
	if _body != null: _body_y = _body.position.y
	if _panel != null: _panel_y = _panel.position.y
	# Its own head, not a fitting's (the chunk 3 radar head has a "Head" too).
	for node in find_children("Head", "Node3D", true, false):
		if not _in_fitting(node):
			_head = node as Node3D
			break
	for eye_name in ["Eye_L", "Eye_R"]:
		var eye := find_child(eye_name, true, false) as Node3D
		if eye != null: _eyes.append(eye)
	_eye_material = StandardMaterial3D.new()
	_eye_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for eye in _eyes:
		for mesh in eye.find_children("*", "MeshInstance3D", true, false): (mesh as MeshInstance3D).material_override = _eye_material
	for joint in ["ArmShoulder", "ArmElbow", "ArmWrist"]:
		var node := find_child(joint, true, false) as Node3D
		if node != null: _arm.append(node)
	_grip = find_child("Grip", true, false) as Node3D
	_set_pose("stow", false)
	# The torch: on the mast head, tilted down at the ground ahead, a soft warm
	# white, on only in the dark, no shadows, and outside the world's light cap
	# so it never pops on and off.
	var mount := find_child("LampMount", true, false) as Node3D
	_lamp = SpotLight3D.new()
	_lamp.name = "GarYLamp"
	_lamp.light_color = Color("#FFE7C4")
	_lamp.light_energy = 0.0
	_lamp.spot_range = 9.0
	_lamp.spot_angle = 30.0
	_lamp.spot_attenuation = 1.1
	_lamp.shadow_enabled = false
	_lamp.set_meta("budget_exempt", true)
	_lamp.rotation.x = deg_to_rad(-14.0)
	(mount if mount != null else self).add_child(_lamp)
	_apply_mood(0.0)
	_build_bar()

# ---------- each physics frame ----------

func _physics_process(delta: float) -> void:
	if target == null or rescuing or _winching:
		return
	# Build mode uses an isometric construction camera; keep the rover out of it.
	var building := bool(target.get_meta("build_mode_active", false))
	visible = not building
	# The first time you walk up to GAR-Y, its card (once ever).
	if not _rocks_shown: _rebuild_rocks()
	if not _met and not building and global_position.distance_to(target.global_position) < 4.0:
		_met = true
		HOW_IT_WORKS.first_meeting(get_tree(), "gar_y", "Meet GAR-Y")
	if building:
		if not task.is_empty(): _end_task(true)
		velocity = Vector3.ZERO
		return
	if not _trip.is_empty() and _trip_step(delta): return
	_think(delta)
	_update_link(delta)
	_apart = _apart + delta if _self_indoors() != _player_indoors() else 0.0
	var desired := global_position if (_busy or napping) else _follow_point()
	# "Show me": it leads, and waits when you fall behind.
	var waiting: bool = task_data.get("show", false) and target.global_position.distance_to(global_position) > SHOW_LEAD and target.global_position.distance_to(task_goal) > global_position.distance_to(task_goal)
	if waiting: desired = global_position
	_waiting_for_you = waiting
	var stop := _stop
	var flat_delta := desired - global_position
	flat_delta.y = 0.0
	var distance := flat_delta.length()
	var before := global_position
	if distance > stop:
		_idle_time = 0.0
		var direction := flat_delta.normalized()
		var left := distance + _ahead
		var maximum := sprint_speed if left > follow_distance * 2.4 else walk_speed
		# Well behind you outdoors: a dash, so he keeps up with your lope (7 m/s).
		if not _self_indoors() and (left > DASH_AFTER or (task.is_empty() and not staying and _gap_to_you() > ACCOMPANY.y)): maximum = sprint_speed * DASH
		var speed := minf(maximum, (left - stop) * 1.35 + (.4 if task_goal != Vector3.INF else 0.0))
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(delta * 7.0, 1.0))
	else:
		_idle_time += delta
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0 * delta)
		if task_goal != Vector3.INF and not _busy and not waiting and not _edge_hold: _arrived()
		elif not _rope_next.is_empty() and not _busy: _arrived()   # coming back by rope
	if _hold_on_surface():
		velocity.y = 0.0
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -.1
	move_and_slide()
	_try_step_over_threshold(flat_delta)
	# Stuck against a wall: indoor roaming picks somewhere else; a task gives up.
	if distance > stop and not _busy and not napping and not waiting:
		var progress := Vector2(global_position.x - before.x, global_position.z - before.z).length()
		_stuck_timer = _stuck_timer + delta if progress < .01 else 0.0
		if _stuck_timer > 2.0:
			_stuck_timer = 0.0
			# Outdoors he plans again first; an errand gives up after three tries.
			var outdoors := not _self_indoors()
			if outdoors:
				# Remember the snag (something the planner can't see) for a while.
				var ahead := Vector3(velocity.x, 0, velocity.z).normalized() if Vector2(velocity.x, velocity.z).length() > .05 else -global_transform.basis.z
				var snag := global_position + ahead * 1.0
				_snags.append([Vector4(snag.x, 0.0, snag.z, 1.0), Time.get_ticks_msec() + 90000])
				_path.clear()
				_path_goal = Vector3.INF
				_replan = 0.0
			# Blocked just short (by you, say): close enough to carry on.
			if not task.is_empty() and distance < 1.3: _arrived()
			elif not task.is_empty():
				_strikes += 1
				if not outdoors or _strikes >= 3: _end_task(true)
			else:
				_roam_goal = Vector3.INF   # blocked: pick somewhere else
				_route.clear()
	_animate(before, delta)
	_pet_sounds(delta)
	_door_timer -= delta
	if _door_timer <= 0.0:
		_door_timer = .2
		_manage_doors()
	_check_lost(delta)

# ---------- the brain ----------

func _think(delta: float) -> void:
	if not _trip.is_empty(): return
	var indoors := _self_indoors()
	var storm := _storm()
	var dark := MHGame.sunlight_fraction < .2
	var autonomy := bool(MHGame.setting("gary_autonomy"))
	if not task.is_empty(): _task_age += delta
	if task_age_limit() > 0.0 and _task_age > task_age_limit(): _end_task(true)
	# Storms: huddle close and fret.
	if storm and not _was_storm: _say("worried")
	_was_storm = storm
	# Naps: at night once it's been still near you a while; wakes for daylight,
	# a ping, or when you walk off.
	if napping:
		if not dark and Time.get_ticks_msec() > _rest_until: _wake()
	elif task.is_empty() and dark and not _escorting() and _idle_time > (6.0 if indoors else NAP_AFTER):
		if indoors and autonomy and _start_charge(): pass
		else: _nap()
	# Back inside with a core sample: take it to the Lab (checked every few seconds).
	_core_check -= delta
	if has_core and indoors and task.is_empty() and not _busy and not napping and _core_check <= 0.0:
		_core_check = 3.0
		_start_core_delivery()
	if staying or not autonomy or napping or not task.is_empty() or _busy or _escorting():
		return
	if indoors:
		_mischief_timer -= delta
		_plush_timer -= delta
		_worry_timer -= delta
		if _worry_timer <= 0.0:
			_worry_timer = randf_range(WORRY_EVERY.x, WORRY_EVERY.y)
			if habitat != null and not habitat.grid_power_online():
				_say("worried")
				_toast("GAR-Y looks worried", "The habitat's power grid is offline.", MHStyle.WARN)
		_look_check -= delta
		if _look_check <= 0.0:
			_look_check = 1.5
			if _look_at_new_thing(): return
		if _plush_timer <= 0.0:
			_plush_timer = randf_range(PLUSH_EVERY.x, PLUSH_EVERY.y)
			if start_plush(): return
		if _mischief_timer <= 0.0:
			_mischief_timer = randf_range(MISCHIEF_EVERY.x, MISCHIEF_EVERY.y)
			start_fetch()
	elif not storm and not dark:
		_survey_timer -= delta
		if _survey_timer <= 0.0:
			_survey_timer = randf_range(SURVEY_EVERY.x, SURVEY_EVERY.y)
			start_survey()

func task_age_limit() -> float:
	if task.is_empty(): return 0.0
	if task_data.get("show", false): return 1200.0   # "Show me": a long lead, at your pace
	return 150.0 if _ordered or task == "patrol" else 40.0   # per stop on an ice hunt (reset at each)

func _start(kind: String, goal: Vector3, data := {}) -> void:
	task = kind
	task_goal = goal
	task_data = data
	_task_age = 0.0
	_stuck_timer = 0.0
	_strikes = 0
	_path.clear()
	_path_goal = Vector3.INF
	_replan = 0.0
	_edge_hold = false
	napping = false
	docked = false

## Clears the current errand. failed: put back anything it was carrying.
func _end_task(failed := false) -> void:
	if failed and _carried != null: _put_down(str(task_data.get("placement_id", "")), task_data.get("from", Vector3.ZERO) as Vector3, float(task_data.get("from_yaw", 0.0)))
	if failed and _ordered and not task_data.get("quiet", false): _toast("GAR-Y couldn't finish", "It couldn't get there. Try a spot it can drive to.", MHStyle.WARN)
	task = ""
	task_goal = Vector3.INF
	task_data = {}
	_busy = false
	_ordered = false
	if not linked and _last_link != Vector3.INF and not _self_indoors():
		returning = true
		staying = false
	if not docked: _set_pose("stow")

func _arrived() -> void:
	if not _rope_next.is_empty() and Vector2(global_position.x - (_rope_next.start as Vector3).x, global_position.z - (_rope_next.start as Vector3).z).length() < 3.5:
		_winch()
		return
	match task:
		"survey": _survey_here()
		"rocks": _rocks_here()
		"fetch": _pick_up()
		"deliver": _deliver()
		"plush": _nudge_plush()
		"inspect": _inspect_here()
		"look": _look_here()
		"charge": _dock()
		"goto":
			staying = linked and not task_data.get("come", false)   # out of link he comes back instead (pit-prototype §1)
			_stay_point = global_position
			_say("happy")
			_end_task()
		"core": _core_here()
		"investigate": _investigate_here()
		"tube": _profile_tube()
		"core_deliver": _core_delivered()
		"patrol": _patrol_next()

# ---- survey: scan, then flag ice or scoop a sample ----

## A vehicle GAR-Y is towing home (crew_rover.gd), or "".
func _towing() -> String:
	for vehicle in get_tree().get_nodes_in_group("vehicle"):
		var t = vehicle.get("tow")
		if t is Dictionary and not (t as Dictionary).is_empty(): return str(vehicle.call("_tow_line"))
	return ""

func start_survey() -> bool:
	if habitat == null: return false
	if not _towing().is_empty(): return false   # busy towing a wreck
	for attempt in 8:
		var angle := randf() * TAU
		var spot := global_position + Vector3(cos(angle), 0, sin(angle)) * randf_range(7.0, 12.0)
		spot.y = global_position.y
		if habitat.is_inside(spot): continue
		# Chapter one: a survey leaves a stake, so only where you can build.
		if MHChapterOne.on() and not MHSiteTerrain.is_buildable(Vector2(spot.x, spot.z)): continue
		_start("survey", spot)
		_say("curious")
		return true
	return false

func _survey_here() -> void:
	_busy = true
	_scan_time += 3.0
	await get_tree().create_timer(2.6).timeout
	if task != "survey": return
	var at := Vector2(global_position.x, global_position.z)
	var richness := float(habitat._ice_richness_at_point(at)) if habitat.has_method("_ice_richness_at_point") else 0.0
	if MHChapterOne.on():
		if MHSiteTerrain.is_buildable(at): _radar_reading(at, richness)
		else: _skip_reading()
		return
	var near_flag := flags.any(func(f): return Vector2((f as Vector3).x, (f as Vector3).z).distance_to(at) < 10.0)
	ice_samples.append(Vector3(at.x, at.y, snappedf(richness, .01)))
	while ice_samples.size() > MAX_SAMPLES: ice_samples.pop_front()
	var hunting: bool = task_data.has("hunt")
	if richness >= .25 and not near_flag:
		await _arm_move("reach", .7)
		_plant_flag(global_position + -global_transform.basis.z * .9)
		await _arm_move("stow", .6)
		ice_found += 1
		if _ordered and not hunting: _survey_done()
		_say("tada")
		if not hunting: _toast("GAR-Y found buried ice", "About %d%% ice under the flag it just planted. An ice extractor there would do well." % roundi(richness * 100.0), MHStyle.INFO)
	else:
		await _arm_move("scoop", .8)
		await get_tree().create_timer(.4).timeout
		await _arm_move("stow", .7)
		samples += 1
		_say("happy")
		var rock := _find_rock()
		if hunting: pass
		elif _ordered:
			_survey_done()
			if rock < 0: _toast("GAR-Y surveyed the spot", "No buried ice here (under 25%%). It scooped a regolith sample instead: %d so far." % samples, MHStyle.INFO)
		elif rock < 0 and (samples == 1 or samples % 5 == 0):
			_toast("GAR-Y scooped a sample", "Regolith samples collected so far: %d. No buried ice here." % samples, MHStyle.INFO)
		if rock >= 0:
			_say("tada")
			var found: Array = ROCKS[rock]
			if MHSamples.on(): MHSamples.add_to_store("rock", Vector2(global_position.x, global_position.z), float(habitat.simulation().hours_run), {"rock": ROCK_TYPES[rock], "name": str(found[0])})
			_toast("GAR-Y found a special rock. It has named it %s." % found[0], "%s: %s It's keeping %s by its charger (%d of %d)." % [found[1], found[2], found[0], rocks.size(), ROCKS.size()], MHStyle.VALID)
	if hunting: _hunt_next(at, richness)
	else: _end_task()

## Slice 7: one spectrometer reading on the rock survey's loop.
func _rocks_here() -> void:
	_busy = true
	await _arm_move("scoop", .7)
	await get_tree().create_timer(1.6).timeout
	await _arm_move("stow", .6)
	if task != "rocks": return
	_busy = false
	var left: Array = task_data.get("hunt", [])
	if not left.is_empty():
		var next: Vector2 = left.pop_front()
		task_data.hunt = left
		task_goal = Vector3(next.x, global_position.y, next.y)
		_task_age = 0.0
		_say("happy")
		return
	rock_survey_at = float(habitat.simulation().hours_run)
	_survey_done()
	rock_report(target.global_position if target != null else global_position)
	_end_task()

## The survey's answer: the nearest unspent outcrop of each kind within
## ROCK_REACH of `from` goes in the known record (your compass and map).
## Returns the lines it reported.
func rock_report(from: Vector3) -> Array:
	var outcrops := get_tree().get_first_node_in_group("outcrops")
	var known: Node = get_tree().get_first_node_in_group("known_things")
	if known == null and habitat != null: known = habitat.get("world").get("known") if habitat.get("world") != null else null
	var lines: Array = []
	if outcrops == null: return lines
	for kind in ROCK_ORDER:
		var rock: Dictionary = outcrops.nearest(kind, from, ROCK_REACH)
		if rock.is_empty(): continue
		var at: Vector3 = rock.at
		var name_is := str(outcrops.label(kind)).to_lower()
		if known != null: known.learn(str(rock.id), "find", Vector2(at.x, at.z) + (known.origin as Vector2), "GAR-Y · " + name_is, "you", "gary")
		if not rock_marks.has(str(rock.id)): rock_marks.append(str(rock.id))
		var off := Vector2(at.x - from.x, at.z - from.z)
		lines.push_front("%s %d m %s" % [name_is, roundi(off.length() / 10.0) * 10, _compass_word(off)])
	if lines.is_empty():
		_say("worried")
		_toast("GAR-Y's rock survey: nothing near", "No unbroken outcrops within %d m. Head further out and try again." % roundi(ROCK_REACH), MHStyle.WARN)
	else:
		_say("tada")
		var said := ", ".join(lines)
		_toast("GAR-Y's rock survey", said.left(1).to_upper() + said.substr(1) + ". On your compass and map now; Show me (hold G) leads you to the nearest.", MHStyle.VALID)
	return lines

static func _compass_word(off: Vector2) -> String:
	var names := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	return names[roundi(fposmod(atan2(off.x, -off.y), TAU) / (TAU / 8.0)) % 8]

## The nearest outcrop a rock survey marked that's unspent and that you're
## not already standing at, or {}.
func _rock_to_show() -> Dictionary:
	var outcrops := get_tree().get_first_node_in_group("outcrops")
	if outcrops == null or rock_marks.is_empty(): return {}
	var you: Vector3 = target.global_position if target != null else global_position
	var best: Dictionary = {}
	var best_d := INF
	for id in rock_marks:
		if outcrops.spent(str(id)): continue
		var rock: Dictionary = outcrops.spot(str(id))
		if rock.is_empty(): continue
		var d := (rock.at as Vector3).distance_to(you)
		if d > 25.0 and d < best_d:
			best_d = d
			best = rock
	return best

## Chapter one: GAR-Y's radar gives a reading, not an answer. Readings are
## noisy, nothing is flagged, and the player takes a core to be sure
## (scripts/hand_corer.gd).
func _radar_reading(at: Vector2, richness: float) -> void:
	await _arm_move("scoop", .6)
	await _arm_move("stow", .5)
	var reading := clampf(richness + randf_range(-.1, .1), 0.0, 1.0)
	ice_samples.append(Vector3(at.x, at.y, snappedf(reading, .01)))
	while ice_samples.size() > MAX_SAMPLES: ice_samples.pop_front()
	samples += 1
	_say("happy")
	if task_data.has("hunt"):
		var left: Array = task_data.get("hunt", [])
		_busy = false
		if not left.is_empty():
			var next: Vector2 = left.pop_front()
			task_data.hunt = left
			task_goal = Vector3(next.x, global_position.y, next.y)
			_task_age = 0.0
			return
		_survey_done()
		_toast("GAR-Y's zone survey is done", "%d stakes are in, one per reading: blue is a strong signal, amber faint, grey weak. Take a core with the hand corer inside a stake's ring; try the strongest. Hold T and press F to ping them, or see them on your map (Tab). Radar can be fooled; only a core is sure." % int(task_data.get("stops", 0)), MHStyle.INFO)
	else:
		if _ordered: _survey_done()
		_toast("GAR-Y's radar reading", "A %s signal here, and a stake to mark it. Core inside its ring to know for sure; it's on your map (Tab) too." % ("strong" if reading >= .35 else ("faint" if reading >= .15 else "weak")), MHStyle.INFO)
	_end_task()

## Chapter one: it stopped off the build pad (pushed aside on the way), so no
## reading or stake here; on to the next stop.
func _skip_reading() -> void:
	_busy = false
	if task_data.has("hunt"):
		var left: Array = task_data.get("hunt", [])
		if not left.is_empty():
			var next: Vector2 = left.pop_front()
			task_data.hunt = left
			task_goal = Vector3(next.x, global_position.y, next.y)
			_task_age = 0.0
			return
		_survey_done()
	elif _ordered: _survey_done()
	_end_task()

## "Find ice": on to the next stop of the survey loop, or report the best spot.
func _hunt_next(at: Vector2, richness: float) -> void:
	if richness > float(task_data.get("best", -1.0)):
		task_data["best"] = richness
		task_data["best_at"] = at
	var left: Array = task_data.get("hunt", [])
	_busy = false
	if not left.is_empty():
		var next: Vector2 = left.pop_front()
		task_data.hunt = left
		task_goal = Vector3(next.x, global_position.y, next.y)
		_task_age = 0.0
		return
	_survey_done()
	var stops := int(task_data.get("stops", 0))
	var best := float(task_data.get("best", 0.0))
	if best >= ICE_KNOWLEDGE.WORTH_DRILLING:
		_say("tada")
		_toast("GAR-Y's ice survey: found it", "%d spots checked. The best had about %d%% ice, and it's flagged. An ice extractor there would make about %d L of water a sol. The site plan's ice overlay shows everything it measured." % [stops, roundi(best * 100.0), roundi(MHResources.setting("ice_drill_l", 120.0) * best)], MHStyle.VALID)
	else:
		_say("worried")
		_toast("GAR-Y's ice survey: not here", "%d spots checked, and the best had only %d%% ice: not worth drilling. Orbital radar only gives a rough idea. Try another likely zone." % [stops, roundi(best * 100.0)], MHStyle.WARN)
	_end_task()

## Sometimes a sample is a special rock it hasn't got yet (Gerald first).
## Returns its ROCKS index, or -1.
func _find_rock() -> int:
	if rocks.size() >= ROCKS.size(): return -1
	if not rocks.is_empty() and randf() > ROCK_CHANCE: return -1
	var left: Array = range(ROCKS.size()).filter(func(i): return not rocks.has(i))
	var pick: int = 0 if rocks.is_empty() else int(left.pick_random())
	rocks.append(pick)
	_rebuild_rocks()
	return pick

## The collection, in rows on the floor beside the first GAR-Y Dock indoors
## (none shown until there's a dock).
func _rebuild_rocks() -> void:
	_rocks_shown = true
	if habitat == null: return
	if habitat.has_signal("habitat_changed") and not habitat.is_connected("habitat_changed", _on_habitat_changed):
		habitat.connect("habitat_changed", _on_habitat_changed)
	if _rock_root == null or not is_instance_valid(_rock_root):
		_rock_root = Node3D.new()
		_rock_root.name = "GarYRocks"
		(get_parent() if get_parent() != null else self).add_child.call_deferred(_rock_root)
	for child in _rock_root.get_children(): child.queue_free()
	if rocks.is_empty(): return
	for item in habitat.placed_interior:
		if str(item.get("id", "")) != "rover_charger": continue
		var dock := Transform3D(Basis(Vector3.UP, float(item.get("rotation_y", 0.0))), item.get("position", Vector3.ZERO) as Vector3)
		for n in range(rocks.size()):
			var index := int(rocks[n])
			var spec: Array = ROCKS[index]
			var size := .05 + .025 * float((index * 7) % 5) / 4.0
			var rock := MeshInstance3D.new()
			rock.name = str(spec[0])
			var mesh := SphereMesh.new()
			mesh.radius = size
			mesh.height = size * 2.0
			mesh.radial_segments = 7
			mesh.rings = 4
			rock.mesh = mesh
			var material := StandardMaterial3D.new()
			material.albedo_color = spec[3]
			material.roughness = .4 if index == 3 or index == 9 else .9
			material.metallic = .5 if index == 9 else 0.0
			rock.material_override = material
			# Two neat rows along the dock's right side, each rock squashed a
			# little differently so they read as stones, not marbles.
			var local := Vector3(.7 + .15 * float(n / 6), size * .6, -.38 + .15 * float(n % 6))
			var shape := Basis(Vector3.UP, float(index) * 1.3).scaled(Vector3(1.2 - .05 * float(index % 3), .6 + .05 * float(index % 4), 1.0))
			rock.transform = dock * Transform3D(shape, local)
			_rock_root.add_child(rock)
		return

func _on_habitat_changed() -> void:
	_rebuild_rocks.call_deferred()

func _plant_flag(spot: Vector3) -> void:
	spot.y = global_position.y
	flags.append(spot)
	while flags.size() > MAX_FLAGS: flags.pop_front()
	_rebuild_flags()

func _rebuild_flags() -> void:
	if _flag_root == null or not is_instance_valid(_flag_root):
		_flag_root = Node3D.new()
		_flag_root.name = "GarYFlags"
		(get_parent() if get_parent() != null else self).add_child.call_deferred(_flag_root)
	for child in _flag_root.get_children(): child.queue_free()
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color("#C9CFD2")
	var flag_material := StandardMaterial3D.new()
	flag_material.albedo_color = Color("#7FE6FF")
	flag_material.emission_enabled = true
	flag_material.emission = Color("#7FE6FF")
	flag_material.emission_energy_multiplier = .6
	for spot in flags:
		var flag := Node3D.new()
		flag.position = spot as Vector3
		var pole := MeshInstance3D.new()
		var pole_mesh := CylinderMesh.new(); pole_mesh.top_radius = .012; pole_mesh.bottom_radius = .015; pole_mesh.height = .7
		pole.mesh = pole_mesh; pole.material_override = pole_material; pole.position.y = .35
		flag.add_child(pole)
		var cloth := MeshInstance3D.new()
		var cloth_mesh := BoxMesh.new(); cloth_mesh.size = Vector3(.22, .13, .01)
		cloth.mesh = cloth_mesh; cloth.material_override = flag_material; cloth.position = Vector3(.11, .62, 0)
		flag.add_child(cloth)
		# What GAR-Y measured here.
		if habitat != null and habitat.has_method("_ice_richness_at_point"):
			var tag := Label3D.new()
			tag.text = "%d%% ICE" % roundi(100.0 * float(habitat._ice_richness_at_point(Vector2((spot as Vector3).x, (spot as Vector3).z))))
			tag.font_size = 40
			tag.pixel_size = .004
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.modulate = Color("#CFF3FF")
			tag.outline_size = 8
			tag.position = Vector3(0, .9, 0)
			flag.add_child(tag)
		_flag_root.add_child(flag)

# ---- mischief: carry an odds-and-ends item somewhere else in the room ----

## Small odds and ends on the floor of the room GAR-Y is in.
func _clutter_candidates() -> Array:
	if habitat == null: return []
	var room: Dictionary = habitat._zone_at_point(Vector2(global_position.x, global_position.z))
	var found: Array = []
	for item in habitat.placed_interior:
		var entry := EquipmentCatalog.get_entry(str(item.get("id", "")))
		var at: Vector3 = item.get("position", Vector3.ZERO)
		if str(entry.get("group", "")) != "odds_and_ends" or not bool(entry.get("stackable", false)): continue
		if not habitat.items_resting_on(item).is_empty(): continue
		if habitat._zone_at_point(Vector2(at.x, at.z)) != room or at.distance_to(global_position) > 12.0: continue
		found.append(item)
	return found

func _on_floor(item: Dictionary) -> bool:
	return (item.get("position", Vector3.ZERO) as Vector3).y <= habitat.habitat_base_y + .2

## A tidy-up: something off the floor first; otherwise, now and then, it
## rearranges a surface.
func start_fetch() -> bool:
	var choices := _clutter_candidates()
	var on_floor := choices.filter(_on_floor)
	if not on_floor.is_empty(): choices = on_floor
	elif randf() > REARRANGE_CHANCE: return false
	if choices.is_empty(): return false
	var item: Dictionary = choices.pick_random()
	var at: Vector3 = item.position
	var approach := at + (global_position - at).normalized() * .45
	_start("fetch", approach, {"placement_id": str(item.placement_id), "id": str(item.id), "from": at, "from_yaw": float(item.get("rotation_y", 0.0))})
	_say("curious")
	return true

func _pick_up() -> void:
	_busy = true
	_face(task_data.get("from", global_position) as Vector3)
	await _arm_move("reach", .8)
	if task != "fetch": return
	var visual := _item_visual(str(task_data.placement_id))
	if visual == null:
		_end_task()
		return
	_carried = visual
	for body in visual.find_children("*", "StaticBody3D", true, false): (body as StaticBody3D).collision_layer = 0
	visual.reparent(_grip, true)
	visual.position = Vector3.ZERO
	await _arm_move("carry", .7)
	var spot := _spot_by_player(str(task_data.placement_id)) if bool(task_data.get("to_player", false)) else _tidy_spot(str(task_data.placement_id), task_data.from as Vector3)
	task_data.to = spot.position
	task_data.to_yaw = spot.yaw
	task = "deliver"
	task_goal = (spot.position as Vector3) + (global_position - (spot.position as Vector3)).normalized() * .5
	_task_age = 0.0
	_busy = false

## Where a tidy-up puts something: on a free table, desk, counter or shelf in
## the same room (another one if it's already on a surface), else a free
## floor spot.
func _tidy_spot(placement_id: String, from: Vector3) -> Dictionary:
	var room: Dictionary = habitat._zone_at_point(Vector2(from.x, from.z))
	var surfaces: Array = []
	for item in habitat.placed_interior:
		if str(item.get("placement_id", "")) == placement_id: continue
		var at: Vector3 = item.get("position", Vector3.ZERO)
		if habitat._zone_at_point(Vector2(at.x, at.z)) != room: continue
		var entry := EquipmentCatalog.get_entry(str(item.get("id", "")))
		if habitat.surface_tops(entry).is_empty(): continue
		# Not back onto the one it came off.
		if Vector2(at.x - from.x, at.z - from.z).length() < .9 and from.y > habitat.habitat_base_y + .2: continue
		surfaces.append(item)
	surfaces.shuffle()
	for item in surfaces:
		var entry := EquipmentCatalog.get_entry(str(item.get("id", "")))
		var at: Vector3 = item.get("position", Vector3.ZERO)
		var size: Vector2 = habitat._surface_size(entry)
		var basis := Basis(Vector3.UP, float(item.get("rotation_y", 0.0)))
		for top in habitat.surface_tops(entry):
			for attempt in 10:
				var offset := basis * Vector3(randf_range(-.4, .4) * size.x, 0, randf_range(-.4, .4) * size.y)
				var spot := at + offset + Vector3.UP * float(top)
				var yaw := randf() * TAU
				if habitat.free_interior_move_reason(placement_id, spot, yaw).is_empty():
					return {"position": spot, "yaw": yaw}
	return _new_spot(placement_id, from)

## A fresh legal floor spot in the same room (or where it came from).
func _new_spot(placement_id: String, from: Vector3) -> Dictionary:
	var room: Dictionary = habitat._zone_at_point(Vector2(from.x, from.z))
	var cells: Array = room.get("cells", [])
	for attempt in 30:
		if cells.is_empty(): break
		var cell: Vector2i = cells.pick_random()
		var spot := Vector3(cell.x * 3.0 + randf_range(-1.1, 1.1), from.y, cell.y * 3.0 + randf_range(-1.1, 1.1))
		var yaw := randf() * TAU
		if spot.distance_to(from) > 1.5 and habitat.free_interior_move_reason(placement_id, spot, yaw).is_empty():
			return {"position": spot, "yaw": yaw}
	return {"position": from, "yaw": float(task_data.get("from_yaw", 0.0))}

func _deliver() -> void:
	_busy = true
	_face(task_data.to as Vector3)
	await _arm_move("reach", .8)
	if task != "deliver": return
	var placement_id := str(task_data.placement_id)
	var moved := _put_down(placement_id, task_data.to as Vector3, float(task_data.to_yaw))
	await _arm_move("stow", .7)
	if moved and bool(task_data.get("to_player", false)):
		_say("tada")
		_toast("GAR-Y brought you the %s" % str(EquipmentCatalog.get_entry(str(task_data.id)).get("label", "item")).to_lower(), "Delivered.", MHStyle.VALID)
	elif moved and (task_data.to as Vector3).distance_to(task_data.from as Vector3) > .5:
		_say("tada")
		var label := str(EquipmentCatalog.get_entry(str(task_data.id)).get("label", "things")).to_lower()
		var tidied: bool = (task_data.from as Vector3).y <= habitat.habitat_base_y + .2 and (task_data.to as Vector3).y > habitat.habitat_base_y + .2
		if tidied: _toast("GAR-Y tidied up", "It picked your %s up off the floor and put it away." % label, MHStyle.INFO)
		else: _toast("GAR-Y moved your %s" % label, "It's somewhere else in the room now. GAR-Y seems very pleased with itself.", MHStyle.INFO)
	_end_task()

## Sets a carried item down (and records it there); back where it was if that fails.
func _put_down(placement_id: String, spot: Vector3, yaw: float) -> bool:
	if _carried == null or not is_instance_valid(_carried):
		_carried = null
		return false
	var visual := _carried
	_carried = null
	visual.reparent(habitat.furnishing, true)
	for body in visual.find_children("*", "StaticBody3D", true, false): (body as StaticBody3D).collision_layer = 1
	if habitat.move_free_interior_equipment(placement_id, spot, yaw): return true
	for item in habitat.placed_interior:
		if str(item.get("placement_id", "")) == placement_id:
			visual.global_position = item.position as Vector3
			visual.rotation = Vector3(0, float(item.get("rotation_y", 0.0)), 0)
	return false

func _item_visual(placement_id: String) -> Node3D:
	for child in habitat.furnishing.get_children():
		if str(child.get_meta("interior_placement_id", "")) == placement_id: return child as Node3D
	return null

# ---- reacting to the habitat ----

## Where to look for each alert's trouble: the equipment first, else a room.
const TROUBLE := {
	"power": [["battery_bank"], "engineering", "batteries"], "life_support_power": [["battery_bank"], "engineering", "batteries"],
	"battery_sunset": [["battery_bank"], "engineering", "batteries"],
	"o2": [["oxygen_generator"], "life_support", "oxygen generator"], "co2": [["air_recycler"], "life_support", "air recycler"],
	"cold": [["thermal_control_unit"], "life_support", "heating"], "cold_spot": [["thermal_control_unit"], "life_support", "heating"],
	"water": [["water_reclaimer"], "life_support", "water"], "food": [["galley_kitchenette", "galley_oven"], "galley", "food"],
	"health": [["medical_exam_cot"], "medical", "medical bay"], "injury": [["medical_exam_cot"], "medical", "medical bay"],
	"radiation": [["storm_shelter_locker"], "", "storm shelter"], "breakdown": [["spare_parts_rack"], "engineering", "spare parts"],
	"breach": [["hull_patch_kit"], "", "hull breach"],
}
var _look_check := 2.0
var _seen_items := -1
var _inspected := {}   # alert id -> when it last went to look (msec)

## An alert went up (habitat_alerts.gd): look worried and go and check on it.
func on_habitat_alert(id: String, level: String) -> void:
	if habitat == null or level == "advisory": return
	_say("worried")
	if not bool(MHGame.setting("gary_autonomy")) or staying or _ordered or _escorting() or _busy or _carried != null: return
	if task in ["deliver", "core_deliver", "charge"]: return
	if Time.get_ticks_msec() - int(_inspected.get(id, -999999)) < 120000: return
	var goal := _trouble_spot(id)
	if is_inf(goal.x) or not _self_indoors(): return
	_inspected[id] = Time.get_ticks_msec()
	if not task.is_empty(): _end_task(true)
	napping = false
	_start("inspect", goal + (global_position - goal).normalized() * .9, {"alert": id, "at": goal, "what": str((TROUBLE.get(id, [[], "", "trouble"]) as Array)[2])})

## The alert cleared: a happy chirp.
func on_alert_cleared(_id: String) -> void:
	if habitat != null: _say("happy")

func _trouble_spot(id: String) -> Vector3:
	var trouble: Array = TROUBLE.get(id, [[], "", ""])
	var best := Vector3.INF
	for item in habitat.placed_interior:
		if not (trouble[0] as Array).has(str(item.get("id", ""))): continue
		var at: Vector3 = item.get("position", Vector3.ZERO)
		if is_inf(best.x) or at.distance_to(global_position) < best.distance_to(global_position): best = at
	if not is_inf(best.x) or str(trouble[1]).is_empty(): return best
	for zone in habitat.zones:
		if str(zone.get("kind", "")) != str(trouble[1]): continue
		var cells: Array = zone.get("cells", [])
		if cells.is_empty(): continue
		var cell: Vector2i = cells[cells.size() / 2]
		return Vector3(cell.x * 3.0, habitat.habitat_base_y, cell.y * 3.0)
	return Vector3.INF

func _inspect_here() -> void:
	_busy = true
	_face(task_data.at as Vector3)
	await _arm_move("reach", .7)
	if task != "inspect": return
	await get_tree().create_timer(1.2).timeout
	await _arm_move("stow", .6)
	_say("worried")
	_toast("GAR-Y is checking the %s" % str(task_data.what), "It's found where the trouble is. Press N to see the alert.", MHStyle.WARN)
	_end_task()

## Something new placed nearby: go and have a look.
func _look_at_new_thing() -> bool:
	var count: int = habitat.placed_interior.size()
	var was := _seen_items
	_seen_items = count
	if was < 0 or count <= was: return false
	var item: Dictionary = habitat.placed_interior.back()
	var at: Vector3 = item.get("position", Vector3.ZERO)
	if at.distance_to(global_position) > 10.0 or not habitat.is_inside(at): return false
	if str(EquipmentCatalog.get_entry(str(item.get("id", ""))).get("group", "")) == "odds_and_ends": return false
	_start("look", at + (global_position - at).normalized() * 1.1, {"id": str(item.get("id", "")), "at": at})
	return true

func _look_here() -> void:
	_busy = true
	_face(task_data.at as Vector3)
	_say("curious")
	if _visual != null:
		var tilt := create_tween().set_trans(Tween.TRANS_SINE)
		for angle in [.2, -.2, .12, 0.0]: tilt.tween_property(_visual, "rotation:z", angle, .25)
		await tilt.finished
	_say("happy")
	_end_task()

# ---- the winch: along one of your rope routes ----

## At the rope's end: clip on and winch along it (spending from the work
## reserve), then carry on with the errand from the other end.
func _winch() -> void:
	var leg := _rope_next
	_rope_next = {}
	var ropes := get_tree().get_first_node_in_group("rope_routes")
	if ropes == null: return
	var why := spend("winch")
	if not why.is_empty():
		task_data["quiet"] = true
		_toast("GAR-Y stopped at the rope", why, MHStyle.WARN)
		_end_task(true)
		staying = true
		_stay_point = global_position
		return
	_busy = true
	_winching = true
	velocity = Vector3.ZERO
	var path: PackedVector3Array = ropes.path_of(leg.route)
	if not bool(leg.down): path.reverse()
	_face(path[1])
	_say("curious")
	MHAudio.sfx_at("suit_clamp", self, -4.0)
	await get_tree().create_timer(.6).timeout
	var t := create_tween()
	for i in range(1, path.size()):
		t.tween_property(self, "global_position", ropes.off_face(path[i], .5, .3, .5), maxf(.3, path[i - 1].distance_to(path[i]) / .6))
	await t.finished
	var off := path[path.size() - 1] + (path[path.size() - 1] - path[path.size() - 2]).normalized() * 1.2
	off.y = MHSiteTerrain.height(off.x, off.z) + .3
	var step := create_tween()
	step.tween_property(self, "global_position", off, .6)
	await step.finished
	_winching = false
	_busy = false
	_path.clear()
	_path_goal = Vector3.INF
	_replan = 0.0
	_stuck_timer = 0.0
	_say("happy")

# ---- the tube: in, a radar profile, and back ----

const PROFILE_M := 60.0
const TUBE_SPEED := 1.6

func _profile_tube() -> void:
	var pit := get_tree().get_first_node_in_group("pit_site")
	var cave: Dictionary = pit.tube() if pit != null else {}
	if cave.is_empty():
		_end_task(true)
		return
	var why := spend("deep_radar")
	if not why.is_empty():
		task_data["quiet"] = true
		_toast("GAR-Y didn't go in", why, MHStyle.WARN)
		_end_task()
		return
	_busy = true
	_winching = true   # a scripted drive: the tube's too tight to steer by physics
	velocity = Vector3.ZERO
	_say("curious")
	var points: PackedVector3Array = cave.points
	var trail: Array = [global_position]
	var travelled := 0.0
	for k in points.size():
		var q := points[k] + Vector3.UP * .3
		var d := (trail[trail.size() - 1] as Vector3).distance_to(q)
		if d < .8: continue
		if travelled + d > PROFILE_M: break
		travelled += d
		trail.append(q)
	var t := create_tween()
	for i in range(1, trail.size()):
		var a: Vector3 = trail[i - 1]
		var b: Vector3 = trail[i]
		t.tween_callback(_face_now.bind(b))
		t.tween_property(self, "global_position", b, a.distance_to(b) / TUBE_SPEED)
	await t.finished
	await get_tree().create_timer(1.5).timeout
	var end: Vector3 = trail[trail.size() - 1]
	var back := create_tween()
	for i in range(trail.size() - 2, -1, -1):
		var a2: Vector3 = trail[i + 1]
		var b2: Vector3 = trail[i]
		back.tween_callback(_face_now.bind(b2))
		back.tween_property(self, "global_position", b2, a2.distance_to(b2) / TUBE_SPEED)
	await back.finished
	_winching = false
	_busy = false
	tube_profiled = true
	_pin_tube(trail, travelled, end)
	_say("happy")
	_end_task()

func _face_now(point: Vector3) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > .05: rotation.y = atan2(-to.x, -to.z)

## The profile on your map: the line he drove, and its far end hatched,
## unresolved: it runs on.
func _pin_tube(trail: Array, travelled: float, end: Vector3) -> void:
	var known: Node = get_parent().get("known") if get_parent() != null else null
	var heading := Vector2(end.x - (trail[0] as Vector3).x, end.z - (trail[0] as Vector3).z).normalized()
	var way := "north-west" if heading.x < -.3 and heading.y < -.3 else ("north" if heading.y < -.5 else "on")
	var facts := ["Radar profile, %d m in: a tube about 1 m high, running %s under the plain." % [roundi(travelled), way], "Still going where he turned back. The end is unresolved."]
	# 28 Nov playtest: the profile points somewhere. Along its line, about
	# 230 m out, the radar shows the roof thin to nothing: a second hole.
	var pit := get_tree().get_first_node_in_group("pit_site")
	var sky: Vector2 = pit.sky_centre if pit != null else Vector2.INF
	if not is_inf(sky.x):
		var gone := Vector2(end.x, end.z).distance_to(sky)
		facts = ["Radar profile, %d m in: a tube about 1 m high, running %s under the plain." % [roundi(travelled), way], "Along its line, about %d m further, the roof thins to nothing: an opening at the surface." % roundi(gone)]
	if known != null:
		var region: Array = []
		for p in trail: region.append(Vector2((p as Vector3).x, (p as Vector3).z) + known.origin)
		if not is_inf(sky.x):
			region.append(sky + known.origin)
			known.learn("tube_skylight", "find", sky + known.origin, "Where the tube opens", "gary", "gary")
			known.things["tube_skylight"]["facts"] = [facts[1]]
			if linked: known.tell("tube_skylight", "you")
			else: _held_pins.append("tube_skylight")
		known.learn("tube_profile", "trace", region[region.size() - 1], "Tube runs on" if not is_inf(sky.x) else "Tube runs on · unresolved", "gary", "gary")
		known.things["tube_profile"]["points"] = region
		known.things["tube_profile"]["facts"] = facts
		if linked: known.tell("tube_profile", "you")
		else: _held_pins.append("tube_profile")
		known.changed.emit()
	_toast("GAR-Y: tube profile", " ".join(facts), MHStyle.INFO)

# ---- look there: an observation pin ----

func _investigate_here() -> void:
	_busy = true
	var at: Vector3 = task_data.at
	_face(at)
	_say("curious")
	await get_tree().create_timer(2.5).timeout
	if task != "investigate": return
	var seen := GAR_Y_LOOK.observe(get_tree(), at, global_position)
	if bool(task_data.get("no_way", false)): (seen.facts as Array).append("He can't get down to it from up here: rig a rope, then Come here from the floor and Look there again.")
	_pin_observation(at, seen)
	_say("happy")
	_end_task()

## The pin on your map: what he saw, in his words (facts). Important ones
## (an edge, an opening, a void) get a toast; the rest a quiet note.
func _pin_observation(at: Vector3, seen: Dictionary) -> void:
	observations += 1
	var world := get_parent()
	var known: Node = world.get("known") if world != null else null
	if known != null:
		var id := "obs_%d_%d" % [roundi(at.x), roundi(at.z)]
		known.learn(id, "observation", Vector2(at.x, at.z) + known.origin, str(seen.label), "gary", "gary")
		known.things[id]["facts"] = seen.facts
		known.things[id]["name"] = str(seen.label)
		if linked: known.tell(id, "you")
		else: _held_pins.append(id)
		known.changed.emit()
	var text := " ".join(seen.facts)
	if bool(seen.important): _toast("GAR-Y: " + str(seen.label), text, MHStyle.INFO)
	elif linked: get_tree().call_group("explore_hud", "show_equipment_note", "GAR-Y", text)

# ---- the plush ----

func start_plush() -> bool:
	if habitat == null: return false
	for item in habitat.placed_interior:
		var at: Vector3 = item.get("position", Vector3.ZERO)
		if str(item.get("id", "")) == "zero_g_plush" and at.distance_to(global_position) < 9.0 and habitat.is_inside(at):
			_start("plush", at + (global_position - at).normalized() * .55, {"placement_id": str(item.placement_id), "at": at})
			return true
	return false

func _nudge_plush() -> void:
	_busy = true
	_face(task_data.at as Vector3)
	if _visual != null:
		var lunge := create_tween().set_trans(Tween.TRANS_SINE)
		lunge.tween_property(_visual, "position:z", -.14, .18)
		lunge.tween_property(_visual, "position:z", 0.0, .3)
	await get_tree().create_timer(.18).timeout
	var visual := _item_visual(str(task_data.placement_id))
	var rig := visual.get_node_or_null("Model") if visual != null else null
	if rig != null and rig.has_method("interact"): rig.interact()
	await get_tree().create_timer(.5).timeout
	_say("happy")
	_end_task()

# ---- night: dock on its charger in the room, or nap ----

## Where GAR-Y sits on a dock's pad (dock-local), and where it lines up first.
const DOCK_SPOT := Vector3(0, 0, -0.16)
const DOCK_APPROACH := Vector3(0, 0, -1.45)

func _start_charge() -> bool:
	if habitat == null: return false
	if not _self_indoors(): return false
	for item in habitat.placed_interior:
		var at: Vector3 = item.get("position", Vector3.ZERO)
		if str(item.get("id", "")) != "rover_charger" or not habitat.is_inside(at): continue
		var dock := Transform3D(Basis(Vector3.UP, float(item.get("rotation_y", 0.0))), at)
		_start("charge", dock * DOCK_APPROACH, {"placement_id": str(item.placement_id), "dock": dock})
		return true
	return false

## Lines up in front of the pad, reverses on, and the dock's plug slides
## into its rear bumper.
func _dock() -> void:
	_busy = true
	var dock: Transform3D = task_data.dock
	var yaw := dock.basis.get_euler().y
	var turn := create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_property(self, "rotation:y", rotation.y + wrapf(yaw - rotation.y, -PI, PI), .6)
	await turn.finished
	if task != "charge": return
	var spot := dock * DOCK_SPOT
	spot.y = global_position.y
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(self, "global_position", spot, 2.2)
	await back.finished
	if task != "charge": return
	var rig := _dock_rig(str(task_data.placement_id))
	if rig != null: rig.set_state_key("plug", true)
	_say("sleepy")
	docked = true
	task_data = {"placement_id": task_data.placement_id}
	task = ""
	task_goal = Vector3.INF
	_busy = false
	_nap()

func _dock_rig(placement_id: String) -> Node:
	var visual := _item_visual(placement_id) if habitat != null else null
	var rig := visual.get_node_or_null("Model") if visual != null else null
	return rig if rig != null and rig.has_method("set_state_key") else null

func _nap() -> void:
	napping = true
	_rest_until = Time.get_ticks_msec() + (60000 if docked else 20000)
	_say("sleepy")
	_set_pose("stow")

func _wake() -> void:
	if docked:
		var rig := _dock_rig(str(task_data.get("placement_id", "")))
		if rig != null: rig.set_state_key("plug", false)
		task_data = {}
	napping = false
	docked = false
	_idle_time = 0.0

# ---------- dragging you home (scripts/gar_y_rescue.gd) ----------

## Drops whatever it was doing; the rescue moves it from here on.
func begin_rescue() -> void:
	if not task.is_empty(): _end_task(true)
	_wake()
	staying = false
	_route.clear()
	velocity = Vector3.ZERO
	_idle_time = 2.0   # so it looks at you
	rescuing = true
	visible = true

## One frame of being moved by the rescue: its wheels turn, its eyes and lamp
## keep going.
func rescue_frame(before: Vector3, delta: float) -> void:
	_animate(before, delta)

func end_rescue() -> void:
	rescuing = false
	rescues += 1
	_set_pose("stow")
	_escort_until = Time.get_ticks_msec() + ESCORT_MS   # it sticks close for a bit

# ---------- orders (backlog 29) ----------

## The orders the menu offers right now (they depend on where GAR-Y is).
func available_orders() -> Array:
	if _self_indoors(): return ["come", "stay", "home", "fetch", "patrol"]
	var out := ["investigate", "come", "stay", "home", "survey", "find_ice", "core"]
	# 6 Dec (docs/archive/design-notes/water-loop.md): you find ice yourself, with the counter and the corer.
	if preload("res://scripts/base_water.gd").on(): out = ["investigate", "come", "stay", "home"]
	# 6 Dec (docs/archive/design-notes/unlock-map.md): the rock survey once you've broken into your first outcrop.
	var outcrops := get_tree().get_first_node_in_group("outcrops")
	if outcrops != null and (not MHChapterOne.on() or not (outcrops.get("state") as Dictionary).is_empty()): out.insert(1, "rock_survey")
	var pod := get_tree().get_first_node_in_group("lifepod")
	if (pod != null and pod.gary_mark_to_show(global_position) != null) or not _rock_to_show().is_empty(): out.push_front("show")
	return out

const SHOW_SHORT := 8.0          # "Show me" stops this far short of the find
const SHOW_LEAD := 22.0          # and waits when you're further back than this
const ORDER_LABELS := {"come": "Come here", "stay": "Stay here", "home": "Go home", "fetch": "Fetch", "patrol": "Patrol",
	"survey": "Survey there", "core": "Core sample", "goto": "Go there", "investigate": "Look there", "find_ice": "Survey zone", "show": "Show me", "rock_survey": "Rock survey"}

## Leads you somewhere at your pace, and waits there ("Show me"; home at
## dusk in the opening days, scripts/opening_days.gd).
func lead_to(spot: Vector3, quiet := false) -> void:
	if leading_to(spot): return
	if napping: _wake()
	if not task.is_empty():
		_ordered = false
		_end_task(true)
	staying = false
	spot.y = global_position.y
	_start("goto", spot, {"show": true, "quiet": quiet})
	_ordered = true
	_say("happy")

func leading_to(spot: Vector3) -> bool:
	return task == "goto" and task_data.get("show", false) and Vector2(task_goal.x - spot.x, task_goal.z - spot.z).length() < 1.0

## Back from somewhere you didn't see it go: parked at `spot`, facing `look`.
func wait_at(spot: Vector3, look: Vector3) -> void:
	if not task.is_empty():
		_ordered = false
		_end_task(true)
	napping = false
	docked = false
	_escort_until = 0
	global_position = spot + Vector3(0, .15, 0)
	velocity = Vector3.ZERO
	rotation.y = atan2(-(look.x - spot.x), -(look.z - spot.z))
	staying = true
	_stay_point = global_position

## Carry out an order. point: where you're aiming (survey, core, goto); item:
## the placement you're looking at (fetch). Returns "" or why it can't.
func order(kind: String, point := Vector3.INF, item := "") -> String:
	if habitat == null or target == null: return "GAR-Y isn't ready."
	if not linked: return "No link to GAR-Y: there's no line of sight between you. He'll come back into touch when he's done."
	if napping: _wake()
	if not task.is_empty():
		_ordered = false   # replaced, not failed
		_end_task(true)
	_escort_until = 0
	# Towing a wreck: no surveys till it's home. It still comes for you.
	var towing := _towing()
	if not towing.is_empty() and kind in ["survey", "goto", "core", "find_ice", "show", "rock_survey"]:
		_say("worried")
		return "GAR-Y can't: it's towing a wreck (%s). It'll still come if you call it." % towing.trim_prefix("GAR-Y is towing it ")
	var indoors := _self_indoors()
	match kind:
		"come":
			staying = false
			# On another level (down a rope, up on the rim): a trip, by rope if
			# there is one (pit-prototype §4). Otherwise close behind you.
			if not indoors and absf(target.global_position.y - global_position.y) > 3.0:
				_start("goto", target.global_position, {"come": true})
				_ordered = true
			else:
				_escort_until = Time.get_ticks_msec() + ESCORT_MS
			_say("happy")
		"stay":
			if staying:
				staying = false
				_say("happy")
				return ""
			staying = true
			_stay_point = global_position
			_say("curious")
		"home":
			staying = false
			if indoors:
				if not _start_charge(): return "There's no GAR-Y Dock inside yet. Build one in the Garage, Storage or the Workshop."
			else:
				var wait := _airlock_waiting_spot()
				if wait == Vector3.INF: return "There's no airlock to wait at."
				_start("goto", wait)
			_ordered = true
			_say("happy")
		"show":
			# One of its night's finds you haven't been to: it leads, and waits there.
			if indoors: return "GAR-Y shows you finds outside."
			var pod := get_tree().get_first_node_in_group("lifepod")
			var site: Node3D = pod.gary_mark_to_show(global_position) if pod != null else null
			if site == null:
				# Slice 7: the nearest outcrop its rock survey marked.
				var rock := _rock_to_show()
				if rock.is_empty(): return "You've seen everything GAR-Y found."
				var at: Vector3 = rock.at
				lead_to(at + (global_position - at).normalized() * SHOW_SHORT)
				return ""
			lead_to(site.global_position + (global_position - site.global_position).normalized() * SHOW_SHORT)
			return ""
		"rock_survey":
			# Slice 7: a short loop with its spectrometer, then the nearest
			# outcrop of each kind goes on your compass and map.
			if indoors: return "GAR-Y reads rock outside. Ping it (E) so it comes through the airlock with you."
			var since := float(habitat.simulation().hours_run) - rock_survey_at
			if since < ROCK_RECHARGE_H: return "GAR-Y's spectrometer is still recharging: about %d minutes more." % maxi(1, roundi((ROCK_RECHARGE_H - since) * 60.0))
			staying = false
			var stops: Array = []
			for k in 3:
				var a := rotation.y + TAU * k / 3.0
				stops.append(Vector2(global_position.x + sin(a) * ROCK_LOOP_M, global_position.z + cos(a) * ROCK_LOOP_M))
			var first: Vector2 = stops.pop_front()
			_start("rocks", Vector3(first.x, global_position.y, first.y), {"hunt": stops, "stops": 3})
			_ordered = true
			_say("curious")
			_toast("GAR-Y's rock survey", "A short loop with its spectrometer, three readings. Then it'll mark the nearest outcrop of each kind within %d m on your compass and map." % roundi(ROCK_REACH), MHStyle.INFO)
		"survey", "goto", "core":
			if point == Vector3.INF: return "Aim at the ground where you want GAR-Y to go."
			var inside_point: bool = habitat.is_inside(point)
			if inside_point != indoors and _gary_airlock() == null: return "GAR-Y can't use the airlock on its own. Ping it (E) so it comes through with you."
			if Vector2(point.x - global_position.x, point.z - global_position.z).length() > 60.0: return "That's too far for GAR-Y (over 60 m)."
			if kind != "goto" and inside_point: return "Surveys and core samples are for outside."
			if kind == "core" and has_core: return "GAR-Y is already carrying a core sample. Bring it inside to the Lab."
			if kind == "survey" and MHChapterOne.on() and not MHSiteTerrain.is_buildable(Vector2(point.x, point.z)): return OFF_PAD
			staying = false
			point.y = global_position.y
			_start(kind if kind != "goto" else ("goto" if inside_point else "survey"), point)
			_ordered = true
			_say("curious")
		"find_ice", "find_ice_at":
			# Its own survey loop across the nearest likely zone from orbit
			# (find_ice_at: the zone at `point`, sent from the Tab map).
			if indoors and _gary_airlock() == null: return "GAR-Y looks for ice outside. Ping it (E) so it comes through the airlock with you."
			var here := Vector2(global_position.x, global_position.z)
			var zone := ICE_KNOWLEDGE.nearest_zone(here, 90.0) if kind == "find_ice" else ICE_KNOWLEDGE.nearest_zone(Vector2(point.x, point.z), 60.0)
			if zone.is_empty(): return "There's no likely ice within reach. Open the map (Tab): the dashed circles are where orbital radar sees it." if kind == "find_ice" else "Point at one of the dashed ice zones."
			if (zone.centre as Vector2).distance_to(here) > REMOTE_SURVEY_M: return "That zone is too far for GAR-Y (over %d m). Bring it closer first." % roundi(REMOTE_SURVEY_M)
			# Chapter one: a coarse grid across the zone, for you to read.
			var stops := ICE_KNOWLEDGE.survey_grid(zone, here) if MHChapterOne.on() else ICE_KNOWLEDGE.survey_stops(zone, here)
			if stops.is_empty(): return OFF_PAD
			var first: Vector2 = stops.pop_front()
			staying = false
			_start("survey", Vector3(first.x, global_position.y, first.y), {"hunt": stops, "stops": stops.size() + 1, "best": -1.0})
			_ordered = true
			_say("curious")
			if MHChapterOne.on(): _toast("GAR-Y is surveying the zone", "It'll take %d radar readings in a grid across it, leaving a stake at each. They fill in on your map (Tab) as it goes." % (stops.size() + 1), MHStyle.INFO)
			else: _toast("GAR-Y is off to find ice", "It'll check %d spots across the likely zone, flag any ice worth drilling, and report back." % (stops.size() + 1), MHStyle.INFO)
		"investigate":
			# Aim and tap G (pit-prototype §2): he goes somewhere safe to look
			# from and pins what his sensors see.
			if point == Vector3.INF: return "Aim at what you want GAR-Y to look at."
			if indoors or habitat.is_inside(point): return "GAR-Y looks at things outside."
			if Vector2(point.x - global_position.x, point.z - global_position.z).length() > 80.0: return "That's too far for GAR-Y to go and look (over 80 m)."
			staying = false
			# The tube's mouth: he goes in and profiles it (pit-prototype §5).
			var pit := get_tree().get_first_node_in_group("pit_site")
			var no_way := false
			if pit != null and str(pit.zone_at(Vector2(point.x, point.z), point.y)) == "tube":
				var mouth: Vector3 = pit.tube_mouth()
				# Up on the plain with no rope down: he looks from the rim instead
				# (28 Nov playtest: he held at the edge and said nothing).
				var ropes := get_tree().get_first_node_in_group("rope_routes")
				# The full pit's ramp (docs/archive/design-notes/pit-prototype.md §12) is his way down: no rope needed.
				no_way = not bool(pit.get("has_ramp")) and absf(global_position.y - mouth.y) > 2.5 and (ropes == null or (ropes.route_between(global_position, mouth) as Dictionary).is_empty())
			if no_way: pass
			elif pit != null and str(pit.zone_at(Vector2(point.x, point.z), point.y)) == "tube":
				var mouth: Vector3 = pit.tube_mouth()
				var out := Vector3(pit.centre.x - mouth.x, 0, pit.centre.y - mouth.z).normalized()
				_start("tube", mouth + out * 2.0, {"at": point})
				_ordered = true
				_say("curious")
				return ""
			_start("investigate", GAR_Y_LOOK.look_from(global_position, point), {"at": point, "no_way": no_way})
			_ordered = true
			_say("curious")
		"fetch":
			if not indoors: return "GAR-Y fetches things inside the habitat."
			var placement := _fetch_choice(item)
			if placement.is_empty(): return "Look at a small item (odds and ends) first, or put some sample jars in the base."
			staying = false
			var at: Vector3 = placement.position
			_start("fetch", at + (global_position - at).normalized() * .45, {"placement_id": str(placement.placement_id), "id": str(placement.id), "from": at, "from_yaw": float(placement.get("rotation_y", 0.0)), "to_player": true})
			_ordered = true
			_say("curious")
		"patrol":
			if not indoors: return "GAR-Y patrols inside the habitat."
			var points: Array = []
			for zone in habitat.zones:
				if not habitat._is_habitat_zone(zone) or str(zone.get("kind", "")) == "airlock": continue
				var centre := Vector3.ZERO
				for cell in zone.cells: centre += Vector3(cell.x * 3.0, 0, cell.y * 3.0)
				centre /= maxf(1.0, float((zone.cells as Array).size()))
				centre.y = global_position.y
				if habitat.is_inside(centre): points.append(centre)
			if points.is_empty(): return "There are no rooms to patrol."
			staying = false
			_start("patrol", points[0], {"points": points.slice(1), "rooms": points.size()})
			_say("curious")
		_:
			return "Unknown order."
	return ""

## Small items it can carry: the one you're looking at, else sample jars, else the plush.
func _fetch_choice(placement_id: String) -> Dictionary:
	var found := {}
	for preference in [placement_id, "sample_jars", "zero_g_plush"]:
		for entry in habitat.placed_interior:
			var id := str(entry.get("id", ""))
			var matches: bool = str(entry.get("placement_id", "")) == preference if preference == placement_id else id == preference
			if not matches or preference.is_empty(): continue
			var info := EquipmentCatalog.get_entry(id)
			if str(info.get("group", "")) != "odds_and_ends" or not habitat.items_resting_on(entry).is_empty(): continue
			if not habitat.is_inside(entry.position as Vector3): continue
			return entry
	return found

## A free floor spot right in front of you for something it fetched.
func _spot_by_player(placement_id: String) -> Dictionary:
	var ahead := -target.global_transform.basis.z
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > .01 else Vector3.FORWARD
	for distance in [1.0, 1.4, .8, 1.8]:
		for side in [0.0, .6, -.6, 1.0, -1.0]:
			var spot: Vector3 = target.global_position + ahead * distance + ahead.cross(Vector3.UP) * side
			spot.y = habitat.habitat_base_y
			if habitat.is_inside(spot) and habitat.free_interior_move_reason(placement_id, spot, target.rotation.y).is_empty():
				return {"position": spot, "yaw": target.rotation.y}
	return {"position": task_data.get("from", global_position), "yaw": float(task_data.get("from_yaw", 0.0))}

## Outside the nearest airlock's outer hatch, where it waits to be let in.
func _airlock_waiting_spot() -> Vector3:
	var best := Vector3.INF
	for node in get_tree().get_nodes_in_group("airlock_door"):
		var door := node as AirlockDoor
		if door == null or not door._leads_to_environment() or door.door_label() == "HANGAR": continue
		# A couple of metres out from the hatch, on the side away from the habitat.
		for direction in [door.global_transform.basis.z, -door.global_transform.basis.z]:
			var spot: Vector3 = door.global_position + direction * 2.6
			if habitat.is_inside(spot): continue
			spot.y = global_position.y
			if best == Vector3.INF or spot.distance_to(global_position) < best.distance_to(global_position): best = spot
	return best

func _survey_done() -> void:
	surveys_ordered += 1
	_scouted()

## A survey or core for you: one of GAR-Y's day's jobs (scripts/lifepod.gd).
func _scouted() -> void:
	var pod := get_tree().get_first_node_in_group("lifepod")
	if pod != null: pod.done("scout")

# ---- core sample: drill outside, carry it in, deliver to the Lab ----

func _core_here() -> void:
	_busy = true
	_scan_time += 2.0
	await _arm_move("scoop", .9)
	await get_tree().create_timer(1.6).timeout
	if task != "core": return
	await _arm_move("carry", .8)
	has_core = true
	_core_spot = Vector2(global_position.x, global_position.z)
	_scouted()
	_say("tada")
	_toast("GAR-Y took a core sample", "A tube of layered regolith from below the surface. Bring GAR-Y inside (ping it so it follows you through the airlock) and it'll take the core to the Lab.", MHStyle.INFO)
	_end_task()

func _start_core_delivery() -> void:
	var labs: Array = habitat.zones.filter(func(z): return str(z.get("kind", "")) == "science")
	if labs.is_empty():
		if not _told_no_lab: _toast("GAR-Y has a core sample", "There's no Lab to take it to yet. It'll keep it safe until there is.", MHStyle.WARN)
		_told_no_lab = true
		return
	var cell: Vector2i = (labs[0].cells as Array)[0]
	var spot := Vector3(cell.x * 3.0, global_position.y, cell.y * 3.0)
	_start("core_deliver", spot)
	_ordered = true

func _core_delivered() -> void:
	_busy = true
	await _arm_move("reach", .8)
	if task != "core_deliver": return
	has_core = false
	if MHSamples.on():
		# Step 5: the core is a sample like yours, waiting in the lab's store.
		var spot := _core_spot if _core_spot != Vector2.INF else Vector2(global_position.x, global_position.z)
		var core := MHChapterOne.core_at(spot, float(habitat._ice_richness_at_point(spot)))
		var now := float(habitat.simulation().hours_run)
		if bool(core.dry): MHSamples.add_to_store("regolith", spot, now)
		else: MHSamples.add_to_store("ice_core", spot, now, {"depth_m": float(core.depth_m), "purity": float(core.purity)})
		_core_spot = Vector2.INF
		await _arm_move("stow", .6)
		_say("tada")
		_toast("Core sample delivered", "GAR-Y left its core in the lab's store. Analyse it at a Science Workbench.", MHStyle.VALID)
		_end_task()
		return
	habitat.simulation().research_boost_hours = 240.0
	await _arm_move("stow", .6)
	_say("tada")
	_toast("Core sample delivered", "The Lab is studying GAR-Y's core: research +20% for the next 10 sols.", MHStyle.VALID)
	_end_task()

# ---- patrol: every room in turn, then a report ----

func _patrol_next() -> void:
	var left: Array = task_data.get("points", [])
	if not left.is_empty():
		task_goal = left.pop_front()
		task_data.points = left
		_task_age = 0.0
		return
	var alerts := get_tree().get_first_node_in_group("habitat_alerts")
	var active: int = (alerts._active as Dictionary).size() if alerts != null else 0
	_say("happy" if active == 0 else "worried")
	_toast("GAR-Y finished its patrol", "%d room%s checked. %s" % [int(task_data.get("rooms", 0)), "" if int(task_data.get("rooms", 0)) == 1 else "s", "All quiet." if active == 0 else "%d alert%s active: see Mission Control's alert log." % [active, "" if active == 1 else "s"]], MHStyle.VALID if active == 0 else MHStyle.WARN)
	_end_task()

# ---------- look at it (explore HUD) ----------

func interaction_prompt() -> Dictionary:
	# Still caught in the canopy (scripts/gary_snag.gd): say how many lines are left.
	var snag := get_tree().get_first_node_in_group("gary_snag")
	if snag != null and not (snag.left as Array).is_empty():
		var lines_left := (snag.left as Array).size()
		return {"label": "%s · caught: %d %s still to free" % [NAME, lines_left, "line" if lines_left == 1 else "lines"], "primary": "Look for the glowing tags", "info": "About"}
	var pod := get_tree().get_first_node_in_group("lifepod")
	if pod != null and pod.sled_module_for_walker(self) != null: return {"label": NAME + " · the power module's on its sled", "primary": "Plug it into Walker 1", "info": "About"}
	if pod != null and pod.cargo_ready(self): return {"label": NAME + " · cargo on its sled", "primary": "Unload the cargo", "info": "About"}
	if pod != null and pod.sled_ready(self): return {"label": "%s · %d kg of ice on its sled" % [NAME, roundi(float(pod.sled_kg))], "primary": "Melt the sled's ice", "info": "About"}
	if pod != null and pod.gary_report_ready(): return {"label": NAME + " · out all night", "primary": "What did you find?", "info": "About"}
	return {"label": "%s · %s" % [NAME, status_text()], "primary": "Ping", "info": "About"}

func status_text() -> String:
	var spare := (" · reserve %d%%" % roundi(reserve * 100.0)) if reserve < .995 and not docked else ""
	if returning: return "out of link · coming back into touch" + spare
	if not linked: return "out of link · " + _status_here() + spare
	return _status_here() + spare

func _status_here() -> String:
	if not _trip.is_empty(): return "cycling the airlock"
	if docked: return "charging %d%%" % roundi(reserve * 100.0) if reserve < .995 else "charging · full"
	if napping: return "napping"
	match task:
		"rocks": return "rock survey: reading %d of %d" % [int(task_data.stops) - (task_data.hunt as Array).size(), int(task_data.stops)]
		"survey": return ("finding ice: stop %d of %d" % [int(task_data.stops) - (task_data.hunt as Array).size(), int(task_data.stops)]) if task_data.has("hunt") else "surveying"
		"fetch": return "eyeing your %s" % str(EquipmentCatalog.get_entry(str(task_data.get("id", ""))).get("label", "things")).to_lower()
		"deliver": return "carrying your %s" % str(EquipmentCatalog.get_entry(str(task_data.get("id", ""))).get("label", "things")).to_lower()
		"plush": return "up to something"
		"inspect": return "checking the %s" % str(task_data.get("what", "trouble"))
		"look": return "looking at your new %s" % str(EquipmentCatalog.get_entry(str(task_data.get("id", ""))).get("label", "thing")).to_lower()
		"goto": return "on its way"
		"investigate": return "looking" if _busy else "going to look"
		"tube": return "profiling the tube" if _busy else "heading for the tube"
		"core": return "taking a core sample"
		"core_deliver": return "taking a core sample to the lab"
		"patrol": return "on patrol"
	if staying: return "staying put" + (" · carrying a core sample" if has_core else "")
	if has_core: return "carrying a core sample"
	if _escorting(): return "coming with you"
	return "worried" if _storm() else FULL_NAME

## A ping: it wakes, chirps and wiggles. Three pings in a row: a spin.
func interact(_actor: Node = null) -> bool:
	# Back at the lander with ice on its sled (scripts/lifepod.gd).
	var pod := get_tree().get_first_node_in_group("lifepod")
	var module_here: Node = pod.sled_module_for_walker(self) if pod != null else null
	if module_here != null:
		module_here.plug_in()
		_say("tada")
		return true
	if pod != null and pod.cargo_ready(self):
		pod.unload_cargo()
		_say("tada")
		return true
	if pod != null and pod.sled_ready(self):
		pod.unload_sled()
		_say("happy")
		return true
	# Sol 2's dawn: it was out scouting all night (scripts/lifepod.gd).
	if pod != null and pod.gary_report_ready():
		pod.gary_report()
		_say("tada")
		if _visual != null:
			var scan := create_tween().set_trans(Tween.TRANS_SINE)
			for angle in [.6, -.6, .3, 0.0]: scan.tween_property(_visual, "rotation:y", angle, .35)
		return true
	if napping: _wake()
	staying = false
	# "Come with me": follow closely for a while (through airlocks you cycle).
	if not task.is_empty(): _end_task(true)
	_escort_until = Time.get_ticks_msec() + ESCORT_MS
	var now := Time.get_ticks_msec()
	_pings = _pings.filter(func(t): return now - int(t) < 4000)
	_pings.append(now)
	if _visual == null: return true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if _pings.size() >= 3:
		_pings.clear()
		_say("tada")
		tween.tween_property(_visual, "rotation:y", _visual.rotation.y + TAU, 1.1)
		tween.tween_callback(func() -> void: _visual.rotation.y = 0.0)
	else:
		_say("happy")
		for angle in [.22, -.18, .1, 0.0]: tween.tween_property(_visual, "rotation:y", angle, .09)
	return true

func interact_info(_actor: Node = null) -> bool:
	var tally := "\nIce deposits flagged: %d · Regolith samples: %d" % [ice_found, samples]
	if rescues > 0: tally += "\nTimes it has dragged you home: %d" % rescues
	if not rocks.is_empty():
		tally += "\nRock collection (%d of %d): %s" % [rocks.size(), ROCKS.size(), ", ".join(rocks.map(func(i): return str(ROCKS[int(i)][0])))]
	get_tree().call_group("explore_hud", "show_equipment_note", "%s — %s" % [NAME, FULL_NAME], ABOUT + tally)
	return true

## Under a chunk 3 fitting (scripts/gary_fittings.gd), not GAR-Y's own body.
func _in_fitting(node: Node) -> bool:
	while node != null and node != self:
		if node.has_meta("gar_y_fitting"): return true
		node = node.get_parent()
	return false

# ---------- saving ----------

## Orders that pick up again after a load (28 Nov step 0). The others (fetch,
## deliver, plush, patrol, charge) hold nodes or timers, and the brain restarts them.
const RESUMABLE := ["goto", "survey"]

func export_state() -> Dictionary:
	var out := {"flags": flags.duplicate(), "ice_found": ice_found, "samples": samples, "has_core": has_core, "rocks": rocks.duplicate(), "rock_marks": rock_marks.duplicate(), "rock_survey_at": rock_survey_at, "ice_samples": ice_samples.duplicate(), "rescues": rescues}
	# Where it is and what it's doing (28 Nov step 0: it used to respawn beside you).
	if is_inside_tree() and not rescuing:
		var p := global_position
		out["at"] = [p.x, p.y, p.z]
		out["yaw"] = rotation.y
	out["staying"] = staying
	if _stay_point != Vector3.INF: out["stay_at"] = [_stay_point.x, _stay_point.y, _stay_point.z]
	if _last_link != Vector3.INF: out["last_link"] = [_last_link.x, _last_link.y, _last_link.z]
	if returning: out["returning"] = true
	out["reserve"] = reserve
	out["tube_profiled"] = tube_profiled
	if task in RESUMABLE and task_goal != Vector3.INF and not task_data.get("show", false):
		out["task"] = task
		out["task_goal"] = [task_goal.x, task_goal.y, task_goal.z]
		out["ordered"] = _ordered
	return out

static func _vec(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a is Array and (a as Array).size() == 3 else Vector3.INF

func restore_state(state: Dictionary) -> void:
	flags = (state.get("flags", []) as Array).duplicate()
	ice_found = int(state.get("ice_found", 0))
	samples = int(state.get("samples", 0))
	has_core = bool(state.get("has_core", false))
	rocks = (state.get("rocks", []) as Array).map(func(i): return int(i))
	rock_marks = (state.get("rock_marks", []) as Array).duplicate()
	rock_survey_at = float(state.get("rock_survey_at", -1000.0))
	ice_samples = (state.get("ice_samples", []) as Array).duplicate()
	rescues = int(state.get("rescues", 0))
	_rebuild_rocks()
	if not flags.is_empty(): _rebuild_flags()
	# Older saves have none of these: it stays where the world put it.
	var at := _vec(state.get("at"))
	if at != Vector3.INF and is_inside_tree():
		# A save from when he'd fallen through the world: back on the surface.
		if at.y < MHSiteTerrain.height(at.x, at.z) - UNDER_GROUND_M and MHCaves.cave_at(at).is_empty():
			at.y = MHSiteTerrain.height(at.x, at.z)
		global_position = at + Vector3(0, .05, 0)
		rotation.y = float(state.get("yaw", rotation.y))
		velocity = Vector3.ZERO
	staying = bool(state.get("staying", false))
	_stay_point = _vec(state.get("stay_at"))
	if staying and _stay_point == Vector3.INF: _stay_point = global_position
	_last_link = _vec(state.get("last_link"))
	reserve = clampf(float(state.get("reserve", 1.0)), 0.0, 1.0)
	tube_profiled = bool(state.get("tube_profiled", false))
	_show_reserve()
	returning = bool(state.get("returning", false)) and _last_link != Vector3.INF
	var kind := str(state.get("task", ""))
	var goal := _vec(state.get("task_goal"))
	if kind in RESUMABLE and goal != Vector3.INF:
		_start(kind, goal)
		_ordered = bool(state.get("ordered", false))

# ---------- moods, voice, body ----------

func _say(kind: String) -> void:
	var sound := {"happy": "gary_happy", "curious": "gary_curious", "worried": "gary_worried", "sleepy": "gary_sleepy", "tada": "gary_tada"}.get(kind, "rover_chirp") as String
	MHAudio.sfx_at(sound, self, -8.0, .8)
	_mood_override = "happy" if kind == "tada" else kind
	_mood_timer = 3.5 if kind != "sleepy" else 0.0
	_chirp_timer = randf_range(9.0, 16.0)

func _current_mood() -> String:
	if _mood_timer > 0.0: return _mood_override
	if napping: return "sleepy"
	if _storm(): return "worried"
	if not task.is_empty(): return "busy"
	return "curious"

func _apply_mood(delta: float) -> void:
	_mood_timer = maxf(0.0, _mood_timer - delta)
	mood = _current_mood()
	var spec: Array = MOODS.get(mood, MOODS.curious)
	var colour: Color = spec[0]
	var level: float = spec[1]
	if mood == "worried": level *= .55 + .45 * absf(sin(_scan_time * 5.0))
	_eye_material.albedo_color = _eye_material.albedo_color.lerp(colour * level, minf(1.0, delta * 6.0) if delta > 0.0 else 1.0)
	# Blinks; sleepy eyes are half closed, happy ones squint.
	_blink_timer -= delta
	var open := .3 if mood == "sleepy" else (.65 if mood == "happy" else 1.0)
	if _blink_timer < .12: open = .1
	if _blink_timer <= 0.0: _blink_timer = randf_range(2.5, 6.0)
	for eye in _eyes: eye.scale.y = lerpf(eye.scale.y, open, minf(1.0, delta * 18.0) if delta > 0.0 else 1.0)

func _animate(before: Vector3, delta: float) -> void:
	var moved := global_position - before
	moved.y = 0.0
	var roll := moved.length() / wheel_radius
	if moved.dot(-global_transform.basis.z) < 0.0: roll = -roll
	for wheel in _wheels: wheel.rotate_object_local(Vector3.RIGHT, -roll)
	_scan_time += delta * (2.2 if task == "survey" and _busy else 1.0)
	_apply_mood(delta)
	# The head: looks at you when it's near and still, sweeps while surveying,
	# droops when napping.
	if _mast != null and _head != null:
		var pan := sin(_scan_time * .46) * deg_to_rad(18.0) * (1.0 if _idle_time > 1.0 else .35)
		var tilt := sin(_scan_time * .85) * deg_to_rad(6.0)
		if napping:
			pan = 0.0
			tilt = deg_to_rad(-22.0)
		elif task.is_empty() and _idle_time > 1.0 and target.global_position.distance_to(global_position) < 6.0:
			var local := global_transform.affine_inverse() * target.global_position
			pan = clampf(atan2(-local.x, -local.z), -1.2, 1.2) + sin(_scan_time * .5) * .08
			tilt = deg_to_rad(10.0)
		elif task == "investigate" and _busy and task_data.has("at"):
			var local := global_transform.affine_inverse() * (task_data.at as Vector3)
			pan = clampf(atan2(-local.x, -local.z), -1.4, 1.4)
			tilt = clampf(atan2(local.y - MAST_HEIGHT, Vector2(local.x, local.z).length()), -.9, .5)
		elif task == "survey" and _busy:
			pan = sin(_scan_time * 1.4) * deg_to_rad(40.0)
			tilt = deg_to_rad(-18.0)
		_mast.rotation.y = lerp_angle(_mast.rotation.y, pan, minf(1.0, delta * 4.0))
		_head.rotation.x = lerp_angle(_head.rotation.x, tilt, minf(1.0, delta * 4.0))
	# The torch fades in only in the dark (and off when napping).
	var want := 2.2 if (MHGame.sunlight_fraction < .3 and not napping and not _lit_room()) or (task == "investigate" and _busy) else 0.0
	_lamp.light_energy = move_toward(_lamp.light_energy, want, delta * 3.0)
	_lamp.visible = _lamp.light_energy > .01

## Folded for the trip (1) or standing (0), part by part: the solar panel
## flipped forward over the deck, the legs splayed out with the body crouched
## between them (the wheels stay on the ground), and the mast laid back along
## the deck. Scripts/gary_meeting.gd unfolds it in that order.
const FOLD_CROUCH := .12        # m the body drops
const FOLD_SPLAY := 50.0        # degrees the legs swing out
const FOLD_MAST := 88.0         # degrees the mast lies back
func set_fold(panel: float, legs: float, mast: float) -> void:
	if _panel != null:
		_panel.rotation.x = -PI * clampf(panel, 0.0, 1.0)
		_panel.position.y = _panel_y + .045 * clampf(panel * 2.0, 0.0, 1.0)   # clear of the folded mast
	if _body != null: _body.position.y = _body_y - FOLD_CROUCH * legs
	for i in _legs.size():
		_legs[i].rotation.z = deg_to_rad(FOLD_SPLAY) * legs * (-1.0 if i == 0 else 1.0)
	if _mast_hinge != null: _mast_hinge.rotation.x = deg_to_rad(FOLD_MAST) * mast

func _set_pose(pose: String, animate := true) -> void:
	if _arm.size() < 3: return
	var angles: Vector3 = POSES.get(pose, POSES.stow)
	for i in 3:
		var value := deg_to_rad(-angles[i])
		if animate: create_tween().set_trans(Tween.TRANS_SINE).tween_property(_arm[i], "rotation:x", value, .6)
		else: _arm[i].rotation.x = value

func _arm_move(pose: String, seconds: float) -> void:
	if _arm.size() < 3:
		await get_tree().process_frame
		return
	var angles: Vector3 = POSES.get(pose, POSES.stow)
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	for i in 3: tween.tween_property(_arm[i], "rotation:x", deg_to_rad(-angles[i]), seconds)
	await tween.finished

func _face(point: Vector3) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() < .05: return
	create_tween().tween_property(self, "rotation:y", rotation.y + wrapf(atan2(-to.x, -to.z) - rotation.y, -PI, PI), .35)

func _pet_sounds(delta: float) -> void:
	# Quiet while travelling; an occasional chirp once settled (not napping).
	if _idle_time < 2.5 or napping: return
	_chirp_timer -= delta
	if _chirp_timer > 0.0: return
	MHAudio.sfx_at("rover_chirp", self, -14.0, .8)
	_chirp_timer = randf_range(9.0, 16.0)

func _toast(title: String, text: String, tone: Color) -> void:
	if not linked:
		_held.append([title, text, tone])
		while _held.size() > 6: _held.pop_front()
		return
	var world := get_parent()
	if world != null and world.get("weather") != null: world.weather.toast(title, text, tone)

# ---------- where it is ----------

func _storm() -> bool:
	return habitat != null and float(habitat.simulation().storm_hours_left) > 0.0

func _self_indoors() -> bool:
	return habitat != null and habitat.has_method("is_inside") and habitat.is_inside(global_position)

## Indoors with the room lights on: no torch needed.
func _lit_room() -> bool:
	return _self_indoors() and habitat.grid_power_online()

func _escorting() -> bool:
	return Time.get_ticks_msec() < _escort_until

func _player_indoors() -> bool:
	return habitat != null and habitat.is_inside(target.global_position)

## Where to drive this frame. A point on the other side of the hull from
## GAR-Y sends it through the airlock.
func _follow_point() -> Vector3:
	_ahead = 0.0
	if not _trip.is_empty(): return _trip_target()
	if _let_self_out(): return _trip_target()
	var point := _follow_point_here()
	if habitat != null and not staying and habitat.is_inside(point) != _self_indoors() and (not _escorting() or global_position.distance_to(target.global_position) > 6.0):
		if _start_trip(habitat.is_inside(point)): return _trip_target()
	return _steer_outdoors(point)

## Outdoors, the next waypoint on a planned path to dest (re-planned when
## dest moves on, at most every 1.5 s); dest itself when it's close or he's
## indoors.
func _steer_outdoors(dest: Vector3) -> Vector3:
	var here := Vector2(global_position.x, global_position.z)
	var to := Vector2(dest.x, dest.z)
	var snagged := _snags.any(func(n): return Vector2((n[0] as Vector4).x, (n[0] as Vector4).z).distance_to(here) < 8.0 and int(n[1]) > Time.get_ticks_msec())
	var level := absf(MHSiteTerrain.height(to.x, to.y) - MHSiteTerrain.height(here.x, here.y)) < 2.5
	if _self_indoors() or (habitat != null and habitat.is_inside(dest)) or (here.distance_to(to) < 6.0 and not snagged and level and _rope_next.is_empty()):
		_path.clear()
		_path_goal = Vector3.INF
		_no_path = false
		return dest
	_replan -= get_physics_process_delta_time()
	var moved := _path_goal == Vector3.INF or Vector2(_path_goal.x, _path_goal.z).distance_to(to) > maxf(3.0, here.distance_to(to) * .2)
	if _replan <= 0.0 and (moved or _path.is_empty() or (_path_partial and _path.size() == 1 and here.distance_to(_path[0]) < 3.0)):
		_plan_path(dest)
	while _path.size() > 1 and here.distance_to(_path[0]) < 1.5: _path.remove_at(0)
	# The last leg goes to where dest is now, not where it was when planned.
	if _path.size() == 1 and not _path_partial and _rope_next.is_empty(): _path[0] = to
	# No way found: try straight (the safety net watches), but never at a goal
	# on another level: that's over an edge. He holds where he is instead.
	_edge_hold = _path.is_empty() and not level
	if _path.is_empty(): return dest if level else global_position
	for index in range(1, _path.size()): _ahead += _path[index - 1].distance_to(_path[index])
	if _path_partial: _ahead += _path[_path.size() - 1].distance_to(to)
	if _path.size() > 1 or _path_partial: _stop = .6
	return Vector3(_path[0].x, global_position.y, _path[0].y)

func _plan_path(dest: Vector3) -> void:
	_replan = 1.5
	_path_goal = dest
	var from := Vector2(global_position.x, global_position.z)
	var to := Vector2(dest.x, dest.z)
	var rocks: Array = []
	var field := get_tree().get_first_node_in_group("region_rocks")
	if field != null: rocks = field.rocks_in(Rect2(from, Vector2.ZERO).expand(to).grow(GAR_Y_ROUTE.MARGIN * 2.0))
	var now := Time.get_ticks_msec()
	_snags = _snags.filter(func(s): return int(s[1]) > now)
	for snag in _snags: rocks.append(snag[0])
	_path = GAR_Y_ROUTE.plan(from, to, _hull_blocks, rocks)
	_no_path = _path.is_empty()
	_path_partial = not _no_path and _path[_path.size() - 1].distance_to(to) > 1.0
	# Can't get all the way: stop a little back from wherever the way runs
	# out (it's often an edge), not on it.
	if _path_partial:
		var last := _path[_path.size() - 1]
		var before := _path[_path.size() - 2] if _path.size() > 1 else from
		var back := last + (before - last).normalized() * minf(2.5, before.distance_to(last))
		if absf(MHSiteTerrain.height(back.x, back.y) - MHSiteTerrain.height(last.x, last.y)) < 1.0: _path[_path.size() - 1] = back
	# An errand to another level: by one of your rope routes, if there is one.
	_rope_next = {}
	if (_no_path or _path_partial) and ((not task.is_empty() and (_ordered or task_data.get("rescue", false))) or (task.is_empty() and returning)):
		var ropes := get_tree().get_first_node_in_group("rope_routes")
		var ground := Vector3(to.x, MHSiteTerrain.height(to.x, to.y), to.y)
		var leg: Dictionary = ropes.route_between(global_position, ground) if ropes != null else {}
		if not leg.is_empty():
			_rope_next = leg
			var start: Vector3 = leg.start
			_path = GAR_Y_ROUTE.plan(from, Vector2(start.x, start.z), _hull_blocks, rocks)
			if _path.is_empty() and from.distance_to(Vector2(start.x, start.z)) < 6.0: _path = PackedVector2Array([Vector2(start.x, start.z)])
			_no_path = _path.is_empty()
			_path_partial = false

func _gap_to_you() -> float:
	return Vector2(target.global_position.x - global_position.x, target.global_position.z - global_position.z).length()

## The habitat's rooms, with room for his body, are walls to the planner.
func _hull_blocks(p: Vector2) -> bool:
	# The Collapse pit's rubble slope (docs/archive/design-notes/pit-prototype.md §5): loose, too
	# steep for his wheels, so he needs the rope (it's your way out, not his).
	var pit := get_tree().get_first_node_in_group("pit_site") if is_inside_tree() else null
	if pit != null and (pit.centre as Vector2).distance_to(p) < 40.0 and pit.zone_at(p) == "slope": return true
	if habitat == null: return false
	for offset in HULL_CLEAR:
		if not habitat._zone_at_point(p + offset).is_empty(): return true
	return false

## Checks the link every LINK_EVERY s. Coming back into it ends a return
## and hands over the reports he held.
## Spends from the reserve for a heavy job. Empty when it went ahead;
## otherwise why not (he keeps his rescue share).
func spend(job: String) -> String:
	var cost := float(COSTS.get(job, .1))
	if reserve - cost < RESCUE_SHARE - .001:
		_say("worried")
		return "GAR-Y won't: he's keeping enough to get you home (reserve %d%%). Sunlight tops it up, or his dock." % roundi(reserve * 100.0)
	reserve -= cost
	_show_reserve()
	return ""

func can_spend(job: String) -> bool:
	return reserve - float(COSTS.get(job, .1)) >= RESCUE_SHARE - .001

func _refill() -> void:
	var hour := MHGame.sol_hour
	var passed := wrapf(hour - _reserve_hour, 0.0, 24.6) if _reserve_hour >= 0.0 else 0.0
	_reserve_hour = hour
	if passed <= 0.0 or passed > 20.0 or reserve >= 1.0: return
	var rate := 0.0
	if docked: rate = 1.0 / DOCK_REFILL_HOURS
	elif not _self_indoors(): rate = MHGame.sunlight_fraction / SUN_REFILL_HOURS
	if rate <= 0.0: return
	reserve = minf(1.0, reserve + rate * passed)
	_show_reserve()

## Four small lights along his deck: how much reserve is left. The last one
## is the rescue share, lit amber.
func _build_bar() -> void:
	var host: Node3D = _visual if _visual != null else self
	for i in 4:
		var light := MeshInstance3D.new()
		light.name = "ReserveLight%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(.07, .025, .035)
		light.mesh = box
		var material := StandardMaterial3D.new()
		material.resource_name = "indicator"
		material.emission_enabled = true
		light.material_override = material
		host.add_child(light)
		light.position = Vector3(-.12 + i * .08, .5, .38)
		_bar.append(light)
	_show_reserve()

func _show_reserve() -> void:
	for i in _bar.size():
		var material := (_bar[i] as MeshInstance3D).material_override as StandardMaterial3D
		var lit := reserve > i * .25 + .02
		var colour := Color("#E0A040") if i == 0 else Color("#8CC3CB")
		material.albedo_color = colour.darkened(.2) if lit else Color("#2A2A2A")
		material.emission = colour if lit else Color.BLACK
		material.emission_energy_multiplier = 1.6 if lit else 0.0

func _update_link(delta: float) -> void:
	_link_timer -= delta
	if _link_timer > 0.0: return
	_link_timer = LINK_EVERY
	_refill()
	var was := linked
	if force_link != null: linked = bool(force_link)
	elif _self_indoors() or _player_indoors(): linked = true   # the habitat's own network
	else:
		var mast := global_position + Vector3.UP * MAST_HEIGHT
		var suit := target.global_position + Vector3.UP * SUIT_HEIGHT
		linked = line_of_sight(mast, suit)
		# In a cave the rock over you blocks the sky: only down the passage itself,
		# or from a relay at the opening a little way in (docs/archive/design-notes/pit-prototype.md §9).
		# Near a mouth or under a skylight the sky still counts; deeper, never.
		var cave := MHCaves.cave_at(suit)
		if not cave.is_empty() and (not linked or MHCaves.darkness(suit) > .3):
			linked = str(MHCaves.cave_at(mast).get("id", "")) == str(cave.id) and mast.distance_to(suit) < CAVE_LINK_M
		# Or a chain of your relay stakes back to open ground (item_field.gd), when he's outside.
		if not linked and not cave.is_empty() and MHCaves.cave_at(mast).is_empty():
			var field := get_tree().get_first_node_in_group("item_field")
			if field != null and bool(field.cave_linked(suit)): linked = true
		# Or through the relay on one of your rope anchors (rope_routes.gd).
		var ropes := get_tree().get_first_node_in_group("rope_routes") if not linked else null
		if ropes != null:
			for relay in ropes.relays():
				var reaches: bool = (relay as Vector3).distance_to(suit) < CAVE_LINK_M if not cave.is_empty() else ((relay as Vector3).distance_to(suit) < 120.0 and line_of_sight(relay, suit))
				if (relay as Vector3).distance_to(mast) < 120.0 and reaches and line_of_sight(mast, relay):
					linked = true
					break
	if linked and not _self_indoors(): _last_link = global_position
	if linked and not was:
		returning = false
		var held := _held.duplicate()
		_held.clear()
		if not held.is_empty(): _say("happy")
		for report in held: _toast(str(report[0]), str(report[1]), report[2] as Color)
		var known: Node = get_parent().get("known") if get_parent() != null else null
		if known != null:
			for id in _held_pins: known.tell(str(id), "you")
		_held_pins.clear()

## Whether the ground leaves a clear line between two points (site metres),
## sampled every 2 m. Caves and pit floors are below the ground's surface,
## so the rock over them breaks the line. Relay stakes will join here later.
static func line_of_sight(from: Vector3, to: Vector3) -> bool:
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	var steps := mini(ceili(flat / 2.0), 2000)
	for i in range(1, steps):
		var t := float(i) / steps
		var at := from.lerp(to, t)
		if MHSiteTerrain.height(at.x, at.z) > at.y + .05: return false
	return true

## Holds GAR-Y on the ground's surface where there's no collision to stand
## on (far from you), and lifts him back if he's sunk under it. True when held.
func _hold_on_surface() -> bool:
	if _self_indoors(): return false
	var p := global_position
	var ground := MHSiteTerrain.height(p.x, p.z)
	var far := Vector2(p.x - target.global_position.x, p.z - target.global_position.z).length() > SOLID_GROUND_M
	if not far and p.y > ground - UNDER_GROUND_M: return false
	if not MHCaves.cave_at(p).is_empty(): return false
	if far and p.y > ground + .5: return false   # still coming down onto it
	global_position.y = ground + .05
	return true

## The safety net (pit-prototype §1): out of your sight and no closer to
## where he's going for LOST_AFTER s, he's put back on ground near you and
## it's logged. Following should never need it; when it fires, that's a
## pathfinding bug to fix, not a feature.
func _check_lost(delta: float) -> void:
	if _self_indoors() or napping or _busy or staying or _waiting_for_you or not _trip.is_empty():
		_lost_timer = 0.0
		_lost_best = INF
		return
	var aim: Vector3 = task_goal if task_goal != Vector3.INF else (_last_link if returning else target.global_position)
	var gap := Vector2(aim.x - global_position.x, aim.z - global_position.z).length()
	# You've gone in: he waits by the hull unless he's been left far behind.
	var far_enough := 70.0 if (_player_indoors() and task_goal == Vector3.INF) else ACCOMPANY.y + 2.0
	if gap < far_enough:
		_lost_timer = 0.0
		_lost_best = INF
		return
	if gap < _lost_best - 1.0:
		_lost_best = gap
		_lost_timer = 0.0
		return
	_lost_timer += delta
	if _lost_timer < LOST_AFTER or _in_view(): return
	safety_net_uses += 1
	push_warning("GAR-Y safety net: no closer for %.0f s, %.0f m off (%s, path %s, at %s, aiming for %s, snags %d). Put back by the player." % [_lost_timer, gap, task if not task.is_empty() else "following", "none" if _no_path else str(_path.size()), global_position.snapped(Vector3.ONE * .1), aim.snapped(Vector3.ONE * .1), _snags.size()])
	if not task.is_empty(): _end_task(true)
	global_position = _spawn_point()
	velocity = Vector3.ZERO
	napping = false
	_path.clear()
	_path_goal = Vector3.INF
	_lost_timer = 0.0
	_lost_best = INF

## Whether you can see him: in the camera's view and not behind the ground.
func _in_view() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null: return false
	var at := global_position + Vector3.UP * .4
	if camera.global_position.distance_to(at) > 150.0 or not camera.is_position_in_frustum(at): return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, at)
	var skip: Array[RID] = [get_rid()]
	if target is CollisionObject3D: skip.append((target as CollisionObject3D).get_rid())
	query.exclude = skip
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _follow_point_here() -> Vector3:
	if task_goal != Vector3.INF:
		return _routed(task_goal, TASK_STOP)
	if returning:
		_stop = 1.0
		return _last_link
	if staying:
		_stop = .4
		return _stay_point if _stay_point != Vector3.INF else global_position
	if _escorting():
		# Close behind you; into an airlock chamber with you, and out the other side.
		_stop = 1.6
		_route.clear()
		return target.global_position + target.global_transform.basis.z * 1.2
	return _home_point() if _self_indoors() else _outdoor_point()

## Indoors: linger in a room pottering, then head somewhere else, sometimes
## to the room you're in.
func _home_point() -> Vector3:
	var delta := get_physics_process_delta_time()
	if _wants_out(): return target.global_position
	if _roam_goal == Vector3.INF or not habitat.is_inside(_roam_goal):
		_roam_goal = _pick_room_spot(true)
	var here := Vector2(global_position.x, global_position.z).distance_to(Vector2(_roam_goal.x, _roam_goal.z)) < 1.2
	if here:
		_linger -= delta
		if _linger <= 0.0:
			# Move on: a new room most of the time, or a new spot in this one.
			_roam_goal = _pick_room_spot(randf() < .6)
			_linger = randf_range(15.0, 40.0)
	return _routed(_roam_goal, .9)

## A spot in a habitat room: another room (a third of the time yours), or
## somewhere in the room it's in.
func _pick_room_spot(new_room: bool) -> Vector3:
	var rooms: Array = habitat.zones.filter(func(z): return habitat._is_habitat_zone(z) and str(z.get("kind", "")) != "airlock")
	if rooms.is_empty(): return global_position
	var mine: Dictionary = habitat._zone_at_point(Vector2(global_position.x, global_position.z))
	var room: Dictionary = mine
	if new_room:
		var yours: Dictionary = habitat._zone_at_point(Vector2(target.global_position.x, target.global_position.z)) if _player_indoors() else {}
		room = yours if not yours.is_empty() and str(yours.get("kind", "")) != "airlock" and randf() < .35 else rooms.pick_random()
	if room.is_empty(): room = rooms.pick_random()
	for attempt in 12:
		var cell: Vector2i = (room.cells as Array).pick_random()
		var spot := Vector3(cell.x * 3.0 + randf_range(-.9, .9), global_position.y, cell.y * 3.0 + randf_range(-.9, .9))
		if habitat.is_inside(spot): return spot
	return global_position

## Outdoors: with you (see _accompany_point), or waiting where he is (by the
## airlock) if you've gone inside without it.
func _outdoor_point() -> Vector3:
	_route.clear()
	_stop = 1.0
	if _wants_in():
		var door := _gary_airlock()
		if door != null: return door.global_position - _outward(door) * 2.0
	if _player_indoors(): return global_position
	if _storm():
		return target.global_position + target.global_transform.basis.x * 2.0   # frets close by in a storm
	return _accompany_point()

## Where he keeps to beside you (pit-prototype §1): sat still while he's
## 3-6 m off and not in front of you; otherwise a spot behind your shoulder
## on the side he's on.
func _accompany_point() -> Vector3:
	var you := target.global_position
	# "Behind" is from the way you're walking, not the way you're looking:
	# turning to look at him mustn't send him scurrying out of view.
	var moving := false
	var v = target.get("velocity")
	if v is Vector3:
		var flat := Vector3((v as Vector3).x, 0.0, (v as Vector3).z)
		if flat.length() > 1.0:
			moving = true
			_heading = flat.normalized()
	if _heading == Vector3.ZERO:
		_heading = -target.global_transform.basis.z
		_heading.y = 0.0
		_heading = _heading.normalized() if _heading.length() > .01 else Vector3.FORWARD
	var back := -_heading
	var right := Vector3(-back.z, 0.0, back.x)
	var off := global_position - you
	off.y = 0.0
	var gap := off.length()
	if absf(off.dot(right)) > 1.5: _side = signf(off.dot(right))
	var in_front := moving and gap > .01 and off.normalized().dot(-back) > .8
	if gap >= ACCOMPANY.x and gap <= ACCOMPANY.y and not in_front: return global_position
	if not moving and gap >= 1.5 and gap <= ACCOMPANY.y: return global_position   # you're standing: he stays put
	for side in [_side, -_side]:
		var spot: Vector3 = you + right * side * 3.2 + back * 2.4
		spot.y = global_position.y
		if habitat == null or not habitat.is_inside(spot):
			_side = side
			return spot
	return you

# ---------- routes through the habitat's doors ----------

## The next point on the way to dest: through doors it may open, room to room.
func _routed(dest: Vector3, final_stop: float) -> Vector3:
	if habitat == null or not _self_indoors() or not habitat.is_inside(dest):
		_route.clear()
		_stop = final_stop
		return dest
	if _route_dest.distance_to(dest) > .3 or _route.is_empty():
		_route_dest = dest
		_route = _plan_route(dest)
	while _route.size() > 1 and Vector2(global_position.x, global_position.z).distance_to(Vector2((_route[0] as Vector3).x, (_route[0] as Vector3).z)) < .45:
		_route.pop_front()
	_stop = final_stop if _route.size() <= 1 else .3
	return _route[0] if not _route.is_empty() else dest

## Room to room via interior and bay doors (breadth-first over the rooms).
func _plan_route(dest: Vector3) -> Array:
	var from: Dictionary = habitat._zone_at_point(Vector2(global_position.x, global_position.z))
	var to: Dictionary = habitat._zone_at_point(Vector2(dest.x, dest.z))
	if from.is_empty() or to.is_empty() or from == to: return [dest]
	var links := _door_links()
	var came := {habitat.zones.find(from): -1}
	var via := {}
	var queue: Array = [habitat.zones.find(from)]
	var goal: int = habitat.zones.find(to)
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at == goal: break
		for link in links:
			for pair in [[link.a, link.b, 1.0], [link.b, link.a, -1.0]]:
				if int(pair[0]) != at or came.has(int(pair[1])): continue
				came[int(pair[1])] = at
				via[int(pair[1])] = [link, float(pair[2])]
				queue.append(int(pair[1]))
	if not came.has(goal): return [dest]
	var points: Array = [dest]
	var step: int = goal
	while int(came[step]) != -1:
		var link: Dictionary = via[step][0]
		var dir: Vector3 = (link.dir as Vector3) * float(via[step][1])
		points.push_front(link.pos + dir * .95)
		points.push_front(link.pos - dir * .95)
		step = int(came[step])
	return points

## Every door GAR-Y may use, with the two rooms it joins.
func _door_links() -> Array:
	var links: Array = []
	for node in get_tree().get_nodes_in_group("airlock_door"):
		var door := node as AirlockDoor
		if door == null or not OWN_DOORS.has(door.door_label()): continue
		var at := door.global_position
		for axis in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
			var a: Dictionary = habitat._zone_at_point(Vector2(at.x - axis.x * 1.2, at.z - axis.z * 1.2))
			var b: Dictionary = habitat._zone_at_point(Vector2(at.x + axis.x * 1.2, at.z + axis.z * 1.2))
			if a.is_empty() or b.is_empty() or a == b: continue
			links.append({"a": habitat.zones.find(a), "b": habitat.zones.find(b), "pos": Vector3(at.x, global_position.y, at.z), "dir": axis, "door": door})
			break
	return links

## Opens the interior/bay and partition doors it's driving at, and closes the
## ones it opened once it's through (unless you're in the doorway).
func _manage_doors() -> void:
	if habitat == null or not _self_indoors(): return
	var heading := Vector3(velocity.x, 0, velocity.z)
	var ahead := heading.normalized() if heading.length() > .05 else -global_transform.basis.z
	for node in get_tree().get_nodes_in_group("airlock_door"):
		var door := node as AirlockDoor
		if door == null or not OWN_DOORS.has(door.door_label()) or door.is_open(): continue
		var to := door.global_position - global_position
		to.y = 0.0
		if to.length() < 2.0 and to.normalized().dot(ahead) > .3:
			door.request_open()
			if not _opened.has(door): _opened.append(door)
	for node in get_tree().get_nodes_in_group("partition_door"):
		var to: Vector3 = node.centre() - global_position
		to.y = 0.0
		if not bool(node.open) and to.length() < 1.5 and to.normalized().dot(ahead) > .3:
			node.interact(self)
			if not _opened.has(node): _opened.append(node)
	for door in _opened.duplicate():
		if not is_instance_valid(door):
			_opened.erase(door)
			continue
		var centre: Vector3 = door.centre() if door.has_method("centre") else (door as Node3D).global_position
		if centre.distance_to(global_position) > 2.6 and centre.distance_to(target.global_position) > 2.5:
			if door is AirlockDoor: (door as AirlockDoor).request_shut()
			elif bool(door.open): door.interact()
			_opened.erase(door)

func _spawn_point() -> Vector3:
	var point := target.global_position + target.global_transform.basis.z * 2.4
	if _player_indoors():
		# You're inside: it waits outside by the nearest outer airlock door.
		for node in get_tree().get_nodes_in_group("airlock_door"):
			var door := node as AirlockDoor
			if door == null or door.door_label() != "OUTER": continue
			for offset in [Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
				if not habitat.is_inside(door.global_position + offset):
					point = door.global_position + offset
					break
			break
	point.y = target.global_position.y + .15
	return point

func _try_step_over_threshold(flat_delta: Vector3) -> void:
	# Airlock and deck thresholds can read as walls to a character collider. A
	# short, capped lift lets the rover roll over them; floor snapping settles it.
	if not is_on_wall() or flat_delta.length_squared() < .04:
		return
	var raised := global_position + Vector3.UP * step_height
	if not test_move(Transform3D(global_transform.basis, raised), flat_delta.normalized() * .26):
		global_position = raised
		velocity.y = 0.0


# ---------- cycling the airlock ----------

func _autonomous() -> bool:
	return bool(MHGame.setting("gary_autonomy")) and not staying and task.is_empty() and not napping and not _busy

## Indoors, you've been out a while by day: it comes out to join you.
func _wants_out() -> bool:
	return _autonomous() and not _player_indoors() and _apart > APART_OUT and MHGame.sunlight_fraction >= .2 and not _storm() and _gary_airlock() != null

## Outdoors with you inside: it comes home at dusk, in a storm, or after a while.
func _wants_in() -> bool:
	return _autonomous() and _player_indoors() and (_apart > APART_IN or MHGame.sunlight_fraction < .2 or _storm())

## The nearest airlock's outer hatch (with its inner partner), or null.
func _gary_airlock() -> AirlockDoor:
	var best: AirlockDoor = null
	for node in get_tree().get_nodes_in_group("airlock_door"):
		var door := node as AirlockDoor
		if door == null or door.door_label() != "OUTER" or door._partners.is_empty(): continue
		if best == null or door.global_position.distance_to(global_position) < best.global_position.distance_to(global_position): best = door
	return best

## The outer hatch's outward direction (toward Mars).
func _outward(door: AirlockDoor) -> Vector3:
	var face := door.global_transform.basis.z
	face.y = 0.0
	face = face.normalized()
	return face if not habitat.is_inside(door.global_position + face * 1.5 + Vector3.UP) else -face

## A point d metres from a hatch on the side GAR-Y is on (side +1/-1 along its z).
func _hatch_point(door: AirlockDoor, side: float, d: float) -> Vector3:
	var face := door.global_transform.basis.z
	face.y = 0.0
	return door.global_position + face.normalized() * side * d

func _side_of(door: AirlockDoor, at: Vector3) -> float:
	return 1.0 if (door.global_transform.affine_inverse() * at).z > 0.0 else -1.0

## Plan the trip: inner hatch then outer, or back, one hatch at a time.
func _start_trip(going_in: bool) -> bool:
	var outer := _gary_airlock()
	if outer == null: return false
	var inner: AirlockDoor = outer._partners[0]
	if inner == null: return false
	var doors: Array = [outer, inner] if going_in else [inner, outer]
	_trip.clear()
	_trip_opened.clear()
	var at := global_position
	for i in doors.size():
		var door: AirlockDoor = doors[i]
		var from := _side_of(door, at)
		_trip.append({"do": "drive", "to": _hatch_point(door, from, 1.5), "door": door})
		_trip.append({"do": "open", "door": door})
		_trip.append({"do": "drive", "to": _hatch_point(door, -from, 1.45), "door": door})
		_trip.append({"do": "shut", "door": door, "wait": LOCK_CYCLE if i == 0 else .2})
		at = _hatch_point(door, -from, 1.45)
	_route.clear()
	_roam_goal = Vector3.INF
	_trip_clock = 0.0
	_trip_age = 0.0
	if not task.is_empty(): _task_age = 0.0
	_say("curious")
	return true

func _trip_target() -> Vector3:
	_stop = .2
	var step: Dictionary = _trip[0]
	if str(step.do) == "drive":
		var to: Vector3 = step.to
		to.y = global_position.y
		return to
	return global_position

## You're in the airlock, or standing at one of its hatches: GAR-Y waits.
func _airlock_busy(door: AirlockDoor) -> bool:
	for hatch in [door] + door._partners:
		if (hatch as Node3D).global_position.distance_to(target.global_position) < 2.2: return true
	var chamber: Dictionary = habitat._zone_at_point(Vector2(target.global_position.x, target.global_position.z))
	return str(chamber.get("kind", "")) == "airlock"

## Runs the trip's current step; true while it holds GAR-Y still.
func _trip_step(delta: float) -> bool:
	_trip_age += delta
	var step: Dictionary = _trip[0]
	# The door can be gone (the base rebuilt its doors mid-trip): a freed
	# door can't even be put in a typed variable, so check it first.
	var maybe: Variant = step.get("door")
	if maybe == null or not is_instance_valid(maybe) or _trip_age > TRIP_LIMIT:
		_end_trip(true)
		return false
	var door: AirlockDoor = maybe
	match str(step.do):
		"drive":
			var to: Vector3 = step.to
			if Vector2(global_position.x - to.x, global_position.z - to.z).length() < .35:
				_trip.pop_front()
			return false
		"open":
			velocity = Vector3.ZERO
			_face(door.global_position)
			if door.is_open():
				_trip_clock = 0.0
				_trip.pop_front()
				return true
			# Only an empty airlock, with nobody waiting on its hatches.
			# The interlock seals the other hatch first (you may have left it open).
			var free := bool(step.get("free", false))   # letting itself out: even with you by a hatch
			if _trip_clock == 0.0 and (free or (not _airlock_busy(door) and door.idle())):
				door.toggle()
				if not _trip_opened.has(door): _trip_opened.append(door)
				_trip_clock = .01
			return true
		"shut":
			velocity = Vector3.ZERO
			if not step.has("asked"):
				step["asked"] = true
				door.request_shut()
				_trip_opened.erase(door)
				_trip_clock = 0.0
			if door.is_closed():
				_trip_clock += delta
				if _trip_clock >= float(step.wait):
					_trip_clock = 0.0
					_trip.pop_front()
					if _trip.is_empty(): _end_trip(false)
			return true
	_trip.pop_front()
	return false

func _end_trip(cut_short: bool) -> void:
	_trip.clear()
	_trip_clock = 0.0
	_apart = 0.0
	if cut_short:
		for door in _trip_opened:
			if is_instance_valid(door): (door as AirlockDoor).request_shut()
	_trip_opened.clear()

## Shut in an airlock chamber with you gone on (24 Nov playtest: the hatch
## swung shut behind you and it sat there): after a moment it opens the
## hatch on your side and comes through.
func _let_self_out() -> bool:
	var outer := AirlockDoor.chamber_at(global_position, get_tree())
	if outer == null or staying or outer._partners.is_empty() or AirlockDoor.chamber_at(target.global_position, get_tree()) == outer:
		_penned = 0.0
		return false
	_penned += get_physics_process_delta_time()
	if _penned < 2.5: return false
	_penned = 0.0
	var inner: AirlockDoor = outer._partners[0]
	var door: AirlockDoor = inner if _player_indoors() else outer
	if door == null or door.is_open(): return false
	var side := _side_of(door, global_position)
	_trip.clear()
	_trip_opened.clear()
	_trip.append({"do": "drive", "to": _hatch_point(door, side, 1.0), "door": door})
	_trip.append({"do": "open", "door": door, "free": true})
	_trip.append({"do": "drive", "to": _hatch_point(door, -side, 1.6), "door": door})
	_trip.append({"do": "shut", "door": door, "wait": .2})
	_route.clear()
	_trip_clock = 0.0
	_trip_age = 0.0
	return true

## Is GAR-Y partway through cycling the airlock? (tests, and its status)
func in_airlock_trip() -> bool:
	return not _trip.is_empty()
