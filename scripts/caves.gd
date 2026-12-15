class_name MHCaves
extends Node3D

## Caves and the lava tube on a region site (docs/archive/design-notes/terrain-overhaul.md §3).
## Each cave in region.json "caves" is a centreline with a floor height
## (made by tools/generate_region.py, which also cut the ramp pit, the
## skylights and the notches in front of the mouths). A heightmap can't
## overhang and Terrain3D's holes don't work with Godot's default physics,
## so here each cave is built as its own mesh: the tunnel (floor, walls and
## roof, roughened, open under its skylights), a rock portal round its mouth,
## and the ground over it. Terrain3D's ground is sunk under the whole cave
## and a copy of it, read from Terrain3D before the sinking and drawn with
## its own textures, is laid back over the top, so the seam can't show.
## Everything has collision. Region metres in the file; site metres here.
##
## The ground is sunk under the whole cave however deep it lies, the deep
## included (150 m down). It has to be: Terrain3D's ground is one sheet, so
## a passage that left the sunk strip would have to pass through it.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const FLOOR_POINTS := 16      # across a cross-section's floor
const ARCH_POINTS := 28       # round its walls and roof
const SINK := 7.0             # Terrain3D's ground goes this far under a cave's floor (under its deepest pits too)
const LID_GAP := .9           # the ground over a cave stays this far over its roof
const MARGIN := 3.5           # ground sunk this far past a cave's walls (more than a vertex past
                              # the alcoves, so the ground's slope back up never shows through)

static var _caves: Array = []

## Modelled tubes over the generated ones (docs/archive/pit-art-handoff, 29 Nov), the
## Pit prototype's only: each GLB is placed at its cave's first point with no
## rotation (made from the same points, so floors match to the centimetre).
## "lining": only the look; the generated tunnel keeps the collision (GAR-Y's
## scout reach, which only he drives). "shell": the model's own collision
## replaces the tunnel's, its landmark slabs are made solid, its open far end
## is capped, and the vein is laid onto its wall. `slack`: how far past the
## generated walls and roof the model reaches (cave_at counts it as inside).
## "rubble": false leaves out the generated breakdown rocks (the scout reach's
## are as tall as its roof, and GAR-Y drives through them). MH_CAVE_ART=0
## builds the old generated tunnels instead.
const ART := {
	"pit_tube": {"scene": "res://assets/models/caves/pit_tube_scout_reach.glb", "mode": "lining", "slack": .5, "rubble": false},
	"skylight_tube": {"scene": "res://assets/models/caves/skylight_lava_tube.glb", "mode": "shell", "slack": 2.6},
}

static func art_for(cave: Dictionary) -> Dictionary:
	if OS.get_environment("MH_CAVE_ART") == "0": return {}
	var art: Dictionary = ART.get(str(cave.get("id", "")), {})
	return art if not art.is_empty() and ResourceLoader.exists(str(art.scene)) else {}
## Gates that have opened (ids from region.json's caves[].gates): a rockfall
## plug a marsquake has shaken loose, a mouth a storm has dug out. The story
## sets this (and calls open_gate on the built caves); a gate not listed here
## is built shut.
static var open_gates: Array = []
static var _key := ""

## The caves of this site, in site metres: each {id, name, kind, points
## (x, floor, z), half (half width at each point), height (at each point),
## skylights [{centre, radius, mound (centre), mound_radius, mound_height}],
## piles (breakdown along the floor: {mound, mound_radius, mound_height}),
## finds, bounds, length, noise}. Empty off region sites.
static func caves() -> Array:
	var zone := MHSiteTerrain.region_zone()
	if zone.is_empty(): return []
	var key := str(MHSiteTerrain.RegionTerrain.meta().get("id", "")) + str(zone.centre)
	if key == _key: return _caves
	_key = key
	_caves = []
	var origin := Vector3(float(zone.centre[0]), float(zone.height), float(zone.centre[1]))
	for data in MHSiteTerrain.RegionTerrain.meta().get("caves", []):
		var noise := FastNoiseLite.new()
		noise.seed = int(data.get("seed", 1))
		noise.frequency = .09
		var points := PackedVector3Array()
		for p in data.points: points.append(Vector3(float(p[0]), float(p[2]), float(p[1])) - origin)
		var half := PackedFloat32Array()
		var heights := PackedFloat32Array()
		var lava := str(data.kind) == "lava_tube"
		# A cave may give its own size at each point (the deep: narrow on the
		# pitches and the lower level, wide in the heart's chamber).
		var profile: Array = data.get("profile", [])
		var widest := float(data.half_width)
		for k in points.size():
			var ease_in := smoothstep(0.0, 6.0, float(k))   # the mouth keeps its size, for the portal
			var wide := float(profile[k][0]) if k < profile.size() else float(data.half_width)
			var tall := float(profile[k][1]) if k < profile.size() else float(data.height)
			# Wider chambers and narrows along the way, the roof rising and falling.
			half.append(wide * (1.0 + (.3 if lava else .35) * noise.get_noise_1d(k * 2.2) * ease_in))
			heights.append(tall * (1.0 + .2 * noise.get_noise_1d(k * 2.2 + 500.0) * ease_in))
			widest = maxf(widest, wide)
		var bounds := Rect2(Vector2(points[0].x, points[0].z), Vector2.ZERO)
		for p in points: bounds = bounds.expand(Vector2(p.x, p.z))
		var deep: Dictionary = data.get("deep", {})
		var cave := {"id": str(data.id), "name": str(data.name), "kind": str(data.kind), "points": points,
			"half": half, "height": heights, "finds": data.get("finds", []), "noise": noise,
			# The deep (docs/archive/design-notes/terrain-design.md): the point where the passage goes on past the upper tube, the
			# rope pitches (point indices of each top and foot) and the point at the heart. Empty for other caves.
			"deep_from": int(deep.get("from", points.size())), "pitches": deep.get("pitches", []), "heart_point": int(deep.get("heart", {}).get("point", -1)),
			"bounds": bounds.grow(widest * 1.4 + MARGIN + 4.0),
			"length": (points.size() - 1) * Vector2(points[1].x - points[0].x, points[1].z - points[0].z).length() if points.size() > 1 else 0.0,
			"skylights": [], "piles": [], "walls": [], "tint": data.get("tint", []), "places": data.get("places", []), "hazards": data.get("hazards", [])}
		# The maze (docs/archive/design-notes/terrain-design.md §12): walls of rock that split the passage into lanes, and
		# the chokes that close some of them, each a line of points with a thickness.
		for wall in data.get("walls", []):
			var line := PackedVector2Array()
			for p in wall.points: line.append(Vector2(float(p[0]) - origin.x, float(p[1]) - origin.z))
			cave.walls.append({"points": line, "thick": float(wall.get("thick", 4.5)), "choke": bool(wall.get("choke", false))})
		# Gates: a wall across the whole passage that stays until something opens it.
		cave["gates"] = []
		for gate in data.get("gates", []):
			var line := PackedVector2Array()
			for p in gate.points: line.append(Vector2(float(p[0]) - origin.x, float(p[1]) - origin.z))
			cave.gates.append({"id": str(gate.id), "opens": str(gate.get("opens", "")), "points": line, "thick": float(gate.get("thick", 7.0))})
		for sky in data.get("skylights", []):
			var centre := Vector2(float(sky.position[0]) - origin.x, float(sky.position[1]) - origin.z)
			var radius := float(sky.radius)
			# The fallen roof: a rubble mound off to one side, leaving a lane.
			var at := _locate(cave, centre)
			var normal := _normal(cave, int(at.k))
			cave.skylights.append({"centre": centre, "radius": radius,
				"mound": centre + normal * float(sky.rubble_side) * float(data.half_width) * .38,
				"mound_radius": radius * 1.15 if bool(sky.get("rubble", true)) else .01, "mound_height": radius * .42 if bool(sky.get("rubble", true)) else 0.0})
		# Breakdown: blocks fallen from the roof here and there, off to one side
		# (in the tube, leaving the rover a lane).
		var rng := RandomNumberGenerator.new()
		rng.seed = int(data.get("seed", 1)) + 7
		var step := float(cave.length) / maxf(points.size() - 1, 1)
		var piles: Array = []
		var along := 22.0 if lava else 9.0
		while along < float(cave.length) - 6.0:
			var k := int(along / step)
			if rng.randf() < .75:
				var side := 1.0 if rng.randf() < .5 else -1.0
				var radius := rng.randf_range(2.5, 4.5) if lava else rng.randf_range(1.0, 1.8)
				piles.append({"mound": Vector2(points[k].x, points[k].z) + _normal(cave, k) * side * half[k] * rng.randf_range(.4, .62),
					"mound_radius": radius, "mound_height": radius * rng.randf_range(.25, .45)})
			along += (38.0 if lava else 14.0) * rng.randf_range(.6, 1.4)
		# Pits where lava drained away: a pile turned upside down.
		for pit in data.get("pits", []):
			piles.append({"mound": Vector2(float(pit.position[0]) - origin.x, float(pit.position[1]) - origin.z),
				"mound_radius": float(pit.radius) * 1.25, "mound_height": -float(pit.depth)})
		cave.piles = piles
		_caves.append(cave)
	return _caves

