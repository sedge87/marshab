extends CanvasLayer

## The region map (Tab, while exploring a region site, on foot or driving):
## shaded relief of the whole region, coloured by ground, with named places,
## the landing zones, you (and which way you face), the lander, the base, the
## crew rover and GAR-Y, a grid and the distance home. Gameplay loop prototype
## (docs/archive/design-notes/gameplay-loop-brief.md §5.3); the map images (relief with contours)
## are made by tools/generate_region.py.
##
## It's a map you can move: the mouse wheel zooms (towards the cursor), drag
## or W/A/S/D pans, Z jumps between the whole region and the kilometre round
## you, Space centres on you. L shows or hides the ice survey layer, and G
## sends GAR-Y to survey the ice zone under the cursor. Coordinates are X east and Y north, in metres on
## the region's own grid (the lines on the map), for you and for the cursor.
##
## Your trail: every step since you last came in through an airlock (into the
## habitat, the vehicle bay or a lander), walked or driven, drawn on the map so
## you can find your way back. Saved with the colony.
##
## The map only shows what you know (scripts/known_things.gd): it starts dark
## and clears round where you've been, named places appear once you've seen
## them, and a click drops one of your own pins (click a pin to lift it). Pins
## and finds show on the compass too.

const RegionTerrain := preload("res://scripts/region_terrain.gd")
const SIZE := 860.0          # map square on screen, px
var _boost := 1.0            # text and marks drawn this much larger (embedded in the slate)

## A label's font size, boosted in the slate.
func _tx(px: int) -> int:
	return roundi(px * _boost)
const ZOOMED := 1000.0       # metres across for Z's close view
const MIN_SPAN := 150.0      # closest zoom, metres across
const DETAIL_BELOW := 3000.0 # closer than this uses the close-up image
const ZOOM_STEP := 1.25
const PAN_SPEED := .6        # map widths a second with the keys
const TRAIL_STEP := 6.0      # metres between trail points
const TRAIL_MAX := 6000      # points kept (thinned to half past this)
const TRAVERSABILITY := preload("res://scripts/traversability.gd")
const ICE_KNOWLEDGE := preload("res://scripts/ice_knowledge.gd")
const SURVEY_STAKES := preload("res://scripts/survey_stakes.gd")
## The ice survey layer (L): likely zones from orbit, GAR-Y's readings with
## the ring you can core in, the cores taken and its stops still to go.
var survey_layer := true
var _note := ""
var _note_left := 0.0

var world: Node
## World x, z of every few metres since you last came in through an airlock.
var trail := PackedVector2Array()
var _panel: Control
var _frame: Control
var _map: TextureRect
var _markers: Control
var _readout: Label
var _cursor_readout: Label
var _origin := Vector2.ZERO  # the landing zone's centre, region metres
var _half := 3072.0
var _centre := Vector2.ZERO  # region metres at the middle of the map
var _span := 0.0             # metres across
var _view := Rect2()         # the region (metres) the map shows
var _overview: Texture2D
var _detail: Texture2D
var _layer: TextureRect     # Rover ground (debug)
var _labels: Control
var _dragging := false
var _mouse_before := Input.MOUSE_MODE_CAPTURED
var _freeze_before := false
var _trail_check := 0.0
## On the slate's screen (docs/archive/design-notes/pda.md §3): the map square is lent to its Map
## app, scaled to fit, and takes the mouse there (embed / unembed).
var embedded := false
var _cursor_at := Vector2(-1, -1)   # the mouse over the lent map, map px
var _frame_home: Control
var _fog: TextureRect
var _fog_texture: ImageTexture
var _fog_version := -1
var _labels_dirty := true
var _press_at := Vector2(-1, -1)    # where a click started, map px (a click without a drag drops a pin)
var _press_moved := 0.0
const CLICK_SLOP := 6.0
const PIN_REACH_PX := 14.0

func setup(target_world: Node, zone: Dictionary) -> void:
	world = target_world
	_origin = Vector2(float(zone.centre[0]), float(zone.centre[1]))
	_half = float(RegionTerrain.meta().get("half", 3072.0))
	_span = _half * 2.0

## The landing zone's centre in region metres (the world's 0, 0).
func origin() -> Vector2:
	return _origin

func region_half() -> float:
	return _half

func _known() -> Node:
	var known: Node = world.get("known") if world != null else null
	if known != null and not known.changed.is_connected(_on_known_changed): known.changed.connect(_on_known_changed)
	return known

func _on_known_changed() -> void:
	_labels_dirty = true

