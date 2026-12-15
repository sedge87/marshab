extends Node3D
const LanderModel := preload("res://scripts/lander_model.gd")
const MHPalette := preload("res://scripts/mh_palette.gd")

## The crew lander: where every game begins. It stands on level ground near the
## build area, hatch facing the site, always in the same spot for a site (so
## saves line up). You start in its cabin, a small round room with seats, a
## console and supplies, open to the airlock (the model's inner door is cut
## out): a safe, warm place. E on the lander opens the outer hatch, which
## swings down to become the ramp. It's not part of the habitat.
## Model: assets/vehicles/landers_v2 (26 Oct), 8.6 m tall, hatch facing -Z.
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const SCENE := "res://assets/vehicles/landers_v2/Crew_Lander.glb"
const FLOOR_HEIGHT := 2.44       # airlock floor above the ground
const DECK := FLOOR_HEIGHT + .06 # the cabin's deck plate (over the model's floor)
const CEILING := 5.67            # the cabin's ceiling, level with the airlock's
const CABIN_RADIUS := 2.32
const FRONT_WALL := -.87         # the cabin's front face, where the inner door was
const PAD_OFFSETS := [Vector2(3.03, 2.95), Vector2(-3.03, 2.95), Vector2(3.03, -2.95), Vector2(-3.03, -2.95)]
const CABIN := AABB(Vector3(-2.35, 2.3, -2.6), Vector3(4.7, 3.5, 4.95))  # cabin and airlock, local space
## The cabin's fittings: catalogue item, lander-local spot, the direction it
## faces. Four landing seats (crew couches bolted to the deck, harnessed for
## touchdown) round a console at the back, a shelter locker and water either
## side of it, supplies against the front wall beside the airlock.
const FURNITURE := [
	["mission_planning_console", Vector3(0, 0, 1.55), Vector2(0, -1)],
	# One seat: you came down alone (opening review, 8 Nov). Index 1, as
	# scripts/lander_cabin_life.gd looks for Cabin_landing_seat_1.
	["landing_seat", Vector3(0, 0, .5), Vector2(0, 1)],
	["storm_shelter_locker", Vector3(-1.5, 0, 1.3), Vector2(.8, -1)],
	["potable_water_dispenser", Vector3(1.55, 0, 1.3), Vector2(-.8, -1)],
	["supply_crate_small", Vector3(-1.55, 0, -.52), Vector2(.3, 1)],   # the rations
	# The right wall holds the lifepod bench (scripts/lifepod_bench.gd).
]
## Catalogue models face -Z; turn by this to face `direction`.
const MODEL_FRONT := PI
const RAMP_OPEN_DEGREES := -132.0
const RAMP_TIP_Z := -5.45        # the open ramp's far edge, in the lander's frame
## The model's inner airlock door (model space), cut out so the airlock opens
## straight into the cabin.
const INNER_DOOR := AABB(Vector3(-1.12, 2.52, -1.25), Vector3(2.24, 3.03, .45))

var rig: Node3D       # the model
var cabin_lights: Array = []     # the cabin's lamps (scripts/lander_cabin_life.gd dims them)
var cabin_glow: StandardMaterial3D
var _ramp: Node3D     # its hinged hatch ramp
var _open := false
## The hatch's seal (docs/archive/design-notes/systems-and-items.md §14 step 2): closing swings the
## ramp shut, the latches clamp, then the cabin repressurises from its tank.
## Only then is the cabin's air yours again (and the suit refills here).
## "open", "closing", "latching", "pressurising" or "sealed".
var seal_state := "sealed"
var _seal_run := 0               # a new open or close cancels the steps in flight
var _seal_lamp: StandardMaterial3D
var _seal_light: OmniLight3D
const SEAL_COLOURS := {"open": Color("#FF4A3A"), "working": Color("#FFB23A"), "sealed": Color("#5CFF8A")}
const LATCH_SECONDS := 1.2
const PRESSURE_SECONDS := 3.0
signal vented                    # the hatch opened: the cabin is open to Mars
signal sealed                    # the hatch is shut, latched and the cabin repressurised

