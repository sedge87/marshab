extends Node3D

## The landing pad (docs/silent-outposts.md §17, 2 Dec): the robots' pad you
## land beside, dark since sol -707. The Depot's shelter, screen and cabinet
## are gone (2 Dec playtest): the machine you fix is the pad itself. A
## radioisotope generator (like the rovers' MMRTG) sits off the apron and feeds
## the pad's batteries and its beacon; its cable's connector backed out of the
## socket, the batteries ran flat and locked out. Reseat it, jump them from the
## service post at the beacon mast's foot, light the beacon, and Walker 1,
## frozen out on the plain without its beacon fix, comes in.
## Also here: apron floodlights that come up once it runs, and the last drop's
## three pallets (phase 3, §16) with its spent descent stage off the pad. The
## shelf rack and the flood posts are scannable (data/scannables.json).
## The power logic is data/machines/pad_power.json (scripts/machine.gd);
## the opening's flow is scripts/outposts_opening.gd.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const PALLET := preload("res://scripts/cargo_pallet.gd")
const PIECE := preload("res://scripts/machine_piece.gd")
const GENERATOR_OUT := 15.0   # the generator, out past the mast from the pad

var opening: Node      # scripts/outposts_opening.gd
var world: Node
var machine: MHMachine
var pieces: Dictionary = {}    # pid -> piece
var pallets: Dictionary = {}   # id -> cargo_pallet
var _lamps: Array = []         # yard lights
var _beacon_lamp: MeshInstance3D
var _guide_lamps: MeshInstance3D
var _beacon_light: OmniLight3D
var mast_foot := Vector3.ZERO   # local: the beacon mast's foot (from the model's lens)
var _clock := 0.0
var _pad_top := -INF            # the landing pad's surface height

## One pallet's "drop" (scripts/cargo_pallet.gd asks its drop for the world,
## what's inside, and tells it when it opens).
class PalletDrop extends Node:
	var world: Node
	var depot: Node
	var id := ""
	func inside_of() -> Node: return depot.inside_of(id)
	func pallet_opened() -> void: depot.pallet_opened(id)

func setup(target_opening: Node, target_machine: MHMachine, opened: Array) -> void:
	opening = target_opening
	world = opening.world
	machine = target_machine
	name = "PadYard"
	_build_yard()
	_build_power()
	_build_cargo(opened)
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
	# The generator, out past the mast on its own gravel, behind a ring of low posts.
	var gen_at := mast_foot + out * GENERATOR_OUT
	var generator := _piece("generator", "generator", gen_at, _yaw_to(gen_at, post_at))
	var conn_at := gen_at + (post_at - gen_at).normalized() * 1.1
	var conn := _piece("conn", "connector", conn_at, _yaw_to(conn_at, gen_at) + PI * .5)
	for k in 8:
		var a := k * TAU / 8.0 + PI / 8.0
		var stake := Node3D.new()
		_put(stake, gen_at + Vector3(cos(a), 0, sin(a)) * 3.2)
		MHStandIn.cylinder(stake, .04, .8, Vector3(0, .4, 0), "orange")
	var ground_fn := func(x: float, z: float) -> float: return _ground_at(x, z)
	var holder := Node3D.new()
	holder.name = "Cables"
	add_child(holder)
	# From the generator's connector in along the ground to the post's foot.
	var route := [conn.global_position, ground(conn_at.lerp(post_at, .5) + Vector3(0, .1, 0)), ground(post_at + out * .3 + Vector3(0, .1, 0))]
	for i in route.size() - 1: MHStandIn.cable(holder, route[i], route[i + 1], ground_fn)
	generator.set_meta("warm", true)

# ---------- the cargo ----------

const CARGO := [
	{"id": "spares", "label": "Last drop · pallet 1", "at": Vector3(-3.0, 0, 3.0)},
	{"id": "rations", "label": "Last drop · pallet 2", "at": Vector3(-1.0, 0, 4.4)},
	{"id": "kit", "label": "Last drop · pallet 3", "at": Vector3(1.4, 0, 3.6)},
]
const DESCENT_STAGE_AT := Vector3(-24.0, 0, 14.0)   # off the pad, where it flew clear and came down
const RACK_AT := Vector3(8.4, 0, 3.2)               # beside the pallets


