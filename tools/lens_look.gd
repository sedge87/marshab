extends SceneTree

## Screenshots of the slate held as a camera (phase 3, scripts/slate_lens.gd):
## the lens wheel, Spectrum settled on a rock, Scan part-way round the
## pad's lamp posts, Signal turning towards the lost drone, Photo; and the
## corer's neutron counter.
##   godot --path . --script res://tools/lens_look.gd -- [out_dir]

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
var out_dir := "user://lens_look/"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	MHGame.save_directory = "user://lens_look_saves"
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
	world.pda.received = true
	MHGame.sol_hour = 10.0
	var op = world.outposts
	var lens = world.slate_lens
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	world.overlay_layer.visible = true
	# Facing the yard from outside it.
	var rack: Node3D = null
	for n in world.get_tree().get_nodes_in_group("scannable"):
		if str((n as Node).get_meta("scan_id", "")) == "yard_lamp": rack = n
	var centre: Vector3 = lens.scan_centre(rack)
	var stand: Vector3 = centre + rack.global_basis.x.normalized() * 3.2
	stand.y = maxf(MHSiteTerrain.height(stand.x, stand.z), rack.global_position.y)
	_stand(world, stand, centre)
	await create_timer(7.0).timeout   # past the wake-up's fade
	# The wheel.
	lens.raise("photo")
	lens.wheel = true
	lens.wheel_pick = Vector2(0, 90)
	await create_timer(.8).timeout
	await _shot("0_wheel")
	lens.wheel = false
	# Scan, two sides in.
	lens.choose("scan")
	lens.scanning = true
	var have: Array = lens.faces("yard_lamp")
	have[0] = 1.0; have[1] = 1.0
	await create_timer(.8).timeout
	await _shot("1_scan")
	# Closed: the stamp.
	for f in have.size(): have[f] = 1.0
	lens._scan_finish("yard_lamp")
	await create_timer(.6).timeout
	await _shot("1b_scan_done")
	lens.scanning = false
	# Spectrum on a gypsum exposure beside the rack.
	var rock_at: Vector3 = stand + (centre - stand).normalized() * 5.0 + rack.global_basis.z.normalized() * 2.5
	rock_at.y = MHSiteTerrain.height(rock_at.x, rock_at.z)
	var body := StaticBody3D.new()
	world.add_child(body)
	body.global_position = rock_at + Vector3(0, .5, 0)
	MHStandIn.box(body, Vector3(1.4, 1.0, 1.2), Vector3.ZERO, "graphite")
	MHStandIn.box(body, Vector3(1.42, .08, .3), Vector3(0, .1, 0), "white_painted", Vector3(0, 0, .3))
	MHStandIn.collider(body, Vector3(1.4, 1.0, 1.2))
	MHSamples.placed_rocks.append([Vector2(rock_at.x, rock_at.z), 1.0, "gypsum"])
	_stand(world, stand, body.global_position)
	await physics_frame
	print("  spectrum aimed: ", lens.spec_aimed())
	lens.choose("spectrum")
	lens._e_held = true
	for i in 40:
		_stand(world, stand, body.global_position)
		await process_frame
	await _shot("2_spectrum_reading")
	var t0 := Time.get_ticks_msec()
	while not lens.spec_done and Time.get_ticks_msec() - t0 < 6000:
		_stand(world, stand, body.global_position)
		await process_frame
	lens._e_held = false
	await create_timer(.3).timeout
	await _shot("3_spectrum_done")
	# Signal, facing roughly towards the drone, after a turn.
	var drone: Node3D = world.get_node("LostDrone")
	lens.choose("signal")
	var camera := world.player.get_node("Head/Camera3D") as Camera3D
	for k in 48:
		var a := k * TAU / 48.0
		camera.look_at(camera.global_position + Vector3(sin(a), -.05, -cos(a)), Vector3.UP)
		await process_frame
		await process_frame
	var off: Vector3 = drone.global_position - camera.global_position
	camera.look_at(camera.global_position + Vector3(off.x, 0, off.z).normalized() + Vector3(0, -.05, 0), Vector3.UP)
	await create_timer(.3).timeout
	await _shot("4_signal")
	# Photo.
	lens.choose("photo")
	_stand(world, stand, centre)
	await create_timer(.6).timeout
	await _shot("5_photo")
	lens.lower()
	await create_timer(.6).timeout
	# The corer's counter, over the home ice.
	world.corer_counter.fit()
	MHChapterOne.has_corer = true
	world.field_kit.select(0)
	await create_timer(3.0).timeout
	await _shot("6_counter")
	quit()

func _stand(world: Node, at: Vector3, target: Vector3) -> void:
	world.player.global_position = at
	world.player.velocity = Vector3.ZERO
	(world.player.get_node("Head/Camera3D") as Camera3D).look_at(target, Vector3.UP)

func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")
	print("shot ", shot_name)
