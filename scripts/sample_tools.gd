extends Node

## Step 5's field kit (docs/archive/design-notes/samples-lab-journal.md §3–4): the scoop, rock
## chips and the six-slot sample case, with the hand corer from step 4.
## Outside, with nothing else in view:
##   - aim at a rock and hold E: chip a sample (one per rock);
##   - look down at the ground and hold E: scoop regolith;
##   - on surveyed ground the hand corer has E instead (hand_corer.gd);
##   - in a cave, aim at the wall and hold E: chip it (one per 3 m of wall),
##     or cut ice in the ice cave and at the lava tube's ice; the suit logs
##     its readings at the tube's reading spot by itself (cave_climate).
## Samples go in the suit pack (scripts/pack.gd, 5 Dec): I opens it on the
## slate, where Q leaves one behind. Back at base, E on a Science
## Workbench or the Sample Storage Cabinet unloads the case, and E on a
## workbench opens the lab.

const MHLocker := preload("res://scripts/locker.gd")
const FIELD_KIT := preload("res://scripts/field_kit.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const CHIP_SECONDS := 1.6
const SCOOP_SECONDS := 1.2
const REACH_M := 3.0
## Looking down this far (radians below level) means you're looking at the ground at your feet.
const LOOK_DOWN := -.55
const KEEP_CLEAR_M := 8.0
const CUT_SECONDS := 2.2
const CAVE_CELL := 3.0   # metres of cave wall one chip uses up
const PIP_COLOURS := {"regolith": Color("#B58A62"), "rock": Color("#8C8A88"), "ice_core": Color("#8CC3CB")}

var world: Node
var _held := 0.0
var _info_held := 0.0
var _ring: Control
var _pips: Control
var _rocks: Array = []
var _reading_check := 0.0
const AIR_READING_M := 150.0

func setup(target_world: Node) -> Node:
	world = target_world
	return self

## Chunk 3: a rock placed by the story can be aimed at like the site's own.
func add_rock(at: Vector2, size: float) -> void:
	_rocks.append([at, size])

const ICE_CUT := preload("res://scripts/ice_cut.gd")
var ice_cut: Node      # cutting ice by hand (scripts/ice_cut.gd)
var _cut_was_down := false

func _ready() -> void:
	ice_cut = ICE_CUT.new().setup(world)
	add_child(ice_cut)
	ice_cut.finished.connect(_cut_done)
	add_to_group("sample_tools")
	add_to_group("interaction_claims")
	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.set_anchors_preset(Control.PRESET_CENTER)
	_ring.offset_left = -40; _ring.offset_top = -40; _ring.offset_right = 40; _ring.offset_bottom = 40
	_ring.visible = false
	_ring.draw.connect(_draw_ring)
	world.overlay_layer.add_child(_ring)
	_pips = Control.new()
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pips.anchor_left = .5; _pips.anchor_right = .5; _pips.anchor_top = 1; _pips.anchor_bottom = 1
	_pips.offset_left = -66; _pips.offset_right = 66; _pips.offset_top = -112; _pips.offset_bottom = -98
	_pips.draw.connect(_draw_pips)
	world.overlay_layer.add_child(_pips)
	for placement in MHSiteTerrain.rock_placements():
		_rocks.append([Vector2(placement.position.x, placement.position.z), float(placement.get("scale", 1.0))])

# ---------- where a sample could come from ----------

func _outside_free() -> bool:
	if not MHSamples.on() or not MHChapterOne.has_corer: return false
	var player: Node3D = world.player
	if player == null or bool(player.get_meta("driving", false)) or bool(player.get_meta("riding", false)) or player._any_build_mode_active(): return false
	if world.builder.is_inside(player.global_position) or world.lander.cabin_contains(player.global_position): return false
	if world.explore_hud != null and world.explore_hud.call("_looked_at_interactable") != null: return false
	var corer: Node = world.hand_corer
	return corer == null or str(corer.call("prompt")).is_empty()

## The rock you're aiming at: {point (Vector3), key, cave} or {}. In a cave,
## any wall or rock you aim at; outside, the site's rock props.
func _rock_target() -> Dictionary:
	var camera := world.player.get_node("Head/Camera3D") as Camera3D
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_transform.basis.z * REACH_M)
	query.exclude = [world.player.get_rid()]
	var hit: Dictionary = world.player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return {}
	var cave := MHCaves.cave_at(world.player.global_position)
	if not cave.is_empty():
		# Not the floor at your feet: that's for the scoop.
		if (hit.normal as Vector3).y > .7: return {}
		var p: Vector3 = hit.position
		return {"point": p, "key": "%s:%d,%d" % [cave.id, roundi(p.x / CAVE_CELL), roundi(p.z / CAVE_CELL)], "cave": cave}
	# The pale band in the Collapse pit's wall (scripts/pit_site.gd): ice to cut.
	var pit := get_tree().get_first_node_in_group("pit_site")
	if pit != null and pit.in_band(hit.position):
		var b: Vector3 = hit.position
		return {"point": b, "key": "pit_band:%d,%d" % [roundi(b.x / CAVE_CELL), roundi(b.z / CAVE_CELL)], "cave": {}, "band": true}
	if pit != null and pit.in_sky_ice(hit.position):
		var b: Vector3 = hit.position
		return {"point": b, "key": "sky_ice:%d,%d" % [roundi(b.x / CAVE_CELL), roundi(b.z / CAVE_CELL)], "cave": {}, "band": true, "clean": true}
	var at := Vector2(hit.position.x, hit.position.z)
	var best: Array = []
	var best_gap := INF
	for rock in _rocks:
		var gap := (rock[0] as Vector2).distance_to(at)
		if gap < float(rock[1]) * 1.3 + .4 and gap < best_gap: best = rock; best_gap = gap
	if best.is_empty(): return {}
	var point: Vector2 = best[0]
	return {"point": Vector3(point.x, MHSiteTerrain.height(point.x, point.y), point.y), "key": MHSamples.rock_key(point), "cave": {}}

