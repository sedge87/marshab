extends SceneTree

# Phase 3 (docs/archive/design-notes/silent-outposts.md §16): the slate as a camera with lenses on
# C (no menu), the lens wheel's directions, Spectrum on a rock settling to a
# rough name and a lead, Scan round a pad lamp post to a print file,
# Signal hearing the lost survey drone and peaking towards it, its data card;
# the corer's neutron counter fitted from the hab's field-kit crate, the
# count falling over ice and a dip allowing a core; the hammer gate on hand
# repairs; the hab's stores manifest; the water-story minerals in the Lab;
# and the lens's record saved and loaded.
# Run with: godot --headless --path . --script res://tests/phase3_test.gd
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _world(saved := {}) -> Node:
	MHGame.site_id = "region"; MHGame.game_mode = "survival"; MHGame.pending_save_state = saved; MHGame.landing_target = Vector2.INF
	if saved.is_empty(): MHChapterOne.reset()
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	return world

## Stand at `at` looking at `target` (the head camera aimed straight at it).
func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame
	await process_frame

func _stand(world: Node, at: Vector3, target: Vector3) -> void:
	world.player.global_position = at
	world.player.velocity = Vector3.ZERO
	var camera := world.player.get_node("Head/Camera3D") as Camera3D
	camera.look_at(target, Vector3.UP)

