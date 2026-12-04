extends SceneTree

## The two lockers (asset_packs/outpost_lockers_v1) in Godot with their doors open, lit from the front.
##   godot --path . --script res://tools/locker_look.gd -- out.png
func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.size = Vector2i(1280, 720)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(.3, .3, .3)
	env.environment.ambient_light_color = Color(.8, .8, .8)
	env.environment.ambient_light_energy = .7
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 160, 0)
	root.add_child(sun)
	var xs := {"suit_locker": -1.4, "stores_locker": 1.0}
	for id in xs:
		var s: Node3D = load("res://assets/equipment/outpost_lockers_v1/%s.tscn" % id).instantiate()
		root.add_child(s)
		s.position = Vector3(xs[id], 0, 0)
		await process_frame
		s.call("set_state_key", "door", true)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(-.4, 1.6, -4.2)
	cam.look_at(Vector3(0, 1.0, 0))
	for i in 40: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