## Whether a cave wall here is ice: the ice cave, or the ice at the lava tube's far end.
func _ice_wall(target: Dictionary) -> bool:
	if (target.cave as Dictionary).is_empty(): return false
	return str(target.cave.kind) == "ice_cave" or MHSamples.find_near(target.point) == "cave_ice"

## Ground at your feet when you look down: a point, or INF.
func _scoop_target() -> Vector3:
	var player: Node3D = world.player
	if (player.get_node("Head") as Node3D).rotation.x > LOOK_DOWN: return Vector3.INF
	var at := player.global_position - player.global_transform.basis.z * .9
	for node in [world.lander] + (world.cargo_landers as Array):
		if node != null and Vector2(node.global_position.x - at.x, node.global_position.z - at.z).length() < KEEP_CLEAR_M: return Vector3.INF
	if not world.builder.zones.is_empty() and world.builder.call("_zone_at_point", Vector2(at.x, at.z)).size() > 0: return Vector3.INF
	return at

## What E would do now: "chip", "cut" (cave ice), "chipped", "ore" (A5:
## break off iron-rich rock the Lab has named), "scoop" or "".
func prompt() -> String:
	if not _outside_free(): return ""
	var rock := _rock_target() if FIELD_KIT.holding_in(world, "hammer") else {}   # version 3: the hammer in hand (key 2)
	if not rock.is_empty():
		if rock.get("band", false): return "chipped" if MHSamples.chipped.has(str(rock.key)) else "cut"
		# Chunk 3: rock you've been told is iron-rich breaks off straight away.
		var told := MHSamples.rock_at(rock.point)
		if (rock.cave as Dictionary).is_empty() and MHMaterials.told.has(told) and MHMaterials.iron_rich(told): return "ore"
		if MHSamples.chipped.has(str(rock.key)):
			var kind := MHSamples.rock_at(rock.point)
			if MHMaterials.iron_rich(kind) and MHMaterials.known_rock(kind): return "ore"
			return "chipped"
		return "cut" if _ice_wall(rock) or rock.get("band", false) else "chip"
	return "scoop" if FIELD_KIT.holding_in(world, "scoop") and _scoop_target() != Vector3.INF else ""

