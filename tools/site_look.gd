extends SceneTree

## Screenshots of the graded home sites B and C (their blended edges, 3 Dec).
##   godot --path . --script res://tools/site_look.gd -- [out_dir]

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
var out_dir := "user://site_look/"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	MHGame.save_directory = "user://site_look_saves"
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
	world.player.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(1.0).timeout
	for layer in world.find_children("*", "CanvasLayer", true, false): (layer as CanvasLayer).visible = false
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	var op: Node = world.outposts
	for id in ["B", "C"]:
		var c: Vector3 = op.pad_spot(id)
		for v in [["edge", Vector3(-38, 2.0, 6), Vector3(-10, 0, 0)], ["high", Vector3(-70, 30, -60), Vector3.ZERO]]:
			var p: Vector3 = c + (v[1] as Vector3)
			p.y = MHSiteTerrain.height(p.x, p.z) + (v[1] as Vector3).y
			cam.global_position = p
			var t: Vector3 = c + (v[2] as Vector3)
			t.y = MHSiteTerrain.height(t.x, t.z)
			cam.look_at(t)
			await create_timer(1.5).timeout
			await _shot("site_%s_%s" % [id, v[0]])
	quit()

func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")
	print("shot ", shot_name)