func _ready() -> void:
	layer = 40
	visible = false
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = MHStyle.theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, .55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.SURFACE_HUD_STRONG, MHStyle.BORDER_SUBTLE, 10, 1, Vector4(20, 18, 20, 18)))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(_panel)
	var column := MHStyle.vbox(10)
	_panel.add_child(column)
	var head := MHStyle.hbox(12)
	head.add_child(MHStyle.eyebrow("REGION MAP · %s" % str(MHGame.site().get("name", "")).to_upper(), MHStyle.accent, 13))
	head.add_child(MHStyle.spacer())
	head.add_child(MHStyle.control_hint(["Wheel"], "Zoom"))
	head.add_child(MHStyle.control_hint(["Drag"], "Move"))
	head.add_child(MHStyle.control_hint(["Z"], "Region / 1 km"))
	head.add_child(MHStyle.control_hint(["Space"], "You"))
	head.add_child(MHStyle.control_hint(["Click"], "Pin"))
	head.add_child(MHStyle.control_hint(["L"], "Ice survey"))
	head.add_child(MHStyle.control_hint(["G"], "GAR-Y: survey zone"))
	head.add_child(MHStyle.control_hint(["Tab"], "Close"))
	column.add_child(head)
	_frame = Control.new()
	_frame.custom_minimum_size = Vector2(SIZE, SIZE)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_frame)
	_frame.clip_contents = true
	_frame.gui_input.connect(_frame_input)
	var folder := RegionTerrain.DIRECTORY + str(RegionTerrain.meta().get("id", "")) + "/"
	_overview = load(folder + "map.png") as Texture2D
	_detail = load(folder + "map_detail.jpg") as Texture2D
	_map = TextureRect.new()
	_map.texture = _overview
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map.stretch_mode = TextureRect.STRETCH_SCALE
	_map.size = Vector2(SIZE, SIZE)
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_map)
	_layer = TextureRect.new()
	_layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_layer.stretch_mode = TextureRect.STRETCH_SCALE
	_layer.size = Vector2(SIZE, SIZE)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.visible = false
	_frame.add_child(_layer)
	_fog = TextureRect.new()
	_fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fog.stretch_mode = TextureRect.STRETCH_SCALE
	_fog.size = Vector2(SIZE, SIZE)
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # the survey's blur, not blocks
	_frame.add_child(_fog)
	_markers = Control.new()
	_markers.size = Vector2(SIZE, SIZE)
	_markers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_markers.draw.connect(_draw_markers)
	_frame.add_child(_markers)
	_labels = Control.new()
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_markers.add_child(_labels)
	_set_view()
	_readout = MHStyle.mono("", 13, MHStyle.TEXT_SECONDARY)
	column.add_child(_readout)
	_cursor_readout = MHStyle.mono("", 13, MHStyle.TEXT_MUTED)
	column.add_child(_cursor_readout)

# ---------- the view ----------

## Shows _span metres across round _centre (kept inside the region), on the
## close-up image once it's near enough.
func _set_view() -> void:
	_span = clampf(_span, MIN_SPAN, _half * 2.0)
	var reach := _half - _span * .5
	_centre = _centre.clamp(Vector2(-reach, -reach), Vector2(reach, reach))
	_view = Rect2(_centre - Vector2(_span, _span) * .5, Vector2(_span, _span))
	var image := _detail if _span < DETAIL_BELOW and _detail != null else _overview
	var crop := AtlasTexture.new()
	crop.atlas = image
	var pixels_per_m := image.get_width() / (_half * 2.0)
	crop.region = Rect2((_view.position + Vector2(_half, _half)) * pixels_per_m, _view.size * pixels_per_m)
	_map.texture = crop
	_layer.visible = TRAVERSABILITY.on
	if _layer.visible:
		var layer := AtlasTexture.new()
		layer.atlas = TRAVERSABILITY.map_layer()
		var layer_scale := layer.atlas.get_width() / (_half * 2.0)
		layer.region = Rect2((_view.position + Vector2(_half, _half)) * layer_scale, _view.size * layer_scale)
		_layer.texture = layer
	_crop_fog()
	_place_labels()

## Names on the map: only the places you know, by the names you know them by.
func _place_labels() -> void:
	_labels_dirty = false
	for child in _labels.get_children(): child.free()
	var known := _known()
	if known == null:
		for feature in RegionTerrain.meta().get("features", []):
			_label(str(feature.name), _region_to_map(Vector2(float(feature.position[0]), float(feature.position[1]))), MHStyle.TEXT_PRIMARY)
		return
	for place in known.known("you", "place"):
		_label(str(place.name), _region_to_map(place.at as Vector2), MHStyle.TEXT_PRIMARY)

## The fog over the part of the region in view (cleared where you've been).
func _crop_fog() -> void:
	var known := _known()
	_fog.visible = known != null
	if known == null: return
	if _fog_texture == null or _fog_version != int(known.version):
		_fog_version = int(known.version)
		if _fog_texture == null: _fog_texture = ImageTexture.create_from_image(known.fog_image())
		else: _fog_texture.update(known.fog_image())
	var crop := AtlasTexture.new()
	crop.atlas = _fog_texture
	var per_m := float(known.GRID) / (_half * 2.0)
	crop.region = Rect2((_view.position + Vector2(_half, _half)) * per_m, _view.size * per_m)
	_fog.texture = crop

func _you() -> Vector2:
	return Vector2(world.player.global_position.x, world.player.global_position.z) + _origin

