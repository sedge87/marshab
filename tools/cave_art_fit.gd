extends SceneTree

# Fit check for the cave art models (docs/archive/pit-art-handoff): boots the Pit
# prototype, places each GLB at its cave's first point (as caves.gd does) with
# its own collision on a private layer, and compares the model's floor, roof
# and walls with the generated tunnel along the centreline.
# Run with: godot --headless --path . --script res://tools/cave_art_fit.gd
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const LAYER := 1 << 19
const MODELS := {"pit_tube": "res://assets/models/caves/pit_tube_scout_reach.glb", "skylight_tube": "res://assets/models/caves/skylight_lava_tube.glb"}

func _initialize() -> void:
	MHGame.site_id = "region"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}; MHGame.pit_prototype = true; MHGame.landing_target = Vector2.INF
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 20: await process_frame
	for cave in MHCaves.caves():
		if not MODELS.has(str(cave.id)): continue
		var model := (load(MODELS[cave.id]) as PackedScene).instantiate() as Node3D
		_tree(model, 0)
		for body in model.find_children("*", "CollisionObject3D", true, false):
			(body as CollisionObject3D).collision_layer = LAYER
		# A model with no collision of its own (the scout reach): a trimesh from its meshes, for the check.
		if model.find_children("*", "CollisionObject3D", true, false).is_empty():
			for m in model.find_children("*", "MeshInstance3D", true, false):
				var b := StaticBody3D.new()
				b.collision_layer = LAYER
				var cs := CollisionShape3D.new()
				var shape := (m as MeshInstance3D).mesh.create_trimesh_shape()
				shape.backface_collision = true
				cs.shape = shape
				b.add_child(cs)
				m.add_child(b)
		root.add_child(model)
		var points: PackedVector3Array = cave.points
		model.global_position = points[0]
		for i in 4: await physics_frame
		var space := model.get_world_3d().direct_space_state
		print("== %s: %d points, %.1f m" % [cave.id, points.size(), float(cave.length)])
		var worst_floor := 0.0
		var misses := 0
		for k in points.size():
			var p := points[k]
			var down := _hit(space, p + Vector3.UP * 1.0, p + Vector3.DOWN * 4.0)
			var up := _hit(space, p + Vector3.UP * .3, p + Vector3.UP * 30.0)
			var n: Vector2 = MHCaves._normal(cave, k)
			var side := Vector3(n.x, 0, n.y)
			var l := _hit(space, p + Vector3.UP * .8, p + Vector3.UP * .8 + side * 30.0)
			var r := _hit(space, p + Vector3.UP * .8, p + Vector3.UP * .8 - side * 30.0)
			var df := (down.y - p.y) if down != Vector3.INF else NAN
			if is_nan(df): misses += 1
			else: worst_floor = maxf(worst_floor, absf(df))
			# The ground over it (the world's own collision) against the model's top.
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 80.0, p + Vector3.UP * .5, 1)
			var g := space.intersect_ray(q)
			var top := _hit(space, p + Vector3.UP * 80.0, p + Vector3.UP * .5)
			var cover: float = (g.position.y - top.y) if not g.is_empty() and top != Vector3.INF else NAN
			if not is_nan(cover) and cover < .3: print("   k%d: model roof within %.2f m of the ground over it" % [k, cover])
			if k % 5 == 0 or k == points.size() - 1:
				print("k%3d  floor %+.2f  roof %5.2f (gen %5.2f)  walls %5.2f / %5.2f (gen half %.2f)" % [k, df,
					(up.y - p.y) if up != Vector3.INF else -1.0, float(cave.height[k]),
					p.distance_to(l) - 0.0 if l != Vector3.INF else -1.0, p.distance_to(r) if r != Vector3.INF else -1.0, float(cave.half[k])])
		print("worst floor offset %.2f m, %d points with no model floor" % [worst_floor, misses])
		model.queue_free()
	quit(0)

func _hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(from, to, LAYER)
	q.hit_back_faces = true
	var hit := space.intersect_ray(q)
	return hit.position if not hit.is_empty() else Vector3.INF

func _tree(n: Node, depth: int) -> void:
	if depth > 3: return
	var extra := ""
	if n is MeshInstance3D: extra = " aabb %s" % str((n as MeshInstance3D).get_aabb())
	print("  ".repeat(depth), n.name, " (", n.get_class(), ")", extra)
	for c in n.get_children(): _tree(c, depth + 1)