## The floor of the cave you're in (site metres), or NAN when the position
## isn't inside one. Anything that needs the ground inside a cave (dropped
## items, GAR-Y, the corer) asks this before MHSiteTerrain.height().
static func floor_at(position: Vector3) -> float:
	var cave := cave_at(position)
	if cave.is_empty(): return NAN
	return _floor(cave, Vector2(position.x, position.z), _locate(cave, Vector2(position.x, position.z)))

## A cave's floor at a point, without the height test of cave_at (a rope
## looking over a 30 m drop in the deep: the floor below is the same cave).
static func floor_in(cave: Dictionary, x: float, z: float) -> float:
	var p := Vector2(x, z)
	return _floor(cave, p, _locate(cave, p))

## The ground under a position: a cave's floor inside one, else the land.
static func ground_y(position: Vector3) -> float:
	var y := floor_at(position)
	return y if not is_nan(y) else MHSiteTerrain.height(position.x, position.z)

## The cave a position is inside ({} if none).
static func cave_at(position: Vector3) -> Dictionary:
	var p := Vector2(position.x, position.z)
	for cave in caves():
		if not (cave.bounds as Rect2).has_point(p): continue
		var at := _locate(cave, p)
		if at.along < -.5 or at.along > float(cave.length) + .5: continue
		var k := clampi(int(at.k), 0, (cave.half as PackedFloat32Array).size() - 1)
		var slack := float(art_for(cave).get("slack", 0.0))
		if absf(at.lateral) > float(cave.half[k]) + .4 + slack: continue
		var floor_y := _floor(cave, p, at)
		if position.y < floor_y - 2.5 or position.y > floor_y + float(cave.height[k]) + .5 + slack: continue
		return cave
	return {}

## How dark it is here from being underground: 0 outside or at a mouth or a
## skylight, 1 more than about 12 m in.
static func darkness(position: Vector3) -> float:
	var cave := cave_at(position)
	if cave.is_empty(): return 0.0
	var p := Vector2(position.x, position.z)
	var dark := smoothstep(1.5, 12.0, float(_locate(cave, p).along))
	for sky in cave.skylights:
		dark = minf(dark, smoothstep(float(sky.radius) - 1.0, float(sky.radius) + 10.0, p.distance_to(sky.centre)))
	return dark

## How hard a magnetic find pulls the compass here, 0 to 1: the warm vein in
## the skylight tube (region.json caves[].finds "magnetic_vein"; docs/archive/design-notes/pit-prototype.md §9),
## felt from about 45 m off, strongest within a few metres.
static func magnetism(position: Vector3) -> float:
	var cave := cave_at(position)
	if cave.is_empty(): return 0.0
	var points: PackedVector3Array = cave.points
	var most := 0.0
	for find in cave.finds:
		if str(find.id) != "magnetic_vein" or _walled_off(cave, position, find): continue
		var at := points[clampi(int(find.point), 0, points.size() - 1)]
		most = maxf(most, 1.0 - smoothstep(4.0, 45.0, Vector2(at.x, at.z).distance_to(Vector2(position.x, position.z))))
	return most

## How warm the rock is here from the warm floor past the skylight tube's
## choke (finds "deep_pull"; docs/archive/design-notes/pit-prototype.md §9), 0 to 1: full within
## about 6 m, gone by 30 m, and nothing through a shut gate.
static func warmth(position: Vector3) -> float:
	var cave := cave_at(position)
	if cave.is_empty(): return 0.0
	var points: PackedVector3Array = cave.points
	var most := 0.0
	for find in cave.finds:
		if str(find.id) != "deep_pull" or _walled_off(cave, position, find): continue
		var at := points[clampi(int(find.point), 0, points.size() - 1)]
		most = maxf(most, 1.0 - smoothstep(6.0, 30.0, Vector2(at.x, at.z).distance_to(Vector2(position.x, position.z))))
	return most

## How steeply the field dips into the ground here, 0 to 1: over the warm
## floor the pull is straight down, so the compass has no north to find.
static func dip(position: Vector3) -> float:
	return warmth(position)

## Whether a shut gate stands between a position and a find in the same cave.
static func _walled_off(cave: Dictionary, position: Vector3, find: Dictionary) -> bool:
	if (cave.get("gates", []) as Array).is_empty(): return false
	var points: PackedVector3Array = cave.points
	var here := float(_locate(cave, Vector2(position.x, position.z)).along)
	var q := points[clampi(int(find.point), 0, points.size() - 1)]
	var there := float(_locate(cave, Vector2(q.x, q.z)).along)
	for gate in cave.gates:
		if open_gates.has(gate.id): continue
		var line: PackedVector2Array = gate.points
		var at := float(_locate(cave, line[line.size() / 2]).along)
		if (here - at) * (there - at) < 0.0: return true
	return false

