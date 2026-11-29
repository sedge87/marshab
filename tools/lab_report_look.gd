extends SceneTree

## A screenshot of the lab report for a made-up ice core (29 Nov):
##   godot --path . --script res://tools/lab_report_look.gd -- [out_dir]

const LAB_READS := preload("res://scripts/lab_reads.gd")
var out_dir := "user://lab_look/"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/").trim_suffix("\\") + "/"
	var record := {"id": 3, "kind": "ice_core", "unit": "tube_ice", "purity": .9, "intact": true, "x": 0.0, "z": 0.0, "rx": 0.0, "rz": 0.0,
		"reads": {"core": {"q": .9, "bands": 14, "storms": 1, "tied": true, "spread": 1},
			"spectrum": {"q": .7, "ice": .91, "salty": false, "spread": .05, "shares": {"ice": .91, "dust": .06, "perchlorate": .03}},
			"oven": {"q": .35, "gases": ["water", "perchlorate"], "of": 2}}}
	var said: Array = LAB_READS.messages(record, ["core", "spectrum", "oven"], 10.0)
	said.append({"id": "lead", "discovery": "layered_sediments", "title": "", "text": ""})
	MHSamples.leads["layered_sediments"] = 1.0
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var report: Control = preload("res://scripts/lab_report.gd").new().setup(record, said)
	vp.add_child(report)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out_dir + "lab_report.png")
	print("shot report")
	quit()