## Zoom by `factor` keeping the region point under `at` (map px) where it is.
func _zoom(factor: float, at: Vector2) -> void:
	var under := _map_to_region(at)
	_span = clampf(_span * factor, MIN_SPAN, _half * 2.0)
	_centre = under - (at / SIZE - Vector2(.5, .5)) * _span
	_set_view()

func _label(text: String, at: Vector2, colour: Color) -> void:
	if not Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)).has_point(at): return
	var label := MHStyle.label(text, 13, colour, 600)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85))
	label.add_theme_constant_override("outline_size", 5)
	label.position = at + Vector2(-60, -9)
	label.custom_minimum_size.x = 120
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.add_child(label)

func _region_to_map(region: Vector2) -> Vector2:
	return (region - _view.position) / _view.size.x * SIZE

func _map_to_region(at: Vector2) -> Vector2:
	return _view.position + at / SIZE * _view.size.x

func _world_to_map(world_position: Vector3) -> Vector2:
	return _region_to_map(Vector2(world_position.x, world_position.z) + _origin)

## "X 1234  Y -567": metres east and north on the region's grid.
static func _coordinates(region: Vector2) -> String:
	return "X %+5d  Y %+5d" % [roundi(region.x), roundi(-region.y)]

# ---------- input ----------

## The mouse, while the map is open: wheel zoom and drag (before the player,
## who would take a click to recapture the mouse).
func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		var at := _mouse()
		if button.pressed and (button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			if not Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)).has_point(at): at = Vector2(SIZE, SIZE) * .5
			_zoom(1.0 / ZOOM_STEP if button.button_index == MOUSE_BUTTON_WHEEL_UP else ZOOM_STEP, at)
		elif button.button_index == MOUSE_BUTTON_LEFT or button.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = button.pressed
			if button.button_index == MOUSE_BUTTON_LEFT: _click(button.pressed, at)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		_press_moved += (event as InputEventMouseMotion).relative.length()
		_centre -= (event as InputEventMouseMotion).relative / SIZE * _span
		_set_view()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo:
			match key.keycode:
				KEY_TAB, KEY_ESCAPE: _close()
				KEY_Z:
					_span = ZOOMED if _span > ZOOMED * 1.5 else _half * 2.0
					_centre = _you()
					_set_view()
				KEY_SPACE:
					_centre = _you()
					_set_view()
				KEY_L:
					survey_layer = not survey_layer
					_say("Ice survey layer on." if survey_layer else "Ice survey layer off.")
				KEY_G: _send_gar_y()
				KEY_T: track_at(_mouse())
		get_viewport().set_input_as_handled()   # nothing else hears keys while it's open

## Where the mouse is over the map square, in map px.
func _mouse() -> Vector2:
	return _cursor_at if embedded else _frame.get_local_mouse_position()

## Lends the map square to the slate's Map app, scaled to `fit` px across.
func embed(holder: Control, fit: float) -> void:
	if embedded: return
	embedded = true
	_frame_home = _frame.get_parent()
	_frame_home.remove_child(_frame)
	holder.add_child(_frame)
	_frame.scale = Vector2.ONE * fit / SIZE
	# 21 Nov: shrunk into the slate, its labels came out about 7 px. Text and
	# marks are drawn larger by as much as the square is shrunk (to about 13 px).
	_boost = clampf(SIZE / fit / 1.25, 1.0, 2.2)
	_frame.position = Vector2.ZERO
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	_dragging = false
	_cursor_at = Vector2(-1, -1)
	if _span < _half * 2.0: _centre = _you()
	_set_view()

## Takes the map square back (the slate went down or changed app).
func unembed() -> void:
	_boost = 1.0
	if not embedded: return
	embedded = false
	_frame.get_parent().remove_child(_frame)
	_frame_home.add_child(_frame)
	_frame_home.move_child(_frame, 1)   # under the header row
	_frame.scale = Vector2.ONE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dragging = false

## The mouse on the lent map: wheel zoom, drag to move.
func _frame_input(event: InputEvent) -> void:
	if not embedded: return
	if event is InputEventMouse: _cursor_at = (event as InputEventMouse).position
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and (button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			_zoom(1.0 / ZOOM_STEP if button.button_index == MOUSE_BUTTON_WHEEL_UP else ZOOM_STEP, button.position)
		elif button.button_index == MOUSE_BUTTON_LEFT or button.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = button.pressed
			if button.button_index == MOUSE_BUTTON_LEFT: _click(button.pressed, button.position)
		_frame.accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_press_moved += (event as InputEventMouseMotion).relative.length()
		_centre -= (event as InputEventMouseMotion).relative / SIZE * _span
		_set_view()
		_frame.accept_event()

## A left click without a drag: drop a pin there, or lift the pin under it.
func _click(pressed: bool, at: Vector2) -> void:
	if pressed:
		_press_at = at
		_press_moved = 0.0
		return
	if _press_at.x < 0.0 or _press_moved > CLICK_SLOP: return
	_press_at = Vector2(-1, -1)
	# 21 Nov playtest: W chose the walker's spot, and walked you forward too.
	# Now, while a walker's free to walk, a click is its spot (click again to send).
	if ready_walker() != null:
		mark_walker_spot(at)
		return
	toggle_pin(at)

## Drops a pin at `at` (map px), or lifts one already there. The pin's id, or "".
func toggle_pin(at: Vector2) -> String:
	var known := _known()
	if known == null or not Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)).has_point(at): return ""
	var there := _map_to_region(at)
	var near: String = known.pin_near(there, PIN_REACH_PX / SIZE * _span)
	if not near.is_empty():
		_say("%s lifted." % str(known.thing(near).name))
		known.remove_pin(near)
		return ""
	var id: String = known.add_pin(there)
	_say("%s dropped. It shows on your compass." % str(known.thing(id).name))
	return id

