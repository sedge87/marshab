extends SceneTree

# The food loop (docs/archive/design-notes/food-loop-rundown.md), phase by phase.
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
	_check(lockers.size() == 5, "a crew food locker at each of the three hab outposts, and the Greenhouse's seed store and culture bank (%d)" % lockers.size())
	var locker = null
	var seed_store = null
	for l in lockers:
		if str(l.item) == "ration" and locker == null: locker = l
		if str(l.item) == "seed_tubers": seed_store = l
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

	# ---- F2: grow, cook and pack ----
	ITEMS.carried.clear(); ITEMS.packed_left.clear()
	_check(MHChapterOne.plan_known("grow_tray") and MHChapterOne.plan_known("galley_kitchenette"), "grow trays and the galley are known from the start")
	var crops = world.builder.simulation().food
	crops.batches.clear()
	crops.batches.append({"crop": "greens", "kg": 1.2, "at": float(world.builder.simulation().hours_run)})
	world.builder.simulation().food_kg = float(world.builder.simulation().food_kg) + 1.2
	_check(is_equal_approx(CF.fresh_kg(world), 1.2), "a harvest sits in the galley's fresh store")
	world.body.fed_hours = 20.0
	_check(CF.cook(world).begins_with("A hot meal") and is_zero_approx(float(world.body.fed_hours)) and float(world.body.fed_stretch) > 1.0, "the galley cooks a hot meal: fed, and well fed")
	_check(absf(CF.fresh_kg(world) - .7) < .01, "it took half a kilo (%.2f left)" % CF.fresh_kg(world))
	_check(CF.pack_meal(world).begins_with("Meal packed") and ITEMS.count("packed_meal") == 1 and ITEMS.packed_left.size() == 1, "a meal packed for the pack")
	_check(not CF.pack_meal(world).begins_with("Meal packed"), "not enough left for another")
	world.suit.where = "lander"
	world.body.fed_hours = 10.0
	_check(CF.use(world, "packed_meal") == "Ate a packed meal" and ITEMS.count("packed_meal") == 0 and ITEMS.packed_left.is_empty(), "eaten inside like a ration")
	ITEMS.carried.append("packed_meal"); ITEMS.packed_left.append(30.0 * 24.0)
	CF.spoil(29.0 * 24.0)
	_check(ITEMS.count("packed_meal") == 1, "it keeps 29 sols")
	CF.spoil(2.0 * 24.0)
	_check(ITEMS.count("packed_meal") == 0 and ITEMS.packed_left.is_empty(), "and goes off after 30")
	_check(not crops.can_plant("potatoes") and crops.can_plant("greens"), "no seed tubers: potatoes can't be planted, greens can")
	if seed_store != null:
		seed_store.interact()
		_check(ITEMS.count("seed_tubers") > 0, "the Greenhouse's frozen seed store gives seed tubers")
	_check(crops.can_plant("potatoes"), "with seed tubers, potatoes can be planted")
	_check(crops.save().has("seeds"), "planted seeds are saved")

	# ---- F3: the algae tank ----
	ITEMS.carried.clear()
	var inv := {"items": [{"id": "algae_tank", "pid": "t1", "on": true, "tier": 1}]}
	_check(not str(crops.algae_use("t1").title).contains("seeded"), "an empty tank needs a culture")
	if seed_store != null:
		for l in lockers:
			if str(l.item) == "algae_culture": l.interact()
	_check(ITEMS.count("algae_culture") > 0, "the Greenhouse's culture bank gives a live culture")
	_check(str(crops.algae_use("t1").title) == "Algae tank seeded" and ITEMS.count("algae_culture") == 1, "E seeds the tank with one")
	var sim2: Object = world.builder.simulation()
	sim2.water_l = 50.0
	var o2_before := float(sim2.o2_reserve_kg)
	crops._algae_step(24.0, inv, {})
	_check(int(crops.algae_tank("t1").ready) == 2, "a sol under power and light: two pastes (%d)" % int(crops.algae_tank("t1").ready))
	_check(float(sim2.water_l) < 50.0 and float(sim2.o2_reserve_kg) > o2_before, "it drinks water and gives a little oxygen")
	_check(not crops.algae_can_split("t1"), "too young to split")
	crops._algae_step(24.0, inv, {1: false})
	_check(bool(crops.algae_tank("t1").dormant) and int(crops.algae_tank("t1").ready) == 2 and bool(crops.algae_tank("t1").seeded), "no power: dormant, never dead")
	crops._algae_step(72.0, inv, {})
	_check(int(crops.algae_tank("t1").ready) == crops.get_script().ALGAE_MAX and crops.algae_can_split("t1"), "up to three wait; after three sols it can split")
	_check(str(crops.algae_split("t1").title) == "A culture drawn off" and ITEMS.count("algae_culture") == 2, "F draws off a culture for another tank")
	crops.batches.clear()
	crops.algae_use("t1")
	_check(absf(CF.fresh_kg(world) - 1.5) < .01, "the paste goes to the galley's store (%.1f kg)" % CF.fresh_kg(world))
	world.body.fed_hours = 20.0
	_check(CF.cook(world).begins_with("Algae paste") and float(world.body.fed_stretch) <= 1.0, "paste alone fills you, no hot meal")
	_check((crops.save().algae as Dictionary).has("t1"), "the tanks are saved")

	print("food_loop_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
