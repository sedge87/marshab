extends SceneTree

# Run with: godot --headless --path . --script res://tests/geology_library_test.gd
# and again with `-- --no-geology-library` for the baseline.
# The Outpost One geology library (assets/terrain_library): its 16 scatter
# rocks join the region's Terrain3D mesh bank after the old decor rocks
# (none overwritten), 5 ground slots wear its materials, and the region
# scatter lays its rocks by geology unit. Off, the region is as it was.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

func _initialize() -> void:
	MHGame.site_id = "region_plains"; MHGame.game_mode = "survival"
	MHGame.base_site = {}
	MHGame.pending_save_state = {}
	var on := MHSiteTerrain.geology_library()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	var terrain: Terrain3D = world.find_children("*", "Terrain3D", true, false)[0]
	var assets := terrain.assets
	var old := MHSiteTerrain.ROCK_MODELS.size()
	# The old rocks keep their slots.
	for index in old:
		assert(assets.get_mesh_asset(index).name == MHSiteTerrain.ROCK_MODELS[index], "Slot %d is still %s." % [index, MHSiteTerrain.ROCK_MODELS[index]])
	var scatter: Array = (JSON.parse_string(FileAccess.get_file_as_string(MHSiteTerrain.GEOLOGY_LIBRARY + "manifest.json")) as Array).filter(func(e): return e.usage == "scatter")
	var slots: Dictionary = OriginalMarsEnvironment.library_slots()
	if not on:
		assert(assets.get_mesh_count() == old and slots.is_empty(), "Off: only the old rocks (%d)." % assets.get_mesh_count())
	else:
		assert(assets.get_mesh_count() == old + scatter.size(), "On: %d old and %d library rocks (%d)." % [old, scatter.size(), assets.get_mesh_count()])
		for entry in scatter:
			assert(slots.has(entry.id) and int(slots[entry.id]) >= old, "%s has its own slot after the old rocks." % entry.id)
			assert(assets.get_mesh_asset(int(slots[entry.id])).name == entry.id, "Slot %d holds %s." % [slots[entry.id], entry.id])
	# Ground: the re-dressed slots wear the library's maps, the others the region's.
	var names: Array = MHSiteTerrain.RegionTerrain.texture_names()
	var swapped := 0
	for index in names.size():
		var tex := assets.get_texture_asset(index)
		assert(tex != null and tex.albedo_texture != null and tex.normal_texture != null, "Ground slot %d (%s) has its maps." % [index, names[index]])
		if on and MHSiteTerrain.LIBRARY_GROUND.has(names[index]):
			var lib_path := MHSiteTerrain.GEOLOGY_LIBRARY + "ground/%s_albedo_height.png" % MHSiteTerrain.LIBRARY_GROUND[names[index]]
			var made: Array = OriginalMarsEnvironment._mipmapped_cache.keys().filter(func(k): return str(k).begins_with(lib_path) and OriginalMarsEnvironment._mipmapped_cache[k] == tex.albedo_texture)
			assert(not made.is_empty(), "%s wears %s." % [names[index], MHSiteTerrain.LIBRARY_GROUND[names[index]]])
			assert(tex.albedo_texture.get_size() == assets.get_texture_asset(0).albedo_texture.get_size(), "%s is the region's texture size." % names[index])
			swapped += 1
	assert(swapped == (MHSiteTerrain.LIBRARY_GROUND.size() if on else 0), "%d ground slots re-dressed." % swapped)
	# The scatter: library rocks laid, each family somewhere, old rocks still about.
	var rocks: Dictionary = OriginalMarsEnvironment._rocks
	assert(not rocks.is_empty(), "The region rocks were laid.")
	var by_mesh: Array = rocks.by_mesh
	var old_laid := 0
	for index in old: old_laid += (by_mesh[index] as Array).size()
	assert(old_laid > 1000, "Old decor rocks still lie about (%d)." % old_laid)
	var laid := {}
	if on:
		for model_name in slots: laid[model_name] = (by_mesh[int(slots[model_name])] as Array).size()
		for family in [["basalt_cobble", "vesicular_block"], ["fallen_keel", "split_roof_slab"], ["channel_lag", "cemented_gravel_block"], ["impact_breccia_block", "ejecta_shard"]]:
			assert(family.any(func(n): return int(laid.get(n, 0)) > 0), "Some of %s are laid." % ", ".join(family))
	print("Geology library test passed (%s): %d mesh slots, %d ground slots re-dressed, %d old rocks, library rocks %s." % ["on" if on else "off", assets.get_mesh_count(), swapped, old_laid, laid])
	quit(0)