## Where along a cave's centreline a point is: k (index, fractional), along
## (metres from the mouth; negative in front of it, past the end beyond the
## last point) and lateral (metres to the side, signed).
## With a hint (a point index), only the segments near it are searched.
static func _locate(cave: Dictionary, p: Vector2, hint := -1) -> Dictionary:
	var points: PackedVector3Array = cave.points
	var best := {"k": 0.0, "along": -INF, "lateral": INF}
	var best_d := INF
	var step := float(cave.length) / maxf(points.size() - 1, 1)
	var first := 0 if hint < 0 else maxi(hint - 6, 0)
	var last := points.size() - 1 if hint < 0 else mini(hint + 6, points.size() - 1)
	for i in range(first, last):
		var a := Vector2(points[i].x, points[i].z)
		var b := Vector2(points[i + 1].x, points[i + 1].z)
		var ab := b - a
		var t := (p - a).dot(ab) / ab.length_squared()
		if i > 0: t = maxf(t, 0.0)
		if i < points.size() - 2: t = minf(t, 1.0)
		var on := a + ab * t
		var d := p.distance_to(on)
		if d < best_d:
			best_d = d
			var side := Vector2(-ab.y, ab.x).normalized()
			best = {"k": i + t, "along": (i + t) * step, "lateral": (p - on).dot(side)}
	return best

static func _normal(cave: Dictionary, k: int) -> Vector2:
	var points: PackedVector3Array = cave.points
	var a := points[clampi(k - 1, 0, points.size() - 1)]
	var b := points[clampi(k + 1, 0, points.size() - 1)]
	var tangent := Vector2(b.x - a.x, b.z - a.z).normalized()
	return Vector2(-tangent.y, tangent.x)

static func _floor(cave: Dictionary, p: Vector2, at: Dictionary) -> float:
	var points: PackedVector3Array = cave.points
	var k := clampf(float(at.k), 0.0, points.size() - 1.001)
	var y := lerpf(points[int(k)].y, points[int(k) + 1].y, k - int(k))
	# A modelled tube's floor runs level across through its centreline.
	if not art_for(cave).is_empty(): return y
	return y + _relief(cave, p, float(at.lateral) / maxf(float(cave.half[int(k)]), .1))

## The floor's shape over its centreline height at p (side: -1 at the left
## wall, 1 at the right): broad swells, the floor rising where it meets the
## walls, and the rubble under the skylights and the breakdown piles.
static func _relief(cave: Dictionary, p: Vector2, side: float) -> float:
	var noise: FastNoiseLite = cave.noise
	var edge := smoothstep(.55, .98, absf(side))
	var rise := _mound(cave, p)
	match str(cave.kind):
		"lava_tube":
			# The last flow's crust: low swells and a raised lip along each wall.
			rise += .45 * noise.get_noise_2d(p.x * .7, p.y * .7) + .12 * noise.get_noise_2d(p.x * 3.0, p.y * 3.0) + .8 * edge
		"cave":
			# Silt and fallen flakes, banked against the walls.
			rise += .3 * noise.get_noise_2d(p.x * 1.4, p.y * 1.4) + .1 * noise.get_noise_2d(p.x * 5.0, p.y * 5.0) + .6 * edge
		_:
			# Ice: smoother, pooled flat in the hollows.
			rise += maxf(.25 * noise.get_noise_2d(p.x * 1.2, p.y * 1.2), -.05) + .4 * edge
	return rise

static func _mound(cave: Dictionary, p: Vector2) -> float:
	var rise := 0.0
	for heap in cave.skylights + cave.piles:
		var d := p.distance_to(heap.mound) / float(heap.mound_radius)
		if d < 1.0: rise += float(heap.mound_height) * pow(1.0 - d * d, 1.5)
	return rise

## The roof's height over a point of the centreline (the ground over a cave
## stays above it).
static func _roof(cave: Dictionary, k: int) -> float:
	return (cave.points as PackedVector3Array)[k].y + float(cave.height[k]) + LID_GAP

# ---------- building ----------

var _faces := PackedVector3Array()   # collision for everything built here
var _terrain: Terrain3D

## Builds every cave, sinks Terrain3D's ground under them and lays the copy
## over them. Call once the terrain's heights are imported, before its
## collision is built. `environment` lends the rock models and material.
func build(terrain: Terrain3D, environment: Node) -> void:
	name = "Caves"
	_terrain = terrain
	var rock := ShaderMaterial.new()
	rock.shader = preload("res://shaders/cave_rock.gdshader")
	var ground := _ground_material(terrain)
	var sunk := {}
	for cave in caves():
		var material := rock.duplicate() as ShaderMaterial
		material.set_shader_parameter("strata", 1.0 if cave.kind == "cave" else 0.0)
		material.set_shader_parameter("ice", 1.0 if cave.kind == "ice_cave" else 0.0)
		var art := art_for(cave)
		var model: Node3D = null
		if art.is_empty(): _add_mesh(_tunnel(cave), material)
		else:
			if art.mode == "lining": _add_faces(_tunnel(cave))
			model = _add_art(cave, art, material)
		_add_mesh(_walls(cave, cave.walls), material)
		for gate in cave.gates:
			if not open_gates.has(gate.id): _add_gate(cave, _widened(gate, float(art.get("slack", 0.0))), material)
		_add_vein(cave, model if art.get("mode", "") == "shell" else null)
		if art.get("portal", true): _add_mesh(_portal(cave, terrain), material)
		_add_mesh(_lid(cave, terrain, sunk), ground, false)
		if art.get("rubble", true): _add_rubble(cave, environment)
	if sunk.is_empty(): return
	# A little into each vertex's cell: exactly on it, Terrain3D can round to the next one.
	for point in sunk: terrain.data.set_height(point, float(sunk[point]))
	terrain.data.update_maps(Terrain3DRegion.TYPE_HEIGHT)
	var body := StaticBody3D.new()
	body.name = "CaveCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_faces)
	var holder := CollisionShape3D.new()
	holder.shape = shape
	body.add_child(holder)
	add_child(body)

## A surface's faces into the shared collision, drawn by nothing (a modelled
## lining draws the tunnel instead).
func _add_faces(surface: SurfaceTool) -> void:
	if surface == null: return
	surface.index()
	var mesh := surface.commit()
	if mesh.get_surface_count() > 0: _faces.append_array(mesh.get_faces())

## A modelled tube (ART) at the cave's first point. In "shell" mode its
## -colonly meshes are the collision (both sides, so nothing slips through a
## seam), its small landmark meshes (slabs, ribs, the choke's shoulders) get
## hulls of their own, and its open far end gets a rock cap.
func _add_art(cave: Dictionary, art: Dictionary, material: Material) -> Node3D:
	var model := (load(str(art.scene)) as PackedScene).instantiate() as Node3D
	model.name = "CaveArt_" + str(cave.id)
	model.position = (cave.points as PackedVector3Array)[0]
	add_child(model)
	var shell := str(art.mode) == "shell"
	_tuck_under_ground(model)
	for body in model.find_children("*", "CollisionObject3D", true, false):
		if not shell:
			body.queue_free()
			continue
		(body as CollisionObject3D).collision_layer = 1
		(body as CollisionObject3D).collision_mask = 0
		for holder in body.find_children("*", "CollisionShape3D", true, false):
			var shape := (holder as CollisionShape3D).shape
			if shape is ConcavePolygonShape3D: (shape as ConcavePolygonShape3D).backface_collision = true
	if shell:
		for m in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := m as MeshInstance3D
			var size := mesh.get_aabb().size
			if maxf(size.x, maxf(size.y, size.z)) > 8.0 or mesh.mesh == null: continue
			var body := StaticBody3D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			var holder := CollisionShape3D.new()
			holder.shape = mesh.mesh.create_convex_shape(true, true)
			body.add_child(holder)
			mesh.add_child(body)
		_add_end_cap(cave, model, material)
	return model

