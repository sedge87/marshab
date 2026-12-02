extends SceneTree

## A run-through of the silent-outposts opening and phase 3 in a real window,
## before a hand-play: wake, GAR-Y, the Depot woken, the last drop's pallets
## and manifest, Walker 1 carrying home to pad C, then the lenses on the real
## water-story exposures, the corer's counter over pad C's ice, scanning the
## shelf rack, Signal to the lost drone and its card. Each stage prints OK or
## FAIL and saves a screenshot with the frame rate.
##   godot --path . --script res://tools/opening_runthrough.gd -- [out_dir]

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
var out_dir := "user://opening_runthrough/"
var failures := 0
var world: Node

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args(): out_dir = arg.trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	MHGame.save_directory = "user://opening_runthrough_saves"
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	MHGame.site_id = "region"; MHGame.set_mode("survival"); MHGame.pending_save_state = {}
	MHGame.landing_target = Vector2.INF; MHGame.pit_prototype = false
	MHChapterOne.reset()
	# Founded at touchdown in the landing circle, as the main menu does.
	MHGame.base_site = MHBaseSite.make(-1560.0, 1040.0, "Run-through", load("res://scripts/descent.gd").LANDER_HALF)
	MHGame.landing_target = Vector2.INF
	load("res://scripts/mars_world.gd").new_game_opening = 5
	world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 30: await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var op = world.outposts
	var lens = world.slate_lens
	_ok(op != null and lens != null and world.corer_counter != null, "the outposts opening, the lenses and the counter are built")
	if op == null: return _end()

	# A long run in game time: watch the suit's air, and say if it ever runs low
	# (in play you'd go home and refill; here it's topped up so the run goes on).
	process_frame.connect(_watch)
	# ---------- waking ----------
	await create_timer(4.0).timeout
	await _shot("01_waking")
	var wake = get_first_node_in_group("wake_up")
	if wake != null: wake.unbuckle()
	_ok(not world.player.has_meta("strapped"), "unbuckled")
	world.pda.received = true

	# ---------- GAR-Y ----------
	var g = op.gary_comes()
	_ok(g != null, "GAR-Y comes")
	if g != null:
		world.first_step.done = true
		g.global_position = world.player.global_position + Vector3(4, 0, 0)
		for i in 10: await process_frame
		await _shot("02_gary")
		op._end_gary_moment()
	_ok(not bool(world.player.get_meta("ui_freeze", false)), "free after meeting him")

	# ---------- the Depot ----------
	var depot_at: Vector3 = op.depot_spot()
	_stand(depot_at + Vector3(12, 0, 12), depot_at)
	var d: MHMachine = op.depot_power
	d.mend("array"); d.mend("conn")
	d.flip("main"); d.flip("main"); d.flip("brk2")
	d.tick(.1)
	d.close_contactor(MHMachine.BANK_VOLTS)
	d.press(); d.press()
	for i in 3: await process_frame
	_ok(d.running and op.depot_ran, "the Depot runs")
	op.download_library()
	_ok(op.library, "its library downloaded")
	await create_timer(1.0).timeout
	await _shot("03_depot_running")

	# ---------- the last drop ----------
	for id in ["spares", "rations", "kit"]:
		var pallet = op.depot.pallets.get(id)
		_ok(pallet != null, "pallet '%s' is there" % id)
		if pallet != null: pallet.open(false)
	_ok(world.corer_counter.fitted, "the kit pallet fits the neutron counter")
	print("  depot menu: ", op.depot_menu() if op.has_method("depot_menu") else "-")
	for entry in op.depot_menu():
		if str(entry.label).contains("manifest"): (entry.run as Callable).call()
	_ok(str(op.depot_lines()).contains("LAST DROP") and op.manifest_read, "the manifest reads on the Depot's screen")
	var descent: Node3D = op.depot.get_node_or_null("DescentStage")
	if descent == null: descent = world.find_child("DescentStage", true, false) as Node3D
	_ok(descent != null, "the descent stage lies off the yard")
	if descent != null:
		_stand(descent.global_position + Vector3(8, 0, 6), descent.global_position)
		await create_timer(.8).timeout
		await _shot("04_descent_stage")

	# ---------- Walker 1 carries home to pad C ----------
	var w = world.walker
	var wm: MHMachine = op.walker_power
	wm.set_state("panel_l2", "open")
	wm.flip("main")
	MHRepairKit.add_part(wm.pull("relay_k4"))
	if MHRepairKit.take_part("relay"): wm.fit("relay_k4", "relay")
	wm.mend("actuator_l2")
	wm.flip("main")
	wm.press(); wm.press(); wm.press()
	_ok(wm.running and str(w.state) == "ready", "Walker 1 stands (%s)" % str(w.state))
	var reading_c := str(op.pad_reading("C"))
	_ok(reading_c.contains("ice buried near") and reading_c.contains("Survey cores"), "pad C's post tells of its buried ice (%s)" % reading_c.replace("
", " | "))
	_ok(op.choose_pad("C") and str(w.state) == "carrying", "pad C chosen: it carries the hab")
	w.global_position = w.target + Vector3(0, 0, 2.0)
	var until := Time.get_ticks_msec() + 30000
	while str(w.state) != "done" and Time.get_ticks_msec() < until: await process_frame
	_ok(op.home_down, "home's down at pad C (%s)" % str(w.state))
	_stand(w.target + Vector3(18, 0, 14), w.target + Vector3(0, 2, 0))
	await _fps_trace("after stepping to pad C", 3)
	await _shot("05_home_at_pad_c")

	# ---------- Spectrum on the real gypsum bank ----------
	var gypsum: Node3D = null
	for e in get_nodes_in_group("water_exposure"):
		if str(e.name).ends_with("gypsum"): gypsum = e
	_ok(get_nodes_in_group("water_exposure").size() == 6 and gypsum != null, "six water-story exposures, the gypsum bank among them")
	if gypsum != null:
		var aim: Vector3 = gypsum.global_position + Vector3(0, .4, 0)
		var you: Vector3 = gypsum.global_position + Vector3(3.2, 0, 2.0)
		_stand(you, aim)
		await physics_frame
		await _fps_trace("at the gypsum, slate down", 3)
		lens.raise("spectrum")
		await _fps_trace("Spectrum up, not reading", 3)
		lens._e_held = true
		var t0 := Time.get_ticks_msec()
		while not lens.spec_done and Time.get_ticks_msec() - t0 < 30000:
			_stand(you, aim)
			await process_frame
			if not lens.up:
				print("  the lens dropped: slate open %s · freeze %s · paused %s · looks %d" % [world.pda.is_open, world.player.get_meta("ui_freeze", false), paused, lens.spec_looks])
				break
		var replies_panel: Control = world.replies._panel if world.get("replies") != null else null
		if replies_panel != null and replies_panel.visible:
			var tall: float = replies_panel.get_viewport_rect().size.y
			_ok(replies_panel.get_global_rect().end.y < tall * .44, "the unanswered reply sits above the raised slate (bottom at %d%% of the screen)" % roundi(replies_panel.get_global_rect().end.y / tall * 100.0))
		else:
			print("  (no reply menu up at Spectrum)")
		lens._e_held = false
		_ok(lens.spec_done and str(lens.spec_target.get("rock", "")) == "gypsum", "Spectrum on the gypsum bank: '%s'" % str(lens.spec_words))
		await _shot("06_spectrum_gypsum")
		lens.lower()
		for i in 5: await process_frame
		# The others, read from a step away.
		for e in get_nodes_in_group("water_exposure"):
			if e == gypsum: continue
			var at: Vector3 = (e as Node3D).global_position
			var from := at + Vector3(2.6, 0, 1.6)
			_stand(from, at + Vector3(0, .2, 0))
			await physics_frame
			var got: Dictionary = lens.spec_aimed()
			_ok(str(got.get("rock", "")) == str(e.name).trim_prefix("Exposure_"), "aimed at %s: reads %s" % [e.name, str(got.get("rock", got.get("kind", "nothing")))])

	await _fps_trace("lens lowered, after the reads", 4)
	# ---------- the counter over pad C's ice ----------
	print("  deposits: ", MHGame.site().get("ice_deposits", []), " · pad C at ", Vector2(w.target.x, w.target.z), " · pad C reads: ", str(op.pad_reading("C")).replace("
", " | "))
	_ok(bool(MHGame.base_site.get("pad_ice", false)), "the pads' ice is on the site's map (%d deposits)" % (MHGame.site().get("ice_deposits", []) as Array).size())
	var near_c := Vector2.INF
	for dep in MHGame.site().get("ice_deposits", []):
		var dc := Vector2(float(dep.x), float(dep.z))
		if float(dep.richness) >= .12 and dc.distance_to(Vector2(w.target.x, w.target.z)) < near_c.distance_to(Vector2(w.target.x, w.target.z)): near_c = dc
	_ok(not is_inf(near_c.x) and near_c.distance_to(Vector2(w.target.x, w.target.z)) < 200.0, "coreable ice near pad C (%d m off)" % roundi(near_c.distance_to(Vector2(w.target.x, w.target.z))) if not is_inf(near_c.x) else "coreable ice near pad C (none)")
	if is_inf(near_c.x): near_c = Vector2(w.target.x, w.target.z)
	world.field_kit.select(0)
	var start: Vector3 = Vector3(near_c.x - 35, 0, near_c.y + 10)
	var finish: Vector3 = Vector3(near_c.x + 35, 0, near_c.y - 10)
	var lowest := INF
	for i in 240:
		var p := start.lerp(finish, i / 239.0)
		p.y = MHSiteTerrain.height(p.x, p.z) + .1
		_expect_jump = 2
		_wanted = Vector3.INF
		world.player.global_position = p
		world.player.velocity = Vector3.ZERO
		(world.player.get_node("Head/Camera3D") as Camera3D).look_at(p + (finish - start).normalized() * 10.0 + Vector3(0, -3, 0), Vector3.UP)
		await process_frame
		if world.corer_counter.on(): lowest = minf(lowest, float(world.corer_counter.rate))
	_ok(lowest < INF, "the corer's out and counting")
	_ok(lowest < 420.0 * .9 or not (world.corer_counter.lows as Array).is_empty(), "a dip near pad C (lowest %.0f n/s, %d lows)" % [lowest, (world.corer_counter.lows as Array).size()])
	await _shot("07_counter_pad_c")
	world.field_kit.select(0)   # put it away

	# ---------- Scan the shelf rack ----------
	var rack: Node3D = op.depot.get_node_or_null("ShelfRack")
	_ok(rack != null, "the shelf rack's in the yard")
	if rack != null:
		lens.raise("scan")
		lens._scan_toggle()
		var centre: Vector3 = lens.scan_centre(rack)
		var rb: Basis = rack.global_basis
		var k := 0
		for side in [rb.x, rb.z, -rb.x, -rb.z]:
			var spot: Vector3 = centre + (side as Vector3).normalized() * 3.0
			spot.y = maxf(MHSiteTerrain.height(spot.x, spot.z), rack.global_position.y)
			for i in 50:
				_stand(spot, centre)
				lens._scan_tick(1.0 / 60.0)
				await process_frame
			if k == 1: await _shot("08_scan_rack")
			k += 1
		var top: Vector3 = rack.global_transform * Vector3(lens.scan_box(rack).get_center().x, lens.scan_box(rack).end.y, lens.scan_box(rack).get_center().z)
		var over: Vector3 = centre + rb.x.normalized() * .7
		over.y = rack.global_position.y
		for i in 60:
			_stand(over, top)
			lens._scan_tick(1.0 / 60.0)
			await process_frame
		_ok(lens.scanned.has("depot_rack") and MHChapterOne.known.has("spare_parts_rack"), "the rack scanned into a print file (%s)" % str(lens.faces("depot_rack")))
		await _shot("09_scan_closed")
		lens.lower()
		for i in 5: await process_frame

	# ---------- Signal to the lost drone ----------
	var drone: Node3D = world.get_node_or_null("LostDrone")
	_ok(drone != null, "the lost drone is out there")
	if drone != null:
		var from: Vector3 = depot_at + Vector3(0, 0, 20)
		var off: Vector3 = drone.global_position - from
		_stand(from, from + Vector3(off.x, 0, off.z).normalized() * 30.0 + Vector3(0, 1.2, 0))
		lens.raise("signal")
		var cam := world.player.get_node("Head/Camera3D") as Camera3D
		for j in 48:
			var a := j * TAU / 48.0
			_expect_jump = 2
			world.player.global_position = from
			cam.look_at(cam.global_position + Vector3(sin(a), -.05, -cos(a)), Vector3.UP)
			await process_frame
			await process_frame
		cam.look_at(cam.global_position + Vector3(off.x, 0, off.z).normalized() + Vector3(0, -.05, 0), Vector3.UP)
		for i in 10: await process_frame
		lens._sig_mark()
		_ok(float(lens.signal_mark) >= 0.0, "a heading marked: %d°" % roundi(float(lens.signal_mark)))
		var bearing := wrapf(rad_to_deg(atan2(off.x, -off.z)), 0.0, 360.0)
		_ok(absf(wrapf(float(lens.signal_mark) - bearing, -180.0, 180.0)) < 30.0, "it points at the drone (marked %d°, true %d°)" % [roundi(float(lens.signal_mark)), roundi(bearing)])
		await _shot("10_signal")
		lens.lower()
		_stand(drone.global_position + Vector3(2.5, 0, 1.5), drone.global_position)
		for i in 10: await process_frame
		_ok(drone.interact() and op.drone_card, "its data card's pulled")
		await create_timer(.6).timeout
		await _shot("11_drone")

	_end()

var _low_said := false
var _last_at := Vector3.INF
func _watch() -> void:
	if world == null or not is_instance_valid(world) or world.get("suit") == null: return
	if float(world.suit.o2) < .25 and not _low_said:
		_low_said = true
		print("  (suit air fell to %d%% at sol hour %.1f: topped up for the run)" % [roundi(float(world.suit.o2) * 100.0), MHGame.sol_hour])
	if float(world.suit.o2) < .5: world.suit.o2 = 1.0
	# Held at mid-morning: the opening days' forced sleep at night would put
	# you to bed in the lander part-way through the run.
	if MHGame.sol_hour > 13.0 or MHGame.sol_hour < 8.0: MHGame.sol_hour = 10.0
	var at: Vector3 = world.player.global_position
	if not is_inf(_wanted.x) and at.distance_to(_wanted) > 30.0 and not _moved_said:
		_moved_said = true
		var movers := []
		for n in world.find_children("*", "Node", true, false):
			var sc: Script = n.get_script()
			if sc == null: continue
			var file := sc.resource_path.get_file()
			if file == "airlock_door.gd" and n.get("phase") != null: movers.append("%s phase %s" % [n.name, n.get("phase")])
			if file == "gar_y_rescue.gd": movers.append("rescue " + str(n.name))
			if file == "wake_up.gd": movers.append("wake-up (strapped %s)" % n.get("strapped"))
		print("  (moved off the spot by something else: %d m away at %s, %d frames after the tool put it there · passed out %s · metas %s · active: %s)" % [roundi(at.distance_to(_wanted)), str(at), Engine.get_process_frames() - _wanted_frame, world.suit.get("passed_out"), str(world.player.get_meta_list()), str(movers)])
	if not is_inf(_last_at.x) and at.distance_to(_last_at) > 200.0 and _expect_jump == 0: print("  (the player jumped %d m without the tool: to %s)" % [roundi(at.distance_to(_last_at)), str(at)])
	_expect_jump = maxi(0, _expect_jump - 1)
	_last_at = at

var _expect_jump := 0
var _wanted := Vector3.INF
var _wanted_frame := 0
var _moved_said := false

func _end() -> void:
	print("runthrough: ", "ALL OK" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)

func _ok(ok: bool, what: String) -> void:
	if not ok: failures += 1
	print("OK   " if ok else "FAIL ", what)

func _stand(at: Vector3, target: Vector3) -> void:
	at.y = maxf(at.y, MHSiteTerrain.height(at.x, at.z) + .05)
	_expect_jump = 2
	_wanted = at
	_wanted_frame = Engine.get_process_frames()
	world.player.global_position = at
	world.player.velocity = Vector3.ZERO
	# Aim the way the mouse does (body yaw, head pitch), so the player's own
	# look doesn't undo it a frame later.
	var head := world.player.get_node("Head") as Node3D
	var camera := head.get_node("Camera3D") as Camera3D
	var dir: Vector3 = target - camera.global_position
	world.player.rotation.y = atan2(-dir.x, -dir.z)
	head.rotation.x = atan2(dir.y, Vector2(dir.x, dir.z).length())
	camera.rotation = Vector3.ZERO

## Frames a second, second by second, for a while.
func _fps_trace(what: String, seconds: int) -> void:
	var out := []
	for k in seconds:
		var f0 := Engine.get_process_frames()
		var m0 := Time.get_ticks_msec()
		await create_timer(1.0).timeout
		out.append(roundi((Engine.get_process_frames() - f0) * 1000.0 / maxf(1.0, Time.get_ticks_msec() - m0)))
	print("  [%s] fps by second: %s · process %.0f ms · physics %.0f ms · nav %.0f ms · objects %d · nodes %d" % [what, str(out), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])

func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	print("  [%s] %d fps · %d draw calls · focused %s" % [shot_name, Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), DisplayServer.window_is_focused()])
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")
