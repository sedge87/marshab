extends SceneTree

## Screenshots of the modelled cave tubes (scripts/caves.gd ART,
## docs/archive/pit-art-handoff), windowed: the pit tube's mouth from the pit floor and
## inside it at GAR-Y's height, the skylight from its rim and its floor, and
## the skylight tube at the throat, the benches, the vein, the choke and the
## capped far end. MH_CAVE_ART=0 shoots the old generated tubes to compare.
##   godot --path . --script res://tools/cave_art_look.gd -- [out_dir]

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

var out_dir := "user://cave_art_look/"
var world: Node
var camera: Camera3D
var lamp: SpotLight3D

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/").trim_suffix("\\") + "/"
	DirAccess.make_dir_recursive_absolute(out_dir if out_dir.is_absolute_path() else ProjectSettings.globalize_path(out_dir))
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	MHGame.site_id = "region"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}
	MHGame.pit_prototype = true; MHGame.landing_target = Vector2.INF; MHGame.colony_name = "Look"
	var started := Time.get_ticks_msec()
	world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	print("world up in %d ms" % (Time.get_ticks_msec() - started))
	world._intro_stage = "done"
	world.day_night.time_scale = 0.0
	world.day_night.set_hour(11.0)
	if world.get("pda") != null and world.pda.has_method("close"): world.pda.close()
	camera = Camera3D.new()
	camera.fov = 75.0
	camera.near = .05
	world.add_child(camera)
	camera.make_current()
	# A helmet lamp, as in the dark you'd have.
	lamp = SpotLight3D.new()
	lamp.spot_range = 40.0
	lamp.spot_angle = 50.0
	lamp.light_energy = 1.5
	camera.add_child(lamp)
	var pit = world.pit_site
	var caves: Dictionary = {}
	for cave in MHCaves.caves(): caves[str(cave.id)] = cave
	if pit.model_mode:
		var to = pit.to_site
		var o: Vector2 = to.call(Vector2(-6.0, 4.0))
		await _shot("pit_from_entry", Vector3(o.x, pit.rim_y + 1.8, o.y), Vector3(pit.centre.x, pit.floor_y + 2.0, pit.centre.y))
		var q: Vector2 = to.call(Vector2(46.0, -2.0))
		await _shot("pit_from_east", Vector3(q.x, pit.rim_y + 2.5, q.y), Vector3(pit.centre.x, pit.floor_y, pit.centre.y))
		var f: Vector2 = to.call(Vector2(26.0, -6.0))
		var m: Vector2 = to.call(Vector2(27.0, -15.5))
		await _shot("pit_floor_to_scarp", Vector3(f.x, pit.floor_y + 1.7, f.y), Vector3(m.x, pit.floor_y + 2.5, m.y))
		var r: Vector2 = to.call(Vector2(30.0, -4.0))
		var e: Vector2 = to.call(Vector2(30.0, 8.0))
		await _shot("pit_ramp_up", Vector3(r.x, pit.floor_y + 3.5, r.y), Vector3(e.x, pit.rim_y - 3.0, e.y))
		var s1: Vector2 = to.call(Vector2(33.0, -24.0))
		await _shot("pit_slab_from_rim", Vector3(s1.x, pit.rim_y + 1.7, s1.y), Vector3(pit.centre.x, pit.floor_y, pit.centre.y))
	if caves.has("pit_tube"):
		var t: PackedVector3Array = caves.pit_tube.points
		var into := (t[3] - t[0]).normalized()
		var pc: Vector2 = pit.centre
		await _shot("pit_tube_mouth_from_floor", Vector3(pc.x, pit.floor_y + 1.7, pc.y), t[0] + Vector3.UP * .5)
		await _shot("pit_tube_inside", t[4] + Vector3.UP * .55, t[10] + Vector3.UP * .5)
		await _shot("pit_tube_deep", t[18] + Vector3.UP * .55, t[25] + Vector3.UP * .5)
	var s: Vector2 = pit.sky_centre
	if not is_inf(s.x):
		await _shot("skylight_from_afar", _at(s + Vector2(-30.0, 25.0), 1.7), _at(s, 0.0))
		await _shot("skylight_from_rim", _at(s + Vector2(-7.0, 5.0), 1.7), Vector3(s.x + 1.0, pit.sky_floor_y, s.y - 1.0))
	if caves.has("skylight_tube"):
		var c: Dictionary = caves.skylight_tube
		var p: PackedVector3Array = c.points
		await _shot("sky_floor_into_tube", p[0] - (p[4] - p[0]).normalized() * 3.0 + Vector3.UP * 1.7, p[6] + Vector3.UP * 1.5)
		await _shot("sky_tube_looking_back", p[12] + Vector3.UP * 1.7, p[0] + Vector3.UP * 2.5)
		await _shot("sky_tube_benches", p[22] + Vector3.UP * 1.7, p[32] + Vector3.UP * 1.5)
		var vein: int = int(c.finds[0].point)
		var n: Vector2 = MHCaves._normal(c, vein)
		await _shot("sky_tube_vein", p[vein - 4] + Vector3.UP * 1.7 - Vector3(n.x, 0, n.y) * 1.5, p[vein] + Vector3.UP * 1.0 + Vector3(n.x, 0, n.y) * 3.5)
		await _shot("sky_tube_vein_other", p[vein - 4] + Vector3.UP * 1.7 + Vector3(n.x, 0, n.y) * 1.5, p[vein] + Vector3.UP * 1.0 - Vector3(n.x, 0, n.y) * 3.5)
		for v in root.find_children("MagneticVein", "MeshInstance3D", true, false):
			var box := (v as MeshInstance3D).global_transform * (v as MeshInstance3D).get_aabb()
			var mid := box.get_center()
			var k := int(MHCaves._locate(c, Vector2(mid.x, mid.z)).k)
			var from := p[k] + Vector3.UP * 1.6
			print("vein at k%d, %.1f m off the centreline" % [k, Vector2(mid.x, mid.z).distance_to(Vector2(p[k].x, p[k].z))])
			await _shot("vein_close_k%d" % k, from + (from - mid).normalized() * 1.5, mid)
		var gate: int = 75
		await _shot("sky_tube_choke", p[gate - 7] + Vector3.UP * 1.7, p[gate] + Vector3.UP * 1.5)
		if world.pit_site.has_method("night_quake"): world.pit_site.night_quake()
		for i in 10: await process_frame
		await _shot("sky_tube_end", p[p.size() - 8] + Vector3.UP * 1.7, p[p.size() - 1] + Vector3.UP * 1.5)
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