func _initialize() -> void:
	load("res://scripts/mars_world.gd").new_game_opening = 5
	var world = await _world()
	var op = world.outposts
	var lens = world.slate_lens
	_check(not lens.has_lens("scan") and lens.has_lens("photo"), "6 Dec: a new game opens with the Photo lens only")
	for id in lens.LENSES: lens.unlock(str(id))   # the rest of this test uses them all
	_check(op != null and lens != null and world.corer_counter != null, "the opening, the lenses and the counter are there")
	if op == null or lens == null:
		quit(1)
		return
	var wake = root.get_tree().get_first_node_in_group("wake_up")
	if wake != null: wake.unbuckle()
	world.pda.received = true
	for i in 5: await process_frame

	# ---------- the slate as a camera ----------
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_check(lens.can_raise(), "C can raise the slate as a camera (%s)" % str(world.pda.can_open()))
	lens.raise("spectrum")
	_check(lens.up and world.pda.is_open and world.pda.lens_mode and str(lens.lens) == "spectrum", "up as a camera on Spectrum, not the menu")
	_check(not world.pda.screen.visible and world.pda._lens_page != null and world.pda._lens_page.visible, "its glass is the lens page, not the slate's apps")
	lens.next_lens()
	_check(str(lens.lens) == "scan", "R: the next lens")
	lens.wheel_pick = Vector2(0, -100)
	_check(lens.wheel_hover() == "photo", "the wheel: up is Photo")
	lens.wheel_pick = Vector2(100, 0)
	_check(lens.wheel_hover() == "spectrum", "right is Spectrum")
	lens.wheel_pick = Vector2.from_angle(-PI / 2.0 + 2.0 * TAU / 5.0) * 100.0
	_check(lens.wheel_hover() == "scan", "down and right is Scan (five slots, 6 Dec)")
	lens.wheel_pick = Vector2(5, 5)
	_check(lens.wheel_hover() == "", "a small nudge picks nothing")
	lens.lower()
	for i in 3: await process_frame
	_check(not lens.up and not world.pda.is_open and not world.pda.lens_mode and world.pda.screen.visible, "C again: lowered, the slate's menu is itself again")
	world.pda.open()
	_check(world.pda.is_open and not world.pda.lens_mode, "Tab still opens the slate's menu")
	world.pda.close()
	for i in 3: await process_frame
	# Real key presses through the input system: a tap of C raises the camera
	# (not Comms), R steps lens, E is the lens's (not an interaction), Esc lowers.
	lens.lens = "photo"
	await _key(KEY_C, true)
	await _key(KEY_C, false)
	for i in 4: await process_frame
	_check(lens.up and world.pda.lens_mode and not lens.wheel, "keys: a tap of C raises the camera on the last lens (up %s, menu page %s)" % [lens.up, str(world.pda.get("page"))])
	await _key(KEY_R, true)
	await _key(KEY_R, false)
	_check(str(lens.lens) == "spectrum", "keys: R steps to Spectrum (%s)" % lens.lens)
	await _key(KEY_E, true)
	_check(lens._e_held, "keys: E goes to the lens while it's up")
	await _key(KEY_E, false)
	await _key(KEY_ESCAPE, true)
	await _key(KEY_ESCAPE, false)
	for i in 3: await process_frame
	_check(not lens.up and not world.pda.is_open, "keys: Esc lowers it")
	await _key(KEY_C, true)
	await create_timer(.5).timeout
	_check(lens.up and lens.wheel, "keys: holding C brings up the wheel")
	await _key(KEY_C, false)
	for i in 3: await process_frame
	_check(not lens.wheel, "keys: letting go of C closes the wheel")
	lens.lower()
	for i in 3: await process_frame

	# ---------- Spectrum ----------
	var gyp := {"kind": "rock", "rock": "gypsum"}
	_check(str(lens.spec_answer(gyp)[1]) == "SULFATE · WATER-BEARING?", "gypsum reads as a water-bearing sulfate (%s)" % str(lens.spec_answer(gyp)))
	_check(str(lens.spec_answer({"kind": "rock", "rock": "jarosite"})[1]).contains("ACID"), "jarosite: acid water")
	_check(str(lens.spec_answer({"kind": "rock", "rock": "chloride"})[1]).contains("ALMOST NOTHING"), "chloride: almost nothing")
	# The water story's exposures are out in the world, and read as themselves.
	var exposures := world.get_tree().get_nodes_in_group("water_exposure")
	_check(exposures.size() == 6, "six water-story exposures placed (%d)" % exposures.size())
	var placed_kinds := []
	for e in exposures:
		placed_kinds.append(MHSamples.rock_at((e as Node3D).global_position))
	_check(placed_kinds.has("gypsum") and placed_kinds.has("jarosite") and placed_kinds.has("chloride"), "each exposure is its own rock (%s)" % str(placed_kinds))
	var near_depot := INF
	for e in exposures: near_depot = minf(near_depot, Vector2((e as Node3D).global_position.x - op.depot_spot().x, (e as Node3D).global_position.z - op.depot_spot().z).length())
	_check(near_depot < 80.0, "one is a short walk from the Depot (%d m)" % roundi(near_depot))
	# A gypsum exposure in front of you.
	var you: Vector3 = op.depot_spot() + Vector3(30, 0, 30)
	you.y = MHSiteTerrain.height(you.x, you.z) + 1.0
	var rock_at := you + Vector3(0, 0, -6)
	rock_at.y = MHSiteTerrain.height(rock_at.x, rock_at.z)
	var body := StaticBody3D.new()
	world.add_child(body)
	body.global_position = rock_at + Vector3(0, .6, 0)
	MHStandIn.collider(body, Vector3(1.6, 1.2, 1.6))
	MHSamples.placed_rocks.append([Vector2(rock_at.x, rock_at.z), 1.0, "gypsum"])
	_stand(world, you, body.global_position)
	await physics_frame
	var aimed: Dictionary = lens.spec_aimed()
	_check(str(aimed.get("rock", "")) == "gypsum", "the aim mark's on the gypsum (%s)" % str(aimed))
	lens.raise("spectrum")
	lens._e_held = true
	var noisy := 0.0
	await create_timer(.3).timeout
	var early: PackedFloat32Array = lens.spec_trace()
	var t0 := Time.get_ticks_msec()
	while not lens.spec_done and Time.get_ticks_msec() - t0 < 6000:
		_stand(world, you, body.global_position)
		await process_frame
	_check(lens.spec_done and str(lens.spec_words) == "SULFATE · WATER-BEARING?", "held steady: the trace settles and the card lands (%s, %d looks)" % [lens.spec_words, lens.spec_looks])
	var truth: PackedFloat32Array = lens.spectrum_truth(gyp)
	var late: PackedFloat32Array = lens.spec_trace()
	var err_early := 0.0
	var err_late := 0.0
	if early.size() == truth.size() and late.size() == truth.size():
		for i in truth.size():
			err_early += absf(early[i] - truth[i])
			err_late += absf(late[i] - truth[i])
	_check(early.size() > 0 and err_late < err_early, "the noise falls away as it averages (%.2f → %.2f)" % [err_early, err_late])
	_check(MHSamples.leads.has("gypsum"), "a lead for the Lab: gypsum veins")
	lens._e_held = false
	lens.lower()

	# ---------- Scan: one of the pad's lamp posts (§18: the shelf rack's gone) ----------
	var rack: Node3D = null
	for n in get_nodes_in_group("scannable"):
		if str((n as Node).get_meta("scan_id", "")) == "yard_lamp": rack = n
	_check(rack != null, "the pad's lamp posts are scannable")
	_check(not MHChapterOne.plan_known("high_light_post"), "the lamp post's print file isn't known until it's scanned")
	if rack != null:
		lens.raise("scan")
		lens._scan_toggle()
		_check(lens.scanning, "E: recording")
		var centre: Vector3 = lens.scan_centre(rack)
		var rb: Basis = rack.global_basis
		for side in [rb.x, rb.z, -rb.x, -rb.z]:
			var spot: Vector3 = centre + (side as Vector3).normalized() * 3.0
			spot.y = maxf(MHSiteTerrain.height(spot.x, spot.z), rack.global_position.y)
			for i in 50:
				_stand(world, spot, centre)
				lens._scan_tick(1.0 / 60.0)
		var have: Array = lens.faces("yard_lamp")
		_check(have.slice(0, 4).all(func(v): return float(v) >= lens.SCAN_NEED), "walked round: four sides captured (%s)" % str(have))
		_check(not lens.scanned.has("yard_lamp"), "not whole yet: its head's not seen")
		var part_way: float = lens.scan_progress("yard_lamp")
		_check(part_way > .5 and part_way < 1.0, "the progress bar's part way (%.2f)" % part_way)
		var top: Vector3 = rack.global_transform * Vector3(lens.scan_box(rack).get_center().x, lens.scan_box(rack).end.y, lens.scan_box(rack).get_center().z)
		var over: Vector3 = centre + rb.x.normalized() * .7   # close under it, looking up at its head
		over.y = rack.global_position.y   # on the pad, beside it
		for i in 60:
			_stand(world, over, top)
			lens._scan_tick(1.0 / 60.0)
		_check(lens.scanned.has("yard_lamp") and MHChapterOne.known.has("high_light_post"), "its head too: closed, a print file (%s)" % str(lens.faces("yard_lamp")))
		_check(lens.scan_points(rack).size() > 50, "tracked points on every face")
		_check(lens.scan_progress("yard_lamp") == 1.0 and lens.just_scanned == "yard_lamp", "full bar, and the done stamp's up")
		lens.lower()

	# ---------- Signal ----------
	var drone: Node3D = world.get_node_or_null("LostDrone")
	_check(drone != null and drone.is_in_group("signal_source"), "the lost survey drone pings")
	if drone != null:
		var from: Vector3 = op.depot_spot()
		world.player.global_position = from + Vector3(0, 1, 0)
		_check(not lens.dim("signal"), "at the Depot there's something to hear")
		var off: Vector3 = drone.global_position - from
		var toward := wrapf(rad_to_deg(atan2(off.x, -off.z)), 0.0, 360.0)
		# The antenna's pattern on the drone alone: the two start stops near the
		# Depot (s01, s02) sit behind it and would fill in the back.
		var quiet: Array = []
		for n in world.get_tree().get_nodes_in_group("signal_source"):
			if n != drone and not bool(n.get_meta("signal_off", false)):
				n.set_meta("signal_off", true)
				quiet.append(n)
		var a: float = lens.strength(from, toward)
		var b: float = lens.strength(from, toward + 180.0)
		for n in quiet: n.set_meta("signal_off", false)
		_check(a > b + 10.0 and a > lens.SIG_FLOOR + 8.0, "strongest facing it (%.0f dBm vs %.0f behind)" % [a, b])
		var far := drone.global_position + Vector3(4000, 0, 4000)
		world.player.global_position = far
		_check(lens.dim("signal"), "out of reach: Signal's dim, nothing to hear")
		var beside := drone.global_position + Vector3(3, 0, 0)
		_stand(world, beside, drone.global_position)
		lens.raise("signal")
		for i in 3: await process_frame
		_check(lens.heard.has("lost_drone"), "stood on it: strong at every heading")
		lens._sig_mark()
		_check(float(lens.signal_mark) >= 0.0, "E marks the peak's heading on the compass")
		lens.lower()
		_check(drone.interact() and op.drone_card and bool(drone.get_meta("signal_off")), "its data card: in your pocket, its locator off")

	# ---------- the hab's stores (§18) ----------
	var counter = world.corer_counter
	_check(not counter.fitted, "no counter until the field kit's opened")
	op.crate_taken("kit")
	_check(counter.fitted, "the field-kit crate: the neutron counter, clipped into the corer")
	op._show_manifest = false
	var d: MHMachine = op.pad_power
	d.running = true
	for entry in op.pad_menu():
		if str(entry.label).contains("manifest"): entry.run.call()
	_check(str(op.pad_lines()).contains("HAB KIT") and op.manifest_read, "the pad's screen: Walker 1's kit manifest, and Castle's line")
	_check(op.depot.get_node_or_null("DescentStage") == null, "no descent stage: the pad stands alone")

	# ---------- the neutron counter ----------
	# The ice the corer proves is the home base's (founded at a pad); the counter reads the same.
	var pc: Vector3 = op.pad_spot("C")
	var origin: Vector2 = world.region_map.origin() if world.get("region_map") != null else Vector2.ZERO
	MHGame.base_site = MHBaseSite.make(pc.x + origin.x, pc.z + origin.y, "Test home")
	var best := Vector2.ZERO
	var rich := 0.0
	for x in range(-2400, 2400, 10):
		for z in range(-2400, 2400, 10):
			var r := float(world.builder._ice_richness_at_point(Vector2(x, z)))
			if r > rich:
				rich = r
				best = Vector2(x, z)
	_check(rich > .12, "there's buried ice to find (richness %.2f)" % rich)
	var over_ice: float = counter.true_rate(best)
	_check(over_ice < counter.BACKGROUND * .9 and counter.true_rate(best + Vector2(3000, 3000)) >= counter.BACKGROUND - 1.0, "the count falls over ice (%.0f vs %.0f)" % [over_ice, counter.BACKGROUND])
	world.field_kit.held = "corer"
	world.player.global_position = Vector3(best.x, MHSiteTerrain.height(best.x, best.y) + 1.0, best.y)
	_check(counter.on(), "the corer out: it's counting")
	for i in 60: await process_frame
	_check(counter.rate < counter.BACKGROUND * .95, "its screen reads low here (%.0f n/s)" % counter.rate)
	counter._note_low(best)
	_check(counter.allows_core(best + Vector2(1, 1)) and not counter.allows_core(best + Vector2(40, 0)), "a dip lets you core there, and only there")
	world.field_kit.held = ""

	# ---------- the hammer gate ----------
	# The pad's own repair is bare-handed (§17), so a dusty string of its own here.
	var dusty := MHMachine.new()
	dusty.setup("test_string", {"name": "Test string", "parts": {"array": {"kind": "array", "state": "dusty", "label": "Solar string"}}})
	var piece = load("res://scripts/machine_piece.gd").new()
	piece.setup(world, dusty, "array", "array")
	world.add_child(piece)
	piece.global_position = world.player.global_position + Vector3(0, 0, -2)
	world.field_kit.held = ""
	var prompt: Dictionary = piece.interaction_prompt()
	_check(str(prompt.get("label", "")).contains("hammer out (2)") and not prompt.has("primary"), "no hammer in hand: 'hammer out (2)' (%s)" % str(prompt))
	_check(not piece.interact_tool(), "and nothing happens")
	world.field_kit.held = "hammer"
	prompt = piece.interaction_prompt()
	_check(str(prompt.get("tool", "")).begins_with("Hold:") and not prompt.has("primary"), "hammer out: the job's on the left mouse (%s)" % str(prompt))
	_check(not piece.interact() and piece.interact_tool(), "E doesn't start it; the left mouse does")
	piece._job = ""
	world.field_kit.held = ""

	# ---------- the water story in the Lab ----------
	var reads = load("res://scripts/lab_reads.gd")
	var jar: Dictionary = reads.truth({"id": 3, "kind": "rock", "rock": "jarosite", "unit": "mound_sulfates"})
	_check((jar.refs as Array).has("jarosite") and str(jar.origin).contains("acid"), "jarosite: its own reference card, and acid water under the microscope")
	_check(reads.instruments("bake_oven", {"kind": "rock", "rock": "chloride"}) == ["oven"] and (reads.truth({"id": 1, "kind": "rock", "rock": "chloride"}).peaks as Array).is_empty(), "the salt pan: the oven reads it, and nothing comes off")
	var sid: Array = (reads.truth({"id": 1, "kind": "rock", "rock": "siderite"}).peaks as Array)
	var mg: Array = (reads.truth({"id": 1, "kind": "rock", "rock": "mg_carbonate"}).peaks as Array)
	_check(float(sid[0].t) < float(mg[0].t), "siderite gives its CO2 cooler than magnesium carbonate")
	var mn: Array = (reads.truth({"id": 1, "kind": "rock", "rock": "mn_oxide"}).peaks as Array)
	_check(str(mn[0].gas) == "mn_oxide", "manganese oxide: oxygen with no chlorine")
	var oven = load("res://scripts/lab_oven.gd").new()
	_check(oven.TRACES.size() == 5 and oven.ORDER.has("sulfate"), "the oven watches SO2 and HCl too")
	oven.free()
	for id in ["jarosite", "fe_clay", "siderite", "chloride", "mn_oxide"]:
		_check(not MHSamples.discovery(id).is_empty(), "discovery: %s" % id)
	_check(MHSamples.rock_at(Vector3.ZERO) != "", "rock lookups still work")

	# ---------- the Journal: what it is, what it means, what you wonder ----------
	MHSamples.found["jarosite"] = {"hours": 30.0, "sol": 2, "sample": -1, "replied": false}
	var card: Control = MHMissionControl._discovery_card(MHSamples.discovery("jarosite"))
	var card_text := []
	var stack: Array = [card]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label: card_text.append((n as Label).text)
		stack.append_array(n.get_children())
	_check(card_text.has("WHAT IT MEANS") and card_text.has("STILL WONDERING") and card_text.has("Was there gentler water somewhere else?"), "the Journal's jarosite page: means and wonder (%s)" % str(card_text))
	card.free()
	MHSamples.found.erase("jarosite")
	# ---------- saved and loaded ----------
	var saved: Dictionary = world.current_state()
	world.queue_free()
	for i in 3: await process_frame
	MHSamples.placed_rocks.clear()
	var again = await _world(saved)
	_check(again.slate_lens != null and again.slate_lens.scanned.has("yard_lamp") and again.slate_lens.heard.has("lost_drone"), "loaded: the scan and the drone kept")
	_check(again.corer_counter.fitted and not (again.corer_counter.lows as Array).is_empty(), "loaded: the counter fitted, its dips kept")
	_check(again.outposts.manifest_read and again.outposts.drone_card, "loaded: the manifest read, the card taken")
	_check(str(again.slate_lens.lens) == "signal", "loaded: the last lens used")
	again.queue_free()
	for i in 3: await process_frame
	print("phase3_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
