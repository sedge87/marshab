extends SceneTree

## Screenshots of the Pit prototype's Collapse pit and tube skylight with
## their rock faces (scripts/pit_walls.gd), windowed: from the west lip, from
## the floor up at the south wall's ice band, and the skylight from its rim.
##   godot --path . --script res://tools/pit_look.gd -- [out_dir]

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

var out_dir := "user://pit_look/"
var world: Node
var camera: Camera3D

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/").trim_suffix("\\") + "/"
	DirAccess.make_dir_recursive_absolute(out_dir if out_dir.is_absolute_path() else ProjectSettings.globalize_path(out_dir))
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	MHGame.site_id = "region"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}
	MHGame.pit_prototype = true; MHGame.landing_target = Vector2.INF; MHGame.colony_name = "Look"
	world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	world._intro_stage = "done"
	world.day_night.time_scale = 0.0
	world.day_night.set_hour(10.5)
	if world.get("pda") != null and world.pda.has_method("close"): world.pda.close()
	for layer in root.find_children("*", "CanvasLayer", true, false): (layer as CanvasLayer).visible = false
	camera = Camera3D.new()
	camera.fov = 70.0
	world.add_child(camera)
	camera.make_current()
	var pit = world.pit_site
	var c: Vector2 = pit.centre
	await _shot("pit_from_west_lip", _at(c + Vector2(-17.5, 1.5), 1.7), _at(c + Vector2(3, 2), -4.0))
	await _shot("pit_from_north", _at(c + Vector2(2, -18), 2.2), _at(c + Vector2(-1, 4), -6.0))
	await _shot("pit_floor_south_wall", Vector3(c.x - 2.0, pit.floor_y + 1.6, c.y - 1.0), Vector3(c.x - 3.0, pit.floor_y + 2.2, c.y + 8.0))
	var s: Vector2 = pit.sky_centre
	if not is_inf(s.x):
		await _shot("skylight_from_rim", _at(s + Vector2(-7.0, 5.0), 1.7), Vector3(s.x + 1.0, pit.sky_floor_y, s.y - 1.0))
		await _shot("skylight_from_afar", _at(s + Vector2(-30.0, 25.0), 1.7), _at(s, 0.0))
	quit()

func _at(p: Vector2, above: float) -> Vector3:
	return Vector3(p.x, MHSiteTerrain.height(p.x, p.y) + above, p.y)

func _shot(shot_name: String, from: Vector3, to: Vector3) -> void:
	camera.global_position = from
	camera.look_at(to, Vector3.UP)
	for layer in root.find_children("*", "CanvasLayer", true, false): (layer as CanvasLayer).visible = false
	for control in root.find_children("*", "Control", true, false):
		if (control as Control).get_parent() is Window or (control as Control).get_parent() is CanvasLayer: (control as Control).visible = false
	for i in 20: await process_frame
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")
	print("shot ", shot_name)
