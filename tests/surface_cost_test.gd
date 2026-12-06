extends SceneTree

# 6 Dec playtest, "no free objects": outdoor props take iron and salvage as
# you place them and give them back when taken back; the Print Shop's box
# holds the intake and the EVA station, not the radio or the salvage tub.
# Run with: godot --headless --path . --script res://tests/surface_cost_test.gd
const BUILD_RULES := preload("res://scripts/build_rules.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	load("res://scripts/mars_world.gd").new_game_opening = 5
	MHGame.site_id = "region"; MHGame.game_mode = "survival"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	var b: BuildController = world.builder
	_check(MHMaterials.on(), "the material rules are on")
	_check(BUILD_RULES.KIT.is_empty(), "no free furniture in Walker 1's kit")
	MHChapterOne.stock = {}; MHChapterOne.unpacked = {}
	BUILD_RULES.unpack_print_shop()
	_check(int(MHChapterOne.stock.get("fabricator", 0)) == 1 and int(MHChapterOne.stock.get("regolith_intake", 0)) == 1 and int(MHChapterOne.stock.get("eva_station", 0)) == 1, "the box: Print Shop, intake, EVA station (%s)" % str(MHChapterOne.stock))
	_check(not MHChapterOne.stock.has("base_radio") and not MHChapterOne.stock.has("salvage_tub"), "the radio and salvage tub are printed now")
	_check(MHChapterOne.plan_known("base_radio") and MHChapterOne.plan_known("salvage_tub"), "and their plans are known")

	var at: Vector3 = world.lander.global_position + Vector3(25, 0, 25)
	at.y = b._terrain_height(at)
	MHMaterials.metal_kg = 0.0; MHMaterials.salvage_kg = 0.0
	_check(b.surface_invalid_reason("path_beacon", at).begins_with("Needs"), "no iron, no beacon (%s)" % b.surface_invalid_reason("path_beacon", at))
	MHMaterials.metal_kg = 10.0; MHMaterials.salvage_kg = 10.0
	_check(b.surface_invalid_reason("path_beacon", at).is_empty(), "with iron it fits (%s)" % b.surface_invalid_reason("path_beacon", at))
	_check(b.place_surface_equipment("path_beacon", at, 0.0, b.surface_visual("path_beacon", at, 0.0)), "placed")
	_check(is_equal_approx(MHMaterials.metal_kg, 9.0) and is_equal_approx(MHMaterials.salvage_kg, 9.0), "it took 1 kg iron and 1 kg salvage (%.1f, %.1f)" % [MHMaterials.metal_kg, MHMaterials.salvage_kg])
	var pid := str(b.placed_surface[-1].placement_id)
	_check(b.remove_surface_equipment(pid), "taken back")
	_check(is_equal_approx(MHMaterials.metal_kg, 10.0) and is_equal_approx(MHMaterials.salvage_kg, 10.0), "and given back")
	var groups: Array = world.surface_builder._wheel_groups()
	var beacon := {}
	for g in groups:
		for item in g.items:
			if str(item.id) == "path_beacon": beacon = item
	_check(str(beacon.get("line", "")).contains("iron"), "the wheel shows its cost (%s)" % str(beacon.get("line", "")))
	print("surface_cost_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
