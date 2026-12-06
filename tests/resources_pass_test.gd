extends SceneTree
const ITEM_FIELD := preload("res://scripts/item_field.gd")
const FAKE_WORLD := preload("res://tests/resources_pass_world.gd")

# The 6 Dec resources pass (docs/resource-density-2026-12-06.md): rock brought
# into a base is iron at once (no smelter), prints take real seconds, the basics
# cost less iron, and storms and quakes turn up fresh finds near home (saved).
# Run with: godot --headless --path . --script res://tests/resources_pass_test.gd
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame   # the world below has to be in the tree
	MHGame.site_id = "region_plains"; MHGame.set_mode("survival")
	MHChapterOne.reset(); MHChapterOne.older_rules = false
	MHMaterials.reset()
	# Rock is iron at once.
	MHMaterials.metal_kg = 0.0
	MHMaterials.carried["hematite"] = 40.0
	var said := MHMaterials.unload()
	_check(is_equal_approx(MHMaterials.metal_kg, 20.0) and MHMaterials.ore_kg() < .01, "40 kg of haematite is 20 kg of iron the moment it's in (%.1f)" % MHMaterials.metal_kg)
	_check(not said.is_empty() and str(said[0].title).begins_with("Iron in the store"), "and it says so")
	# Too much for the store: the rest waits as rock, then goes in when there's room.
	MHMaterials.metal_kg = MHStores.cap("iron") - 5.0
	MHMaterials.ore = {"hematite": 40.0}
	MHMaterials.to_iron()
	_check(MHMaterials.ore_kg() > 1.0 and MHMaterials.metal_kg <= MHStores.cap("iron") + .01, "a full iron store leaves rock waiting (%.1f kg)" % MHMaterials.ore_kg())
	MHMaterials.metal_kg = 0.0
	MHMaterials.tick(.1, null, false)
	_check(MHMaterials.ore_kg() < .01, "and it goes in once there's room, no smelter, no power")
	# Prints take seconds.
	for id in ["spares_kit", "airlock", "surface_reactor", "crew_chair"]:
		var secs := float(MHChapterOne.plan_cost(id).hours) * MHChapterOne.real_seconds_per_hour()
		_check(secs >= 4.9 and secs <= 20.1, "%s prints in 5-20 s (%.1f)" % [id, secs])
	# The basics cost less iron.
	_check(float(MHChapterOne.plan_cost("airlock").metal_kg) <= 25.0 and float(MHChapterOne.plan_cost("fabricator").metal_kg) <= 20.0, "an airlock and a Print Shop are cheap in iron")
	_check(not MHChapterOne.fabricable().has("smelter"), "the smelter is retired")
	# Storms and quakes turn up finds.
	var world: Node3D = FAKE_WORLD.new()
	root.add_child(world)
	world.lander = Node3D.new()
	world.add_child(world.lander)
	world.lander.position = Vector3(-1560, 0, 1040)
	var field: Node = ITEM_FIELD.new().setup(world, {})
	field.spots = field.make_spots(field._home())
	var fixed: int = field.spots.size()
	field.weather_uncovers("storm")
	var after_storm: int = field.spots.size() - fixed
	_check(after_storm >= 8 and after_storm <= 16 and field.uncovered.size() == after_storm, "a storm leaves two patches (%d pieces)" % after_storm)
	for i in range(fixed, field.spots.size()):
		var d := Vector2(field.spots[i].at.x - world.lander.position.x, field.spots[i].at.z - world.lander.position.z).length()
		if d < ITEM_FIELD.UNCOVER_NEAR - 20.0 or d > ITEM_FIELD.UNCOVER_FAR + 20.0:
			_check(false, "storm finds lie 150-600 m out (%.0f)" % d)
			break
	field.weather_uncovers("quake")
	_check(field.uncovered.size() > after_storm, "a quake leaves one more")
	var saved: Dictionary = field.export_state()
	var again: Node = ITEM_FIELD.new().setup(world, saved)
	_check(again.uncovered.size() == field.uncovered.size(), "what turned up is saved (%d)" % again.uncovered.size())
	for i in 20: field.weather_uncovers("storm")
	var lying: int = field.uncovered.size()
	_check(lying <= ITEM_FIELD.UNCOVER_MAX_LYING + 8, "it never piles up past the cap (%d)" % lying)
	print("resources_pass_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
