extends SceneTree

## Screenshots of the Depot's screen close up: the jump pack's leads, its
## dial, the woken screen with its power path, the pre-charge, and the
## solar string with its dust (scripts/machine_view.gd).
##   godot --path . --script res://tools/machine_view_look.gd -- [out_dir]

var out_dir := "user://machine_view_look/"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	MHGame.save_directory = "user://machine_view_look_saves"
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	MHGame.site_id = "region"; MHGame.set_mode("survival"); MHGame.pending_save_state = {}
	MHGame.landing_target = Vector2.INF; MHGame.pit_prototype = false
	MHChapterOne.reset()
	MHRepairKit.reset()
	load("res://scripts/mars_world.gd").new_game_opening = 5
	var world: Node = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	var wake = get_first_node_in_group("wake_up")
	if wake != null: wake.unbuckle()
	MHGame.sol_hour = 10.0
	var op = world.outposts
	var d: MHMachine = op.pad_power
	var display: Node3D = op.depot.pieces.display
	world.player.global_position = display.to_global(Vector3(0, .2, -1.4))
	await create_timer(1.0).timeout
	display.interact()
	await create_timer(1.2).timeout
	var view = world.monitor
	world.overlay_layer.visible = true   # (the first-step moment hid it: we teleported out)
	view._booted = view.BOOT_NEED
	await create_timer(1.2).timeout
	await _shot("1_woken_path")
	view.close_now()
	await create_timer(.8).timeout
	# Reseated: the power unit's through; the batteries want a jump.
	d.mend("conn")
	d.tick(.1)
	display.interact()
	await create_timer(1.2).timeout
	view = world.monitor
	view._start_precharge()
	view._bus = 41.0
	await create_timer(.4).timeout
	await _shot("2_jump")
	view.close_now()
	await create_timer(.8).timeout
	# The slate's repair card.
	world.pda.open("notes")
	await create_timer(1.2).timeout
	await _shot("3_card")
	world.pda.close()
	await create_timer(.5).timeout
	# The cable joint on the mast's base.
	var gen: Node3D = op.depot.pieces.conn
	for layer in world.find_children("*", "CanvasLayer", true, false): (layer as CanvasLayer).visible = false
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	cam.global_position = gen.to_global(Vector3(-4, 3.2, -6))
	cam.look_at(gen.global_position + Vector3(0, .3, 0))
	await create_timer(1.0).timeout
	await _shot("4_cable_joint")
	quit()

func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")
	print("shot ", shot_name)