## A key on the slate's Map app; true when the map used it.
func slate_key(keycode: int) -> bool:
	if not embedded: return false
	match keycode:
		KEY_Z:
			_span = ZOOMED if _span > ZOOMED * 1.5 else _half * 2.0
			_centre = _you()
			_set_view()
		KEY_SPACE:
			_centre = _you()
			_set_view()
		KEY_L:
			survey_layer = not survey_layer
			_say("Ice survey layer on." if survey_layer else "Ice survey layer off.")
		KEY_G: _send_gar_y()
		KEY_T: track_at(_cursor_at if _cursor_at.x >= 0.0 else Vector2(SIZE, SIZE) * .5)
		_: return false
	return true

## T: track the mark nearest the cursor (21 Nov): it stays on your compass
## with its distance, and gets a visor tag when you're close. T on nothing
## stops tracking.
func track_at(at: Vector2) -> String:
	var known := _known()
	if known == null or not known.has_method("track"): return ""
	var id: String = known.nearest_mark(_map_to_region(at), PIN_REACH_PX * 2.0 / SIZE * _span)
	known.track(id)
	_say(("Tracking %s." % str(known.thing(id).name)) if not id.is_empty() else "Tracking nothing.")
	return id

# ---------- A4: a spot for a walker's core ----------

## The spot checked last (site metres), waiting for a second click to send it.
var walker_spot := Vector2.INF
const SPOT_AGAIN_PX := 18.0

## A walker that's free to walk (refolded, or fixed and waiting), or null.
func ready_walker() -> Node:
	var walkers: Dictionary = world.get("walkers") if world.get("walkers") != null else {}
	for id in walkers:
		var w: Node = walkers[id]
		if is_instance_valid(w) and str(w.state) == "ready": return w
	return null

## A click on the map: the first checks the spot under the cursor (sun, ice,
## shelter, slope) and Castle weighs in; a click again on the same spot sends
## the walker there. Returns what it said.
func mark_walker_spot(at: Vector2) -> String:
	var walker := ready_walker()
	if walker == null:
		_say("No walker is free to walk.")
		return ""
	if not Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)).has_point(at): at = Vector2(SIZE, SIZE) * .5
	var site := _map_to_region(at) - _origin
	if not is_inf(walker_spot.x) and _region_to_map(walker_spot + _origin).distance_to(at) <= SPOT_AGAIN_PX:
		if walker.send_to(walker_spot):
			_say("%s is on its way." % str(walker.walker_name))
			walker_spot = Vector2.INF
			return "sent"
	var why: String = walker.spot_reason(site)
	if not why.is_empty():
		walker_spot = Vector2.INF
		_say(why + ".")
		return why
	walker_spot = site
	var check := site_check(site)
	_say("%s · click again to send %s." % [check.words, str(walker.walker_name)])
	MHNotices.post("info", "Castle on the spot", str(check.castle), "")
	return str(check.words)

## A spot's trade-offs for a base: {words, castle}.
func site_check(site: Vector2) -> Dictionary:
	var r := site + _origin
	var c: Dictionary = MHBaseSite.conditions(r.x, r.y)
	var sun: float = float(MHBaseSite.sunshine(c.horizon).share)
	var grade := float(MHBaseSite._grade(r.x, r.y))
	var words := "Sun %d%% · nights %+d °C · ice %d%% near · slope %d°" % [roundi(sun * 100.0), roundi(float(c.shelter_c)), roundi(float(c.ice) * 100.0), roundi(rad_to_deg(atan(grade)))]
	var castle := "Looks workable. Your call."
	if float(c.ice) > .3: castle = "Ice in the ground right there. That's what makes a camp worth having."
	elif sun < .7: castle = "Walls on the skyline. Warmer nights, but the panels will hate it."
	elif float(c.shelter_c) >= 3.0: castle = "Sheltered. The nights won't bite as hard."
	elif float(c.dunes) > .25: castle = "Dunes upwind. You'll be sweeping panels."
	elif float(c.room) < .5: castle = "Tight ground. Not much room to grow."
	return {"words": words, "castle": castle}

## Readouts for the slate's Map app: [you, cursor or note].
func readouts() -> Array:
	return [_readout.text, _cursor_readout.text]

## Only while exploring: not in a build mode or another screen.
func _can_open() -> bool:
	if world == null or get_tree().paused: return false
	if world.builder != null and world.builder.build_mode: return false
	if world.get("interior_builder") != null and bool(world.interior_builder.active): return false
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