func _ready() -> void:
	add_to_group("landmark")
	set_meta("landmark_label", "LANDER")
	var parts := LanderModel.build(self, SCENE, "CrewRampPivot", Vector2(1.9, 3.23), _cut_out)
	if parts.is_empty(): return
	rig = parts.model
	_ramp = parts.pivot
	_build_cabin()
	call_deferred("_furnish")   # the builder makes the furniture (it's in the tree by then)
	# A warm, dim airlock light: the cosy contrast with Mars outside.
	var light := OmniLight3D.new()
	light.position = Vector3(0, FLOOR_HEIGHT + 2.3, -1.8)
	light.light_color = Color("#FFD9A8")
	light.light_energy = 0.45
	light.light_specular = .1   # no hot spot on the shut hatch
	light.omni_range = 2.6
	light.shadow_enabled = false
	add_child(light)
	# A floodlight over the hatch, down onto the ramp.
	var door_light := SpotLight3D.new()
	door_light.position = Vector3(0, FLOOR_HEIGHT + 3.3, -3.1)
	door_light.rotation_degrees = Vector3(-62, 0, 0)
	door_light.light_color = Color("#FFE7C2")
	door_light.light_energy = 0.9
	door_light.spot_range = 7.0
	door_light.spot_angle = 38.0
	add_child(door_light)

## The cabin's deck plate and ceiling (the model's cabin is a bare shell
## 5 m tall with tank tops through the floor), and its lights.
## What's cut from the model (model space, 5 cm above lander space): the inner
## door, and the model's floor fittings that stand up through the cabin's deck.
static func _cut_out(centre: Vector3) -> bool:
	if INNER_DOOR.has_point(centre): return true
	var on_floor := centre.y > 2.47 and centre.y < 3.05 and centre.z > FRONT_WALL + .05
	return on_floor and Vector2(centre.x, centre.z).length() < CABIN_RADIUS - .15