## A model was made without the land over it: where its walls rise past the
## ground (the skylight's throat stood up through the plain, 29 Nov), they're
## pressed down to just under it, meshes and collision alike.
const TUCK := .3

func _tuck_under_ground(model: Node3D) -> void:
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var instance := m as MeshInstance3D
		if instance.mesh == null: continue
		var xform := _to_here(instance)
		var tucked := ArrayMesh.new()
		var changed := false
		for s in instance.mesh.get_surface_count():
			var arrays := instance.mesh.surface_get_arrays(s)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in vertices.size():
				var v := xform * vertices[i]
				var limit := _ground(Vector2(v.x, v.z)) - TUCK
				if v.y > limit:
					vertices[i] = xform.affine_inverse() * Vector3(v.x, limit, v.z)
					changed = true
			arrays[Mesh.ARRAY_VERTEX] = vertices
			tucked.add_surface_from_arrays(instance.mesh.surface_get_primitive_type(s), arrays)
			tucked.surface_set_material(s, instance.mesh.surface_get_material(s))
		if changed: instance.mesh = tucked
	for h in model.find_children("*", "CollisionShape3D", true, false):
		var holder := h as CollisionShape3D
		if not (holder.shape is ConcavePolygonShape3D): continue
		var xform := _to_here(holder)
		var faces := (holder.shape as ConcavePolygonShape3D).get_faces()
		for i in faces.size():
			var v := xform * faces[i]
			var limit := _ground(Vector2(v.x, v.z)) - TUCK
			if v.y > limit: faces[i] = xform.affine_inverse() * Vector3(v.x, limit, v.z)
		(holder.shape as ConcavePolygonShape3D).set_faces(faces)

## A node's transform in this node's space.
func _to_here(node: Node) -> Transform3D:
	var xform := Transform3D.IDENTITY
	while node != null and node != self:
		if node is Node3D: xform = (node as Node3D).transform * xform
		node = node.get_parent()
	return xform

## The shell's far end is open (where the generated tunnel would go on): a
## rough rock wall across it, just inside, with collision.
func _add_end_cap(cave: Dictionary, model: Node3D, material: Material) -> void:
	var points: PackedVector3Array = cave.points
	var faces := _faces_near(_model_faces(model), points[points.size() - 1], 14.0)
	# Back from the last point until the model has a floor under the centreline.
	var at := float(points.size() - 1)
	while at > points.size() - 6:
		var k := floori(at)
		var p := points[k].lerp(points[mini(k + 1, points.size() - 1)], at - k)
		if _cast(faces, p + Vector3.UP * 1.0, Vector3.DOWN, 3.0) != INF: break
		at -= .1
	at -= .4
	var k0 := floori(at)
	var centre := points[k0].lerp(points[mini(k0 + 1, points.size() - 1)], at - k0)
	var normal := _normal(cave, k0)
	var side := Vector3(normal.x, 0, normal.y)
	var forward := Vector3(normal.y, 0, -normal.x)   # into the cave
	var noise: FastNoiseLite = cave.noise
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_color(Color(1, 0, 0))
	var cols := 16
	var rows := 10
	var grid: Array = []
	for r in rows + 1:
		var row: Array[Vector3] = []
		for c in cols + 1:
			var lateral := lerpf(-8.0, 8.0, float(c) / cols)
			var up := lerpf(-1.0, 8.5, float(r) / rows)
			var push := 1.2 * noise.get_noise_2d(lateral * 1.3 + 77.0, up * 1.3) - .6 * smoothstep(0.0, 2.0, up) * (1.0 - smoothstep(2.0, 5.0, up))
			row.append(centre + side * lateral + Vector3.UP * up - forward * push)
		grid.append(row)
	for r in rows:
		for c in cols:
			_quad(surface, grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c])
	_add_mesh(surface, material)

## A model's visible walls in this node's space (the rock you see, for laying
## things on it).
func _model_faces(model: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var instance := m as MeshInstance3D
		if instance.mesh == null: continue
		var size := instance.get_aabb().size
		if maxf(size.x, maxf(size.y, size.z)) <= 8.0: continue   # the walls, not the slabs and boulders on them
		var xform := _to_here(instance)
		for v in instance.mesh.get_faces(): out.append(xform * v)
	return out

## The faces with a corner within r of a point.
static func _faces_near(faces: PackedVector3Array, at: Vector3, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var r2 := r * r
	for i in range(0, faces.size(), 3):
		if faces[i].distance_squared_to(at) < r2 or faces[i + 1].distance_squared_to(at) < r2 or faces[i + 2].distance_squared_to(at) < r2:
			out.append(faces[i]); out.append(faces[i + 1]); out.append(faces[i + 2])
	return out

## Distance along a ray to the first of these faces (INF if none within reach).
static func _cast(faces: PackedVector3Array, from: Vector3, dir: Vector3, reach: float) -> float:
	var best := INF
	var box := AABB(from, Vector3.ZERO).expand(from + dir * reach).grow(.01)
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		if not box.intersects(AABB(a, Vector3.ZERO).expand(b).expand(c)): continue
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, dir, a, b, c)
		if hit != null: best = minf(best, from.distance_to(hit as Vector3))
	return best if best <= reach else INF

## A gate's line lengthened at both ends (a modelled tube is wider than the
## generated one: the plug still has to fill it).
static func _widened(gate: Dictionary, by: float) -> Dictionary:
	if by <= 0.0: return gate
	var line: PackedVector2Array = (gate.points as PackedVector2Array).duplicate()
	if line.size() < 2: return gate
	var out := gate.duplicate()
	line[0] += (line[0] - line[1]).normalized() * by
	line[line.size() - 1] += (line[line.size() - 1] - line[line.size() - 2]).normalized() * by
	out.points = line
	out["rise"] = by * .6
	return out

func _add_mesh(surface: SurfaceTool, material: Material, shadows := true) -> void:
	if surface == null: return
	surface.index()
	surface.generate_normals()
	var mesh := surface.commit()
	if mesh.get_surface_count() == 0: return
	_faces.append_array(mesh.get_faces())
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	# The ground's copy throws no shadow of its own (Terrain3D's shadow of
	# the same ground already falls round it, and the two together streak).
	if not shadows: instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)

