extends Node3D

## The Depot (docs/silent-outposts.md §14 beat 4): the robot cargo yard you
## land beside, dark since sol -707. Stand-in shapes (real-look models come
## after the hand-play): its landing pad, an equipment shelter with the
## working display and the breaker cabinet, a solar string about 50 m out
## with its cable, two junction boxes and the cracked connector, a dead
## beacon mast, yard lamps that light once it runs, and three cargo pallets.
## Phase 3 (§16): the pallets are the LAST drop, landed after the outposts went
## quiet, so no robot ever unpacked them; its spent descent stage lies off the
## pad. Each has a reason, on the manifest (the Depot's screen): Walker 1's
## spares (ordered when relay K4 first faulted), food set down ahead for the
## first crew, and the crew field kit with the corer's neutron counter. The
## yard's shelf rack and lamp posts are scannable (data/scannables.json).
## The power logic is data/machines/depot_power.json (scripts/machine.gd);
## the opening's flow is scripts/outposts_opening.gd.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const PALLET := preload("res://scripts/cargo_pallet.gd")
const PIECE := preload("res://scripts/machine_piece.gd")
const ARRAY_OUT := 50.0

var opening: Node      # scripts/outposts_opening.gd
var world: Node
var machine: MHMachine
var pieces: Dictionary = {}    # pid -> piece
var pallets: Dictionary = {}   # id -> cargo_pallet
var _lamps: Array = []         # yard lights
var _beacon_lamp: MeshInstance3D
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
	name = "Depot"
	_build_yard()
	_build_power()
	_build_cargo(opened)
	machine.changed.connect(_refresh)
	_refresh()

## A point `local` metres from the Depot's middle (its yaw applied), on the ground.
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
const PAD_YAW := PI              # its beacon to the yard's north-west, clear of the shelter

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
	_set_lens(model.find_child("PadGuideLenses_lamp_white", true, false) as MeshInstance3D, false)
	_set_lens(_beacon_lamp, false)

## A lens on the pad model, lit or dark.
static func _set_lens(lens: MeshInstance3D, lit: bool) -> void:
	if lens == null: return
	var m := lens.material_override as StandardMaterial3D
	if m == null:
		var source := lens.get_active_material(0) as StandardMaterial3D
		if source == null: return
		m = source.duplicate() as StandardMaterial3D
		lens.material_override = m
	m.emission_enabled = lit
	m.emission = Color("#ffba58")
	m.emission_energy_multiplier = 1.65 if lit else 0.0

# ---------- its power: display, cabinet, breakers, the string and its cable ----------

func _piece(pid: String, kind: String, local: Vector3, yaw_extra := 0.0) -> Node3D:
	var piece: Node3D = PIECE.new()
	piece.setup(world, machine, pid, kind)
	_put(piece, local, yaw_extra)
	pieces[pid] = piece
	return piece

func _build_power() -> void:
	# The display and the cabinet stand against the shelter's front, facing
	# out across the pad (a piece's face is its -Z).
	var display := _piece("display", "display", Vector3(10.6, 0, 1.9), PI)
	display.on_screen = func(p: Node) -> void: opening.open_depot_screen(p)
	var cabinet := _piece("cabinet", "cabinet", Vector3(13.0, 0, 1.9), PI)
	for bid in ["main", "brk2"]:
		var breaker: Node3D = PIECE.new()
		breaker.setup(world, machine, bid, "breaker")
		cabinet.add_child(breaker)
		breaker.position = Vector3(-.2 if bid == "main" else .2, .95, -.12)
		breaker.cabinet = cabinet
		pieces[bid] = breaker
	# The string, 50 m out past the shelter, and its cable in.
	var array := _piece("array", "array", Vector3(12, 0, -ARRAY_OUT), PI)
	var j1 := _piece("j1", "junction", Vector3(12.5, 0, -ARRAY_OUT + 3.0))
	var conn := _piece("conn", "connector", Vector3(12.8, 0, -24.0))
	var j2 := _piece("j2", "junction", Vector3(12.5, 0, -3.5))
	var ground_fn := func(x: float, z: float) -> float: return _ground_at(x, z)
	var holder := Node3D.new()
	holder.name = "Cables"
	add_child(holder)
	# On past j2 to the cabinet's foot (2 Dec playtest: it stopped short in the dust).
	var route := [array.global_position, j1.global_position, conn.global_position, j2.global_position, ground(Vector3(12.6, .1, -1.6)), ground(Vector3(13.0, .1, 1.58))]
	for i in route.size() - 1: MHStandIn.cable(holder, route[i], route[i + 1], ground_fn)

# ---------- the cargo ----------

const CARGO := [
	{"id": "spares", "label": "Last drop · pallet 1", "at": Vector3(-3.0, 0, 3.0)},
	{"id": "rations", "label": "Last drop · pallet 2", "at": Vector3(-1.0, 0, 4.4)},
	{"id": "kit", "label": "Last drop · pallet 3", "at": Vector3(1.4, 0, 3.6)},
]
const DESCENT_STAGE_AT := Vector3(-24.0, 0, 14.0)   # off the pad, where it flew clear and came down
const RACK_AT := Vector3(8.4, 0, 3.2)               # by the shelter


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
	_set_lens(_beacon_lamp, false)   # its own module's faulted: a job for later
