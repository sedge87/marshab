class_name MHStandIn
extends RefCounted

const MHPalette := preload("res://scripts/mh_palette.gd")

## Stand-in shapes in the house palette (scripts/mh_palette.gd ROLES), for
## outposts and machines until their real-look models are made (the user's
## rule: stand-ins first, real-look models after the hand-play).

static var _mats: Dictionary = {}

## The house material for a role ("shell", "frame", "graphite", "orange"...).
static func mat(role: String) -> StandardMaterial3D:
	if _mats.has(role): return _mats[role]
	var spec: Array = MHPalette.ROLES.get(role, MHPalette.ROLES.frame)
	var m := StandardMaterial3D.new()
	m.resource_name = "standin_" + role
	m.albedo_color = spec[0]
	if role == "orange": m.albedo_color = MHPalette.accent_colour()
	m.metallic = float(spec[1])
	m.roughness = float(spec[2])
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[role] = m
	return m

## A glowing lamp or screen material (not shared: each lamp sets its own colour).
static func glow(colour: Color, energy := 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy
	return m

static func box(parent: Node, size: Vector3, at: Vector3, role := "frame", rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat(role)
	mi.position = at
	mi.rotation = rot
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mi)
	return mi

static func cylinder(parent: Node, radius: float, height: float, at: Vector3, role := "frame", rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 16
	mi.mesh = c
	mi.material_override = mat(role)
	mi.position = at
	mi.rotation = rot
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mi)
	return mi

## A small lamp: a sphere you recolour with set_lamp.
static func lamp(parent: Node, at: Vector3, radius := .06) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	mi.mesh = s
	mi.position = at
	parent.add_child(mi)
	set_lamp(mi, "off")
	return mi

const LAMP_COLOURS := {"off": Color(.12, .13, .14), "green": Color(.35, .95, .5), "red": Color(1.0, .3, .22), "amber": Color(1.0, .7, .25)}

static func set_lamp(mi: MeshInstance3D, colour: String) -> void:
	if mi == null: return
	var c: Color = LAMP_COLOURS.get(colour, LAMP_COLOURS.off)
	if colour == "off":
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		mi.material_override = m
	else: mi.material_override = glow(c, 2.4)

## A box collision on a body.
static func collider(body: CollisionObject3D, size: Vector3, at := Vector3.ZERO) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	shape.position = at
	body.add_child(shape)
	return shape

## A cable lying on the ground between two world points, sagging a little
## into the dust, as a chain of thin cylinders.
static func cable(parent: Node3D, from: Vector3, to: Vector3, ground: Callable, role := "rubber") -> Node3D:
	var holder := Node3D.new()
	holder.name = "Cable"
	parent.add_child(holder)
	var span := Vector2(to.x - from.x, to.z - from.z).length()
	var n := maxi(2, ceili(span / 2.0))
	var prev := from
	for i in range(1, n + 1):
		var t := float(i) / float(n)
		var p := from.lerp(to, t)
		p.y = float(ground.call(p.x, p.z)) + .05
		var mid := (prev + p) * .5
		var length := prev.distance_to(p)
		if length > .01:
			var seg := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = .025
			c.bottom_radius = .025
			c.height = length
			c.radial_segments = 6
			seg.mesh = c
			seg.material_override = mat(role)
			holder.add_child(seg)
			seg.global_position = mid
			var dir := (p - prev).normalized()
			if absf(dir.dot(Vector3.UP)) < .999: seg.global_basis = Basis(Quaternion(Vector3.UP, dir))
		prev = p
	return holder
