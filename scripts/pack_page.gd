extends Control
const MHPack := preload("res://scripts/pack.gd")

## The slate's Pack page (docs/inventory.md, 5 Dec): the suit pack's grid,
## packed by hand. Drag a thing to move it, R turns the one you hold (or the
## one under the mouse), Q leaves it behind, a right click shows its card.
## The model is scripts/pack.gd.

const CELL := 70.0
const GAP := 4.0
const COLOURS := {"regolith": Color("#b98a5e"), "rock": Color("#8f9aa6"), "ice_core": Color("#9fd3ea"), "part": Color("#d9b34a"), "ore": Color("#a0563c")}

var world: Node
var _held := ""             # the key you're dragging
var _held_turned := false
var _grab := Vector2i.ZERO  # which cell of it you grabbed
var _mouse := Vector2(-1, -1)
var _card := ""             # the thing whose card shows
var _said := ""             # a line under the grid (couldn't fit, dropped)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(900, 470)
	MHPack.sync()

func _grid_origin() -> Vector2:
	return Vector2(8, 52)

func _cell_at(p: Vector2) -> Vector2i:
	var o := p - _grid_origin()
	return Vector2i(floori(o.x / CELL), floori(o.y / CELL))

func _key_at(cell: Vector2i) -> String:
	return str(MHPack.taken().get(cell, ""))

func _process(_delta: float) -> void:
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		_mouse = mb.position
		var cell := _cell_at(mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var key := _key_at(cell)
			if key.is_empty(): key = _loose_at(mb.position)
			if not key.is_empty():
				_held = key
				var spot: Dictionary = MHPack.placed.get(key, {})
				_held_turned = bool(spot.get("turned", false))
				_grab = cell - Vector2i(int(spot.get("x", cell.x)), int(spot.get("y", cell.y))) if not spot.is_empty() else Vector2i.ZERO
				_card = key
				MHAudio.sfx("ui_click", -10.0)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and not _held.is_empty():
			_put_down(cell)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var key := _key_at(cell)
			_card = key if not key.is_empty() else _loose_at(mb.position)
			accept_event()

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey and event.pressed and not event.echo): return
	match (event as InputEventKey).keycode:
		KEY_R:
			turn()
			get_viewport().set_input_as_handled()
		KEY_Q:
			drop_hovered()
			get_viewport().set_input_as_handled()

## R: turn what you hold; with nothing held, the thing under the mouse, where it sits.
func turn() -> void:
	if not _held.is_empty():
		_held_turned = not _held_turned
		_grab = Vector2i(_grab.y, _grab.x)
		MHAudio.sfx("rotate", -8.0)
		return
	var key := _key_at(_cell_at(_mouse))
	if key.is_empty(): return
	var spot: Dictionary = MHPack.placed[key]
	if MHPack.move(key, Vector2i(int(spot.x), int(spot.y)), not bool(spot.turned)): MHAudio.sfx("rotate", -8.0)
	else:
		_said = "No room to turn it there."
		MHAudio.sfx("invalid", -10.0)

## Q: leave the held (or hovered) thing behind.
func drop_hovered() -> void:
	var key := _held if not _held.is_empty() else _key_at(_cell_at(_mouse))
	if key.is_empty(): key = _loose_at(_mouse)
	if key.is_empty(): return
	var message := MHPack.drop(key)
	_held = ""
	_card = ""
	if not message.is_empty():
		_said = str(message.title)
		MHAudio.sfx("remove", -6.0)
		if world != null: world.call("show_chapter_messages", [message])

func _put_down(cell: Vector2i) -> void:
	var at := cell - _grab
	if MHPack.move(_held, at, _held_turned):
		MHAudio.sfx("place", -8.0)
		_said = ""
	elif cell.x >= 0 and cell.y >= 0 and cell.x < MHPack.size.x and cell.y < MHPack.size.y:
		_said = "It doesn't fit there."
		MHAudio.sfx("invalid", -10.0)
	_held = ""

# ---------- loose things (no room on the grid) ----------

func _loose_rects() -> Array:
	var out: Array = []
	var x := _grid_origin().x
	var y := _grid_origin().y + MHPack.size.y * CELL + 40.0
	for it in MHPack.unplaced():
		var s: Vector2i = it.shape
		var r := Rect2(Vector2(x, y), Vector2(s.x, s.y) * CELL * .6)
		out.append([str(it.key), r])
		x += r.size.x + 8.0
	return out

func _loose_at(p: Vector2) -> String:
	for entry in _loose_rects():
		if (entry[1] as Rect2).has_point(p): return str(entry[0])
	return ""

# ---------- drawing ----------

