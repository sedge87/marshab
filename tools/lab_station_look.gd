extends SceneTree

## The Lab's stations in the world (docs/archive/design-notes/lab-minigames.md §6): the Pit
## prototype's Lab with its four stations and the display case, a tube-ice
## sample at the saw's light table, and a close look in the case.
##   godot --path . --script res://tools/lab_station_look.gd -- [out_dir]

var out_dir := "user://lab_look/"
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
	for layer in root.find_children("*", "CanvasLayer", true, false): if layer != world.overlay_layer: (layer as CanvasLayer).visible = false
	# The room: from the Lab's south corners, looking across at the stations.
	_stand(Vector3(95.4, 0, -4.9), Vector3(99.0, 0, -9.2))
	await _shot("lab_room")
	_stand(Vector3(99.6, 0, -4.9), Vector3(95.2, 0, -8.6))
	await _shot("lab_room_west")
	# A tube-ice sample in hand, at the saw's light table.
	var record := {"id": 900, "kind": "ice_core", "unit": "tube_ice", "purity": .9, "intact": true, "x": 0.0, "z": 0.0, "rx": -1220.0, "rz": 1173.0, "sol": 2, "hours": 30.0, "analysed": false, "findings": []}
	MHSamples.store.append(record)
	var bench: String = str(MHSamples.benches(world.builder)[0].key)
	print("bench stations: ", MHSamples.benches(world.builder)[0])
	MHSamples.start_hand(bench, 900)
	var tools: Node = get_first_node_in_group("sample_tools")
	var saw := _station("rock_saw")
	_stand_at(saw)
	tools._at_station("rock_saw", saw)
	await create_timer(1.2).timeout
	await _shot("lab_at_saw")
	world.monitor._leave()
	await create_timer(1.0).timeout
	# Analysed samples in the display case.
	record.analysed = true
	record.reads = {"core": {"q": .92, "bands": 14, "spread": 1, "storms": 2}, "spectrum": {"q": .85, "ice": .9, "salty": false, "spread": .05, "shares": {"ice": .9, "dust": .1}}}
	MHSamples.store.append({"id": 901, "kind": "rock", "rock": "basalt", "unit": "plains_basalt", "sol": 1, "hours": 10.0, "analysed": true, "findings": []})
	MHSamples.store.append({"id": 902, "kind": "regolith", "unit": "plains_basalt", "sol": 1, "hours": 12.0, "analysed": true, "findings": []})
	MHSamples.found["clean_tube_ice"] = {"hours": 40.0, "sol": 2, "sample": 900, "replied": false}
	MHSamples.hand = {}
	var case_node := _station("sample_display_case")
	await create_timer(1.5).timeout
	_stand_at(case_node)
	await _shot("lab_case")
	tools.claim(case_node, "interact")
	await create_timer(1.0).timeout
	await _shot("lab_case_look")
	quit()

func _station(id: String) -> Node3D:
	for node in root.find_children("*", "Node3D", true, false):
		if node.has_meta("interior_placement_id") and str(node.get_meta("equipment_id", "")) == id: return node
	return null

func _stand(at: Vector3, look: Vector3) -> void:
	var y: float = world.player.global_position.y
	var any := _station("science_workbench")
	if any != null: y = any.global_position.y + .05
	world.player.global_position = Vector3(at.x, y, at.z)
	world.player.look_at(Vector3(look.x, y, look.z))

func _stand_at(station: Node3D) -> void:
	var front := station.global_transform * Vector3(0, 0, -1.5)
	_stand(front, station.global_position)

func _shot(shot_name: String) -> void:
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")
	print("shot ", shot_name)