## Open with a cursor, the player held still (a cruising rover keeps going).
func _open() -> void:
	visible = true
	_dragging = false
	if _span < _half * 2.0: _centre = _you()
	_set_view()
	_mouse_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_freeze_before = bool(world.player.get_meta("ui_freeze", false))
	world.player.set_meta("ui_freeze", true)

func _close() -> void:
	visible = false
	_dragging = false
	Input.mouse_mode = _mouse_before
	world.player.set_meta("ui_freeze", _freeze_before)

# ---------- every frame ----------

func _process(delta: float) -> void:
	_record_trail(delta)
	if not visible and not embedded: return
	var pan := Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if pan != Vector2.ZERO:
		_centre += pan.normalized() * _span * PAN_SPEED * delta
		_set_view()
	var known := _known()
	if known != null and _fog_version != int(known.version): _crop_fog()
	if _labels_dirty: _place_labels()
	_markers.queue_redraw()
	var player: Node3D = world.player
	var home: Vector3 = world.lander.global_position if world.lander != null else Vector3.ZERO
	var away := Vector2(player.global_position.x - home.x, player.global_position.z - home.z).length()
	_readout.text = "YOU  %s   ·   %.1f km from the lander   ·   1 SQUARE = %s   ·   NORTH IS UP" % [_coordinates(_you()), away / 1000.0, _distance(_grid_spacing())]
	var at := _mouse()
	_note_left -= delta
	if _note_left > 0.0:
		_cursor_readout.text = _note
	elif Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)).has_point(at) and (not embedded or _cursor_at.x >= 0.0):
		var there := _map_to_region(at)
		_cursor_readout.text = "CURSOR  %s   ·   %s from you" % [_coordinates(there), _distance(there.distance_to(_you()))]
	else:
		_cursor_readout.text = "TRAIL  %s since the airlock" % _distance(_trail_length()) if trail.size() > 1 else "TRAIL  starts when you go out through an airlock"

static func _distance(metres: float) -> String:
	return "%.1f km" % (metres / 1000.0) if metres >= 1000.0 else "%d m" % roundi(metres)

## Grid lines a few hundred pixels apart at any zoom.
func _grid_spacing() -> float:
	for spacing in [50.0, 100.0, 250.0, 500.0, 1000.0]:
		if _span / spacing <= 12.0: return spacing
	return 1000.0

# ---------- the trail ----------

## Twice a second: a point every few metres while you're out, cleared once
## you're back in through an airlock.
func _record_trail(delta: float) -> void:
	_trail_check -= delta
	if _trail_check > 0.0 or world == null or world.player == null: return
	_trail_check = .5
	var at: Vector3 = world.player.global_position
	if _indoors(at):
		if not trail.is_empty(): trail.clear()
		return
	var flat := Vector2(at.x, at.z)
	if trail.is_empty() or trail[trail.size() - 1].distance_to(flat) >= TRAIL_STEP:
		trail.append(flat)
		if trail.size() > TRAIL_MAX:
			var thinned := PackedVector2Array()
			for i in range(0, trail.size(), 2): thinned.append(trail[i])
			trail = thinned

func _indoors(at: Vector3) -> bool:
	if world.builder != null and world.builder.is_inside(at): return true
	if world.lander != null and world.lander.has_method("cabin_contains") and world.lander.cabin_contains(at): return true
	for landmark in get_tree().get_nodes_in_group("landmark"):
		if landmark.has_method("hold_contains") and landmark.hold_contains(at): return true
	return false

func _trail_length() -> float:
	var total := 0.0
	for i in range(1, trail.size()): total += trail[i - 1].distance_to(trail[i])
	return total

# ---------- drawing ----------