func prompt_text() -> String:
	# The pale band with something else in hand: say what cuts it.
	if prompt().is_empty() and _outside_free() and not FIELD_KIT.holding_in(world, "hammer"):
		var look := _rock_target()
		if look.get("band", false) and not MHSamples.chipped.has(str(look.key)): return ("Glassy ice" if look.get("clean", false) else "Pale band") + ": bring out the hammer (2) to cut a sample"
	match prompt():
		"chip": return "Hold to chip a rock sample"
		"cut": return "" if ice_cut != null and ice_cut.active else "Tap to start cutting an ice block"
		"chipped": return "Already sampled"
		"ore":
			var rock := _rock_target()
			var why := MHMaterials.pull_reason(MHSamples.rock_at(rock.point), str(rock.key))
			return "Hold to break off iron-rich rock (%s)" % MHStyle.kg(roundi(MHMaterials.PULL_KG)) if why.is_empty() else why
		"scoop": return "Hold to scoop regolith"
	return ""

# ---------- holding E and I ----------

func _process(delta: float) -> void:
	_process_lab_marks()   # a bench's own read can prove ice too
	# Out on the ground with the corer: the case's visor pips (Classic HUD; the
	# wrist pad shows the count either way), the air reading and the I key.
	var out_here: bool = MHSamples.on() and MHChapterOne.has_corer and world.player != null and not world.builder.is_inside(world.player.global_position) and not bool(world.lander.cabin_contains(world.player.global_position)) and world.explore_hud != null and world.explore_hud.visible
	_pips.visible = false   # the wrist pad shows the count
	_pips.queue_redraw()
	var mode := prompt()
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_tree().paused
	# Ice is cut by hand, stroke by stroke (scripts/ice_cut.gd): a tap of E starts it.
	var cut_down := captured and MHInput.held("tool")
	if mode == "cut" and cut_down and not _cut_was_down and not ice_cut.active:
		var rock := _rock_target()
		if not rock.is_empty(): ice_cut.begin(rock)
	_cut_was_down = cut_down
	if ice_cut.active: mode = ""
	var holding := captured and MHInput.held("tool") and mode in ["chip", "scoop", "ore"]
	var was_held := _held
	_held = _held + delta if holding else 0.0
	# The tool works in your hand each stroke, so you see it going (2 Dec playtest).
	if holding and (was_held == 0.0 or int(was_held / .45) != int(_held / .45)):
		var kit: Node = FIELD_KIT.kit_in(world)
		if kit != null: kit.work("scrub" if mode == "scoop" else "tap")
	var need: float = {"chip": CHIP_SECONDS, "cut": CUT_SECONDS, "ore": MHMaterials.PULL_SECONDS}.get(mode, SCOOP_SECONDS)
	_ring.visible = _held > .15
	_ring.set_meta("fraction", clampf(_held / need, 0.0, 1.0))
	_ring.queue_redraw()
	if _held >= need:
		_held = 0.0
		_ring.visible = false
		_take(mode)
	# Inventory step 2 (5 Dec): rock stays in the pack until you stow it at a
	# locker, or the Print Shop's hopper or the smelter takes it.
	# The suit logs its readings at a cave's reading spot.
	_reading_check -= delta
	if _reading_check <= 0.0 and MHSamples.on() and world.player != null:
		_reading_check = 1.0
		var daylight := MHGame.sun_altitude(MHGame.sol_hour) > 0.0
		if MHSamples.find_near(world.player.global_position) == "cave_climate":
			world.call("show_chapter_messages", MHSamples.log_reading("cave_climate", daylight, _now()))
		# The air (mars_air): logged by day and by night, away from the base's own exhaust.
		elif out_here and world.player.global_position.distance_to(world.lander.global_position) > AIR_READING_M:
			world.call("show_chapter_messages", MHSamples.log_reading("mars_air", daylight, _now()))
	# I (5 Dec): the slate's Pack page now (scripts/player.gd), not the case's line.

func _now() -> float:
	return float(world.builder.simulation().hours_run)

