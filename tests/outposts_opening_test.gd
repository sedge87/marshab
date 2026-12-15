extends SceneTree
const MHItems_ := preload("res://scripts/items.gd")

# The silent-outposts opening end to end (opening version 5;
# docs/archive/design-notes/silent-outposts.md §14, §17, §18): a new game by the dark landing pad,
# four lander rations; GAR-Y comes over a rise and finds you (the held look); the
# home-site posts and site B's changed ground on a survey line; the pad's
# screen woken by the jump pack, the mast's loose cable joint reseated, the
# jump, the beacon lit, the last-heard list on the slate, the library;
# Walker 1 called in by the beacon
# and ready at the pad; a home site chosen; the carry and set-down for good;
# no refold; the hab's three store crates (equipment list, take it all), the
# grow cabinet, rations home, sol 2; no plans on timers; the
# silhouettes; the descent's landing circle and safe spots off the yard.
# Saved and loaded mid-repair and mid-carry.
# Run with: godot --headless --path . --script res://tests/outposts_opening_test.gd
const BUILD_RULES := preload("res://scripts/build_rules.gd")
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
	_check(int(world.lifepod.rations) == op.LANDER_RATIONS, "the lander's few packs: the rest ride in the hab")
	# The home sites: survey posts with their readings; the changed one shows only on a survey line.
	_check(op._site_marks.size() == 4 and str(op.pad_reading("A")).contains("m to the landing pad"), "four home sites, marked, with readings")
	_check(get_nodes_in_group("scannable").filter(func(n): return str(n.get_meta("scan_id", "")) == "pad_post").is_empty(), "no survey posts or masts on the sites (3 Dec)")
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
	_check(op.depot != null and op.depot.pieces.size() == 2, "the pad's post and the mast's cable joint are there, nothing else")
	_check(op.depot.get_node_or_null("DescentStage") == null and op.depot.get_node_or_null("ShelfRack") == null, "no descent stage, no shelf rack")
	var d: MHMachine = op.pad_power
	_check(not d.running and d.state_of("conn") == "loose", "dark: the pad's off, its cable joint loose")
	# The prompts read.
	var display = op.depot.pieces.display
	_check(str(display.interaction_prompt().get("label", "")).contains("no power reaching") and not display.interaction_prompt().has("primary"), "the dead display: no power reaching it, nothing to clip on (slice 3)")
	_check(str(w.interaction_prompt().label).contains("no beacon"), "Walker 1's prompt: holding, no beacon fix (%s)" % str(w.interaction_prompt().label))
	# Loop slice 3: the first print, before the pad.
	_check(op.ask_section() == "oo_ask_print", "first: Castle suggests the suit printer (%s)" % op.ask_section())
	var hatch_field: Node = world.get("item_field")
	var home_at: Vector3 = world.lander.global_position
	var by_hatch := {}
	for i in (hatch_field.spots as Array).size():
		var s: Dictionary = hatch_field.spots[i]
		if str(s.kind) in ["copper", "basalt"] and Vector2(s.at.x - home_at.x, s.at.z - home_at.z).length() < 40.0 and not by_hatch.has(str(s.kind)): by_hatch[str(s.kind)] = i
	_check(by_hatch.has("copper") and by_hatch.has("basalt"), "copper and basalt lie within 40 m of the hatch")
	for k in by_hatch: hatch_field.pick_up(int(by_hatch[k]))
	world.lifepod.far_walked = true   # 6 Dec: stakes wait for your first long walk (docs/archive/design-notes/unlock-map.md)
	_check(bool(world.lifepod.print_plan("beacon")), "beacon stakes print from basalt and copper")
	world.lifepod._printed()
	_check(op.first_printed and MHItems_.carried.count("beacon") == 2, "the first print: two stakes")
	for k in ["beacon", "beacon", "copper"]: MHItems_.carried.erase(k)
	_check(op.ask_section() == "oo_ask_cable", "then Castle points at the pad's loose joint (%s)" % op.ask_section())
	_check(d.seen.has("conn") and op.repair_cards().size() == 1 and str(op.repair_cards()[0].lines).contains("Next:"), "the joint's marked from the start, and on the slate's repair card (%s)" % str(op.repair_cards()))
	# The connector: by hand, E, no tool.
	var conn = op.depot.pieces.conn
	_check(str(conn.interaction_prompt().get("primary", "")).contains("Push the connector home"), "the loose connector: push it home (%s)" % str(conn.interaction_prompt()))
	var saved: Dictionary = world.current_state()
	_check(saved.has("outposts") and int(saved.opening_days.version) == 5, "the save carries the opening")
	conn._finish("reseat")
	_check(d.state_of("conn") == "good" and d.display_state() == "live", "reseated: the screen comes up on the power unit")
	d.tick(.1)
	_check(op.ask_section() == "oo_ask_restart" and d.next_step().contains("light the beacon"), "no jump: next, light the beacon (%s)" % d.next_step())
	d.press()
	_check(d.running and op.pad_ran, "the beacon's lit")
	await create_timer(3.4).timeout
	_check(op.walker_called and str(w.state) == "walking", "the beacon calls Walker 1: it walks in (%s)" % str(w.state))
	op._walker_moment = op.WALKER_HOLD
	op._hold_on_walker(.1)
	_check(not bool(world.player.get_meta("ui_freeze", false)), "the held look at it ends")
	_check(op.last_heard().size() >= 10 and str(op.last_heard()[0]).contains("SOL -70"), "the last-heard list, newest first (%s)" % str(op.last_heard().slice(0, 2)))
	var slate = load("res://scripts/pda_screen.gd").new()
	slate.world = world
	var tab_ids: Array = slate.tabs("radio").map(func(t): return str(t[0]))
	_check(tab_ids.has("heard"), "the slate's Radio app has the last-heard page (%s)" % str(tab_ids))
	slate.free()
	_check(op.library and not MHChapterOne.known.has("science_workbench"), "the library downloaded (the Lab bench is a scan out there now)")
	var finds := get_nodes_in_group("scannable").filter(func(n): return str(n.get_meta("scan_id", "")).begins_with("kit_"))
	# 6 Dec: five plans' machines, the equipment bench, the survey console, and seven Mk IIs.
	_check(finds.size() == 16, "the robots' sixteen machines (the Rodwell joined 6 Dec, the algae tank 7 Dec) stand out there to scan (%d)" % finds.size())
	# 3 Dec: you choose while it walks in: the pad's Home sites page, or a post.
	_check(str(w.state) == "walking" and op.can_call("A"), "the sites can be chosen while it walks in")
	op.open_sites()
	op._site_focus = "C"
	_check(str(op.pad_lines()).contains("HOME SITE C") and str(op.pad_lines()).contains("FROM WALKER 1") and not op.pad_side().is_empty(), "the Home sites page: site C's card and the map")
	op._sites_open = false
	op._refresh_marks()
	_check(op._site_marks.A.is_in_group("landmark"), "the four sites are on the compass")
	_check(op.send_walker("B") and op.pad == "B" and str(w.state) == "heading", "one Send sends it to site B (5 Dec: no second press)")
	_check(BUILD_RULES.module_zone(world.builder, "w1").is_empty(), "nothing's planned for you: you place the hab")
	_check(op.can_call("A") and not op.can_call("B"), "while it walks, you can send it to another site instead")
	op.choose_pad("A")
	_check(op.pad == "A" and str(w.state) == "heading" and absf(Vector2(w.spot.x, w.spot.z).distance_to(Vector2(op.pad_spot("A").x, op.pad_spot("A").z)) - op.KIT_EDGE) < 1.0, "changed your mind: it turns for site A's edge")
	_check(op.ask_section() == "oo_ask_pad", "heading: Castle talks sites")
	# Site A it is.
	var mid_carry: Dictionary = world.current_state()
	w.global_position = w.spot + Vector3(0, 0, 2.0)
	var until := Time.get_ticks_msec() + 15000
	while str(w.state) != "parked" and Time.get_ticks_msec() < until:
		await process_frame
	_check(str(w.state) == "parked" and BUILD_RULES.stage(world.builder) == "set_down", "on site A it kneels and waits for your plan (%s)" % str(w.state))
	_check(str(w.interaction_prompt().get("primary", "")).contains("Plan your hab") and str(w.interaction_prompt().get("label", "")).contains("6 cells"), "E on it: plan your hab; it says what the kit holds")
	_check(op.ask_section() == "oo_ask_place", "Castle: your call where it sits")
	# You place it: turned, off-centre, on the levelled square.
	var b = world.builder
	b.active_base = "w1"
	b.kind = "general"
	b.equipment_id = ""
	# The kit drop is the Site plan lesson: look, place, door, build.
	_check(b._lesson_step() == "look", "the lesson starts: find the levelled ground (%s)" % b._lesson_step())
	b.lesson_done["look"] = true
	_check(b._lesson_step() == "place", "then place the hab")
	b._rotate_airlock()
	var site_cell := Vector2i(roundi(op.pad_spot("A").x / b.CELL) + 2, roundi(op.pad_spot("A").z / b.CELL) - 1)
	world.player.global_position = op.pad_spot("A") + Vector3(40, 2, 40)
	var cells: Array = BUILD_RULES.fixed_cells(b, "general", site_cell)
	_check(cells.size() == 6 and b._invalid_reason(cells) == "", "a turned hab fits on the square (%s)" % b._invalid_reason(cells))
	var far_cells: Array = BUILD_RULES.fixed_cells(b, "general", site_cell + Vector2i(30, 0))
	_check(b._invalid_reason(far_cells) != "", "off the levelled ground it won't go (%s)" % b._invalid_reason(far_cells))
	# The kit drop: a drag draws your own rectangle, 4 to 6 cells.
	var seven: Array = b._cells(site_cell, site_cell + Vector2i(6, 0))
	_check(seven.size() == 7 and b._invalid_reason(seven).contains("6 cells"), "seven cells is more than the kit (%s)" % b._invalid_reason(seven))
	var four: Array = b._cells(site_cell, site_cell + Vector2i(3, 0))
	_check(four.size() == 4 and b._invalid_reason(four) == "", "a 1 × 4 hab is fine (%s)" % b._invalid_reason(four))
	_check(b._invalid_reason(b._cells(site_cell, site_cell + Vector2i(2, 0))) != "", "three cells is too small")
	var core := {"kind": "general", "cells": cells, "door_direction": b.airlock_direction, "cost": 0}
	BUILD_RULES.placed(b, core)
	b.zones.append(core)
	var feed_before := float(MHChapterOne.feedstock_kg)
	BUILD_RULES.with_airlock(b, core)
	_check(bool(core.carried) and b.zones.filter(func(z): return str(z.kind) == "airlock" and str(z.get("base", "")) == "w1").size() == 1, "one click: the module and its airlock")
	_check(not op.can_call("B"), "planned: the site's settled")
	# 6 Dec playtest: no confirm step; drawn is built.
	_check(str(w.state) == "carrying", "drawn: Walker 1 carries the kit to your plan straight away (%s)" % str(w.state))
	_check(w._mark != null, "stakes show where it's going")
	until = Time.get_ticks_msec() + 30000
	while str(w.state) != "done" and Time.get_ticks_msec() < until:
		await process_frame
	_check(str(w.state) == "done" and op.home_down, "set down: home's down (%s)" % str(w.state))
	_check(world.module_life != null, "its life support starts")
	# B inside the new hab furnishes it (5 Dec playtest: "b did nothing inside").
	var inside_at := Vector2.ZERO
	for c in BUILD_RULES.module_zone(world.builder, "w1").cells: inside_at += Vector2(c) * world.builder.CELL
	inside_at /= 6.0
	world.player.global_position = Vector3(inside_at.x, float(world.builder.bases.w1.y) + .2, inside_at.y)
	var b_key := InputEventKey.new()
	b_key.keycode = KEY_B
	b_key.pressed = true
	world.builder._unhandled_input(b_key)
	await process_frame
	_check(bool(world.interior_builder.active), "B inside the hab opens interior build (%s)" % BUILD_RULES.b_reason(world.builder))
	if bool(world.interior_builder.active): world.interior_builder.exit()
	_check(MHChapterOne.placed_count("site_plan_terminal", world.builder) == 1 and MHChapterOne.placed_count("fabricator", world.builder) == 1, "slice 3: the site plan terminal and the Print Shop stand in the hab already")
	# 7 Dec playtest: both stand with their backs to a wall, facing the room.
	var hab_outline: PackedVector2Array = world.builder.zone_outline(BUILD_RULES.module_zone(world.builder, "w1"))
	var hab_mid := Vector2.ZERO
	for q in hab_outline: hab_mid += q
	hab_mid /= float(hab_outline.size())
	for item in world.builder.placed_interior:
		if not str(item.id) in ["site_plan_terminal", "fabricator"]: continue
		var at := Vector2(item.position.x, item.position.z)
		var edge := INF
		for i in hab_outline.size(): edge = minf(edge, at.distance_to(Geometry2D.get_closest_point_to_segment(at, hab_outline[i], hab_outline[(i + 1) % hab_outline.size()])))
		var depth: float = world.builder._free_interior_size(EquipmentCatalog.get_entry(str(item.id))).z
		var front := Vector2(-sin(float(item.rotation_y)), -cos(float(item.rotation_y)))
		_check(edge <= depth * .5 + .6, "%s stands against a wall (%.2f m off it)" % [item.id, edge - depth * .5])
		_check(front.dot(hab_mid - at) > 0.0, "%s faces into the room" % item.id)
	_check(bool(w._going_back), "Walker 1 walks back to the landing pad")
	w.refold()
	_check(str(w.state) == "done", "the carrier never refolds")
	# The kit drop (5 Dec): no stores crate. Feedstock in the Print Shop, rations on the shelf.
	await process_frame
	_check(get_nodes_in_group("hab_crate").is_empty() and op.sealed_crates() == 0, "no stores crate in the hab")
	_check(is_equal_approx(float(MHChapterOne.feedstock_kg) - feed_before, op.KIT_FEEDSTOCK_KG), "the kit's feedstock, and nothing else (%.0f kg)" % (float(MHChapterOne.feedstock_kg) - feed_before))
	_check(int(MHChapterOne.stock.get("regolith_intake", 0)) == 0 and int(MHChapterOne.stock.get("solar_array", 0)) == 0 and not MHRepairKit.has_part("relay") and MHRepairKit.jump_capacity < 5, "the intake and array are printed, the jump pack found: none in the kit")
	MHChapterOne.stock["suit_locker"] = int(MHChapterOne.stock.get("suit_locker", 0)) + 1   # printed, for the locker check below
	var keeper: Node = null
	for n in world.get_children(): if n.has_method("open_locker"): keeper = n
	var page_script := preload("res://scripts/pack_page.gd")
	_check(keeper != null and bool(keeper.open_locker("test_locker", "suit_locker")) and bool(world.pda.is_open) and page_script.at_locker == "test_locker", "a locker opens the slate, two-sided")
	world.pda.close()
	_check(page_script.at_locker == "", "put down, the next I is the pack alone")
	# Loop slice 1: materials round the lander, the suit printer by recipe, gear worn.
	var field: Node = world.get("item_field")
	_check(field != null and (field.spots as Array).size() >= 240, "materials lie round the lander and out on the far ground (%d)" % (field.spots as Array).size())
	if field != null:
		var items_script := preload("res://scripts/items.gd")
		var basalt_at := -1
		for i in (field.spots as Array).size():
			if str(field.spots[i].kind) == "basalt" and not field.taken.has(i):
				basalt_at = i
				break
		_check(basalt_at >= 0 and bool(field.pick_up(basalt_at)) and items_script.carried.has("basalt"), "a basalt chip picked up")
		items_script.carried.append("copper")
		items_script.carried.append("silica")
		var pod: Node = world.lifepod
		# Slice 8 (6 Dec): lamp heads, the big bottle and the scrubber are the Workshop bench's now.
		_check(not bool(pod.print_plan("lamp")), "the lamp+ isn't on the suit printer: the Workshop's bench makes lamp heads")
		world.suit.wear("boots")
		_check(is_equal_approx(float(world.player.get_meta("gear_speed", 1.0)), 1.18), "lope boots: faster outside")
		world.suit.unwear("boots")
		_check(str(field.hint("silica")).contains("of the lander"), "the printer can say where silica lies (%s)" % str(field.hint("silica")))
		# Loop slice 2: far materials into gear.
		_check(str(field.hint("gypsum")).contains("dry channel"), "and where gypsum lies (%s)" % str(field.hint("gypsum")))
		for k in ["basalt", "basalt", "clay", "clay", "clay", "clay", "silica", "copper"]: items_script.carried.append(k)
		MHMaterials.carried["hematite"] = float(MHMaterials.carried.get("hematite", 0.0)) + 20.0
		_check(not bool(pod.print_plan("big_bottle")), "nor the big bottle (the bench, slice 8)")
		var bare_air := float(world.suit.o2_hours())
		_check(bool(world.suit.wear("big_bottle")) and is_equal_approx(float(world.suit.o2_hours()) - bare_air, 8.0), "worn: eight more hours of air (%.1f)" % float(world.suit.o2_hours()))
		world.suit.unwear("big_bottle")
		_check(not bool(pod.print_plan("scrubber")), "nor the scrubber (the bench, slice 8)")
		_check(bool(world.suit.wear("scrubber")) and world.suit.addons.has("scrubber"), "the scrubber on its back slot")
		world.suit.unwear("scrubber")
		_check(bool(pod.print_plan("filter")), "the water filter prints from clay and silica")
		pod._printed()
		_check(is_equal_approx(float(pod.core().recovers), .4), "the filter's in the lander's water loop")
	# Setting up home: Castle nudges the next step (5 Dec).
	var bl = world.builder
	_check(op.ask_section() == "oo_ask_intake", "Castle: the terminal and Print Shop stand ready, so the array and the intake (%s)" % op.ask_section())
	var tmp := [{"kind": "solar", "cells": [Vector2i(900, 900)], "base": "w1", "cost": 0}, {"kind": "regolith_intake", "cells": [Vector2i(902, 900)], "base": "w1", "cost": 0}]
	bl.zones.append_array(tmp)
	_check(op.ask_section() == "oo_ask_free", "then you're free, no wait for sol 2 (%s)" % op.ask_section())
	for z in tmp: bl.zones.erase(z)
	# Home: the grow cabinet, rations stowed, sol 2.
	var cab = op.cabinet
	_check(cab != null and world.builder.is_inside(cab.global_position + Vector3(0, 1, 0)), "the grow cabinet's inside the hab")
	if cab != null:
		cab.grow(20.0)
		_check(cab.meals >= 1, "greens ripen in about 20 hours")
		world.body.fed_hours = 30.0
		_check(cab.interact() and float(world.body.fed_hours) < 1.0, "pick and eat them: fed")
		# Loop slice 2: a gentle push, a hot meal, fertiliser.
		world.body.fed_stretch = 1.0
		world.body.fed_hours = 9.0
		_check(world.body.peckish() and not world.body.hungry(), "peckish at 8 hours")
		world.body.fed_hours = 15.0
		_check(world.body.hungry() and float(world.body.o2_factor()) >= 1.09 and is_equal_approx(float(world.body.hands_factor()), 1.0), "hungry at 14: harder breathing, hands as quick")
		cab.meals = 1
		world.lifepod.rations = maxi(1, int(world.lifepod.rations))
		var packs_before := int(world.lifepod.rations)
		_check(cab.interact() and int(world.lifepod.rations) == packs_before - 1 and is_equal_approx(float(world.body.fed_stretch), 1.5), "greens and a ration: a hot meal")
		world.body.fed_hours = 10.0
		_check(not world.body.peckish() and "well fed" in world.body.needs_words(), "well fed: not peckish at 10 hours")
		preload("res://scripts/items.gd").carried.append("fertiliser")
		var before_grown := float(cab.grown)
		_check(cab.interact_secondary() and float(cab.fertilised) > 70.0, "fertiliser fed to the cabinet")
		cab.grow(2.0)
		_check(is_equal_approx(float(cab.grown) - before_grown, 4.0), "it grows twice as fast")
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
	# The core can come down once it's empty (3 Dec playtest: complete freedom).
	var core_at: int = world.builder.zones.find(BUILD_RULES.module_zone(world.builder, "w1"))
	var why: String = BUILD_RULES.core_down_reason(world.builder, world.builder.zones[core_at])
	if why.is_empty():
		world.builder._take_core_down(core_at)
		_check(not BUILD_RULES.module_zone(world.builder, "w1").is_empty(), "the first click only asks")
		world.builder._take_core_down(core_at)
		_check(BUILD_RULES.module_zone(world.builder, "w1").is_empty() and BUILD_RULES.stowed(world.builder, "w1") and world.module_life == null and op.cabinet == null, "the second: the core's down, packed in the store")
		_check(BUILD_RULES.offered(world.builder, "general") and BUILD_RULES.cost(world.builder, "general") == 0, "and it goes back up from the Rooms bar, free")
	else:
		_check(why.contains("inside"), "it comes down only empty (%s)" % why)
	var after: Dictionary = world.current_state()
	world.queue_free()
	for i in 5: await process_frame
	# Loaded mid-carry: it's down at the pad.
	var again = await _world(mid_carry)
	_check(again.outposts != null and again.walker != null and bool(again.walker.carrier), "loaded mid-carry: the opening and the carrier are back")
	for i in 10: await process_frame
	_check(str(again.walker.state) == "heading" and again.outposts.pad == "A", "loaded on its way: still heading for site A (%s)" % str(again.walker.state))
	_check(again.outposts.pad_power.running and again.outposts.library, "the pad's still lit, the library still downloaded")
	again.queue_free()
	for i in 5: await process_frame
	var third = await _world(saved)
	_check(third.outposts.pad_power.state_of("conn") == "loose" and not third.outposts.pad_power.running and third.outposts.pad_power.seen.has("screen"), "loaded mid-repair: its screen read, the cable still loose, the pad still off")
	_check(str(third.walker.state) == "stalled", "and Walker 1's still frozen")
	# The silhouettes and the descent's view.
	var opening = load("res://scripts/outposts_opening.gd")
	for shape in ["mast", "plant", "fallen_mast", "array", "dome", "rig", "sheds", "depot"]:
		var n = opening.silhouette(shape)
		_check(n != null and n.get_child_count() > 1, "a %s silhouette" % shape)
		if n != null: n.free()
	var menu = load("res://scripts/main_menu.gd")
	var landing: Dictionary = menu.outposts_landing()
	_check(not landing.is_empty() and menu.entry_area().distance_to(landing.centre) < 1.0, "the descent aims at the landing area by the pad")
	_check(landing.centre.distance_to(landing.depot) - float(landing.radius) > 100.0, "the landing circle stays off the pad")
	# The descent's cameras mark safe spots, none on the pad's yard.
	var descent = load("res://scripts/descent.gd").new()
	descent.centre = landing.centre
	descent.outposts(landing.depot, float(landing.keep_off))
	var hud := CanvasLayer.new()
	hud.add_child(Control.new())
	descent._hud = hud
	descent.add_child(hud)
	descent._find_safe_spots()
	_check(descent._safe.size() >= 1, "the cameras mark safe spots by the pad (%d)" % descent._safe.size())
	_check(descent._safe.all(func(sp): return ((sp.at as Vector2) + landing.centre).distance_to(landing.depot) >= float(landing.keep_off)), "none on the pad's yard")
	descent.free()
	print("outposts_opening_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)
