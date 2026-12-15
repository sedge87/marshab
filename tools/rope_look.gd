extends SceneTree

## Screenshots of a rope rigged on the full pit's west lip (docs/archive/design-notes/pit-prototype.md
## §13), windowed: down it from the lip, up it from the floor with its coil, the
## sheath close up, and hanging on it in first person.
##   godot --path . --script res://tools/rope_look.gd -- [out_dir]

const PIT_WALLS := preload("res://scripts/pit_walls.gd")

var out_dir := "user://rope_look/"
var world: Node
var camera: Camera3D

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/").trim_suffix("\\") + "/"
	DirAccess.make_dir_recursive_absolute(out_dir if out_dir.is_absolute_path() else ProjectSettings.globalize_path(out_dir))
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	MHGame.site_id = "region"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}
	MHGame.pit_prototype = true; MHGame.landing_target = Vector2.INF; MHGame.colony_name = "Look"
	MHGame._settings["gary_autonomy"] = false
	world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	world._intro_stage = "done"
	world.day_night.time_scale = 0.0
	world.day_night.set_hour(10.5)
	if world.get("pda") != null and world.pda.has_method("close"): world.pda.close()
	var pit = world.pit_site
	var ropes = world.rope_routes
	var spot: Vector2 = pit.to_site(Vector2(24, -19.4))
	var anchor := Vector3(spot.x, PIT_WALLS.ground(spot.x, spot.y), spot.y)
	ropes.add_line_kit()
	ropes._strike(anchor)
	var kit: Node = world.get("field_kit")
	if kit != null: kit.select(5)
	await ropes._set_anchor(anchor)
	var r: Dictionary = ropes.routes[0]
	var sim = ropes._sims[str(r.id)]
	var inward: Vector3 = ropes._inward_of(r)
	var side := inward.cross(Vector3.UP)
	var top: Vector3 = r.top
	var foot: Vector3 = sim.point(sim.point_count() - 1)
	camera = Camera3D.new()
	camera.fov = 70.0
	world.add_child(camera)
	camera.make_current()
	var player: Node3D = world.player
	player.global_position = top - inward * 30.0 + Vector3.UP * 30.0   # out of the shots
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _shot("rope_down_from_lip", top - inward * 1.2 + side * 1.4 + Vector3.UP * 1.7, top + inward * 4.0 + Vector3.DOWN * 6.0)
	await _shot("rope_up_from_floor", foot + inward * 6.0 + side * 3.0 + Vector3.UP * 1.6, (top + foot) * .5)
	await _shot("rope_coil", foot + inward * 1.4 + side * .9 + Vector3.UP * 1.1, foot + inward * .3)
	var mid: Vector3 = sim.point(sim.point_count() / 3)
	await _shot("rope_close", mid + inward * .5 + side * .25 + Vector3.UP * .1, mid)
	# Hanging on it, in first person: clipped on and part way down.
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.global_position = top - inward * 1.5 + Vector3.UP * 1.0
	await ropes.clip_on(r.id, true)
	var head := player.get_node("Head") as Node3D
	head.rotation.x = deg_to_rad(-55.0)
	Input.action_press("move_forward")
	while ropes._s < ropes._total * .4: await physics_frame
	Input.action_release("move_forward")
	for i in 60: await physics_frame
	(player.get_node("Head/Camera3D") as Camera3D).make_current()
	head.rotation.x = deg_to_rad(-35.0)
	await _shot("rope_hanging_down", Vector3.INF, Vector3.INF)
	head.rotation.x = deg_to_rad(55.0)
	await _shot("rope_hanging_up", Vector3.INF, Vector3.INF)
	quit()

func _shot(shot_name: String, from: Vector3, to: Vector3) -> void:
	if from != Vector3.INF:
		camera.make_current()
		camera.global_position = from
		camera.look_at(to, Vector3.UP)
	for layer in root.find_children("*", "CanvasLayer", true, false): (layer as CanvasLayer).visible = false
	for i in 20: await process_frame
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")
	print("shot ", shot_name)
