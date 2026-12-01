extends Node3D

## The Depot (docs/silent-outposts.md §14 beat 4): the robot cargo yard you
## land beside, dark since sol -707. Stand-in shapes (real-look models come
## after the hand-play): its landing pad, an equipment shelter with the
## working display and the breaker cabinet, a solar string about 50 m out
## with its cable, two junction boxes and the cracked connector, a dead
## beacon mast, yard lamps that light once it runs, and three cargo pallets
## (spares with the good relay, the ration stack, and one to strip).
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
	return Vector3(p.x, MHSiteTerrain.height(p.x, p.z) + local.y, p.z)

func _put(node: Node3D, local: Vector3, yaw := 0.0) -> Node3D:
	add_child(node)
	node.global_position = ground(local)
	node.rotation.y = yaw
	return node

func _ground_at(x: float, z: float) -> float:
	return MHSiteTerrain.height(x, z)

# ---------- the yard ----------

func _build_yard() -> void:
	# The landing pad: a flat printed disc the cargo landers came down on.
	var pad := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 7.0
	disc.bottom_radius = 7.2
	disc.height = .3
	disc.radial_segments = 32
	pad.mesh = disc
	pad.material_override = MHStandIn.mat("frame")
	_put(pad, Vector3(0, .05, 0))
	# The equipment shelter.
	var shelter := StaticBody3D.new()
	shelter.name = "Shelter"
	_put(shelter, Vector3(12, 0, 0))
	MHStandIn.box(shelter, Vector3(4.0, 2.8, 3.0), Vector3(0, 1.4, 0), "shell")
	MHStandIn.box(shelter, Vector3(4.3, .15, 3.3), Vector3(0, 2.85, 0), "frame")
	MHStandIn.collider(shelter, Vector3(4.0, 2.8, 3.0), Vector3(0, 1.4, 0))
	# The beacon mast: dead, its lamp dark.
	var mast := StaticBody3D.new()
	mast.name = "Beacon"
	_put(mast, Vector3(-10, 0, -5))
	MHStandIn.cylinder(mast, .12, 9.0, Vector3(0, 4.5, 0), "frame")
	MHStandIn.box(mast, Vector3(.6, .6, .6), Vector3(0, 9.2, 0), "graphite")
	_beacon_lamp = MHStandIn.lamp(mast, Vector3(0, 9.6, 0), .12)
	MHStandIn.collider(mast, Vector3(.4, 9.0, .4), Vector3(0, 4.5, 0))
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
	var route := [array.global_position, j1.global_position, conn.global_position, j2.global_position, ground(Vector3(12, .2, -1.6))]
	for i in route.size() - 1: MHStandIn.cable(holder, route[i], route[i + 1], ground_fn)

# ---------- the cargo ----------

const CARGO := [
	{"id": "spares", "label": "Depot cargo 1", "at": Vector3(-3.0, 0, 3.0)},
	{"id": "rations", "label": "Depot cargo 2", "at": Vector3(-1.0, 0, 4.4)},
	{"id": "parts", "label": "Depot cargo 3", "at": Vector3(1.4, 0, 3.6)},
]

func _build_cargo(opened: Array) -> void:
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
	MHStandIn.set_lamp(_beacon_lamp, "off")   # its own module's faulted: a job for later
