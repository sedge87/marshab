extends SceneTree

## Into the tube (docs/archive/design-notes/pit-prototype.md §9): the skylight's floor facing the
## tube's mouth, 30 m in by lamplight, the warm vein (compass swinging), and
## the choke at the end.
##   godot --path . --script res://tools/tube_look.gd -- [out_dir]

var out_dir := "user://tube_look/"
var world: Node

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/").trim_suffix("\\") + "/"
	DirAccess.make_dir_recursive_absolute(out_dir if out_dir.is_absolute_path() else ProjectSettings.globalize_path(out_dir))
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	if not MHGame.start_pit_prototype():
		print("no pit start"); quit(1); return
	world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 60: await process_frame
	world._intro_stage = "done"
	world.day_night.time_scale = 0.0
	world.day_night.set_hour(12.5)
	await _shot("checklist_start")   # where you start, with the playtest checklist (§10)
	# The pit: its little tube's mouth (GAR-Y's way) and the rubble slope out.
	var pit = world.pit_site
	var pt := {}
	for cave in MHCaves.caves(): if str(cave.id) == "pit_tube": pt = cave
	if not pt.is_empty():
		var m: Vector3 = (pt.points as PackedVector3Array)[0]
		var away: Vector2 = (Vector2(m.x, m.z) - pit.centre).normalized()
		_stand(Vector2(m.x, m.z) - away * 6.0, pit.floor_y, m + Vector3.UP * .5)
		await create_timer(1.0).timeout
		await _shot("pit_tube_mouth")
	_stand(pit.centre + Vector2(0, 4.0), pit.floor_y, Vector3(pit.centre.x, pit.rim_y, pit.centre.y - 20.0))
	await create_timer(1.0).timeout
	await _shot("pit_slope_out")
	var tube := {}
	for cave in MHCaves.caves(): if str(cave.id) == "skylight_tube": tube = cave
	if tube.is_empty():
		print("no tube"); quit(1); return
	var points: PackedVector3Array = tube.points
	var sky: Vector2 = world.pit_site.sky_centre
	var mouth := Vector2(points[0].x, points[0].z)
	var dir := (Vector2(points[4].x, points[4].z) - mouth).normalized()
	# 1. The skylight's floor, the mouth ahead.
	_stand(sky - dir * 3.0, world.pit_site.sky_floor_y, Vector3(points[3].x, points[3].y + 1.6, points[3].z))
	await _shot("tube_mouth")
	world.player.set_flashlight_enabled(true)
	# 2. 30 m in, by lamplight.
	var k30 := 15
	_stand(Vector2(points[k30].x, points[k30].z), points[k30].y, points[k30 + 6] + Vector3.UP * 1.5)
	await _shot("tube_30m")
	# 3. The vein, on the right-hand wall.
	var kv := int(tube.finds[0].point)
	var right := MHCaves._normal(tube, kv)   # the vein's side (caves.gd _add_vein: the ring's + side)
	var eye := Vector2(points[kv - 2].x, points[kv - 2].z) - right * 1.6
	_stand(eye, points[kv - 2].y, Vector3(points[kv].x + right.x * float(tube.half[kv]), points[kv].y + 1.3, points[kv].z + right.y * float(tube.half[kv])))
	await create_timer(1.5).timeout
	await _shot("tube_vein")
	# 4. The choke.
	var gate: PackedVector2Array = tube.gates[0].points
	var mid := gate[gate.size() / 2]
	var kc := 75   # the choke is 150 m in, a point every 2 m
	var back := (mid - Vector2(points[kc - 4].x, points[kc - 4].z)).normalized()
	var at := mid - back * 7.0
	var y := MHCaves.floor_at(Vector3(at.x, points[kc - 4].y + 1.0, at.y))
	_stand(at, y if not is_nan(y) else points[kc - 4].y, Vector3(mid.x, (y if not is_nan(y) else points[kc - 4].y) + 1.2, mid.y))
	await create_timer(1.0).timeout
	await _shot("tube_choke")
	# 5. After the night quake: the choke slumped open.
	root.find_child("Caves", true, false).open_gate("tube_choke")
	await create_timer(1.0).timeout
	await _shot("tube_open")
	# 6. The warm floor and the thicker vein past it.
	var kd := int(tube.finds[2].point)
	var k2 := int(tube.finds[1].point)
	var side := MHCaves._normal(tube, k2)
	_stand(Vector2(points[k2 - 3].x, points[k2 - 3].z) - side * 1.4, points[k2 - 3].y, Vector3(points[k2].x + side.x * float(tube.half[k2]), points[k2].y + 1.3, points[k2].z + side.y * float(tube.half[k2])))
	await create_timer(1.0).timeout
	await _shot("tube_deep_vein")
	_stand(Vector2(points[kd - 4].x, points[kd - 4].z), points[kd - 4].y, points[mini(kd + 4, points.size() - 1)] + Vector3.UP * 1.2)
	await create_timer(1.0).timeout
	await _shot("tube_deep")
	quit()

func _stand(at: Vector2, floor_y: float, look: Vector3) -> void:
	var p: Node3D = world.player
	p.global_position = Vector3(at.x, floor_y + .1, at.y)
	p.look_at(Vector3(look.x, p.global_position.y, look.z))
	var head: Node3D = p.get_node("Head")
	var eye: Vector3 = head.global_position
	head.rotation.x = atan2(look.y - eye.y, Vector2(look.x - eye.x, look.z - eye.z).length())

func _shot(shot_name: String) -> void:
	for i in 20: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")
	print("shot ", shot_name)
