extends SceneTree

## The Lab's instruments in the world (docs/lab-minigames.md): the Pit
## prototype's base, a tube-ice sample in hand, sitting down at the
## spectrometer bench. Screenshots before, at the instrument, and after.
##   godot --path . --script res://tools/lab_station_look.gd -- [out_dir]

var out_dir := "user://lab_look/"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/").trim_suffix("\\") + "/"
	DirAccess.make_dir_recursive_absolute(out_dir if out_dir.is_absolute_path() else ProjectSettings.globalize_path(out_dir))
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	if not MHGame.start_pit_prototype():
		print("no pit start"); quit(1); return
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 60: await process_frame
	var station: Node3D = null
	for node in root.find_children("*", "Node3D", true, false):
		if node.has_meta("interior_placement_id") and str(node.get_meta("equipment_id", "")) == "science_workbench":
			station = node
			break
	if station == null:
		print("no spectrometer"); quit(1); return
	var front := station.global_transform * Vector3(0, 0, -1.3)
	world.player.global_position = Vector3(front.x, station.global_position.y + .05, front.z)
	world.player.look_at(Vector3(station.global_position.x, world.player.global_position.y, station.global_position.z))
	for layer in root.find_children("*", "CanvasLayer", true, false): if layer != world.overlay_layer: (layer as CanvasLayer).visible = false
	var record := {"id": 900, "kind": "ice_core", "unit": "tube_ice", "purity": .9, "intact": true, "x": 0.0, "z": 0.0, "rx": -1220.0, "rz": 1173.0, "sol": 2, "hours": 30.0, "analysed": false, "findings": []}
	MHSamples.store.append(record)
	var bench: String = str(MHSamples.benches(world.builder)[0].key)
	MHSamples.start_hand(bench, 900)
	await _shot("lab_before")
	var tools: Node = get_first_node_in_group("sample_tools")
	tools._at_bench(station)
	await create_timer(1.2).timeout
	var view: Control = world.monitor
	view._keep()   # past the core reader (not played: no read kept)
	await create_timer(.3).timeout
	var game: Control = view.games[view.index]
	for i in 50:
		game._moved = .02
		game.step(.05)
	game.amounts["ice"] = .8
	game.amounts["dust"] = .1
	await _shot("lab_at_spectrometer")
	game.handle(_enter())
	await create_timer(.3).timeout
	view._keep()
	await create_timer(.5).timeout
	await _shot("lab_at_oven")
	view._leave()
	await create_timer(1.0).timeout
	print("hand reads: ", MHSamples.hand.get("reads", {}).keys(), " done: ", MHSamples.hand.get("done", []))
	await _shot("lab_after")
	quit()

func _enter() -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_ENTER
	e.pressed = true
	return e

func _shot(shot_name: String) -> void:
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")
	print("shot ", shot_name)
