extends SceneTree

# The food loop (docs/food-loop-rundown.md), phase by phase.
# F1: crew food lockers at the hab outposts, ration packs in wrecks, the
# HabRover as the trip pantry, the low-rations note and the Base page count.
# Run with: godot --headless --path . --script res://tests/food_loop_test.gd
const CF := preload("res://scripts/carry_food.gd")
const ITEMS := preload("res://scripts/items.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHGame.set_mode("survival")
	load("res://scripts/mars_world.gd").new_game_opening = 5
	MHGame.site_id = "region"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	MHChapterOne.reset(); MHChapterOne.older_rules = false
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	ITEMS.carried.clear()

	# ---- F1: crew food lockers ----
	var lockers := []
	for n in world.get_children():
		if str(n.name).begins_with("FoodLocker_"): lockers.append(n)
	_check(lockers.size() == 3, "a crew food locker at each of the three hab outposts (%d)" % lockers.size())
	var locker = lockers[0] if not lockers.is_empty() else null
	if locker != null:
		var had := int(locker.packs)
		_check(str(locker.interaction_prompt().get("primary", "")).begins_with("Take"), "the locker offers its packs")
		locker.interact()
		var got := ITEMS.count("ration")
		_check(got > 0 and int(locker.packs) == had - got, "E takes what fits (%d of %d)" % [got, had])
		_check(int(world.outposts.food_left.get(str(locker.id), -1)) == int(locker.packs), "what's left is saved")
		_check(int((world.outposts.export_state().food_left as Dictionary).get(str(locker.id), -1)) == int(locker.packs), "and goes in the save")

	# ---- F1: the low-rations note ----
	ITEMS.carried.clear()
	world.lifepod.rations = 3
	CF.check_rations(world)
	_check(world.notes.is_open("rations_low"), "five or fewer packs: the low note opens")
	_check(world.notes.get_script().CASTLE_SAYS.get("rations_low", "") == "oo_rations_low", "and Castle calls it")
	world.lifepod.rations = 12
	CF.check_rations(world)
	_check(not world.notes.is_open("rations_low"), "food again: the note lets go")

	# ---- F1: wrecks and the HabRover pantry ----
	var wreck = world._spawn_vehicle("buggy", {}, false)
	wreck.make_wreck()
	_check(int(wreck.wreck_packs) == 2 and str(wreck._wreck_prompt().get("tertiary", "")).begins_with("Take its 2"), "a wrecked buggy holds two ration packs")
	wreck.interact_tertiary()
	_check(int(wreck.wreck_packs) == 0 and ITEMS.count("ration") == 2, "G takes them into the pack")
	_check(int(wreck.export_state().get("wreck_packs", -1)) == 0, "the wreck's packs are saved")
	var rover = world._spawn_vehicle("rover", {}, true)
	rover.meals = 1
	_check(rover._packs_to_stow() == 2, "the HabRover's meals drawer takes the packs you carry")
	rover._stow_packs()
	_check(int(rover.meals) == 3 and ITEMS.count("ration") == 0, "stowed: three meals in the drawer")
	world.suit.drink_l = float(world.suit.get_script().DRINK_L)
	rover.water_l = 10.0
	_check(rover._pouch_next(), "bag full: the water drawer fills a pouch next")
	rover._fill_pouch()
	_check(ITEMS.count("water_pouch") == 1 and absf(float(rover.water_l) - 9.0) < .01, "a pouch from the rover's tank")

	print("food_loop_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