func _take(mode: String) -> void:
	var message := {}
	if mode == "ore":
		var target := _rock_target()
		if target.is_empty(): return
		message = MHMaterials.pull(MHSamples.rock_at(target.point), str(target.key))
	elif mode == "chip" or mode == "cut":
		var rock := _rock_target()
		if rock.is_empty(): return
		var point: Vector3 = rock.point
		var extra := _cave_extra(rock.cave)
		if mode == "cut" and rock.get("clean", false): extra.merge({"unit": "tube_ice", "depth_m": snappedf(float(get_tree().get_first_node_in_group("pit_site").sky_depth()), 1.0), "purity": .9})
		elif mode == "cut" and rock.get("band", false): extra.merge({"unit": "pit_ice_band", "depth_m": snappedf(float(get_tree().get_first_node_in_group("pit_site").band_depth()), 1.0), "purity": .45})
		elif mode == "cut": extra.merge({"depth_m": 0.0, "purity": .9})
		else: extra["rock"] = MHSamples.rock_at(point)
		message = MHSamples.take("ice_core" if mode == "cut" else "rock", Vector2(point.x, point.z), _now(), extra)
		if str(message.id) == "sample": MHSamples.chipped[str(rock.key)] = true
	else:
		var at := _scoop_target()
		if at == Vector3.INF: return
		message = MHSamples.take("regolith", Vector2(at.x, at.z), _now(), _cave_extra(MHCaves.cave_at(world.player.global_position)))
	MHAudio.sfx("ui_click")
	world.call("show_chapter_messages", [message])

## The block's free (scripts/ice_cut.gd): into the case, intact or cracked.
func _cut_done(rock: Dictionary, intact: bool) -> void:
	if rock.is_empty(): return
	var point: Vector3 = rock.point
	var extra := _cave_extra(rock.cave)
	if rock.get("clean", false): extra.merge({"unit": "tube_ice", "depth_m": snappedf(float(get_tree().get_first_node_in_group("pit_site").sky_depth()), 1.0), "purity": .9})
	elif rock.get("band", false): extra.merge({"unit": "pit_ice_band", "depth_m": snappedf(float(get_tree().get_first_node_in_group("pit_site").band_depth()), 1.0), "purity": .45})
	else: extra.merge({"depth_m": 0.0, "purity": .9})
	extra["intact"] = intact
	var message := MHSamples.take("ice_core", Vector2(point.x, point.z), _now(), extra)
	if str(message.id) == "sample":
		MHSamples.chipped[str(rock.key)] = true
		if not intact: message.text = "Cracked in places: the Lab will read less from it. " + str(message.text)
	world.call("show_chapter_messages", [message])

## A sample from inside a cave is labelled with the cave's own ground.
func _cave_extra(cave: Dictionary) -> Dictionary:
	return {} if cave.is_empty() else {"unit": str(cave.kind), "in_cave": true}

## A good or thin core goes in the case too, if there's room (hand_corer.gd).
func keep_core(core: Dictionary) -> Array:
	if bool(core.get("dry", true)) or MHSamples.case_full(): return []
	return [MHSamples.take("ice_core", Vector2(float(core.x), float(core.z)), _now(), {"depth_m": float(core.depth_m), "purity": float(core.purity)})]

func _draw_ring() -> void:
	var c := Vector2(40, 40)
	_ring.draw_arc(c, 30.0, 0.0, TAU, 48, Color(1, 1, 1, .25), 5.0, true)
	_ring.draw_arc(c, 30.0, -PI * .5, -PI * .5 + TAU * float(_ring.get_meta("fraction", 0.0)), 48, MHStyle.accent, 5.0, true)

func _draw_pips() -> void:
	for i in MHSamples.CASE_SLOTS:
		var rect := Rect2(Vector2(i * 22.0, 0.0), Vector2(16, 14))
		if i < MHSamples.case_items.size():
			_pips.draw_rect(rect, PIP_COLOURS.get(str(MHSamples.case_items[i].kind), Color.WHITE))
		else:
			_pips.draw_rect(rect, Color(1, 1, 1, .35), false, 1.5)

# ---------- at base: unload, open the lab ----------

func _equipment(target: Node) -> Array:
	var node := target
	while node != null:
		if node.has_meta("interior_placement_id"): return [str(node.get_meta("equipment_id", "")), str(node.get_meta("interior_placement_id"))]
		node = node.get_parent()
	return [str(target.get("equipment_id")) if target != null else "", ""]

## The pack's rock and the rock in lockers nearby go to the ore store (the smelter, the hopper).
func _rock_in(target: Node) -> void:
	MHMaterials.unload()
	MHLocker.rock_to_store(world.builder, (target as Node3D).global_position if target is Node3D else world.player.global_position)

