extends SceneTree

# The silent-outposts opening end to end (opening version 5;
# docs/silent-outposts.md §14): a new game by the dark Depot, no lander
# rations; GAR-Y comes over a rise and finds you (the held look); the pad
# posts and pad B's changed ground on a survey line; the Depot's screen woken
# by the jump pack, its cabinet, the breaker that re-trips, the spark (none in
# Creative), the Depot running, the last-heard list on the slate, the library;
# the cargo (the good relay, the ration stack); Walker 1 repaired on the
# Depot's link and standing; a pad chosen; the carry and set-down for good;
# no refold; the grow cabinet, rations home, sol 2; no plans on timers; the
# silhouettes; the descent's landing circle and safe spots off the yard.
# Saved and loaded mid-repair and mid-carry.
# Run with: godot --headless --path . --script res://tests/outposts_opening_test.gd
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _world(saved := {}) -> Node:
	MHGame.site_id = "region"; MHGame.game_mode = "survival"; MHGame.pending_save_state = saved; MHGame.landing_target = Vector2.INF
	MHGame.pit_prototype = false
	if saved.is_empty(): MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	return world

func _initialize() -> void:
	load("res://scripts/mars_world.gd").new_game_opening = 5
	var world = await _world()
	var op = world.outposts
	_check(world.opening_version == 5 and op != null, "a new game plays the outposts opening (version %d)" % world.opening_version)
	# You come to strapped into the landing seat; Castle's call wakes you.
	var wake = root.get_tree().get_first_node_in_group("wake_up")
	_check(wake != null and bool(world.player.get_meta("strapped", false)), "you wake strapped into the landing seat")
	_check(world.radio._sections.has("oo_wake"), "Castle's wake-up call is written")
	await create_timer(3.5).timeout
	_check(world.radio.playing == "oo_wake" or world.radio.queue.has("oo_wake") or world.radio.heard.has("oo_wake"), "her call comes through the static")
	if wake != null:
		wake.unbuckle()
		_check(not world.player.has_meta("strapped"), "E: unbuckled, the cabin's yours")
		# The overlay frees itself while her call goes on; her lines still ask
		# "has_slate" (2 Dec playtest crash: that check died with the overlay).
		wake.free()
		_check(world.radio.test("has_slate") == false, "after the wake-up's gone, her call can still ask about the slate")
		world.pda.received = true
		_check(world.radio.test("has_slate"), "and it sees the slate once it's picked up")
		world.pda.received = false
	if op == null:
		quit(1)
		return
	_check(not world.gary_met and world.scout_rover == null, "GAR-Y isn't met yet")
	_check(int(world.lifepod.rations) == 0, "no lander rations: the Depot's stack replaces them")
	# The pads: survey posts with their readings; the changed one shows only on a survey line.
	_check(op._pad_posts.size() == 4 and str(op.pad_reading("A")).contains("m to the Depot"), "four pad posts with readings (%s)" % str(op.pad_reading("A")).replace("
", " | "))
	_check(not op.changed_seen("B") and not str(op.pad_reading("B")).contains("soft ground"), "pad B looks fine until a line crosses it")
	var patch: Vector2 = op._soft_patch()
	_check(world._survey.void_at(patch) > .8 and world._survey.void_at(patch + Vector2(40, 0)) < .3, "the survey line reads the soft patch hollow")
	world._survey.lines.append({"a": [patch.x - 20.0, patch.y], "b": [patch.x + 20.0, patch.y], "kind": "test", "readings": [], "verdict": "void"})
	_check(op.changed_seen("B") and str(op.pad_reading("B")).contains("soft ground"), "a line across it: pad B's changed ground shows")
	world._survey.lines.pop_back()
	var w = world.walker
	_check(w != null and bool(w.carrier) and str(w.state) == "stalled", "Walker 1: a carrier, frozen (%s)" % (str(w.state) if w != null else "none"))
	# GAR-Y finds you: he starts out of sight about 180 m off and drives in.
	var g = op.gary_comes()
	_check(g != null and world.gary_met, "GAR-Y comes")
	if g != null:
		var off: float = Vector2(g.global_position.x - world.player.global_position.x, g.global_position.z - world.player.global_position.z).length()
		_check(off > 160.0 and off < 200.0, "about 180 m out (%.0f m)" % off)
		var cam: Camera3D = world.player.get_node("Head/Camera3D")
		var to_g: Vector3 = (g.global_position - world.player.global_position) * Vector3(1, 0, 1)
		var fwd: Vector3 = -cam.global_basis.z * Vector3(1, 0, 1)
		_check(to_g.normalized().dot(fwd.normalized()) < .35 or not op._clear_sight(world.player.global_position + Vector3.UP * 1.6, g.global_position + Vector3.UP * .8), "not placed in front of you in plain view")
		world.first_step.done = true
		g.global_position = world.player.global_position + Vector3(4, 0, 0)
		for i in 5: await process_frame
		_check(op.gary_arrived and bool(world.player.get_meta("ui_freeze", false)), "close: the held look at him")
		op._end_gary_moment()
		_check(not bool(world.player.get_meta("ui_freeze", false)) and world.notes.is_open("not_alone"), "then you're free, and not alone")
	var stall: Vector3 = op.walker_stall_spot()
	_check(Vector2(w.global_position.x - stall.x, w.global_position.z - stall.z).length() < 1.0, "at its stall spot")
	var depot_at: Vector3 = op.depot_spot()
	_check(op.depot != null and op.depot.pieces.size() >= 8 and op.depot.pallets.size() == 3, "the Depot's pieces and cargo are there")
	var d: MHMachine = op.depot_power
	_check(not d.running and not op.walker_power.display_powered(), "dark: the Depot's off, Walker 1's screen has no link")
	# The prompts read.
	var display = op.depot.pieces.display
	_check(str(display.interaction_prompt().get("primary", "")).contains("jump pack"), "the dead display offers the jump pack")
	_check(str(w.interaction_prompt().label).contains("hab module"), "Walker 1's prompt: the hab on its back (%s)" % str(w.interaction_prompt().label))
	_check(op.ask_section() == "oo_ask_screen", "stuck at the start: Castle suggests the Depot's screen")
	# Hands on: up to the dead screen, the jump pack's leads in hand.
	var charges := MHRepairKit.jump_charges
	_check(display.interact() and world.monitor != null, "its screen opens close up")
	var view = world.monitor
	if view != null:
		_check(str(view.mode) == "clip" and d.display_state() == "dark", "a dead screen: clip the pack on first")
		view._lead_left = not view.plus_on_left
		view._clip()
		_check(str(view.mode) == "fuse" and MHRepairKit.jump_charges == charges, "red to minus: the pack's fuse blows, no charge spent")
		view.mode = "clip"
		view._lead_left = view.plus_on_left
		view._clip()
		_check(str(view.mode) == "boot", "red to plus: it boots on the pack")
		view._booted = view.BOOT_NEED
		view._booted_up()
		_check(MHRepairKit.jump_charges == charges - 1 and d.display_state() == "woken" and d.clipped, "booted on the pack: its log and power path show")
		_check(op.repair_cards().size() == 1 and str(op.repair_cards()[0].lines).contains("buried in dust"), "the slate's repair card: the solar string's dusty")
		_check(op.depot.pieces.array._marker != null, "a found fault gets its amber light")
		world.monitor.close_now()
		await create_timer(.8).timeout
	_check(world.monitor == null and not bool(world.player.get_meta("ui_freeze", false)) and d.display_state() == "dark", "you step back: the leads come off")
	# The breakers are behind the cabinet's door.
	var cabinet = op.depot.pieces.cabinet
	var brk2 = op.depot.pieces.brk2
	_check(not brk2.interact(), "BRK 2 can't be reached with the cabinet shut")
	_check(cabinet.interact() and cabinet.door_open, "open the cabinet")
	# And you can aim at them: a ray from in front lands on the breaker, not the cabinet.
	await physics_frame
	await physics_frame
	for b in [op.depot.pieces.main, brk2]:
		var front: Vector3 = (b as Node3D).global_position - (b as Node3D).global_basis.z.normalized() * .9
		var hit: Dictionary = (world as Node3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(front, (b as Node3D).global_position))
		_check(not hit.is_empty() and hit.collider == b, "door open: %s can be aimed at (hit %s)" % [b.name, str(hit.get("collider"))])
	# Mid-repair save: the array brushed.
	d.mend("array")
	var saved: Dictionary = world.current_state()
	_check(saved.has("outposts") and int(saved.opening_days.version) == 5, "the save carries the opening")
	# The breaker re-trips while the connector's still cracked.
	_check(brk2.interact() and not bool(d.breakers.brk2) and d.last_trip == "brk2", "BRK 2 trips again: the connector's still faulted")
	# The spark: working the live connector bites (not in Creative).
	var conn = op.depot.pieces.conn
	world.suit.leak = false
	conn._spark()
	_check(bool(world.suit.leak), "a live part bites: a glove leak")
	world.suit.leak = false
	MHGame.game_mode = "creative"
	conn._spark()
	_check(not bool(world.suit.leak), "Creative: no harm")
	MHGame.game_mode = "survival"
	# Wake the Depot.
	d.flip("main")
	d.mend("conn")
	d.flip("main")
	d.flip("brk2")
	d.tick(.1)
	_check(d.wants_precharge(), "the batteries want their pre-charge")
	d.close_contactor(MHMachine.BANK_VOLTS)
	d.press()
	d.press()
	_check(d.running and op.depot_ran, "the Depot runs")
	for i in 3: await process_frame
	_check(op.walker_power.display_powered(), "its link lights Walker 1's screen")
	_check(op.last_heard().size() >= 10 and str(op.last_heard()[0]).contains("SOL -70"), "the last-heard list, newest first (%s)" % str(op.last_heard().slice(0, 2)))
	var slate = load("res://scripts/pda_screen.gd").new()
	slate.world = world
	var tab_ids: Array = slate.tabs("radio").map(func(t): return str(t[0]))
	_check(tab_ids.has("heard"), "the slate's Radio app has the last-heard page (%s)" % str(tab_ids))
	slate.free()
	op.download_library()
	_check(op.library and MHChapterOne.known.has("core_heavy_power") and MHChapterOne.known.has("core_lab_services"), "the library downloaded: its print files known")
	# The cargo: the good relay and the rations.
	op.depot.pallets.spares.open(false)
	_check(MHRepairKit.has_part("relay"), "the spares pallet: a good relay in your pocket")
	op.depot.pallets.rations.open(false)
	var stack = op.ration_stack()
	var carried := int(world.lifepod.rations_carried)
	_check(stack != null and stack.interact(), "the ration stack: take some")
	_check(int(world.lifepod.rations_carried) == carried + 6 and op.rations_left == 24, "six packs in your pockets, 24 left")
	# Walker 1's faults.
	var wm: MHMachine = op.walker_power
	wm.set_state("panel_l2", "open")
	wm.flip("main")
	MHRepairKit.add_part(wm.pull("relay_k4"))
	if MHRepairKit.take_part("relay"): wm.fit("relay_k4", "relay")
	wm.mend("actuator_l2")
	wm.flip("main")
	wm.press(); wm.press(); wm.press()
	_check(wm.running and str(w.state) == "ready", "repaired: Walker 1 stands (%s)" % str(w.state))
	_check(op.walker_menu().size() == 4, "its screen offers the four pads")
	_check(op.ask_section() == "oo_ask_pad", "standing: Castle suggests reading the pads")
	# Choose pad A.
	_check(op.choose_pad("A") and str(w.state) == "carrying", "pad A chosen: it carries the hab (%s)" % str(w.state))
	var mid_carry: Dictionary = world.current_state()
	# Most of the way there.
	w.global_position = w.target + Vector3(0, 0, 2.0)
	for i in 120: await process_frame
	var until := Time.get_ticks_msec() + 25000
	while str(w.state) != "done" and Time.get_ticks_msec() < until:
		await process_frame
	_check(str(w.state) == "done" and op.home_down, "set down: home's down (%s)" % str(w.state))
	_check(world.module_life != null, "its life support starts")
	_check(bool(w._going_back), "Walker 1 walks back to the Depot")
	w.refold()
	_check(str(w.state) == "done", "the carrier never refolds")
	# Home: the grow cabinet, rations stowed, sol 2.
	var cab = op.cabinet
	_check(cab != null and world.builder.is_inside(cab.global_position + Vector3(0, 1, 0)), "the grow cabinet's inside the hab")
	if cab != null:
		cab.grow(20.0)
		_check(cab.meals >= 1, "greens ripen in about 20 hours")
		world.body.fed_hours = 30.0
		_check(cab.interact() and float(world.body.fed_hours) < 1.0, "pick and eat them: fed")
	world.player.global_position = cab.global_position + cab.global_basis.z * -1.5 + Vector3.UP * .2 if cab != null else world.player.global_position
	var on_shelf := int(world.lifepod.rations)
	world.lifepod.rations_carried = 6
	op._home_tick(world.player.global_position, world.notes)
	_check(int(world.lifepod.rations) == on_shelf + 6 and int(world.lifepod.rations_carried) == 0, "rations carried home go on the shelf (%d)" % int(world.lifepod.rations))
	world.builder.simulation().hours_run = 30.0
	MHGame.sol_hour = 7.0
	op._home_tick(world.player.global_position, world.notes)
	_check(op.sol_two and world.notes.is_open("sol_two"), "sol 2 at home: free")
	MHChapterOne.tick(1.0, world.builder)
	var timed := false
	for id in MHChapterOne.plans_data().plans:
		if str(MHChapterOne.plans_data().plans[id].get("after", "")) in ["sol_10", "sol_30"] and MHChapterOne.known.has(id): timed = true
	world.builder.simulation().hours_run = 24.0 * 31.0
	MHChapterOne.tick(1.0, world.builder)
	for id in MHChapterOne.plans_data().plans:
		if str(MHChapterOne.plans_data().plans[id].get("after", "")) in ["sol_10", "sol_30"] and MHChapterOne.known.has(id): timed = true
	_check(not timed, "no plans arrive on timers")
	world.builder.simulation().hours_run = 30.0
	var after: Dictionary = world.current_state()
	world.queue_free()
	for i in 5: await process_frame
	# Loaded mid-carry: it's down at the pad.
	var again = await _world(mid_carry)
	_check(again.outposts != null and again.walker != null and bool(again.walker.carrier), "loaded mid-carry: the opening and the carrier are back")
	for i in 10: await process_frame
	_check(str(again.walker.state) == "done", "loaded mid-carry: it's down (%s)" % str(again.walker.state))
	_check(again.outposts.depot_power.running and again.outposts.library, "the Depot's still running, the library still downloaded")
	again.queue_free()
	for i in 5: await process_frame
	var third = await _world(saved)
	_check(third.outposts.depot_power.state_of("array") == "good" and not third.outposts.depot_power.running, "loaded mid-repair: the array's brushed, the Depot's still off")
	_check(str(third.walker.state) == "stalled", "and Walker 1's still frozen")
	# The silhouettes and the descent's view.
	var opening = load("res://scripts/outposts_opening.gd")
	for shape in ["mast", "plant", "fallen_mast", "array", "dome", "rig", "sheds", "depot"]:
		var n = opening.silhouette(shape)
		_check(n != null and n.get_child_count() > 1, "a %s silhouette" % shape)
		if n != null: n.free()
	var menu = load("res://scripts/main_menu.gd")
	var landing: Dictionary = menu.outposts_landing()
	_check(not landing.is_empty() and menu.entry_area().distance_to(landing.centre) < 1.0, "the descent aims at the landing area by the Depot")
	_check(landing.centre.distance_to(landing.depot) - float(landing.radius) > 100.0, "the landing circle stays off the Depot")
	# The descent's cameras mark safe spots, none on the Depot's yard.
	var descent = load("res://scripts/descent.gd").new()
	descent.centre = landing.centre
	descent.outposts(landing.depot, float(landing.keep_off))
	var hud := CanvasLayer.new()
	hud.add_child(Control.new())
	descent._hud = hud
	descent.add_child(hud)
	descent._find_safe_spots()
	_check(descent._safe.size() >= 1, "the cameras mark safe spots by the Depot (%d)" % descent._safe.size())
	_check(descent._safe.all(func(sp): return ((sp.at as Vector2) + landing.centre).distance_to(landing.depot) >= float(landing.keep_off)), "none on the Depot's yard")
	descent.free()
	print("outposts_opening_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)
