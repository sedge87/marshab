extends Node3D

## The landing pad (docs/archive/design-notes/silent-outposts.md §17, 2 Dec; §18, 3 Dec): the
## robots' pad you land beside, dark since sol -707, and the only thing here.
## The machine you fix is the pad itself: its beacon mast's squat base holds
## its batteries and a small sealed power unit. The power unit's cable joint
## on the side of that base backed out, the batteries ran flat and locked
## out. Reseat it, jump them from the service post at the mast's foot, light
## the beacon, and Walker 1, frozen out on the plain without its beacon fix,
## comes in. Also here: the four corner lamp posts that come up once it runs
## (scannable, data/scannables.json). The generator, the shelf rack, the last
## drop's pallets and its descent stage are gone (3 Dec): the stores ride in
## the hab now (scripts/hab_crate.gd).
## The power logic is data/machines/pad_power.json (scripts/machine.gd);
## the opening's flow is scripts/outposts_opening.gd.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const PIECE := preload("res://scripts/machine_piece.gd")

var opening: Node      # scripts/outposts_opening.gd
var world: Node
var machine: MHMachine
var pieces: Dictionary = {}    # pid -> piece
var _lamps: Array = []         # yard lights
var _beacon_lamp: MeshInstance3D
var _guide_lamps: MeshInstance3D
var _beacon_light: OmniLight3D
var mast_foot := Vector3.ZERO   # local: the beacon mast's foot (from the model's lens)
var _clock := 0.0
var _pad_top := -INF            # the landing pad's surface height

func setup(target_opening: Node, target_machine: MHMachine) -> void:
	opening = target_opening
	world = opening.world
	machine = target_machine
	name = "PadYard"
	_build_yard()
	_build_power()
	machine.changed.connect(_refresh)
	_refresh()

## A point `local` metres from the pad's middle (its yaw applied), on the ground.
func ground(local: Vector3) -> Vector3:
	var p := global_transform * Vector3(local.x, 0, local.z)
	var h := MHSiteTerrain.height(p.x, p.z)
	if Vector2(local.x, local.z).length() < PAD_RADIUS and _pad_top > -INF: h = maxf(h, _pad_top)   # on the pad
	return Vector3(p.x, h + local.y, p.z)

func _put(node: Node3D, local: Vector3, yaw := 0.0) -> Node3D:
	add_child(node)
	node.global_position = ground(local)
	node.rotation.y = yaw
	return node

func _ground_at(x: float, z: float) -> float:
	return MHSiteTerrain.height(x, z)

# ---------- the yard ----------

func _build_yard() -> void:
	# The landing pad and its beacon (assets/models/chunk2/landing_pad_and_beacon.glb):
	# built and whole, just powered down, as the robots left it. Its printed
	# berm takes up the ground's slope, so the pad sits level and never floats.
	_build_pad()
	# Yard lamps: dark until it runs.
	for at in [Vector3(-9, 0, 9), Vector3(9, 0, 9), Vector3(-9, 0, -9), Vector3(9, 0, -9)]:
		var post := Node3D.new()
		_put(post, at)
		MHStandIn.cylinder(post, .06, 4.0, Vector3(0, 2.0, 0), "frame")
		var head := MHStandIn.lamp(post, Vector3(0, 4.05, 0), .14)
		var light := OmniLight3D.new()
		light.light_color = Color("#FFE2B8")
		light.light_energy = 1.8
		light.omni_range = 16.0
		light.position = Vector3(0, 3.8, 0)
		light.visible = false
		post.add_child(light)
		_lamps.append([head, light])
		post.add_to_group("scannable")   # simple frames to scan
		post.set_meta("scan_id", "yard_lamp")
		post.set_meta("scan_name", "Yard lamp post")

const PAD_MODEL := "res://assets/models/chunk2/landing_pad_and_beacon.glb"
const PAD_RADIUS := 9.0          # the model's pad, flat to flat about 18 m
const PAD_YAW := PI              # its beacon to the yard's north-west

