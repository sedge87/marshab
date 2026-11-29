extends SceneTree

## Reads the full collapse pit model (assets/models/caves/volcanic_collapse_pit.glb)
## from above: its surface height every half metre, from its collision and from
## the meshes you see, and where its marker nodes sit. Writes
## data/collapse_pit_model.json, which tools/generate_region.py uses to sink
## the ground under the model and scripts/pit_site.gd uses for its zones.
## Model space: origin at the rim approach, rim datum y = 0, Godot axes.
##   godot --headless --path . --script res://tools/pit_model_bake.gd
const MODEL := "res://assets/models/caves/volcanic_collapse_pit.glb"
const OUT := "res://data/collapse_pit_model.json"
const STEP := .5
const SEEN := 1 << 18
const SOLID := 1 << 17

func _initialize() -> void:
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	await process_frame
	var box := AABB()
	var first := true
	var markers := {}
	var meshes := {}
	for n in model.find_children("*", "Node3D", true, false):
		if n is MeshInstance3D:
			var m := n as MeshInstance3D
			var b := m.global_transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
			meshes[str(m.name)] = [b.position.x, b.position.y, b.position.z, b.end.x, b.end.y, b.end.z]
			var body := StaticBody3D.new()
			body.collision_layer = SEEN
			var shape := CollisionShape3D.new()
			var tri := m.mesh.create_trimesh_shape()
			tri.backface_collision = true
			shape.shape = tri
			body.add_child(shape)
			m.add_child(body)
		elif n is StaticBody3D:
			(n as StaticBody3D).collision_layer = SOLID
			for s in n.find_children("*", "CollisionShape3D", true, false):
				if (s as CollisionShape3D).shape is ConcavePolygonShape3D: ((s as CollisionShape3D).shape as ConcavePolygonShape3D).backface_collision = true
		elif not (n is CollisionShape3D) and n.get_child_count() == 0:
			var p := (n as Node3D).global_position
			markers[str(n.name)] = [snappedf(p.x, .01), snappedf(p.y, .01), snappedf(p.z, .01)]
	for i in 4: await physics_frame
	var space := model.get_world_3d().direct_space_state
	var x0 := floorf(box.position.x) - 1.0
	var z0 := floorf(box.position.z) - 1.0
	var nx := int(ceilf(box.size.x / STEP)) + 5
	var nz := int(ceilf(box.size.z / STEP)) + 5
	var seen: Array = []
	var solid: Array = []
	for j in nz:
		var row_seen: Array = []
		var row_solid: Array = []
		for i in nx:
			var p := Vector3(x0 + i * STEP, 40.0, z0 + j * STEP)
			row_seen.append(_down(space, p, SEEN))
			row_solid.append(_down(space, p, SOLID))
		seen.append(row_seen)
		solid.append(row_solid)
	var out := {"model": MODEL, "step": STEP, "origin": [x0, z0], "size": [nx, nz], "bounds": [box.position.x, box.position.y, box.position.z, box.end.x, box.end.y, box.end.z],
		"markers": markers, "meshes": meshes, "seen": seen, "solid": solid}
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("markers ", markers)
	for k in meshes: print(k, " ", meshes[k])
	print("grid %d x %d from (%.1f, %.1f)" % [nx, nz, x0, z0])
	# A picture, top down, for choosing where it goes: black at the floor, white at the rim.
	var img := Image.create(nx, nz, false, Image.FORMAT_RGB8)
	for j in nz:
		for i in nx:
			var h = seen[j][i]
			img.set_pixel(i, j, Color(.2, .4, .9) if h == null else Color.from_hsv(0, 0, clampf(1.0 + float(h) / 12.0, 0, 1)))
	for k in markers:
		var m: Array = markers[k]
		var i := int((float(m[0]) - x0) / STEP); var j := int((float(m[2]) - z0) / STEP)
		for d in range(-2, 3):
			for e in range(-2, 3):
				if i + d >= 0 and i + d < nx and j + e >= 0 and j + e < nz: img.set_pixel(i + d, j + e, Color.RED)
	img.resize(nx * 4, nz * 4, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path("res://.claude_tmp/collapse_pit_top.png"))
	quit()

func _down(space: PhysicsDirectSpaceState3D, p: Vector3, mask: int) -> Variant:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 80.0, mask)
	q.hit_back_faces = true
	var hit := space.intersect_ray(q)
	return snappedf(hit.position.y, .01) if not hit.is_empty() else null
