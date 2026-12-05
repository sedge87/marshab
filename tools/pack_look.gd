extends SceneTree

## A look at the slate's Pack page (scripts/pack_page.gd) with a few things in
## it: samples, an ice core, parts, rock. Saves a screenshot.
##   godot --path . --script res://tools/pack_look.gd -- [out.png] [locker]
## With "locker", the two-sided screen at a stores locker (step 2).
const MHPack := preload("res://scripts/pack.gd")
const MHLocker := preload("res://scripts/locker.gd")

func _initialize() -> void:
	var out := "user://pack_look.png"
	var two := false
	for arg in OS.get_cmdline_user_args():
		if arg == "locker": two = true
		else: out = arg
	DisplayServer.window_set_size(Vector2i(1280, 800))
	root.size = Vector2i(1280, 800)
	MHChapterOne.reset(); MHSamples.reset(); MHPack.reset(); MHRepairKit.reset(); MHMaterials.reset()
	MHSamples.take("regolith", Vector2(1, 2), 1.0)
	MHSamples.take("rock", Vector2(1, 2), 1.0, {"rock": "basalt"})
	MHSamples.take("ice_core", Vector2(1, 2), 1.0, {"depth_m": 1.4})
	MHRepairKit.add_part("relay")
	MHRepairKit.add_part("bad:relay")
	MHMaterials.carried["hematite"] = 20.0
	var items := preload("res://scripts/items.gd")
	items.reset()
	if not two:
		for k in ["copper", "copper", "silica", "basalt", "gear:boots"]: items.carried.append(k)
	MHPack.sync()
	MHLocker.reset()
	if two:
		MHLocker.ensure("look", "stores_locker")
		MHSamples.take("ice_core", Vector2(4, 2), 1.0, {"depth_m": 2.0})
		MHPack.sync()
		MHLocker.from_pack("look", "s:%d" % int(MHSamples.case_items[-1].id), Vector2i(0, 0), true)
		MHRepairKit.add_part("fuse")
		MHPack.sync()
		MHLocker.from_pack("look", MHPack.items().filter(func(i): return str(i.ref) == "fuse")[0].key, Vector2i(4, 1), false)
		MHMaterials.carried["hematite"] = 30.0
		MHPack.sync()
		MHLocker.from_pack("look", "r:hematite#2", Vector2i(6, 3), false)
		load("res://scripts/pack_page.gd").at_locker = "look"
	var back := ColorRect.new()
	back.color = MHStyle.INK_950
	back.size = Vector2(1280, 800)
	root.add_child(back)
	var page: Control = load("res://scripts/pack_page.gd").new()
	page.theme = MHStyle.theme()
	page.position = Vector2(40, 40)
	page.size = Vector2(1200, 700)
	root.add_child(page)
	page.set("_card", "r:hematite#0")
	page.set("_mouse", Vector2(420, 120) if two else Vector2(200, 200))
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", ProjectSettings.globalize_path(out))
	quit()