func _build_cabin() -> void:
	var deck_body := StaticBody3D.new()
	deck_body.name = "CabinDeck"
	deck_body.collision_layer = 1
	deck_body.set_meta("interaction_target", self)
	add_child(deck_body)
	for part in [["frame_deck", DECK - .04, .08], ["shell_ceiling", CEILING + .05, .1]]:
		var disc := CylinderMesh.new()
		# The ceiling sits just inside the hull: level with it, the hull's
		# inside flickered through its rim in dark patches.
		var r := CABIN_RADIUS + (.02 if part[0] == "frame_deck" else -.03)
		disc.top_radius = r; disc.bottom_radius = r
		disc.height = part[2]; disc.radial_segments = 40
		var source := StandardMaterial3D.new()
		source.resource_name = part[0]
		disc.material = MHPalette.material(source)
		var mesh := MeshInstance3D.new()
		mesh.mesh = disc
		mesh.position.y = part[1]
		add_child(mesh)
		var shape := CylinderShape3D.new()
		shape.radius = CABIN_RADIUS; shape.height = part[2]
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position.y = part[1]
		deck_body.add_child(collision)
	# The model is open to the outside in slots either side of its recessed
	# hatch (between the airlock walls and the hull): the cabin's front wall,
	# and solid fillers in the slots (one between the airlock wall and the
	# hatch frame post, one behind it flush with the hull), close it.
	for side in [-1.0, 1.0]:
		var outer := sqrt(CABIN_RADIUS * CABIN_RADIUS - FRONT_WALL * FRONT_WALL) + .05
		_wall(deck_body, Vector3(side * 1.08, DECK, FRONT_WALL - .04), Vector3(side * outer, CEILING, FRONT_WALL + .04))
		_wall(deck_body, Vector3(side * 1.0, 2.3, -2.62), Vector3(side * 1.34, 5.8, FRONT_WALL))
		_wall(deck_body, Vector3(side * 1.34, 2.3, -1.62), Vector3(side * 1.8, 5.8, FRONT_WALL))
	# Over the doorway: hides the trimmed edges of the old door's frame.
	_wall(deck_body, Vector3(-1.08, 5.4, FRONT_WALL + .03), Vector3(1.08, CEILING, FRONT_WALL + .09))
	# The door seal: jambs either side of the shut door,
	# at the hatch frame's plane, so it shuts with no light round its edges
	# (the hull opening is wider than the door). Clear of the door's swing.
	for side in [-1.0, 1.0]:
		_wall(deck_body, Vector3(side * .95, 2.28, -2.95), Vector3(side * 1.37, 5.76, -2.54))
	# The door's slab is narrower (±0.845 m) than its top and bottom rails
	# (±0.95 m): side rails on the door itself fill the slots (they swing with it).
	for side in [-1.0, 1.0]:
		var rail := _box(Vector3(side * .84, 2.45, -2.83), Vector3(side * .955, 5.62, -2.7))
		rail.transform = _ramp.global_transform.affine_inverse() * global_transform * rail.transform
		_ramp.add_child(rail)
	for rails in [[5.5, 5.62, -2.7], [2.22, 2.34, -2.73]]:
		var top_rail := _box(Vector3(-.955, rails[0], -2.83), Vector3(.955, rails[1], rails[2]))
		top_rail.transform = _ramp.global_transform.affine_inverse() * global_transform * top_rail.transform
		_ramp.add_child(top_rail)
	# A header over the door, inside it and clear of its swing.
	_wall(deck_body, Vector3(-1.37, 5.58, -2.66), Vector3(1.37, 5.76, -2.12))
	_wall(deck_body, Vector3(-1.37, 5.64, -2.95), Vector3(1.37, 5.8, -2.66))
	# The sill: the airlock floor stops short of the shut door, over a slot to the ground.
	_wall(deck_body, Vector3(-.96, 2.26, -2.51), Vector3(.96, FLOOR_HEIGHT + .02, -2.38))
	# Under the hinge line, where the door never swings.
	_wall(deck_body, Vector3(-.96, 2.0, -2.7), Vector3(.96, 2.315, -2.38))
	# The airlock's ceiling over the doorway, where the model's trimmed edges showed dark.
	_wall(deck_body, Vector3(-1.34, CEILING - .01, -2.62), Vector3(1.34, CEILING + .05, FRONT_WALL))
	# A soffit over the airlock just inside the shut door: the hull's lip there showed its dark inside.
	_wall(deck_body, Vector3(-1.0, 5.28, -2.258), Vector3(1.0, CEILING, FRONT_WALL))
	_build_seal_lamp()
	_build_porthole()
	# A round ceiling lamp, a downlight under it and a soft fill.
	var lamp := MeshInstance3D.new()
	var lamp_disc := CylinderMesh.new()
	lamp_disc.top_radius = .38; lamp_disc.bottom_radius = .42; lamp_disc.height = .05
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("#FFF1DC")
	glow.emission_enabled = true
	glow.emission = Color("#FFE2BA")
	glow.emission_energy_multiplier = .9
	lamp_disc.material = glow
	lamp.mesh = lamp_disc
	lamp.position = Vector3(0, CEILING - .025, .3)
	add_child(lamp)
	var down := SpotLight3D.new()
	down.position = Vector3(0, CEILING - .1, .3)
	down.rotation.x = -PI * .5
	down.light_color = Color("#FFE4C0")
	down.light_energy = 2.2
	down.light_specular = .3
	down.spot_range = 4.5
	down.spot_angle = 68.0
	down.spot_attenuation = .9
	add_child(down)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, CEILING - .6, .3)
	fill.light_color = Color("#FFD9A8")
	fill.light_energy = .5
	fill.light_specular = 0.0
	fill.omni_range = 3.4
	add_child(fill)
	for light in [down, fill]: light.set_meta("full_energy", light.light_energy)
	cabin_lights = [down, fill]
	cabin_glow = glow

