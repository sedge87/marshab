extends SceneTree

## Screenshots of the Lab's four instrument screens mid-play
## (docs/archive/design-notes/lab-minigames.md), windowed:
##   godot --path . --script res://tools/lab_look.gd -- [out_dir]

const LAB_READS := preload("res://scripts/lab_reads.gd")
var out_dir := "user://lab_look/"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/").trim_suffix("\\") + "/"
	DirAccess.make_dir_recursive_absolute(out_dir if out_dir.is_absolute_path() else ProjectSettings.globalize_path(out_dir))
	var tube := {"id": 3, "kind": "ice_core", "unit": "tube_ice", "purity": .9, "intact": true}
	var band := {"id": 4, "kind": "ice_core", "unit": "pit_ice_band", "purity": .45, "intact": false}
	var basalt := {"id": 5, "kind": "rock", "rock": "basalt"}
	for id in ["core", "micro", "spectrum", "oven"]:
		await _shot("brief_" + id, id, basalt if id == "micro" else band, Callable(), false)
	await _shot("core_saw", "core", tube, func(g):
		g._steering = true
		for i in 30:
			g.push = 1.0
			g.blade = minf(g.blade + .01, .45)
			g.spin += .3
			g._spray(.05))
	await _shot("core_log", "core", tube, func(g):
		g.phase = "log"
		for i in 6: g.logged[i] = g.types[i]
		g.cursor = float(g.truth.bands[6].x)
		g.push_button("storm"))
	await _shot("core_match", "core", tube, func(g):
		g.phase = "log"
		for i in g.truth.bands.size(): g.logged[i] = g.types[i]
		g._to_match())
	await _shot("micro_grind", "micro", basalt, func(g):
		for i in 20:
			g._moved = 40.0
			g.step(.05))
	await _shot("micro_id", "micro", basalt, func(g):
		g.thickness = 30.0
		g._to_count()
		g.push_button("olivine"))
	await _shot("spectrum", "spectrum", band, func(g):
		for i in 60:
			g._moved = .011
			g.step(.05)
		g.amounts["ice"] = .3
		g.amounts["dust"] = .5
		g.chosen = 1)
	await _shot("oven_ramp", "oven", band, func(g): pass)
	await _shot("oven_read", "oven", band, func(g):
		g.start_bake()
		g._finish_bake()
		g.cursor = float(g.shown(g.truth.peaks[0]).t)
		g.labels[str(g.truth.peaks[0].gas)] = g.cursor
		g.push_button("perchlorate"))
	quit()

func _shot(name: String, id: String, record: Dictionary, play: Callable, begin := true) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1000, 620)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var game: Control = LAB_READS.make_game(id, record)
	vp.add_child(game)
	await process_frame
	if begin:
		game.start_from_briefing()
		play.call(game)
	game.queue_redraw()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out_dir + "lab_" + name + ".png")
	print("shot ", name)
	vp.queue_free()
