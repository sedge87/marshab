extends SceneTree

## Screenshots of the Lab's four instrument screens mid-play
## (docs/lab-minigames.md), windowed:
##   godot --path . --script res://tools/lab_look.gd -- [out_dir]

const LAB_READS := preload("res://scripts/lab_reads.gd")
var out_dir := "user://lab_look/"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/").trim_suffix("\\") + "/"
	DirAccess.make_dir_recursive_absolute(out_dir if out_dir.is_absolute_path() else ProjectSettings.globalize_path(out_dir))
	var tube := {"id": 3, "kind": "ice_core", "unit": "tube_ice", "purity": .9, "intact": true}
	var band := {"id": 4, "kind": "ice_core", "unit": "pit_ice_band", "purity": .45, "intact": false}
	var basalt := {"id": 5, "kind": "rock", "rock": "basalt"}
	await _shot("core", tube, func(g):
		for i in 60:
			g._moved = .006
			g.step(.05)
			if i % 9 == 4: g.marks.append(g.lamp))
	await _shot("micro", basalt, func(g):
		g.focus = g.focus_at + .03
		g.angle = 35.0
		g.named.append({"grain": g.targets[0], "said": str(g.grains[g.targets[0]].mineral)}))
	await _shot("spectrum", band, func(g):
		for i in 60:
			g._moved = .011
			g.step(.05)
		g.amounts["ice"] = .3
		g.amounts["dust"] = .5
		g.chosen = 1)
	await _shot("oven", band, func(g):
		g.start_bake()
		g._finish_bake()
		g.cursor = float(g.shown(g.truth.peaks[0]).t)
		g.labels[str(g.truth.peaks[0].gas)] = g.cursor)
	quit()

func _shot(id: String, record: Dictionary, play: Callable) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1000, 620)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var game: Control = LAB_READS.make_game(id, record)
	vp.add_child(game)
	await process_frame
	play.call(game)
	game.queue_redraw()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out_dir + "lab_" + id + ".png")
	print("shot ", id)
	vp.queue_free()
