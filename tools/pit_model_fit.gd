extends SceneTree

## Fit check for the full pit model (docs/archive/design-notes/pit-prototype.md §12): boots the Pit
## prototype and, every metre over the model, compares the ground's height
## (MHSiteTerrain.height, Terrain3D's) with the model's surface from a ray
## straight down onto the model's own collision. Ground above the model shows
## through it.
##   godot --headless --path . --script res://tools/pit_model_fit.gd
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

func _initialize() -> void:
	MHGame.site_id = "region"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}; MHGame.pit_prototype = true; MHGame.landing_target = Vector2.INF
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	var pit = world.pit_site
	var model: Node3D = pit.get_node_or_null("PitModel")
	if model == null:
		print("no pit model")
		return quit(1)
	print("model at %s yaw %.1f, rim %.2f floor %.2f" % [model.global_position, rad_to_deg(model.rotation.y), pit.rim_y, pit.floor_y])
	for i in 4: await physics_frame
	var space := model.get_world_3d().direct_space_state
	var over := 0
	var total := 0
	var worst := 0.0
	var worst_at := Vector2.ZERO
	var baked_off := 0.0
	var others := {}
	var found := root.find_children("*", "Terrain3D", true, false)
	var terrain: Terrain3D = found[0] if not found.is_empty() else null
	for lx in range(-2, 48):
		for lz in range(-21, 16):
			var site: Vector2 = pit.to_site(Vector2(lx, lz))
			var from := Vector3(site.x, pit.rim_y + 20.0, site.y)
			var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0)
			q.hit_back_faces = true
			q.exclude = []
			var hits := []
			# The model's surface: the first hit on one of its bodies.
			var hit := space.intersect_ray(q)
			var guard := 0
			while not hit.is_empty() and guard < 6 and not (hit.collider as Node).is_ancestor_of(model) and not model.is_ancestor_of(hit.collider as Node):
				q.exclude = q.exclude + [hit.rid]
				hit = space.intersect_ray(q)
				guard += 1
			if hit.is_empty(): continue
			total += 1
			var mh: float = hit.position.y
			var b: float = pit.model_h(Vector2(lx, lz))
			if not is_nan(b): baked_off = maxf(baked_off, absf(pit.rim_y + b - mh))
			var th := MHSiteTerrain.height(site.x, site.y)
			if terrain != null: th = maxf(th, terrain.data.get_height(Vector3(site.x, 0, site.y)))
			# Anything else drawn there (the caves' ground copies, scattered rocks): a ray from above on everything.
			var q2 := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0)
			var first := space.intersect_ray(q2)
			if not first.is_empty() and not model.is_ancestor_of(first.collider as Node) and float(first.position.y) > mh + .02:
				others[str((first.collider as Node).get_path())] = int(others.get(str((first.collider as Node).get_path()), 0)) + 1
			if th > mh + .02:
				over += 1
				if th - mh > worst:
					worst = th - mh
					worst_at = Vector2(lx, lz)
	print("%d of %d points: ground above the model; worst %.2f m at model %s" % [over, total, worst, worst_at])
	print("other things above the model: ", others)
	print("baked surface against the placed model: worst %.2f m apart" % baked_off)
	quit(0)
