extends CanvasLayer

## The playtest checklist: the Pit prototype's loop (docs/pit-prototype.md
## §10, data/pit_checklist.json) or the silent outposts' phase 3 (§16,
## data/outposts_checklist.json), in order down the right of the screen. Each
## step ticks itself from what you actually do, in any order; the first
## unticked one shows how. H cycles it full, folded (the next step only),
## hidden. Saved with the game. A playtest aid.

const STEPS_PATH := "res://data/pit_checklist.json"
const OUTPOSTS_STEPS_PATH := "res://data/outposts_checklist.json"
const WATER_ROCKS := ["gypsum", "jarosite", "chloride", "fe_clay", "siderite", "mg_carbonate", "mn_oxide"]

var world: Node
var done: Array = []
var view := "full"            # full, folded, hidden
var steps: Array = []
var _panel: PanelContainer
var _list: VBoxContainer
var _wait := 0.0
var _shown := ""

func setup(target_world: Node, saved: Dictionary) -> void:
	world = target_world
	name = "PlaytestChecklist"
	layer = 6
	done = (saved.get("done", []) as Array).duplicate()
	view = str(saved.get("view", "full"))
	var path := OUTPOSTS_STEPS_PATH if world.get("outposts") != null else STEPS_PATH
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	steps = (parsed as Dictionary).get("steps", []) if parsed is Dictionary else []

func export_state() -> Dictionary:
	return {"done": done.duplicate(), "view": view}

func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", MHStyle.hud_box(14))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.offset_left = -372
	_panel.offset_right = -24
	_panel.offset_top = 150
	add_child(_panel)
	_list = MHStyle.vbox(5)
	_panel.add_child(_list)
	_refresh()

func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0: return
	_wait = .5
	var ticked := false
	for step in steps:
		var id := str(step.id)
		if not done.has(id) and met(id):
			done.append(id)
			ticked = true
	if ticked: MHAudio.sfx("ui_click")
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo) or event.ctrl_pressed: return
	if (event as InputEventKey).keycode != KEY_H or get_tree().paused: return
	view = {"full": "folded", "folded": "hidden"}.get(view, "full")
	_refresh()
	get_viewport().set_input_as_handled()

## The first step not yet done ({} when all are).
func next_step() -> Dictionary:
	for step in steps:
		if not done.has(str(step.id)): return step
	return {}

## Whether a step's been done, from the game's own state.
func met(id: String) -> bool:
	var player: Node3D = world.get("player")
	var pit: Node = world.get("pit_site")
	var notes: Node = world.get("notes")
	var known: Node = world.get("known")
	var ropes: Node = world.get("rope_routes")
	var op: Node = world.get("outposts")
	if op != null: return _met_outposts(id, op)
	if player == null or pit == null: return false
	var here := Vector2(player.global_position.x, player.global_position.z)
	var has_sample := func(field: String, value: String) -> bool:
		return MHSamples.has_sample(field, value)   # carried or at base
	var thought := func(t: String) -> bool:
		return notes != null and (notes.is_open(t) or notes.is_settled(t))
	match id:
		"pit": return here.distance_to(pit.centre) < 30.0
		"look": return known != null and not known.known("gary", "observation").is_empty()
		"anchor": return ropes != null and not (ropes.routes as Array).is_empty()
		"down": return here.distance_to(pit.centre) < 22.0 and player.global_position.y < float(pit.rim_y) - 5.0
		"pit_ice": return has_sample.call("unit", "pit_ice_band")
		"tube_gary": return known != null and not known.thing("tube_profile").is_empty()
		"skylight": return not is_inf(pit.sky_centre.x) and here.distance_to(pit.sky_centre) < 12.0
		"sky_ice": return has_sample.call("unit", "tube_ice")
		"tube_in": return thought.call("tube_dark")
		"vein": return has_sample.call("rock", "magnetic_vein")
		"choke": return bool(pit.get("_choke_told"))
		"lab": return MHSamples.store.any(func(r): return bool(r.get("analysed", false)))
		"discovery": return not MHSamples.found.is_empty()
		"quake": return bool(pit.get("quake_done"))
		"deep": return thought.call("tube_deep")
	return false

## The silent outposts' phase 3 steps (data/outposts_checklist.json).
func _met_outposts(id: String, op: Node) -> bool:
	var lens: Node = world.get("slate_lens")
	var counter: Node = world.get("corer_counter")
	match id:
		"kit": return (op.opened as Array).has("kit")
		"manifest": return bool(op.manifest_read)
		"lens": return lens != null and bool(lens.up)
		"wheel": return lens != null and bool(lens.wheel)
		"spectrum": return lens != null and not (lens.spec_reads as Dictionary).is_empty()
		"water_rock":
			if lens == null: return false
			for key in lens.spec_reads:
				if WATER_ROCKS.has(str((lens.spec_reads[key] as Dictionary).get("rock", ""))): return true
			return false
		"counter": return counter != null and counter.on()
		"dip": return counter != null and not (counter.lows as Array).is_empty()
		"scan": return lens != null and (lens.scanned as Dictionary).has("depot_rack")
		"signal": return lens != null and float(lens.signal_mark) >= 0.0
		"drone": return bool(op.drone_card)
		"lab":
			return MHSamples.store.any(func(r): return bool(r.get("analysed", false)) and WATER_ROCKS.has(str(r.get("rock", ""))))
	return false

func _refresh() -> void:
	var key := "%s|%s" % [view, ",".join(done)]
	if key == _shown: return
	_shown = key
	_panel.visible = view != "hidden"
	for child in _list.get_children(): child.queue_free()
	var next := next_step()
	var head := HBoxContainer.new()
	head.add_child(MHStyle.eyebrow("PLAYTEST", MHStyle.SAFETY_ORANGE, 12))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(MHStyle.mono("%d / %d  ·  H" % [done.size(), steps.size()], 12, MHStyle.TEXT_MUTED))
	_list.add_child(head)
	if next.is_empty():
		_list.add_child(_wrapped("All done. Thank you! Notes on what felt good or dull are the most useful thing now.", 14, MHStyle.TEXT_PRIMARY))
		return
	for step in steps:
		var id := str(step.id)
		var is_next := id == str(next.id)
		if view == "folded" and not is_next: continue
		var ticked := done.has(id)
		var line := _wrapped(("✓  " if ticked else ("▸  " if is_next else "·  ")) + str(step.text), 14 if is_next else 13,
			MHStyle.TEXT_MUTED if ticked else (MHStyle.TEXT_PRIMARY if is_next else MHStyle.TEXT_SECONDARY))
		_list.add_child(line)
		if is_next:
			# Why it matters, then how (29 Nov playtest: "nothing really telling me why I should").
			if step.has("why"): _list.add_child(_wrapped(str(step.why), 12, MHStyle.TEXT_SECONDARY, 316.0, 22))
			_list.add_child(_wrapped(str(step.hint), 12, MHStyle.CELL_LINE, 316.0, 22))

func _wrapped(text: String, size: int, colour: Color, width := 330.0, indent := 0) -> Control:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if indent == 0: return label
	var box := MarginContainer.new()
	box.add_theme_constant_override("margin_left", indent)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	return box