func _draw_markers() -> void:
	var c := _markers
	var font := ThemeDB.fallback_font
	# The grid, on the region's own lines, numbered along the top and left.
	var spacing := _grid_spacing()
	var first := Vector2(ceilf(_view.position.x / spacing), ceilf(_view.position.y / spacing)) * spacing
	var gx := first.x
	while gx < _view.end.x:
		var at := _region_to_map(Vector2(gx, 0)).x
		c.draw_line(Vector2(at, 0), Vector2(at, SIZE), Color(1, 1, 1, .08), 1.0)
		c.draw_string(font, Vector2(at + 3, 13), "%d" % roundi(gx), HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(11), Color(1, 1, 1, .45))
		gx += spacing
	var gz := first.y
	while gz < _view.end.y:
		var at := _region_to_map(Vector2(0, gz)).y
		c.draw_line(Vector2(0, at), Vector2(SIZE, at), Color(1, 1, 1, .08), 1.0)
		c.draw_string(font, Vector2(3, at - 3), "%d" % roundi(-gz), HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(11), Color(1, 1, 1, .45))
		gz += spacing
	# The base: every room cell.
	if world.builder != null:
		for zone in world.builder.zones:
			for cell in zone.get("cells", []):
				var p := _world_to_map(Vector3(cell.x * 3.0, 0, cell.y * 3.0))
				var w := maxf(4.0, 3.0 / _view.size.x * SIZE)   # true size when zoomed in
				c.draw_rect(Rect2(p - Vector2(w, w) * .5, Vector2(w, w)), Color("#F2F3F0"))
	if survey_layer: _draw_survey()
	_draw_trail()
	_draw_known()
	if world.lander != null and world.lander.visible: _marker(world.lander.global_position, "Lander", Color("#F2C35A"), "square")
	# A4: each base and each walker on the move; the spot being checked.
	if world.builder != null:
		for id in world.builder.bases:
			var b: Dictionary = world.builder.bases[id]
			var centre = b.get("centre", Vector2.INF)
			if not (centre is Vector2) or is_inf((centre as Vector2).x) or bool(b.get("landing", false)): continue
			_marker(Vector3((centre as Vector2).x, 0, (centre as Vector2).y), str(b.get("name", id)) + (" · main" if str(world.builder.main_base) == str(id) else ""), Color("#F2F3F0"), "square")
	var walkers: Dictionary = world.get("walkers") if world.get("walkers") != null else {}
	for id in walkers:
		var w: Node3D = walkers[id]
		if is_instance_valid(w) and str(w.state) in ["ready", "travelling", "parked"]: _marker(w.global_position, str(w.walker_name), Color("#F2C35A"), "circle")
	if not is_inf(walker_spot.x):
		# The ground the base needs, to scale (walker.gd spot_reason checks 24 m),
		# and the core itself (6 × 9 m), so you can see what you're choosing.
		var spot_at := Vector3(walker_spot.x, 0, walker_spot.y)
		var centre_px := _world_to_map(spot_at)
		var metre_px := (_world_to_map(spot_at + Vector3(10.0, 0, 0)) - centre_px).length() / 10.0
		_markers.draw_arc(centre_px, maxf(8.0, 24.0 * metre_px), 0.0, TAU, 48, MHStyle.accent, 2.0, true)
		var core := Vector2(6.0, 9.0) * metre_px
		if core.x >= 3.0: _markers.draw_rect(Rect2(centre_px - core * .5, core), Color(MHStyle.accent, .55))
		_marker(spot_at, "Walker spot · click again to send", MHStyle.accent, "circle")
	# The vehicles and the drone (A7, scripts/crew_rover.gd, scripts/scout_drone.gd); wrecks are pins.
	for vehicle in world.get_tree().get_nodes_in_group("vehicle"):
		if not bool(vehicle.get("wrecked")): _marker((vehicle as Node3D).global_position, "Rover" if str(vehicle.get("kind")) == "rover" else "Buggy", Color("#8CC3CB"), "circle")
	for drone in world.get_tree().get_nodes_in_group("scout_drone"):
		if str(drone.get("state")) in ["flying", "returning", "landed", "waiting"]: _marker((drone as Node3D).global_position, "Drone", Color("#8CC3CB"), "circle")
	for gary in world.get_tree().get_nodes_in_group("gar_y"): _marker((gary as Node3D).global_position, "GAR-Y", Color("#8CC3CB"), "circle")
	# What you dropped when you blacked out (scripts/suit.gd).
	var suit: Node = world.get("suit")
	if suit != null:
		for item in suit.dropped: _marker(item.position, "Dropped: %s" % item.label, MHStyle.WARN, "square")
	# You: an arrow pointing the way you face.
	var player: Node3D = world.player
	var at := _world_to_map(player.global_position)
	var forward := -player.global_transform.basis.z
	var dir := Vector2(forward.x, forward.z).normalized()
	var side := Vector2(-dir.y, dir.x)
	c.draw_colored_polygon(PackedVector2Array([at + dir * 13.0, at - dir * 8.0 + side * 8.0, at - dir * 4.0, at - dir * 8.0 - side * 8.0]), MHStyle.accent)
	c.draw_polyline(PackedVector2Array([at + dir * 13.0, at - dir * 8.0 + side * 8.0, at - dir * 4.0, at - dir * 8.0 - side * 8.0, at + dir * 13.0]), Color(0, 0, 0, .8), 1.5)

## Your way out from the airlock: a dotted line, a dot every few pixels.
func _draw_trail() -> void:
	if trail.size() < 2: return
	var colour := Color("#F6E7B0")
	var points := PackedVector2Array()
	for point in trail: points.append(_region_to_map(point + _origin))
	var gap := 7.0
	var carried := 0.0
	for i in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var length := a.distance_to(b)
		if length > SIZE * 2.0: continue   # a jump (a load, a rescue): no line across the map
		var along := gap - carried
		while along <= length:
			var p := a.lerp(b, along / length)
			if p.x > -4 and p.y > -4 and p.x < SIZE + 4 and p.y < SIZE + 4:
				_markers.draw_circle(p, 2.6, Color(0, 0, 0, .55))
				_markers.draw_circle(p, 1.8, colour)
			along += gap
		carried = length - (along - gap)
	var start := points[0]
	_markers.draw_arc(start, 6.0, 0.0, TAU, 20, colour, 2.0, true)
	_markers.draw_string(ThemeDB.fallback_font, start + Vector2(10, -6), "Airlock", HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(12), colour)