## One cross-section of the tunnel at point k: the floor across (left to
## right), then the walls and roof from the right over to the left. Each
## kind has its own shape (a lava tube's flat roof and steep walls with a
## bench at the old flow line, the canyon cave's tall fissure with its
## layers standing out as ledges, the ice cave's scalloped dome), the roof's
## high point wanders from side to side, and noise at three scales bulges
## the walls into alcoves, pinches them and hangs slabs from the roof. It
## stays inside the sunk ground and under the ground laid over the top.
func _ring(cave: Dictionary, k: int) -> PackedVector3Array:
	var points: PackedVector3Array = cave.points
	var centre := points[k]
	var normal := _normal(cave, k)
	var half := float(cave.half[k])
	var tall := float(cave.height[k])
	var noise: FastNoiseLite = cave.noise
	var kind := str(cave.kind)
	var along := float(k) * 2.0
	var ring := PackedVector3Array()
	for j in FLOOR_POINTS + 1:
		var side := lerpf(-1.0, 1.0, float(j) / FLOOR_POINTS) * .97
		var p := Vector2(centre.x, centre.z) + normal * side * half
		ring.append(Vector3(p.x, centre.y + _relief(cave, p, side), p.y))
	var roof_shape: float = {"lava_tube": .36, "cave": .55, "ice_cave": .7}.get(kind, .5)
	var big: float = {"lava_tube": 2.6, "cave": 1.0, "ice_cave": .8}.get(kind, .5)
	var crown := (.28 if kind == "lava_tube" else .45) * noise.get_noise_1d(along * .5 + 900.0)
	var ledge_shift := noise.get_noise_1d(along * .3 + 300.0) * 2.0
	for j in range(1, ARCH_POINTS):
		var angle := PI * j / ARCH_POINTS
		var lateral := half * cos(angle) + crown * half * pow(sin(angle), 2.0)
		var up := tall * pow(sin(angle), roof_shape)
		var p := Vector2(centre.x, centre.z) + normal * lateral
		var y := centre.y + up
		# Lumps: big (alcoves and pinches), middling, small.
		var bump := big * noise.get_noise_3d(p.x * .55, y * .55, p.y * .55) + big * .4 * noise.get_noise_3d(p.x * 1.9 + 50.0, y * 1.9, p.y * 1.9) + .15 * noise.get_noise_3d(p.x * 6.0, y * 6.0, p.y * 6.0)
		match kind:
			"lava_tube":
				# A bench at the old flow line, about a metre and a half up.
				if up > .5 and up < 1.9: bump -= .55 * smoothstep(.5, .8, up) * (1.0 - smoothstep(1.6, 1.9, up))
				# A roof of slabs: some sag, some have fallen.
				if sin(angle) > .8: bump += .5 * minf(noise.get_noise_2d(p.x * .9 + 70.0, p.y * .9), 0.0) * 2.0
			"cave":
				# The canyon's layers: hard beds stand out, soft ones are scooped back.
				bump += .35 * smoothstep(-.25, .25, sin(y * 4.4 + ledge_shift + noise.get_noise_2d(p.x * .5, p.y * .5) * 2.0)) - .17
			"ice_cave":
				# Scallops melted into the ice.
				bump -= .3 * absf(noise.get_noise_3d(p.x * 3.5 + 20.0, y * 3.5, p.y * 3.5))
		bump *= smoothstep(0.0, .5, up)   # the wall meets the floor where the floor is
		# The small caves pinch less than they bulge: still a passage to walk.
		if kind != "lava_tube" and bump < 0.0: bump *= .45
		var out := Vector2(lateral, up - tall * .35).normalized()
		lateral = clampf(lateral + out.x * bump, -half - 1.3, half + 1.3)
		up = clampf(up + out.y * bump, .2, tall + LID_GAP - .35)
		p = Vector2(centre.x, centre.z) + normal * lateral
		ring.append(Vector3(p.x, centre.y + up, p.y))
	return ring

## The warm magnetic vein (docs/archive/design-notes/pit-prototype.md §9): a dark, glassy band in
## the right-hand wall at each "magnetic_vein" find, about 14 m long, widest
## in the middle, from near the floor to head height. Drawn just proud of the
## rock; hammer hits go through it to the wall (MHSamples.rock_at names it).
const VEIN_COLOUR := Color("#1E1A1C")

func _add_vein(cave: Dictionary, model: Node3D = null) -> void:
	var points: PackedVector3Array = cave.points
	# On a modelled shell, each vertex is pushed out from the centreline onto the model's wall.
	var faces := _model_faces(model) if model != null else PackedVector3Array()
	for find in cave.finds:
		if str(find.id) != "magnetic_vein": continue
		var thick := 1.4 if cave.finds.find(find) > 0 else 1.0   # past the choke: a thicker seam
		var k0 := clampi(int(find.point), 4, points.size() - 5)
		var near := _faces_near(faces, points[k0], 16.0)
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows: Array = []
		var steps := 24
		var rings := {}
		for i in steps + 1:
			# Along the wall from k0-3 to k0+3, a band that wanders up and down
			# between knee and shoulder height, thickest in the middle.
			var f := float(k0 - 3) + 6.0 * float(i) / steps
			var k := floori(f)
			for kk in [k, k + 1]: if not rings.has(kk): rings[kk] = _ring(cave, kk)
			var t := f - float(k)
			var width := sin(PI * float(i) / steps)
			var mid := FLOOR_POINTS + 1.5 + .35 * sin(f * 1.3) + .15 * sin(f * 3.7 + 1.0)
			var half_band := (.05 + .22 * width) * thick
			var row := PackedVector3Array()
			for side in [-1.0, -.4, .4, 1.0]:
				var at: float = mid + float(side) * half_band
				var v := _ring_point(rings[k], at).lerp(_ring_point(rings[k + 1], at), t)
				var centre := points[k].lerp(points[k + 1], t)
				var inward := Vector3(centre.x - v.x, 0.0, centre.z - v.z).normalized()
				if not faces.is_empty():
					var from := Vector3(centre.x, v.y, centre.z)
					var hit := _cast(near, from, -inward, 12.0)
					if hit != INF: v = from - inward * hit
				row.append(v + inward * (.07 if not faces.is_empty() else .035))
			rows.append(row)
		for r in rows.size() - 1:
			for j in (rows[r] as PackedVector3Array).size() - 1:
				_quad(surface, rows[r][j], rows[r + 1][j], rows[r + 1][j + 1], rows[r][j + 1])
		surface.generate_normals()
		var mesh := MeshInstance3D.new()
		mesh.name = "MagneticVein"
		mesh.mesh = surface.commit()
		var glass := StandardMaterial3D.new()
		glass.albedo_color = VEIN_COLOUR
		glass.metallic = .45
		glass.roughness = .16
		glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = glass
		add_child(mesh)

## A point part-way between two of a ring's vertices (index fractional).
static func _ring_point(ring: PackedVector3Array, at: float) -> Vector3:
	var j := clampi(floori(at), 0, ring.size() - 2)
	return ring[j].lerp(ring[j + 1], clampf(at - float(j), 0.0, 1.0))

