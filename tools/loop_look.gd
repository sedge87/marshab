extends SceneTree

## Loop slice 1's models in Godot (asset_packs/outpost_loop_v1): the lander
## bench and, in front of it, the pickups at their in-game size and a beacon stake.
##   godot --path . --script res://tools/loop_look.gd -- out.png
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
	var bench: Node3D = (load("res://assets/models/loop/lander_bench.glb") as PackedScene).instantiate()
	root.add_child(bench)
	var far := OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "far"
	var ids := ["gypsum_vein", "clay_lump", "magnetite_sand"] if far else ["basalt_chip", "hematite_nodule", "salt_crust", "silica_nodule", "copper_scrap"]
	for i in ids.size():
		var m: Node3D = (load("res://assets/models/loop/%s.glb" % ids[i]) as PackedScene).instantiate()
		root.add_child(m)
		m.scale = Vector3.ONE * 1.6
		m.position = Vector3(.7 - i * .35, 0, -.75)
		if far: m.position.z -= 0.0
	var stake: Node3D = (load("res://assets/models/loop/beacon_stake.glb") as PackedScene).instantiate()
	root.add_child(stake)
	stake.position = Vector3(-1.0, -.06, -.4)
	await process_frame
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(-.3, 1.5, -2.6) if not far else Vector3(.35, .55, -1.55)
	cam.look_at(Vector3(0, .7, 0) if not far else Vector3(.35, 0, -.75))
	for i in 40: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