## 16 Nov playtest: a small sealed porthole in the cabin wall, beside the
## landing seat, within reach of a strapped-in look (scripts/wake_up.gd).
## "The size of a dinner plate" (Castle, d4_sunset). The hull model has no
## opening, so the glass shows a small camera's view from just outside it,
## looking the same way: it only renders while it's on screen.
const PORTHOLE_AT := Vector3(-2.24, 1.4, .4)   # lander space, above the deck
const PORTHOLE_RADIUS := .2
var _porthole_view: SubViewport

func _build_porthole() -> void:
	var at := PORTHOLE_AT + Vector3(0, DECK, 0)
	var outward := Vector3(at.x, 0, at.z).normalized()
	var holder := Node3D.new()
	holder.name = "Porthole"
	add_child(holder)
	holder.position = at
	holder.basis = Basis.looking_at(-outward, Vector3.UP)   # its -Z points into the cabin
	# The frame: a ring in the house shell's trim, and a darker gasket.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = PORTHOLE_RADIUS
	torus.outer_radius = PORTHOLE_RADIUS + .07
	torus.rings = 24
	torus.ring_segments = 8
	var trim := StandardMaterial3D.new()
	trim.resource_name = "frame_trim"
	torus.material = MHPalette.material(trim)
	ring.mesh = torus
	ring.rotation.x = PI * .5
	holder.add_child(ring)
	# The glass: the view outside, a little blue-grey, on a disc.
	_porthole_view = SubViewport.new()
	_porthole_view.size = Vector2i(256, 256)
	_porthole_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	holder.add_child(_porthole_view)
	var eye := Camera3D.new()
	eye.fov = 70.0
	eye.near = .05
	_porthole_view.add_child(eye)
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (PORTHOLE_RADIUS + .01) * 2.0
	glass.mesh = quad
	glass.rotation.y = PI   # its face towards the cabin (the holder's -Z)
	glass.position = Vector3(0, 0, -.01)
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nuniform sampler2D view : source_color, filter_linear;\nvoid fragment() {\n\tif (distance(UV, vec2(.5)) > .5) discard;\n\tvec3 c = texture(view, vec2(1.0 - UV.x, UV.y)).rgb;\n\tALBEDO = c * vec3(.94, .96, 1.0) + vec3(.02);\n}\n"
	var look := ShaderMaterial.new()
	look.shader = shader
	look.set_shader_parameter("view", _porthole_view.get_texture())
	glass.material_override = look
	holder.add_child(glass)
	# Just outside the hull, looking out the same way.
	_place_porthole_eye.call_deferred(eye, at + outward * 1.4, outward)

func _place_porthole_eye(eye: Camera3D, local_at: Vector3, outward: Vector3) -> void:
	if not is_inside_tree(): return
	eye.global_position = to_global(local_at)
	var out_world := global_basis * outward
	eye.look_at(eye.global_position + out_world + Vector3(0, -.12, 0), Vector3.UP)   # a touch down: ground and horizon
	_porthole_view.world_3d = get_viewport().world_3d

## A box mesh between two corners (lander space), in the house shell, not yet added.
func _box(corner_a: Vector3, corner_b: Vector3) -> MeshInstance3D:
	var lo := corner_a.min(corner_b)
	var size := corner_a.max(corner_b) - lo
	var box := BoxMesh.new()
	box.size = size
	var source := StandardMaterial3D.new()
	source.resource_name = "shell_wall"
	box.material = MHPalette.material(source)
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = lo + size * .5
	return mesh

## A solid wall block between two corners (lander space), in the house shell.
func _wall(body: StaticBody3D, corner_a: Vector3, corner_b: Vector3) -> void:
	var lo := corner_a.min(corner_b)
	var size := corner_a.max(corner_b) - lo
	var box := BoxMesh.new()
	box.size = size
	var source := StandardMaterial3D.new()
	source.resource_name = "shell_wall"
	box.material = MHPalette.material(source)
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = lo + size * .5
	add_child(mesh)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = mesh.position
	body.add_child(collision)