func claim_label(target: Node) -> String:
	if not MHSamples.on() or target == null: return ""
	var id: String = _equipment(target)[0]
	if id in ["science_workbench", "sample_storage_cabinet"]:
		var waiting := MHSamples.case_items.size() + MHLocker.samples_near(world.builder, (target as Node3D).global_position if target is Node3D else world.player.global_position)
		if waiting > 0: return "Take in your samples (%d, pack and lockers)" % waiting
	if id == "sample_display_case": return "Look at the samples"
	# A5: a sample being done by hand, station by station, then the workbench.
	if not MHSamples.hand.is_empty():
		if id == "science_workbench":
			var waiting := _stations_waiting()
			return "Next: the %s" % MHSamples.station_label(str(waiting[0])).to_lower() if not waiting.is_empty() else "Put the analysis together"
		if id in MHSamples.CHAIN: return MHSamples.step_action(id)
	if id == "science_workbench": return "Open the lab"
	# A5: the Workshop's smelter and the Greenhouse's washer, by hand the first time.
	if id == "smelter": return MHMaterials.smelter_action()
	if id == "regolith_washer": return MHGreenhouse.washer_action(world.builder)
	return ""

func claim(target: Node, method_name: String) -> bool:
	if method_name != "interact" or claim_label(target).is_empty(): return false
	var found := _equipment(target)
	MHAudio.sfx("ui_click")
	var id := str(found[0])
	if MHSamples.case_items.is_empty() and not MHSamples.hand.is_empty() and (id == "science_workbench" or id in MHSamples.CHAIN):
		if id == "science_workbench": _at_bench(target)
		else: _at_station(id, target)
		return true
	if id == "sample_display_case":
		var holder := _station_node(target)
		var shelves: Node3D = holder.find_child("Shelves", true, false) as Node3D if holder != null else null
		if shelves != null: world.call("_open_live_view", SAMPLE_DISPLAY_VIEW.new().setup(world, shelves))
		return true
	if id == "smelter":
		_rock_in(target)
		world.call("show_chapter_messages", [MHMaterials.smelt_by_hand()].filter(func(m): return not m.is_empty()))
		return true
	if id == "regolith_washer":
		world.call("show_chapter_messages", MHGreenhouse.washer_use(world.builder))
		return true
	var from_lockers := MHLocker.samples_to_store(world.builder, (target as Node3D).global_position if target is Node3D else world.player.global_position) if id in ["science_workbench", "sample_storage_cabinet"] else 0
	if not MHSamples.case_items.is_empty() or from_lockers > 0:
		var count := MHSamples.unload() + from_lockers
		world.call("show_chapter_messages", [{"id": "unloaded", "title": "Sample case unloaded", "text": "%d sample%s in the lab's store. Analyse them at a Science Workbench." % [count, "" if count == 1 else "s"], "tone": "valid"}])
		return true
	world.call("open_lab", str(found[1]))
	return true

# ---------- the Lab's instruments (docs/archive/design-notes/lab-minigames.md) ----------

const LAB_READS := preload("res://scripts/lab_reads.gd")
const LAB_VIEW := preload("res://scripts/lab_station_view.gd")
const SAMPLE_DISPLAY_VIEW := preload("res://scripts/sample_display_view.gd")

## E at a chain station with a sample in hand: sit at its instrument games,
## then the step's done with whatever reads you kept.
func _at_station(id: String, target: Node) -> void:
	var have: Array = MHSamples.bench_stations(world.builder, str(MHSamples.hand.get("bench", "")))
	var blocked := MHSamples.step_order(id, have)
	var record := MHSamples.hand_record()
	var games: Array = LAB_READS.instruments(id, record)
	if not blocked.is_empty() or games.is_empty() or (MHSamples.hand.done as Array).has(id):
		world.call("show_chapter_messages", MHSamples.do_step(id, have))
		return
	var station := _station_node(target)
	if station == null:
		world.call("show_chapter_messages", MHSamples.do_step(id, have))
		return
	var view: Control = LAB_VIEW.new().setup(world, station, games.map(func(g): return LAB_READS.make_game(str(g), record)))
	view.kept.connect(func(reads: Dictionary) -> void:
		if reads.is_empty():
			world.call("show_chapter_messages", [{"id": "step", "title": "Nothing kept yet", "text": "Sit down at it again when you're ready (E).", "tone": "info"}])
			return
		MHSamples.keep_reads(reads)
		world.call("show_chapter_messages", MHSamples.do_step(id, have)))
	world.call("_open_live_view", view)