## The roof's height over a point beside the centreline at point k, from
## that cross-section (for the skylights' collars).
func _roof_at(cave: Dictionary, k: int, lateral: float) -> float:
	var ring := _ring(cave, k)
	var points: PackedVector3Array = cave.points
	var normal := _normal(cave, k)
	var origin := Vector2(points[k].x, points[k].z)
	var best := -INF
	for j in range(FLOOR_POINTS, ring.size()):
		var a := ring[j]
		var b := ring[(j + 1) % ring.size()]
		var la := (Vector2(a.x, a.z) - origin).dot(normal)
		var lb := (Vector2(b.x, b.z) - origin).dot(normal)
		if (lateral - la) * (lateral - lb) <= 0.0 and absf(lb - la) > .001:
			best = maxf(best, lerpf(a.y, b.y, (lateral - la) / (lb - la)))
	return best if best > -INF else points[k].y + float(cave.height[k]) * .8

func _tunnel(cave: Dictionary) -> SurfaceTool:
	var points: PackedVector3Array = cave.points
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := _ring(cave, 0)
	for k in range(1, points.size()):
		var ring := _ring(cave, k)
		# Red: how far in, for the shader (the ice cave's ice thickens towards the back); green and blue: the rock's look here.
		var depth := [_tint(cave, k - 1), _tint(cave, k)]
		for j in ring.size():
			var a := last[j]
			var b := last[(j + 1) % ring.size()]
			var c := ring[(j + 1) % ring.size()]
			var d := ring[j]
			if _under_skylight(cave, (a + b + c + d) * .25, k): continue
			_quad(surface, a, b, c, d, [depth[0], depth[0], depth[1], depth[1]])
		last = ring
	# The far end: closed.
	var middle := Vector3.ZERO
	for p in last: middle += p
	middle /= last.size()
	surface.set_color(Color(1, 0, 0))
	for j in last.size(): _triangle(surface, last[j], last[(j + 1) % last.size()], middle)
	surface.set_color(Color(0, 0, 0))
	# Round each skylight: the cut edge of the roof, up to the ground over it.
	for sky in cave.skylights:
		var steps := 32
		var previous := []
		for i in steps + 1:
			var angle := TAU * i / steps
			var p: Vector2 = sky.centre + Vector2(cos(angle), sin(angle)) * float(sky.radius)
			var at := _locate(cave, p)
			var k := clampi(roundi(float(at.k)), 0, points.size() - 1)
			var bottom := _roof_at(cave, k, float(at.lateral)) - .5
			# Up to the pit's floor, then a flat rim over the hole's ragged edge.
			var shelf := maxf(_ground(p), _roof(cave, k)) + .05
			var rim: Vector2 = sky.centre + Vector2(cos(angle), sin(angle)) * (float(sky.radius) + 3.0)
			var rim_y := maxf(_ground(rim), _roof(cave, k)) + .05
			var edge := [Vector3(p.x, bottom, p.y), Vector3(p.x, shelf, p.y), Vector3(rim.x, rim_y, rim.y)]
			if not previous.is_empty():
				_quad(surface, previous[0], edge[0], edge[1], previous[1])
				_quad(surface, previous[1], edge[1], edge[2], previous[2])
			previous = edge
	return surface

## The vertex colour at point k: red how far in, green frost (the cold
## trap), blue the deep's own rock (most in the heart's chamber).
func _tint(cave: Dictionary, k: int) -> Color:
	var points: PackedVector3Array = cave.points
	var tint: Array = cave.tint
	var here: Array = tint[k] if k < tint.size() else [0.0, 0.0]
	return Color(float(k) / (points.size() - 1), float(here[0]), float(here[1]))

## The maze's walls: each a rough slab of rock from under the floor up into
## the roof, thinner at its ends, bulging and pinching along the way.
func _walls(cave: Dictionary, walls: Array) -> SurfaceTool:
	if walls.is_empty(): return null
	var points: PackedVector3Array = cave.points
	var noise: FastNoiseLite = cave.noise
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 5
	for wall in walls:
		var line: PackedVector2Array = wall.points
		var sides: Array = [[], []]   # each side's columns of points, bottom to top
		for i in line.size():
			var a := line[maxi(i - 1, 0)]
			var b := line[mini(i + 1, line.size() - 1)]
			var across := (b - a).normalized().orthogonal()
			var at := _locate(cave, line[i])
			var k := clampi(roundi(float(at.k)), 0, points.size() - 1)
			var colour := _tint(cave, k)
			var bottom := _floor(cave, line[i], at) - 1.6
			var top := points[k].y + float(cave.height[k]) + LID_GAP - .25 + float(wall.get("rise", 0.0))
			var ends := minf(1.0, minf(i, line.size() - 1 - i) / 3.0)
			var thick := float(wall.thick) * (.35 + .65 * ends) * (1.0 + .3 * noise.get_noise_1d(i * 5.0 + line[0].x))
			for side in 2:
				var column: Array = []
				for r in rows + 1:
					var y := lerpf(bottom, top, float(r) / rows)
					var out := (thick * .5 + 1.1 * noise.get_noise_3d(line[i].x * .8, y * .8 + side * 40.0, line[i].y * .8) + .5 * smoothstep(.6, 1.0, float(r) / rows)) * (1.0 if side == 0 else -1.0)
					var p := line[i] + across * out
					column.append([Vector3(p.x, y, p.y), colour])
				sides[side].append(column)
		for side in 2:
			var columns: Array = sides[side]
			for i in columns.size() - 1:
				for r in rows:
					var a: Array = columns[i][r]
					var b: Array = columns[i + 1][r]
					var c: Array = columns[i + 1][r + 1]
					var d: Array = columns[i][r + 1]
					_quad(surface, a[0], b[0], c[0], d[0], [a[1], b[1], c[1], d[1]])
		# Its two ends.
		for i: int in [0, line.size() - 1]:
			for r in rows:
				var a: Array = sides[0][i][r]
				var b: Array = sides[1][i][r]
				var c: Array = sides[1][i][r + 1]
				var d: Array = sides[0][i][r + 1]
				_quad(surface, a[0], b[0], c[0], d[0], [a[1], b[1], c[1], d[1]])
	return surface

## A gate: a plug of fallen rock across the passage, built as a body of its
## own so that it can be taken away when it opens.
func _add_gate(cave: Dictionary, gate: Dictionary, material: Material) -> void:
	var surface := _walls(cave, [gate])
	surface.index()
	surface.generate_normals()
	var mesh := surface.commit()
	var body := StaticBody3D.new()
	body.name = "Gate_" + str(gate.id)
	body.collision_layer = 1
	body.collision_mask = 0
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	body.add_child(instance)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(mesh.get_faces())
	var holder := CollisionShape3D.new()
	holder.shape = shape
	body.add_child(holder)
	add_child(body)

## Opens a gate for good: the plug goes, and it stays gone when the caves are built again.
func open_gate(id: String) -> void:
	if not open_gates.has(id): open_gates.append(id)
	var body := get_node_or_null("Gate_" + id)
	if body != null: body.queue_free()
	for child in get_children(): if child.name.begins_with("GateRubble_%s_" % id): child.queue_free()