## The seal lamp inside by the hatch: red open, amber working, green sealed.
func _build_seal_lamp() -> void:
	var lamp := MeshInstance3D.new()
	lamp.name = "HatchSealLamp"
	var box := BoxMesh.new()
	box.size = Vector3(.025, .07, .07)
	_seal_lamp = StandardMaterial3D.new()
	_seal_lamp.emission_enabled = true
	_seal_lamp.emission_energy_multiplier = 2.5
	box.material = _seal_lamp
	lamp.mesh = box
	lamp.position = Vector3(.99, DECK + 1.55, -1.95)
	add_child(lamp)
	_seal_light = OmniLight3D.new()
	_seal_light.position = lamp.position + Vector3(-.08, 0, 0)
	_seal_light.light_energy = .3
	_seal_light.light_specular = 0.0
	_seal_light.omni_range = .5
	_seal_light.shadow_enabled = false
	add_child(_seal_light)
	_show_seal()

func _show_seal() -> void:
	if _seal_lamp == null: return
	var colour: Color = SEAL_COLOURS.get(seal_state, SEAL_COLOURS.working)
	_seal_lamp.albedo_color = colour.darkened(.3)
	_seal_lamp.emission = colour
	_seal_light.light_color = colour

func _furnish() -> void:
	var builder := get_tree().get_first_node_in_group("habitat_builder")
	if builder == null: return
	for index in FURNITURE.size():
		var item: Array = FURNITURE[index]
		var facing: Vector2 = item[2]
		var at: Vector3 = item[1] + Vector3(0, DECK, 0)
		var holder: Node3D = builder.free_interior_visual(str(item[0]), at, atan2(facing.x, facing.y) + MODEL_FRONT)
		holder.name = "Cabin_%s_%d" % [item[0], index]
		# Its own id, so a rigged item's switches don't share a habitat item's.
		holder.set_meta("interior_placement_id", "lander_cabin_%d" % index)
		for body in holder.find_children("*", "StaticBody3D", true, false):
			(body as StaticBody3D).collision_layer = 1 if present else 0
		add_child(holder)

## 16 Nov: the first time the hatch opens in a new game, the cabin vents
## first (a hiss, amber light, dust lifting off the deck), then the ramp
## swings down onto daylight (scripts/first_step.gd whites the view out).
const VENT_SECONDS := 3.0
var first_open_vent := false      # set for a new story game (scripts/mars_world.gd)
var _venting := false

