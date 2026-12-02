extends SceneTree

## Screenshots of the landing pad yard (pad + beacon, service post, the mast's cable joint).
##   godot --path . --script res://tools/depot_look.gd -- [out_dir]

var out_dir := "user://depot_look/"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	MHGame.save_directory = "user://depot_look_saves"
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	MHGame.site_id = "region"; MHGame.set_mode("survival"); MHGame.pending_save_state = {}
	MHGame.landing_target = Vector2.INF; MHGame.pit_prototype = false
	MHChapterOne.reset()
	load("res://scripts/mars_world.gd").new_game_opening = 5
	var world: Node = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	var wake = get_first_node_in_group("wake_up")
	if wake != null: wake.unbuckle()
	MHGame.sol_hour = 10.0
	var depot: Node3D = world.outposts.depot
	world.player.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(1.0).timeout
	for layer in world.find_children("*", "CanvasLayer", true, false): (layer as CanvasLayer).visible = false
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	var views := [["0_yard", Vector3(-26, 9, 22)], ["1_pad_edge", Vector3(-4, 2.2, 14)], ["2_beacon", Vector3(-2, 2.5, -2)], ["3_low_side", Vector3(16, 1.6, 10)]]
	for v in views:
		var at: Vector3 = depot.ground(v[1])
		cam.global_position = at
		var target: Vector3 = depot.ground(Vector3(-6, 1, -3)) if str(v[0]) == "2_beacon" else depot.ground(Vector3.ZERO)
		cam.look_at(target)
		await create_timer(1.5).timeout
		await _shot(str(v[0]))
	quit()

func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")
	print("shot ", shot_name)