func _draw() -> void:
	var font := get_theme_default_font()
	var o := _grid_origin()
	draw_string(font, Vector2(o.x, 30), "SUIT PACK · %d × %d" % [MHPack.size.x, MHPack.size.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, MHStyle.TEXT_PRIMARY)
	draw_string(font, Vector2(o.x + 300, 30), "Drag to move · R turn · Q leave behind · right click: what it is", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MHStyle.TEXT_MUTED)
	for y in MHPack.size.y:
		for x in MHPack.size.x:
			draw_rect(Rect2(o + Vector2(x, y) * CELL + Vector2(GAP, GAP) * .5, Vector2(CELL, CELL) - Vector2(GAP, GAP)), Color(1, 1, 1, .05))
			draw_rect(Rect2(o + Vector2(x, y) * CELL + Vector2(GAP, GAP) * .5, Vector2(CELL, CELL) - Vector2(GAP, GAP)), Color(1, 1, 1, .12), false, 1.0)
	var items := {}
	for it in MHPack.items(): items[str(it.key)] = it
	for key in MHPack.placed:
		if key == _held or not items.has(key): continue
		var spot: Dictionary = MHPack.placed[key]
		_draw_item(items[key], o + Vector2(int(spot.x), int(spot.y)) * CELL, bool(spot.turned), 1.0, CELL)
	# Loose things below, if any.
	var loose := _loose_rects()
	if not loose.is_empty():
		draw_string(font, Vector2(o.x, o.y + MHPack.size.y * CELL + 30), "LOOSE · NO ROOM: drag one into a space, or leave something behind", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MHStyle.WARN)
		for entry in loose:
			if str(entry[0]) == _held or not items.has(str(entry[0])): continue
			_draw_item(items[str(entry[0])], (entry[1] as Rect2).position, false, 1.0, CELL * .6)
	# The one you hold follows the mouse, green where it fits, red where it doesn't.
	if not _held.is_empty() and items.has(_held):
		var it: Dictionary = items[_held]
		var at := _cell_at(_mouse) - _grab
		var ok := MHPack.fits_at(it.shape, at, _held_turned, _held)
		for c in MHPack.cells_of(it.shape, at, _held_turned):
			if c.x >= 0 and c.y >= 0 and c.x < MHPack.size.x and c.y < MHPack.size.y:
				draw_rect(Rect2(o + Vector2(c) * CELL, Vector2(CELL, CELL)), Color(.3, .9, .5, .25) if ok else Color(1, .3, .25, .25))
		_draw_item(it, _mouse - (Vector2(_grab) + Vector2(.5, .5)) * CELL, _held_turned, .85, CELL)
	# The card, to the right of the grid.
	var side := Vector2(o.x + MHPack.size.x * CELL + 30, o.y)
	draw_string(font, side + Vector2(0, 10), MHPack.line(), HORIZONTAL_ALIGNMENT_LEFT, 420, 16, MHStyle.TEXT_MUTED)
	if items.has(_card):
		var it: Dictionary = items[_card]
		draw_string(font, side + Vector2(0, 54), str(it.label), HORIZONTAL_ALIGNMENT_LEFT, 420, 21, MHStyle.TEXT_PRIMARY)
		draw_multiline_string(font, side + Vector2(0, 86), _what(it), HORIZONTAL_ALIGNMENT_LEFT, 400, 16, -1, MHStyle.TEXT_MUTED)
	if not _said.is_empty():
		draw_string(font, side + Vector2(0, 250), _said, HORIZONTAL_ALIGNMENT_LEFT, 420, 17, MHStyle.WARN)
	var belt := "Belt (1–6): your tools, the jump pack (%d of %d charges). They don't take pack space." % [MHRepairKit.jump_charges, MHRepairKit.jump_capacity]
	draw_multiline_string(font, side + Vector2(0, 300), belt, HORIZONTAL_ALIGNMENT_LEFT, 400, 15, -1, MHStyle.TEXT_MUTED)

func _draw_item(it: Dictionary, at: Vector2, turned: bool, alpha: float, cell: float) -> void:
	var s: Vector2i = it.shape
	var w := Vector2(s.y, s.x) if turned else Vector2(s.x, s.y)
	var r := Rect2(at + Vector2(GAP, GAP), w * cell - Vector2(GAP, GAP) * 2.0)
	var colour: Color = COLOURS.get(str(it.kind), Color.WHITE)
	if bool(it.get("scrap", false)): colour = Color("#5a4f45")
	colour.a = alpha
	draw_rect(r, colour.darkened(.45))
	draw_rect(r, colour, false, 2.0)
	if str(it.key) == _card: draw_rect(r.grow(2), MHStyle.accent, false, 2.0)
	var font := get_theme_default_font()
	var words := _short(it)
	var size_px := (14 if w.x >= 2.0 else 12) if cell >= CELL else 10
	draw_multiline_string(font, r.position + Vector2(5, 16), words, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, size_px, 3, Color(1, 1, 1, alpha))

func _short(it: Dictionary) -> String:
	match str(it.kind):
		"part": return ("Scrap " + str(it.ref).trim_prefix("bad:").replace("_", " ")) if bool(it.get("scrap", false)) else str(it.label)
		"ore": return "Iron-rich rock"
		"ice_core": return "Ice core"
		"rock": return "Rock chip"
		"regolith": return "Regolith"
	return str(it.label)

func _what(it: Dictionary) -> String:
	match str(it.source):
		"sample": return "A sample for the Lab, labelled with where and when you took it. Back at base, E on a Science Workbench or the sample cabinet unloads your samples."
		"part":
			if bool(it.get("scrap", false)): return "Scorched: no good in a machine. Scrap."
			return "A spare for repairs. Fit it where a machine's screen wants one."
		"ore": return "A %d kg lump. Back inside a base it goes to the ore store, and the Print Shop's hopper makes iron from it." % int(MHPack.ORE_LUMP_KG)
	return ""