## Your pins (a dot on a stem) and the things you've found (a diamond).
func _draw_known() -> void:
	var known := _known()
	if known == null: return
	var font := ThemeDB.fallback_font
	for entry in known.known("you"):
		var kind := str(entry.kind)
		if not kind in ["pin", "find", "marker", "left", "observation", "rope", "trace", "relay"]: continue   # vehicles: drawn live below (_draw_markers)
		var at := _region_to_map(entry.at as Vector2)
		if at.x < -30 or at.y < -30 or at.x > SIZE + 30 or at.y > SIZE + 30: continue
		if kind == "left":
			# Things you left out there (the power module): a small square in
			# your colour, where you left it.
			var r := 4.0
			_markers.draw_rect(Rect2(at - Vector2(r + 1, r + 1), Vector2(r + 1, r + 1) * 2.0), Color(0, 0, 0, .8))
			_markers.draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), MHStyle.accent)
			_markers.draw_string(font, at + Vector2(r + 5, 4), str(entry.name), HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(12), MHStyle.accent)
			continue
		if kind == "trace":
			# GAR-Y's radar profile up a tube: a dashed line, its end an open
			# ring (unresolved: it runs on).
			var line := PackedVector2Array()
			for p in entry.get("points", []): line.append(_region_to_map(p as Vector2))
			for i in line.size() - 1: _markers.draw_dashed_line(line[i], line[i + 1], Color("#8CC3CB"), 2.0, 4.0)
			_markers.draw_arc(at, 5.0, 0, TAU, 16, Color("#8CC3CB"), 1.6, true)
			_markers.draw_string(font, at + Vector2(8, 4), str(entry.name), HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(11), Color("#8CC3CB"))
			continue
		if kind == "relay":
			# Your relay stakes underground (6 Dec): small green dots, joined
			# to the next within reach so the chain reads as your way out.
			for other in known.known("you", "relay"):
				var d := ((other.at as Vector2) - (entry.at as Vector2)).length()
				if d > .1 and d <= 30.0: _markers.draw_dashed_line(at, _region_to_map(other.at as Vector2), Color(.35, .95, .5, .8), 1.4, 3.0)
			_markers.draw_circle(at, 3.5, Color(0, 0, 0, .8))
			_markers.draw_circle(at, 2.5, Color(.35, .95, .5))
			continue
		if kind == "rope":
			# Your rope routes (pit-prototype §4): a short hanging line in your
			# colour from a bolt.
			_markers.draw_line(at + Vector2(-5, -5), at + Vector2(5, -5), Color(0, 0, 0, .8), 3.0, true)
			_markers.draw_line(at + Vector2(0, -5), at + Vector2(0, 6), Color(0, 0, 0, .8), 3.0, true)
			_markers.draw_line(at + Vector2(-5, -5), at + Vector2(5, -5), MHStyle.accent, 1.6, true)
			_markers.draw_line(at + Vector2(0, -5), at + Vector2(0, 6), MHStyle.accent, 1.6, true)
			_markers.draw_string(font, at + Vector2(8, 4), str(entry.name), HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(11), MHStyle.accent)
			continue
		if kind == "observation":
			# GAR-Y's "Look there" pins (pit-prototype §2): a small ring in his
			# teal, with what he saw.
			_markers.draw_arc(at, 5.0, 0, TAU, 16, Color(0, 0, 0, .8), 3.0, true)
			_markers.draw_arc(at, 5.0, 0, TAU, 16, Color("#8CC3CB"), 1.6, true)
			_markers.draw_circle(at, 1.6, Color("#8CC3CB"))
			_markers.draw_string(font, at + Vector2(8, 4), str(entry.name), HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(11), Color("#8CC3CB"))
			continue
		if kind == "marker":
			# The drone's route markers (A7): small teal triangles; B3 joins them to your trails.
			var tri := PackedVector2Array([at + Vector2(0, -6), at + Vector2(5, 4), at + Vector2(-5, 4)])
			_markers.draw_colored_polygon(tri, Color("#8CC3CB"))
			_markers.draw_string(font, at + Vector2(8, 4), str(entry.name), HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(11), Color("#8CC3CB"))
			continue
		if kind == "pin":
			_markers.draw_line(at, at + Vector2(0, -14), Color(0, 0, 0, .8), 3.0, true)
			_markers.draw_line(at, at + Vector2(0, -14), MHStyle.accent, 1.5, true)
			_markers.draw_circle(at + Vector2(0, -16), 5.5, Color(0, 0, 0, .8))
			_markers.draw_circle(at + Vector2(0, -16), 4.5, MHStyle.accent)
			_markers.draw_string(font, at + Vector2(9, -12), str(entry.name), HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(12), MHStyle.accent)
		else:
			var diamond := PackedVector2Array([at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(0, 6), at + Vector2(-6, 0)])
			_markers.draw_colored_polygon(diamond, MHStyle.WARN)
			var outline := diamond.duplicate()
			outline.append(diamond[0])
			_markers.draw_polyline(outline, Color(0, 0, 0, .8), 1.0, true)
			_markers.draw_string(font, at + Vector2(10, 5), str(entry.name), HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(12), MHStyle.WARN)