## The ground's height before it's sunk (from the terrain when there is one).
func _ground(p: Vector2) -> float:
	return _terrain.data.get_height(Vector3(p.x, 0, p.y)) if _terrain != null else MHSiteTerrain.height(p.x, p.y)

func _under_skylight(cave: Dictionary, p: Vector3, k: int) -> bool:
	if p.y < (cave.points as PackedVector3Array)[k].y + float(cave.height[k]) * .45: return false
	for sky in cave.skylights:
		if Vector2(p.x, p.z).distance_to(sky.centre) < float(sky.radius): return true
	return false

## The mouth: a rough rock face from the tunnel's arch out to the ground
## round it and up to the ground over it (the front edge of the ground laid
## over the cave), and an apron on the floor in front (Terrain3D's ground
## dips where it's sunk).
func _portal(cave: Dictionary, terrain: Terrain3D) -> SurfaceTool:
	var points: PackedVector3Array = cave.points
	var ring := _ring(cave, 0)
	var normal := _normal(cave, 0)
	var forward := Vector2(normal.y, -normal.x)   # into the cave
	var origin := Vector2(points[0].x, points[0].z)
	var floor_y := points[0].y
	var wide := float(cave.half[0]) + 3.0
	var noise: FastNoiseLite = cave.noise
	# The face's outline (lateral, height): up the right side, along the
	# ground over the mouth, down the left.
	var outline: Array = [Vector2(wide, floor_y - .4)]
	for i in 15:
		var lateral := lerpf(wide, -wide, i / 14.0)
		var top := _roof(cave, 0)
		for along: float in [0.0, 1.0, 2.0]:
			var p := origin + normal * lateral + forward * along
			top = maxf(top, terrain.data.get_height(Vector3(p.x, 0, p.y)))
		outline.append(Vector2(lateral, top + .3))
	outline.append(Vector2(-wide, floor_y - .4))
	# The arch the same way round, (lateral, height): right floor corner, over, left floor corner.
	var arch: Array = []
	for j in [FLOOR_POINTS] + range(FLOOR_POINTS + 1, ring.size()) + [0]:
		arch.append(Vector2((Vector2(ring[j].x, ring[j].z) - origin).dot(normal), ring[j].y))
	var arch_at := _fractions(arch)
	var outline_at := _fractions(outline)
	var rows := 5
	var grid: Array = []
	for j in arch.size():
		var outer := _along(outline, outline_at, arch_at[j])
		var row: Array[Vector3] = []
		for r in rows + 1:
			var t := float(r) / rows
			var q: Vector2 = (arch[j] as Vector2).lerp(outer, t)
			var p := origin + normal * q.x
			var push := sin(t * PI) * .9 * noise.get_noise_2d(q.x * 2.0 + 40.0, q.y * 2.0)   # in and out of the face
			row.append(Vector3(p.x + forward.x * push, q.y, p.y + forward.y * push))
		grid.append(row)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_color(Color.BLACK)   # the mouth: no ice
	for j in grid.size() - 1:
		for r in rows:
			_quad(surface, grid[j][r], grid[j + 1][r], grid[j + 1][r + 1], grid[j][r + 1])
	var back := origin - forward * 2.6
	var front := origin + forward * .4
	var y := floor_y + .08
	_quad(surface, Vector3(back.x - normal.x * wide, y, back.y - normal.y * wide), Vector3(back.x + normal.x * wide, y, back.y + normal.y * wide),
		Vector3(front.x + normal.x * wide, y, front.y + normal.y * wide), Vector3(front.x - normal.x * wide, y, front.y - normal.y * wide))
	return surface

## How far along a line of Vector2s (0 to 1) each of its points is.
static func _fractions(line: Array) -> PackedFloat32Array:
	var at := PackedFloat32Array([0.0])
	for i in range(1, line.size()): at.append(at[i - 1] + (line[i] as Vector2).distance_to(line[i - 1]))
	for i in at.size(): at[i] /= maxf(at[at.size() - 1], .001)
	return at

## The point a fraction of the way along a line.
static func _along(line: Array, at: PackedFloat32Array, f: float) -> Vector2:
	for i in range(1, line.size()):
		if at[i] >= f: return (line[i - 1] as Vector2).lerp(line[i], inverse_lerp(at[i - 1], at[i], f) if at[i] > at[i - 1] else 1.0)
	return line[line.size() - 1]

## The ground over a cave: Terrain3D's own vertices round it, read before
## they're sunk, kept over the roof, open at the skylights. Marks the
## vertices to sink in `sunk` (position -> new height).
func _lid(cave: Dictionary, terrain: Terrain3D, sunk: Dictionary) -> SurfaceTool:
	var spacing := terrain.vertex_spacing
	var points: PackedVector3Array = cave.points
	# The vertices near the centreline, each placed against the nearest few
	# points: 1 sunk, -1 in front of the mouth, 0 outside.
	var flags := {}
	var heights := {}
	for k in points.size():
		var reach := float(cave.half[k]) + MARGIN + spacing * 2.0
		var centre := Vector2(points[k].x, points[k].z)
		for gz in range(floori((centre.y - reach) / spacing), ceili((centre.y + reach) / spacing) + 1):
			for gx in range(floori((centre.x - reach) / spacing), ceili((centre.x + reach) / spacing) + 1):
				var key := Vector2i(gx, gz)
				if flags.has(key): continue
				var p := Vector2(gx, gz) * spacing
				var at := _locate(cave, p, k)
				var near := clampi(roundi(float(at.k)), 0, points.size() - 1)
				var flag := 0
				if absf(at.lateral) <= float(cave.half[near]) + MARGIN and at.along <= float(cave.length) + MARGIN:
					flag = 1 if at.along >= 0.0 else -1
				var y := terrain.data.get_height(Vector3(p.x, 0, p.y))
				if flag == 1:
					# On a steep pitch the floor falls metres between points: sink the ground that much further.
					var fall := absf(points[mini(near + 2, points.size() - 1)].y - points[maxi(near - 2, 0)].y)
					sunk[Vector3(p.x, 0, p.y)] = minf(float(sunk.get(Vector3(p.x, 0, p.y), INF)), points[near].y - SINK - fall)
					y = maxf(y, _roof(cave, near)) + .03
				flags[key] = flag
				heights[key] = y
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for key in flags:
		var corners := [key, key + Vector2i(1, 0), key + Vector2i(1, 1), key + Vector2i(0, 1)]
		var marks := corners.map(func(c): return int(flags.get(c, 0)))
		if marks.has(1):
			if marks.has(-1): continue   # across the mouth: the portal and apron cover it
		# Two cells past the sunk ground too, at its own height: Terrain3D
		# shades each point from the heights beside it, so the ground next
		# to the sunk strip would show dark.
		elif not _near_sunk(flags, key): continue
		# A cell with a corner over a skylight's hole is left open (the rim covers the ragged edge).
		if cave.skylights.any(func(sky): return corners.any(func(c): return (Vector2(c) * spacing).distance_to(sky.centre) < float(sky.radius))): continue
		var v := corners.map(func(c): return Vector3(c.x * spacing, float(heights[c]) if heights.has(c) else terrain.data.get_height(Vector3(c.x * spacing, 0, c.y * spacing)), c.y * spacing))
		_quad(surface, v[0], v[1], v[2], v[3])
	return surface