## The placed station a target belongs to.
func _station_node(target: Node) -> Node3D:
	var node := target
	while node != null:
		if node.has_meta("interior_placement_id") and node is Node3D: return node as Node3D
		node = node.get_parent()
	return target as Node3D

## Proven ice from a spectrometer read goes on the Map (a find you know).
func _mark_reads() -> void:
	var known: Node = world.get("known")
	for mark in LAB_READS.pending_marks:
		if known != null: known.learn(str(mark.id), str(mark.kind), mark.at, str(mark.name), "you", "lab")
	LAB_READS.pending_marks.clear()

func _process_lab_marks() -> void:
	if not LAB_READS.pending_marks.is_empty(): _mark_reads()

## E at the workbench with a sample in hand: any steps whose stations are
## built into the bench (the Pit prototype) are played here first, then the
## analysis is put together.
func _at_bench(target: Node) -> void:
	var bench := str(MHSamples.hand.get("bench", ""))
	var have: Array = MHSamples.bench_stations(world.builder, bench)
	var placed: Array = MHSamples.placed_stations(world.builder, bench)
	var record := MHSamples.hand_record()
	# 29 Nov playtest: with every station standing in the room, E here put the
	# analysis together at once and the instruments were never used. The
	# stations come first.
	var waiting := _stations_waiting()
	if not waiting.is_empty():
		world.call("show_chapter_messages", [{"id": "step", "title": "%s first" % MHSamples.station_label(str(waiting[0])), "text": "Take the sample to the %s and press E there. %s Then back here to put it together." % [MHSamples.station_label(str(waiting[0])).to_lower(), ("After that: %s." % ", ".join(waiting.slice(1).map(func(s): return MHSamples.station_label(str(s)).to_lower()))) if waiting.size() > 1 else ""], "tone": "info"}])
		return
	var here: Array = MHSamples.hand_steps().filter(func(s): return have.has(s) and not placed.has(s) and not (MHSamples.hand.done as Array).has(s))
	var games: Array = []
	for s in here:
		for g in LAB_READS.instruments(str(s), record): games.append(g)
	var station := _station_node(target)
	if games.is_empty() or station == null:
		for s in here: (MHSamples.hand.done as Array).append(s)
		_finish_bench()
		return
	var view: Control = LAB_VIEW.new().setup(world, station, games.map(func(g): return LAB_READS.make_game(str(g), record)))
	view.kept.connect(func(reads: Dictionary) -> void:
		if reads.is_empty():
			world.call("show_chapter_messages", [{"id": "step", "title": "Nothing kept yet", "text": "Sit down at the bench again when you're ready (E).", "tone": "info"}])
			return
		MHSamples.keep_reads(reads)
		# A step is done once each of its games has a read (steps with none just are).
		for s in here:
			if LAB_READS.instruments(str(s), record).all(func(g): return reads.has(g) or (MHSamples.hand.reads as Dictionary).has(g) or (record.get("reads", {}) as Dictionary).has(g)): (MHSamples.hand.done as Array).append(s)
		if here.all(func(s): return (MHSamples.hand.done as Array).has(s)): _finish_bench()
		else: world.call("show_chapter_messages", [{"id": "step", "title": "Reads kept", "text": "Some instruments still to go: sit down at the bench again (E).", "tone": "info"}]))
	world.call("_open_live_view", view)

## The standing stations the sample in hand still has to visit, in order.
func _stations_waiting() -> Array:
	var placed: Array = MHSamples.placed_stations(world.builder, str(MHSamples.hand.get("bench", "")))
	return MHSamples.hand_steps().filter(func(s): return placed.has(s) and not (MHSamples.hand.done as Array).has(s))

func _finish_bench() -> void:
	var record := MHSamples.hand_record()
	var said: Array = MHSamples.finish_hand(_now())
	# The lab report shows the reads and what they proved (29 Nov playtest);
	# the messages still go to the Log, without popping up over it.
	for m in said:
		if str(m.get("id", "")).begins_with("read_") or (m as Dictionary).has("discovery"): m["in_report"] = true
	world.call("show_chapter_messages", said)
	if not record.is_empty(): world.call_deferred("_open_live_view", preload("res://scripts/lab_report.gd").new().setup(MHSamples.sample(int(record.id)), said))
	_mark_reads()