func _marker(world_position: Vector3, text: String, colour: Color, shape: String) -> void:
	var at := _world_to_map(world_position)
	var r := 6.0 * _boost
	if shape == "square": _markers.draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), colour)
	else: _markers.draw_circle(at, r, colour)
	_markers.draw_string(ThemeDB.fallback_font, at + Vector2(r + 4.0, r * .8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, _tx(13), colour)

# ---------- the ice survey layer ----------

## A line under the map for a few seconds (replies to L and G).
func _say(text: String) -> void:
	_note = text.to_upper()
	_note_left = 4.0

## G: GAR-Y surveys the likely ice zone under the cursor.
func _send_gar_y() -> void:
	var gary := get_tree().get_first_node_in_group("gar_y")
	if gary == null:
		_say("GAR-Y isn't here.")
		return
	var at := _mouse()
	if not Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)).has_point(at):
		_say("Point at a dashed ice zone first.")
		return
	var there := _map_to_region(at) - _origin
	var why: String = gary.call("order", "find_ice_at", Vector3(there.x, 0.0, there.y))
	_say(why if not why.is_empty() else "GAR-Y is on its way to survey the zone.")

## Dashed circles where orbital radar sees likely ice, each reading as a dot
## in its signal colour inside the ring you can core in, a tick or cross for
## the cores taken, and GAR-Y's stops still to go on a zone survey.
func _draw_survey() -> void:
	var c := _markers
	var font := ThemeDB.fallback_font
	var px_per_m := SIZE / _view.size.x
	var zone_colour := Color(SURVEY_STAKES.STRONG_COLOUR, .75)
	for zone in ICE_KNOWLEDGE.likely_zones():
		var centre := _region_to_map((zone.centre as Vector2) + _origin)
		var r := maxf(6.0, float(zone.radius) * px_per_m)
		var dashes := maxi(12, int(r * .5))
		for i in dashes:
			if i % 2 == 1: continue
			c.draw_arc(centre, r, TAU * i / dashes, TAU * (i + 1) / dashes, 4, zone_colour, 2.0, true)
		if r > 14.0: c.draw_string(font, centre + Vector2(-40, -r - 6), "LIKELY ICE", HORIZONTAL_ALIGNMENT_CENTER, 80, _tx(11), zone_colour)
	var stakes := get_tree().get_first_node_in_group("survey_stakes")
	var readings: Array = stakes.call("readings") if stakes != null else ICE_KNOWLEDGE.samples(get_tree()).map(func(v): return {"at": Vector2(v.x, v.y), "reading": float(v.z), "cored": ""})
	for entry in readings:
		var at := _region_to_map((entry.at as Vector2) + _origin)
		if at.x < -20 or at.y < -20 or at.x > SIZE + 20 or at.y > SIZE + 20: continue
		var colour := SURVEY_STAKES.colour_for(SURVEY_STAKES.strength(float(entry.reading)))
		var ring := ICE_KNOWLEDGE.CORE_REACH * px_per_m
		if ring > 4.0:
			c.draw_circle(at, ring, Color(colour, .14))
			c.draw_arc(at, ring, 0.0, TAU, 32, Color(colour, .6), 1.0, true)
		c.draw_circle(at, 4.0, Color(0, 0, 0, .7))
		c.draw_circle(at, 3.0, colour)
		match str(entry.cored):
			"ice":
				c.draw_polyline(PackedVector2Array([at + Vector2(5, 0), at + Vector2(8, 4), at + Vector2(14, -5)]), SURVEY_STAKES.STRONG_COLOUR, 2.0, true)
			"dry":
				c.draw_line(at + Vector2(6, -4), at + Vector2(13, 3), SURVEY_STAKES.WEAK_COLOUR, 2.0, true)
				c.draw_line(at + Vector2(6, 3), at + Vector2(13, -4), SURVEY_STAKES.WEAK_COLOUR, 2.0, true)
	# GAR-Y's zone survey: the stops still to go, in order.
	for gary in get_tree().get_nodes_in_group("gar_y"):
		if str(gary.get("task")) != "survey": continue
		var data: Dictionary = gary.get("task_data")
		if not data.has("hunt"): continue
		var path := PackedVector2Array([_world_to_map((gary as Node3D).global_position)])
		var goal: Vector3 = gary.get("task_goal")
		if goal != Vector3.INF: path.append(_world_to_map(goal))
		for stop in data.hunt: path.append(_region_to_map((stop as Vector2) + _origin))
		if path.size() > 1: c.draw_polyline(path, Color(1, 1, 1, .35), 1.0, true)
		for i in range(1, path.size()): c.draw_arc(path[i], 4.0, 0.0, TAU, 12, Color(1, 1, 1, .8), 1.5, true)