func _build_cargo(opened: Array) -> void:
	_build_descent_stage()
	_build_rack()
	for i in _lamps.size():   # the yard lamp posts: simple frames to scan
		var post: Node3D = (_lamps[i][0] as Node).get_parent()
		post.add_to_group("scannable")
		post.set_meta("scan_id", "yard_lamp")
		post.set_meta("scan_name", "Yard lamp post")
	for spec in CARGO:
		var drop := PalletDrop.new()
		drop.world = world
		drop.depot = self
		drop.id = spec.id
		drop.name = "Drop_" + str(spec.id)
		add_child(drop)
		var pallet: Node3D = PALLET.new()
		_put(pallet, spec.at, randf_range(-.3, .3))
		pallet.setup(drop, opened.has(spec.id), str(spec.label))
		pallets[spec.id] = pallet

## The last drop's spent descent stage (a stand-in until its model): a squat
## ring frame on four legs, four engine bells under it, empty tanks, scorched
## ground round it. It came down a little off the pad and leans on a crushed leg.
func _build_descent_stage() -> void:
	var stage := DescentStage.new()
	stage.name = "DescentStage"
	_put(stage, DESCENT_STAGE_AT, .6)
	stage.rotation.z = deg_to_rad(4.0)
	var scorch := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 5.5
	disc.bottom_radius = 5.5
	disc.height = .02
	scorch.mesh = disc
	var soot := StandardMaterial3D.new()
	soot.albedo_color = Color(.12, .08, .06, .55)
	soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soot.roughness = 1.0
	scorch.material_override = soot
	scorch.position = Vector3(0, .03, 0)
	stage.add_child(scorch)
	MHStandIn.cylinder(stage, 1.7, .55, Vector3(0, 1.35, 0), "frame")       # the deck ring
	MHStandIn.box(stage, Vector3(2.6, .12, 2.6), Vector3(0, 1.66, 0), "dark_alloy")   # the cargo deck, empty
	for k in 2:   # the tanks, spent
		MHStandIn.cylinder(stage, .55, 1.1, Vector3(-.75 + 1.5 * k, .85, .9), "white_painted")
	for k in 4:
		var a := k * TAU / 4.0 + PI / 4.0
		var out := Vector3(cos(a), 0, sin(a))
		MHStandIn.cylinder(stage, .26, .5, out * .7 + Vector3(0, .8, 0), "graphite")   # engine bells
		var leg := Node3D.new()
		stage.add_child(leg)
		leg.position = out * 1.6 + Vector3(0, 1.2, 0)
		leg.rotation = Vector3(0, -a, deg_to_rad(28.0) * (1.0 if k != 2 else .4))   # one leg crushed
		MHStandIn.cylinder(leg, .06, 1.5, Vector3(.35, -.6, 0), "frame")
		MHStandIn.cylinder(stage, .28, .06, out * 2.35 + Vector3(0, .03, 0), "frame")   # foot pads
	MHStandIn.collider(stage, Vector3(3.6, 1.9, 3.6), Vector3(0, .95, 0))

class DescentStage extends StaticBody3D:
	func _ready() -> void:
		set_meta("interaction_target", self)
	func interaction_prompt() -> Dictionary:
		return {"label": "Spent descent stage · the last drop's · tanks empty, a leg crushed"}
	func interact(_actor: Node = null) -> bool:
		return false

## The yard's shelf rack (stand-in): a low steel rack, robot-printed, waist
## high so its top can be looked down on (the Scan lens needs every side).
func _build_rack() -> void:
	var rack := StaticBody3D.new()
	rack.name = "ShelfRack"
	_put(rack, RACK_AT, PI * .5)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			MHStandIn.box(rack, Vector3(.06, .9, .06), Vector3(sx * .7, .45, sz * .3), "frame")
	for y in [.12, .5, .88]:
		MHStandIn.box(rack, Vector3(1.46, .04, .66), Vector3(0, y, 0), "dark_alloy")
	MHStandIn.collider(rack, Vector3(1.5, .9, .7), Vector3(0, .45, 0))
	rack.add_to_group("scannable")
	rack.set_meta("scan_id", "depot_rack")
	rack.set_meta("scan_name", "Shelf rack")

## What lies in an open pallet that you can take (the ration stack), or null.
func inside_of(id: String) -> Node:
	if id == "rations": return opening.ration_stack()
	return null

func pallet_opened(id: String) -> void:
	opening.pallet_opened(id)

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
