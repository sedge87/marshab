extends SceneTree

## Slice 6's robot stops in Godot (asset_packs/outpost_stops_v1), with the
## house palette applied as the game does, in a row.
##   godot --path . --script res://tools/stops_look.gd -- out.png
func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1600, 800))
	root.size = Vector2i(1600, 800)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(.55, .38, .28)
	env.environment.ambient_light_color = Color(.85, .75, .7)
	env.environment.ambient_light_energy = .6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 30)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(.6, .38, .26)
	ground.material_override = gm
	root.add_child(ground)
	var xs := {"printer": -11.0, "hauler": -4.5, "walker": -.5, "drone": 3.5, "rover": 7.5, "stakes": 10.5, "fragment": 12.5}
	for id in xs:
		var m: Node3D = (load("res://assets/models/stops/%s.glb" % id) as PackedScene).instantiate()
		root.add_child(m)
		preload("res://scripts/mh_palette.gd").apply(m)
		m.position = Vector3(xs[id], 0, 0)
	await process_frame
	var cam := Camera3D.new()
	root.add_child(cam)
	var close := OS.get_cmdline_user_args().size() > 1
	cam.position = Vector3(-8.0, 3.0, 7.0) if close else Vector3(.5, 7.0, 17.0)
	cam.look_at(Vector3(-9.0, 1.0, 0) if close else Vector3(.5, 1.0, 0))
	for i in 40: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