static func _near_sunk(flags: Dictionary, key: Vector2i) -> bool:
	for dz in range(-2, 4):
		for dx in range(-2, 4):
			if int(flags.get(key + Vector2i(dx, dz), 0)) == 1: return true
	return false

## Breakdown on the skylights' mounds and loose blocks along the walls.
func _add_rubble(cave: Dictionary, environment: Node) -> void:
	var meshes: Array = []
	for model_name in MHSiteTerrain.ROCK_MODELS:
		var mesh: Mesh = environment.call("_load_model_mesh", str(model_name))
		if mesh != null: meshes.append(mesh)
	if meshes.is_empty(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cave.id)
	var placed: Array = []
	for i in meshes.size(): placed.append([])
	var points: PackedVector3Array = cave.points
	var scale := 1.0 if cave.kind == "lava_tube" else .55
	for heap in cave.skylights + cave.piles:
		for i in roundi(float(heap.mound_radius) * 3.5):
			var p: Vector2 = heap.mound + Vector2.from_angle(rng.randf() * TAU) * float(heap.mound_radius) * sqrt(rng.randf()) * 1.05
			var size := rng.randf_range(.4, 1.6) * scale * (1.6 if rng.randf() < .12 else 1.0)
			placed[rng.randi() % meshes.size()].append(_rock_at(cave, p, size, rng))
	# Fallen roof heaped against each shut gate (the skylight tube's choke); it
	# goes with the gate when a quake opens it (open_gate).
	var gate_rocks := {}
	for gate in cave.gates:
		if open_gates.has(gate.id): continue
		var line: PackedVector2Array = gate.points
		var across := line[line.size() - 1] - line[0]
		var back := Vector2(-across.y, across.x).normalized()
		var at := _locate(cave, line[line.size() / 2])
		if _locate(cave, line[line.size() / 2] + back).along > float(at.along): back = -back
		var rocks: Array = []
		for i in meshes.size(): rocks.append([])
		for i in 40:
			var p := line[line.size() / 2] + across * rng.randf_range(-.5, .5) + back * pow(rng.randf(), 1.6) * 3.5
			var size := rng.randf_range(.35, 1.3) * (1.5 if rng.randf() < .2 else 1.0)
			rocks[rng.randi() % meshes.size()].append(_rock_at(cave, p, size, rng))
		gate_rocks[gate.id] = rocks
	# Loose blocks over the floor, thicker against the walls.
	for k in range(1, points.size() - 1):
		for i in 3:
			if rng.randf() > .5: continue
			var side := rng.randf_range(-1.0, 1.0)
			side = signf(side) * pow(absf(side), .5) * .9
			var p := Vector2(points[k].x, points[k].z) + _normal(cave, k) * side * float(cave.half[k])
			placed[rng.randi() % meshes.size()].append(_rock_at(cave, p, rng.randf_range(.12, .45) * scale * (1.0 + absf(side)), rng))
	var material: Material = environment.call("_rock_material")
	for i in meshes.size():
		if (placed[i] as Array).is_empty(): continue
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = meshes[i]
		multimesh.instance_count = (placed[i] as Array).size()
		for j in multimesh.instance_count: multimesh.set_instance_transform(j, placed[i][j])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		instance.material_override = material
		add_child(instance)
	for id in gate_rocks:
		for i in meshes.size():
			if (gate_rocks[id][i] as Array).is_empty(): continue
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = meshes[i]
			multimesh.instance_count = (gate_rocks[id][i] as Array).size()
			for j in multimesh.instance_count: multimesh.set_instance_transform(j, gate_rocks[id][i][j])
			var instance := MultiMeshInstance3D.new()
			instance.name = "GateRubble_%s_%d" % [id, i]
			instance.multimesh = multimesh
			instance.material_override = material
			add_child(instance)

func _rock_at(cave: Dictionary, p: Vector2, size: float, rng: RandomNumberGenerator) -> Transform3D:
	var basis := Basis.from_euler(Vector3(rng.randf_range(-.5, .5), rng.randf() * TAU, rng.randf_range(-.5, .5))).scaled(Vector3(1.0, rng.randf_range(.55, 1.0), 1.0) * size)
	return Transform3D(basis, Vector3(p.x, _floor(cave, p, _locate(cave, p)) - .2 * size, p.y))

## Terrain3D's look on a plain mesh: its texture arrays, the region's control
## and colour maps (cropped to the caves), the same projection.
func _ground_material(terrain: Terrain3D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/cave_ground.gdshader")
	var bounds := Rect2()
	for cave in caves(): bounds = cave.bounds if bounds.size == Vector2.ZERO else bounds.merge(cave.bounds)
	if bounds.size == Vector2.ZERO: return material
	var zone := MHSiteTerrain.region_zone()
	var RT := MHSiteTerrain.RegionTerrain
	var spacing := float(RT.meta().get("spacing", 2.0))
	var half := float(RT.meta().get("half", 3072.0))
	var origin := Vector2(float(zone.centre[0]), float(zone.centre[1]))
	# Crops of the control and colour maps round the caves only, one texel per
	# heightmap point (the whole maps are 3072 px).
	var corner := Vector2i(((bounds.position + origin + Vector2(half, half)) / spacing).floor())
	var size := Vector2i((bounds.size / spacing).ceil()) + Vector2i(2, 2)
	var control := RT.control_image()
	var colour := RT.colour_image()
	var crop := Rect2i(corner, size).intersection(Rect2i(Vector2i.ZERO, control.get_size()))
	material.set_shader_parameter("control_map", ImageTexture.create_from_image(control.get_region(crop)))
	material.set_shader_parameter("colour_map", ImageTexture.create_from_image(colour.get_region(crop)))
	material.set_shader_parameter("corner", Vector2(crop.position) * spacing - Vector2(half, half) - origin)
	material.set_shader_parameter("spacing", spacing)
	material.set_shader_parameter("crop_size", Vector2(crop.size))
	var scales := PackedFloat32Array()
	for index in 32: scales.append(terrain.assets.get_texture_asset(index).uv_scale if index < terrain.assets.get_texture_count() else .22)
	material.set_shader_parameter("uv_scales", scales)
	RenderingServer.material_set_param(material.get_rid(), "albedo_array", terrain.assets.get_albedo_array_rid())
	RenderingServer.material_set_param(material.get_rid(), "normal_array", terrain.assets.get_normal_array_rid())
	return material

static func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colours := []) -> void:
	if colours.is_empty():
		_triangle(surface, a, b, c)
		_triangle(surface, a, c, d)
		return
	var corners := [a, b, c, d]
	for i in [0, 1, 2, 0, 2, 3]:
		surface.set_color(colours[i])
		surface.add_vertex(corners[i])

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
