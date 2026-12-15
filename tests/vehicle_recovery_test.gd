extends SceneTree

# Run with: godot --headless --path . --script res://tests/vehicle_recovery_test.gd
# docs/archive/design-notes/vehicle-recovery.md (24 Nov): a crashed buggy with no Garage and no
# spares kits still has a way home. Its field repair kit splints it (it limps
# at reduced speed); spares kits fix it for good; G radios GAR-Y to tow it
# beside the lander when there's no Garage; left far off for hours, GAR-Y
# fetches it; the emergency air bottle opens only when your air is low.

func _initialize() -> void:
	MHGame.site_id = "region_plains"
	MHGame.save_directory = "user://test_habitats"
	MHGame.game_mode = "survival"
	MHGame.pending_save_state = {"site_id": "region_plains", "builder": {}}
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 20: await process_frame
	world.set_tutorial_mode("off")
	world.day_night.set_hour(12.0); world.day_night.frozen = true
	var player: Node3D = world.player
	var suit: Node = world.suit
	if world.opening_days != null: world.opening_days.chapter = 99
	world._sync_crew_rover()
	for i in 5: await process_frame
	var buggy: Node3D = world.buggy
	assert(buggy != null, "A buggy out in the land.")
	buggy.global_position = world._flat_spot(Vector3(40, 0, 40)) + Vector3.UP * .05
	buggy._fixed(80.0)
	player.global_position = buggy.global_position + Vector3(-2.5, .3, 0)
	for i in 5: await physics_frame

	# A crash, no spares: the field repair kit splints it.
	MHChapterOne.stock["spares_kit"] = 0
	buggy._wreck_here("hit")
	assert(bool(buggy.wrecked) and str(buggy.repair) == "crash", "Crashed.")
	assert(str(buggy.interaction_prompt().get("primary", "")).contains("field repair kit"), "No spares: the prompt offers the field repair kit (%s)." % str(buggy.interaction_prompt()))
	assert(buggy.interact(), "The kit splints it.")
	assert(not bool(buggy.wrecked) and bool(buggy.limping) and int(buggy.repair_kits) == 0, "Driveable, limping, kit used.")
	assert(absf(buggy.top_speed() - buggy._max_speed * buggy.LIMP_SHARE) < .01, "It limps at %d%% speed (%.1f)." % [roundi(buggy.LIMP_SHARE * 100.0), buggy.top_speed()])
	assert(buggy.find_child("FieldRepairKit_PLACEHOLDER", true, false) != null, "The placeholder kit shows on it.")
	# Spares kits fix it for good (G beside it).
	MHChapterOne.stock["spares_kit"] = 3
	assert(buggy.interact_tertiary(), "G with spares kits fixes it properly.")
	assert(not bool(buggy.limping) and absf(buggy.top_speed() - buggy._max_speed) < .01, "Full speed again.")
	for i in 2: await process_frame
	assert(buggy.find_child("FieldRepairKit_PLACEHOLDER", true, false) == null, "The splint's gone.")

	# A second crash, no spares and no kit: G radios GAR-Y, towed beside the lander (no Garage).
	MHChapterOne.stock["spares_kit"] = 0
	buggy._wreck_here("hit")
	assert(not buggy.interact(), "No kit and no spares: nothing to fix it with here.")
	assert(buggy.interact_tertiary() and not (buggy.tow as Dictionary).is_empty(), "G: GAR-Y comes to tow it, with no Garage.")
	var to: Vector3 = buggy.tow.to
	var lander: Vector3 = world.lander.global_position
	assert(Vector2(to.x - lander.x, to.z - lander.z).length() < 40.0, "Towed to beside the lander (%.0f m off)." % Vector2(to.x - lander.x, to.z - lander.z).length())
	buggy.tow = {}

	# Left far off for hours: GAR-Y fetches it by itself.
	player.global_position = buggy.global_position + Vector3(300, 0, 0)
	buggy._left_hours = 0.0
	buggy._left_hour = 10.0
	MHGame.sol_hour = 17.0
	buggy._tick_left()
	assert(not (buggy.tow as Dictionary).is_empty(), "Left 7 hours, 300 m off: GAR-Y fetches it.")

	# The emergency bottle: only when your air is low.
	buggy.tow = {}
	buggy._fixed(80.0)
	player.global_position = buggy.global_position + Vector3(-2.5, .3, 0)
	suit.o2 = .8
	buggy.spare_air = buggy.SPARE_AIR_H
	suit.top_up_from_rover(buggy)
	assert(is_equal_approx(float(buggy.spare_air), buggy.SPARE_AIR_H), "Air at 80%: the bottle stays shut.")
	suit.o2 = .1
	var note: String = suit.top_up_from_rover(buggy)
	assert(float(buggy.spare_air) < buggy.SPARE_AIR_H and float(suit.o2) > .1, "Air at 10%: the bottle opens.")
	assert(note.contains("emergency bottle"), "It says so: %s" % note)

	print("Vehicle recovery test passed: the field repair kit splints a crash (limping, placeholder shown), spares kits fix it for good, G tows it beside the lander with no Garage, a wreck left far off gets fetched, and the buggy's emergency air opens only when you're low.")
	quit()