func _vent_then_open() -> void:
	_venting = true
	_set_seal("working")
	MHAudio.sfx("suit_fill", 0.0, .0)
	MHAudio.sfx("suit_beep", -8.0)
	var dust := CPUParticles3D.new()
	dust.name = "VentDust"
	dust.amount = 90
	dust.lifetime = 2.4
	dust.one_shot = true
	dust.explosiveness = .2
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(.8, .1, .8)
	dust.direction = Vector3(0, 1, -1)
	dust.spread = 50.0
	dust.initial_velocity_min = .3
	dust.initial_velocity_max = 1.2
	dust.gravity = Vector3(0, -.4, -.6)
	dust.scale_amount_min = .02
	dust.scale_amount_max = .06
	var mote := SphereMesh.new()
	mote.radius = .5
	mote.height = 1.0
	mote.radial_segments = 4
	mote.rings = 2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(.78, .55, .38, .55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote.material = m
	dust.mesh = mote
	dust.position = Vector3(0, DECK + .3, -1.4)
	add_child(dust)
	dust.emitting = true
	await get_tree().create_timer(VENT_SECONDS).timeout
	_venting = false
	set_hatch(true, true)
	get_tree().create_timer(4.0).timeout.connect(dust.queue_free)

func interaction_prompt() -> Dictionary:
	if _venting: return {"label": "Pathfinder · venting the cabin…"}
	var label := "Pathfinder · sealing…" if seal_state in ["closing", "latching", "pressurising"] else "Pathfinder"
	var refusal := _night_refusal()
	if not _open and not refusal.is_empty(): return {"label": "Pathfinder", "primary": refusal, "info": "About"}
	return {"label": label, "primary": "Close hatch" if _open else "Open hatch", "info": "About"}

func interact(_actor: Node = null) -> bool:
	# The opening days: the day ends when you sleep (scripts/opening_days.gd).
	var refusal := _night_refusal()
	if not _open and not refusal.is_empty():
		MHNotices.post("info", "Not yet", refusal, "", 1)
		return true
	if not _open:
		var days := get_tree().get_first_node_in_group("opening_days")
		var caution: String = str(days.night_caution()) if days != null and days.has_method("night_caution") else ""
		if not caution.is_empty(): MHNotices.post("info", "Night", caution, "", 1)
	if _venting: return true
	if not _open and first_open_vent:
		first_open_vent = false
		_vent_then_open()
		return true
	set_hatch(not _open, true)
	return true

func _night_refusal() -> String:
	var days := get_tree().get_first_node_in_group("opening_days")
	return str(days.hatch_refusal()) if days != null else ""

func interact_info(_actor: Node = null) -> bool:
	var entry := EquipmentCatalog.get_entry("crew_lander")
	get_tree().call_group("explore_hud", "show_equipment_note", "Pathfinder", str(entry.get("system_note", entry.get("description", ""))))
	return true

## A level, buildable spot about 20 m from the site centre, and a yaw that
## turns the hatch towards the centre. Deterministic for each site.
static func find_spot() -> Dictionary:
	var best := {}
	var best_score := INF
	for radius: float in [18.0, 22.0, 26.0, 14.0]:
		for step in range(24):
			var angle := TAU * step / 24.0
			var centre: Vector2 = Vector2(cos(angle), sin(angle)) * float(radius)
			var to_site: Vector2 = -centre.normalized()
			var yaw := atan2(-to_site.x, -to_site.y)
			var basis := Basis(Vector3.UP, yaw)
			var heights: Array = [MHSiteTerrain.height(centre.x, centre.y)]
			var buildable := MHSiteTerrain.is_buildable(centre)
			for pad in PAD_OFFSETS:
				var world := basis * Vector3(pad.x, 0, pad.y)
				var at: Vector2 = centre + Vector2(world.x, world.z)
				heights.append(MHSiteTerrain.height(at.x, at.y))
				buildable = buildable and MHSiteTerrain.is_buildable(at)
			# The ground in front of the ramp must be walkable too.
			var front := basis * Vector3(0, 0, -5.6)
			buildable = buildable and MHSiteTerrain.is_buildable(centre + Vector2(front.x, front.z))
			if not buildable: continue
			var score: float = heights.max() - heights.min() + radius * .01
			if score < best_score:
				best_score = score
				best = {"position": Vector3(centre.x, heights.max(), centre.y), "yaw": yaw}
		if best_score < .35: break
	if best.is_empty(): best = {"position": Vector3(14, MHSiteTerrain.height(14, 18), 18), "yaw": 0.0}
	return best

func place_on_site() -> void:
	var spot := find_spot()
	global_position = spot.position
	rotation.y = float(spot.yaw)

## Stand on a chosen point: legs on the ground, hatch turned towards the site
## centre (where most bases are built).
## `face` (site metres), when given, is what the hatch turns towards instead.
func place_at(point: Vector2, face := Vector2.INF) -> void:
	var to_site := -point if is_inf(face.x) else face - point
	var yaw := atan2(-to_site.x, -to_site.y) if to_site.length() > 3.0 else 0.0
	var basis := Basis(Vector3.UP, yaw)
	var top := MHSiteTerrain.height(point.x, point.y)
	for pad in PAD_OFFSETS:
		var world := basis * Vector3(pad.x, 0, pad.y)
		top = maxf(top, MHSiteTerrain.height(point.x + world.x, point.y + world.z))
	global_position = Vector3(point.x, top, point.y)
	rotation.y = yaw

## Saved games put it back exactly where it landed.
func place_exact(at: Vector3, yaw: float) -> void:
	global_position = at
	rotation.y = yaw

## Where a new game starts: standing in the cabin, facing the hatch through
## the airlock.
func cabin_start() -> Dictionary:
	return {"position": to_global(Vector3(0.0, DECK + .3, -.3)), "yaw": rotation.y}

## A spot on the ground beside the ramp (for the rover).
func beside_ramp() -> Vector3:
	var at := to_global(Vector3(3.6, 0, -6.4))
	return Vector3(at.x, MHSiteTerrain.height(at.x, at.z) + .2, at.z)

## A spot on the ground just out from the foot of the ramp, facing the
## hatch (where GAR-Y waits while you come round inside).
func ramp_foot(out := 1.6) -> Vector3:
	var at := to_global(Vector3(.6, 0, RAMP_TIP_Z - out))
	return Vector3(at.x, MHSiteTerrain.height(at.x, at.z) + .02, at.z)

var present := true

## Missions before the crew land: the lander isn't on Mars yet.
func set_present(on: bool) -> void:
	present = on
	visible = on
	for body in find_children("*", "StaticBody3D", true, false):
		(body as StaticBody3D).collision_layer = 1 if on else 0
	if on: add_to_group("landmark")
	elif is_in_group("landmark"): remove_from_group("landmark")

func cabin_contains(point: Vector3) -> bool:
	return present and CABIN.grow(.1).has_point(to_local(point))

## Within this distance of the lander nothing can be built (metres, ground plane).
func keeps_clear(point: Vector2, margin := 0.0) -> bool:
	if not present: return false
	var local := to_local(Vector3(point.x, global_position.y, point.y))
	return absf(local.x) < 4.0 + margin and local.z > -6.6 - margin and local.z < 4.0 + margin

## Descent engines on or off (the Mission 4 touchdown cutscene): four plumes
## under the hull, made the same way as the cargo lander's.
var _plume: Node3D

func set_burn(on: bool) -> void:
	if _plume == null: _plume = LanderModel.plume(self, [Vector2(1.2, 1.2), Vector2(-1.2, 1.2), Vector2(1.2, -1.2), Vector2(-1.2, -1.2)], .55)
	LanderModel.set_burn(_plume, on)

func hatch_open() -> bool:
	return _open

## Is the cabin shut and repressurised (its air breathable, the suit refilling)?
func sealed_cabin() -> bool:
	return seal_state == "sealed"

## Open (or close) the hatch. Opening vents the cabin at once; an animated
## close swings shut, latches and repressurises before it's sealed, and a
## close that isn't animated (a loaded game) seals at once.
func set_hatch(open: bool, animate := false) -> void:
	if _ramp == null or _open == open: return
	_open = open
	_seal_run += 1
	LanderModel.swing(_ramp, open, RAMP_OPEN_DEGREES, 2.6 if animate else 0.0)
	if animate: MHAudio.sfx("mode_build", -6.0)
	if open:
		_set_seal("open")
		vented.emit()
	elif not animate:
		_set_seal("sealed")
		sealed.emit()
	else:
		_set_seal("closing")
		_seal_steps(_seal_run)

func _seal_steps(run: int) -> void:
	await get_tree().create_timer(2.6).timeout
	if run != _seal_run: return
	_set_seal("latching")
	MHAudio.sfx("suit_clamp", -4.0)
	await get_tree().create_timer(LATCH_SECONDS).timeout
	if run != _seal_run: return
	_set_seal("pressurising")
	MHAudio.sfx("suit_fill", -6.0)
	await get_tree().create_timer(PRESSURE_SECONDS).timeout
	if run != _seal_run: return
	_set_seal("sealed")
	MHAudio.sfx("all_clear", -10.0)
	sealed.emit()

func _set_seal(state: String) -> void:
	seal_state = state
	_show_seal()