func _build_pad() -> void:
	# Level it: the berm's top a little above the ground's middle height, so
	# the high side's edge just meets the dust and the low side shows berm.
	var lo := INF
	var hi := -INF
	var sum := 0.0
	var n := 0
	for r in [0.0, 3.0, 6.0, PAD_RADIUS]:
		for a in 16:
			var p: Vector3 = global_transform * (Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 16.0) * r)
			var h := MHSiteTerrain.height(p.x, p.z)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			sum += h
			n += 1
	var level := lerpf(sum / n, hi, .5)
	_pad_top = level + .3
	var site := Node3D.new()
	site.name = "LandingPad"
	add_child(site)
	site.global_position = Vector3(global_position.x, level, global_position.z)
	site.rotation.y = rotation.y + PAD_YAW
	# The berm: printed regolith under the pad, down into the ground.
	var berm := MeshInstance3D.new()
	var drum := CylinderMesh.new()
	drum.top_radius = PAD_RADIUS + .25
	drum.bottom_radius = PAD_RADIUS + 1.2
	drum.height = level - lo + .6
	drum.radial_segments = 40
	berm.mesh = drum
	berm.material_override = MHStandIn.mat("ground_rock")
	site.add_child(berm)
	berm.position.y = -drum.height * .5 + .02
	var body := StaticBody3D.new()
	body.name = "PadBody"
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = PAD_RADIUS + .25
	cyl.height = drum.height + .3
	shape.shape = cyl
	shape.position.y = -drum.height * .5 + .17
	body.add_child(shape)
	site.add_child(body)
	var model := (load(PAD_MODEL) as PackedScene).instantiate() as Node3D
	site.add_child(model)
	# As the robots left it: pad built, mast upright on its repaired lead, every lamp out.
	var kit := model.find_child("SurveyKit", true, false) as Node3D
	if kit != null: kit.visible = false
	var mast := model.find_child("BeaconTilt", true, false) as Node3D
	if mast != null: mast.rotation.x = 0.0
	for broken in ["BrokenLead", "BrokenMastTail"]:
		var b := model.find_child(broken, true, false) as Node3D
		if b != null: b.visible = false
	var lead := model.find_child("RepairedLead", true, false) as Node3D
	if lead != null:
		lead.visible = true
		lead.scale = Vector3.ONE
	_beacon_lamp = model.find_child("BeaconLens_lamp_amber", true, false) as MeshInstance3D
	_guide_lamps = model.find_child("PadGuideLenses_lamp_white", true, false) as MeshInstance3D
	_set_lens(_guide_lamps, false)
	_set_lens(_beacon_lamp, false)
	# The mast's foot, from where its lens is (the model puts it just off the berm).
	if _beacon_lamp != null:
		var lens := _beacon_lamp.global_transform * _beacon_lamp.get_aabb().get_center()
		mast_foot = to_local(lens)
		mast_foot.y = 0.0
	else: mast_foot = Vector3(-10.4, 0, -4.6)
	_beacon_light = OmniLight3D.new()
	_beacon_light.light_color = Color("#ffba58")
	_beacon_light.omni_range = 22.0
	_beacon_light.light_energy = 0.0
	_beacon_light.visible = false
	add_child(_beacon_light)
	_beacon_light.position = to_local(_beacon_lamp.global_transform * _beacon_lamp.get_aabb().get_center()) if _beacon_lamp != null else mast_foot + Vector3(0, 1.8, 0)

## A lens on the pad model, lit or dark.
static func _set_lens(lens: MeshInstance3D, lit: bool, energy := 1.65) -> void:
	if lens == null: return
	var m := lens.material_override as StandardMaterial3D
	if m == null:
		var source := lens.get_active_material(0) as StandardMaterial3D
		if source == null: return
		m = source.duplicate() as StandardMaterial3D
		lens.material_override = m
	m.emission_enabled = lit
	m.emission = Color("#ffba58")
	m.emission_energy_multiplier = energy if lit else 0.0

# ---------- its power: the service post, the generator and its cable ----------

func _piece(pid: String, kind: String, local: Vector3, yaw_extra := 0.0) -> Node3D:
	var piece: Node3D = PIECE.new()
	piece.setup(world, machine, pid, kind)
	_put(piece, local, yaw_extra)
	pieces[pid] = piece
	return piece

## Facing `toward` (local): a piece's face is its -Z.
static func _yaw_to(from: Vector3, toward: Vector3) -> float:
	var d := from - toward
	return atan2(d.x, d.z)

func _build_power() -> void:
	var out := Vector3(mast_foot.x, 0, mast_foot.z).normalized()
	if out.length() < .5: out = Vector3.BACK
	var side := out.cross(Vector3.UP).normalized()
	# The service post: at the mast's foot, its screen facing in across the pad.
	var post_at := mast_foot + side * 1.4
	var display := _piece("display", "display", post_at, _yaw_to(post_at, Vector3.ZERO))
	display.on_screen = func(p: Node) -> void: opening.open_pad_screen(p)
	# The power unit's cable joint, on the outer side of the mast's base.
	var conn_at := mast_foot + out * .9
	var conn := _piece("conn", "connector", conn_at, _yaw_to(conn_at, mast_foot) + PI * .5)
	var ground_fn := func(x: float, z: float) -> float: return _ground_at(x, z)
	var holder := Node3D.new()
	holder.name = "Cables"
	add_child(holder)
	# From the joint round the mast's foot to the post.
	var route := [conn.global_position, ground(mast_foot + out * .7 + side * .9 + Vector3(0, .1, 0)), ground(post_at + out * .3 + Vector3(0, .1, 0))]
	for i in route.size() - 1: MHStandIn.cable(holder, route[i], route[i + 1], ground_fn)

# ---------- running ----------

func _refresh() -> void:
	var on := machine.running
	for pair in _lamps:
		MHStandIn.set_lamp(pair[0], "amber" if on else "off")
		(pair[1] as OmniLight3D).visible = on
	_set_lens(_guide_lamps, on)
	_beacon_light.visible = on
	if not on: _set_lens(_beacon_lamp, false)
	set_process(on)

## The beacon's slow amber pulse, once it's lit.
func _process(delta: float) -> void:
	_clock += delta
	var pulse := pow(maxf(0.0, sin(_clock * TAU / 2.4)), 6.0)
	_set_lens(_beacon_lamp, true, .3 + 3.2 * pulse)
	_beacon_light.light_energy = 2.6 * pulse
