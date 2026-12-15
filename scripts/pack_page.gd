extends Control
const MHPack := preload("res://scripts/pack.gd")
const MHLocker := preload("res://scripts/locker.gd")
const MHItems := preload("res://scripts/items.gd")

## The slate's Pack page (docs/archive/design-notes/inventory.md, 5 Dec): the suit pack's grid,
## packed by hand. Drag a thing to move it, R turns the one you hold (or the
## one under the mouse), Q leaves it behind, a right click shows its card.
## The model is scripts/pack.gd.
##
## Step 2: opened at a locker (E on a suit or stores locker sets at_locker),
## it's two-sided: the pack on the left, the locker on the right (its model
## is scripts/locker.gd). Drag across; Stow all sends samples and rock to the
## base's stores and parts into the locker.

const CELL := 70.0
const CELL_TWO := 50.0      # both grids side by side
const GAP := 4.0
const COLOURS := {"regolith": Color("#b98a5e"), "rock": Color("#8f9aa6"), "ice_core": Color("#9fd3ea"), "part": Color("#d9b34a"), "ore": Color("#a0563c"),
	"copper": Color("#c27a45"), "silica": Color("#e0d6c0"), "basalt": Color("#77726c"), "salt": Color("#ece7dc"), "beacon": Color("#e98a45"),
	"gypsum": Color("#f4f1ea"), "magnetite": Color("#2f3136"), "clay": Color("#a98466"), "fertiliser": Color("#9fc27a")}
const GEAR_COLOUR := Color("#6fb2c9")
const SLOT_PX := 62.0

## The locker the slate was opened at ("" for the pack alone). Cleared when the slate goes down.
static var at_locker := ""

var world: Node
var locker := ""            # placement id of the open locker, or ""
var _held := ""             # the key you're dragging
var _held_from := "pack"    # "pack" or "locker"
var _held_turned := false
var _grab := Vector2i.ZERO  # which cell of it you grabbed
var _mouse := Vector2(-1, -1)
var _card := ""             # the thing whose card shows
var _card_from := "pack"
var _said := ""             # a line under the grid (couldn't fit, dropped)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(900, 470)
	locker = at_locker if MHLocker.lockers.has(at_locker) else ""
	MHPack.sync()

func _cell() -> float:
	return CELL_TWO if not locker.is_empty() else CELL

# ---------- the two grids, behind one set of calls ----------

func _origin(grid: String) -> Vector2:
	if grid == "locker": return Vector2(8 + MHPack.size.x * _cell() + 44, 52)
	return Vector2(8, 52)

func _size(grid: String) -> Vector2i:
	return MHLocker.size_of(locker) if grid == "locker" else MHPack.size

func _items(grid: String) -> Array:
	return MHLocker.items(locker) if grid == "locker" else MHPack.items()

func _placed(grid: String) -> Dictionary:
	return MHLocker.placed(locker) if grid == "locker" else MHPack.placed

func _taken(grid: String) -> Dictionary:
	return MHLocker.taken(locker) if grid == "locker" else MHPack.taken()

func _fits(grid: String, shape: Vector2i, at: Vector2i, turned: bool, skip: String) -> bool:
	return MHLocker.fits_at(locker, shape, at, turned, skip) if grid == "locker" else MHPack.fits_at(shape, at, turned, skip)

func _move(grid: String, key: String, at: Vector2i, turned: bool) -> bool:
	return MHLocker.move(locker, key, at, turned) if grid == "locker" else MHPack.move(key, at, turned)

## Which grid a point is over ("" for neither), and its cell there.
func _grid_at(p: Vector2) -> String:
	for grid in (["pack", "locker"] if not locker.is_empty() else ["pack"]):
		var c := _cell_in(grid, p)
		var s := _size(grid)
		if c.x >= 0 and c.y >= 0 and c.x < s.x and c.y < s.y: return grid
	return ""

func _cell_in(grid: String, p: Vector2) -> Vector2i:
	var o := p - _origin(grid)
	return Vector2i(floori(o.x / _cell()), floori(o.y / _cell()))

func _key_at(grid: String, cell: Vector2i) -> String:
	if grid.is_empty(): return ""
	return str(_taken(grid).get(cell, ""))

## The Worn strip (pack alone): one slot each for tank, back, lamp, boots, layer, power.
func _slot_rect(i: int) -> Rect2:
	var side := Vector2(_origin("pack").x + MHPack.size.x * CELL + 30, _origin("pack").y)
	return Rect2(side + Vector2(i * (SLOT_PX + 10), 342), Vector2(SLOT_PX, SLOT_PX))

func _slot_at(p: Vector2) -> String:
	if not locker.is_empty(): return ""
	for i in MHItems.SLOTS.size():
		if _slot_rect(i).has_point(p): return str(MHItems.SLOTS[i])
	return ""

func _suit() -> Node:
	return world.get("suit") if world != null else null

## The add-on worn in a slot ("" for none).
func _worn(slot: String) -> String:
	var suit := _suit()
	return MHItems.worn_in(slot, suit.addons as Array) if suit != null else ""

func _stow_rect() -> Rect2:
	var o := _origin("locker")
	return Rect2(o + Vector2(0, _size("locker").y * _cell() + 16), Vector2(170, 36))

func _process(_delta: float) -> void:
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		_mouse = mb.position
		var grid := _grid_at(mb.position)
		var cell := _cell_in(grid, mb.position) if not grid.is_empty() else Vector2i(-1, -1)
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if not locker.is_empty() and _stow_rect().has_point(mb.position):
				stow_all()
				accept_event()
				return
			var key := _key_at(grid, cell)
			var from := grid
			var slot := _slot_at(mb.position)
			if not slot.is_empty() and not _worn(slot).is_empty():
				_held = slot
				_held_from = "worn"
				_held_turned = false
				_grab = Vector2i.ZERO
				_card = ""
				MHAudio.sfx("ui_click", -10.0)
				accept_event()
				return
			if key.is_empty():
				key = _loose_at(mb.position)
				from = "pack"
			if not key.is_empty():
				_held = key
				_held_from = from
				var spot: Dictionary = _placed(from).get(key, {})
				_held_turned = bool(spot.get("turned", false))
				_grab = cell - Vector2i(int(spot.get("x", cell.x)), int(spot.get("y", cell.y))) if not spot.is_empty() else Vector2i.ZERO
				_card = key
				_card_from = from
				MHAudio.sfx("ui_click", -10.0)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and not _held.is_empty():
			_put_down(grid, cell)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var key := _key_at(grid, cell)
			_card_from = grid if not key.is_empty() else "pack"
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
		KEY_E:
			if use_hovered(): get_viewport().set_input_as_handled()

## E on an oxygen candle in the pack: light it (6 Dec, far places).
func use_hovered() -> bool:
	if _grid_at(_mouse) != "pack": return false
	var key := _key_at("pack", _cell_in("pack", _mouse))
	if key.is_empty(): return false
	var kind := str(MHPack.item(key).get("kind", ""))
	if kind in ["water_pouch", "ration", "packed_meal"]:
		# 6 Dec (scripts/carry_food.gd): water and food you carry.
		_said = preload("res://scripts/carry_food.gd").use(world, kind)
		return true
	if kind != "o2_candle": return false
	var suit: Node = world.get("suit") if world != null else null
	if suit == null or not suit.light_candle():
		_said = "Light it outside, on your suit's air."
		MHAudio.sfx("invalid", -10.0)
		return true
	MHItems.take("o2_candle")
	MHPack.sync()
	_said = "Candle lit"
	return true

## R: turn what you hold; with nothing held, the thing under the mouse, where it sits.
func turn() -> void:
	if not _held.is_empty():
		_held_turned = not _held_turned
		_grab = Vector2i(_grab.y, _grab.x)
		MHAudio.sfx("rotate", -8.0)
		return
	var grid := _grid_at(_mouse)
	var key := _key_at(grid, _cell_in(grid, _mouse)) if not grid.is_empty() else ""
	if key.is_empty(): return
	var spot: Dictionary = _placed(grid)[key]
	if _move(grid, key, Vector2i(int(spot.x), int(spot.y)), not bool(spot.turned)): MHAudio.sfx("rotate", -8.0)
	else:
		_said = "No room to turn it there."
		MHAudio.sfx("invalid", -10.0)

## Q: leave the held (or hovered) thing behind. Only from the pack: a locker keeps what's in it.
func drop_hovered() -> void:
	var key := _held if not _held.is_empty() and _held_from == "pack" else ""
	if key.is_empty() and _held.is_empty() and _grid_at(_mouse) == "pack": key = _key_at("pack", _cell_in("pack", _mouse))
	if key.is_empty() and _held.is_empty(): key = _loose_at(_mouse)
	if key.is_empty(): return
	var dropped_kind := str(MHPack.item(key).get("kind", ""))
	if dropped_kind == "beacon" and world != null and world.get("item_field") != null and not bool(world.item_field.can_plant()):
		_said = "Plant it outside."
		MHAudio.sfx("invalid", -10.0)
		return
	if dropped_kind == "relay_stake" and world != null and world.get("item_field") != null:
		MHPack.drop(key)
		world.item_field.plant_relay()
		_held = ""
		_card = ""
		_said = "Relay stake planted"
		return
	var message := MHPack.drop(key)
	if dropped_kind != "beacon" and message.has("thing") and world != null and world.get("item_field") != null:
		world.item_field.leave(message.thing)   # step 3: it lies on the ground
	message.erase("thing")
	if dropped_kind == "beacon" and world != null and world.get("item_field") != null:
		world.item_field.plant_beacon()
		message = {"id": "beacon", "title": "Beacon stake planted", "text": "Name it: it shows on your compass by that name, at any distance. E on it renames it, F pulls it up.", "tone": "valid"}
	_held = ""
	_card = ""
	if not message.is_empty():
		_said = str(message.title)
		MHAudio.sfx("remove", -6.0)
		if world != null: world.call("show_chapter_messages", [message])

func _put_down(grid: String, cell: Vector2i) -> void:
	var at := cell - _grab
	var key := _held
	var from := _held_from
	_held = ""
	var slot := _slot_at(_mouse)
	if from == "pack" and not slot.is_empty():
		_wear(key, slot)
		return
	if from == "worn":
		if grid == "pack": _take_off(key, at)
		return
	if grid.is_empty():
		return
	var ok := false
	if grid == from: ok = _move(grid, key, at, _held_turned)
	elif from == "pack": ok = MHLocker.from_pack(locker, key, at, _held_turned)
	else: ok = MHLocker.to_pack(locker, key, at, _held_turned)
	if ok:
		MHAudio.sfx("place", -8.0)
		_said = ""
		if grid != from: _card = ""
	else:
		_said = "It doesn't fit there."
		MHAudio.sfx("invalid", -10.0)

## A printed piece dragged onto its slot: worn at once.
func _wear(key: String, slot: String) -> void:
	var it := MHPack.item(key)
	var kind := str(it.get("kind", ""))
	var addon := kind.trim_prefix("gear:")
	var suit := _suit()
	if not kind.begins_with("gear:") or MHItems.slot_of(addon) != slot or suit == null:
		_said = "That doesn't go there." if kind.begins_with("gear:") else "Only printed gear is worn."
		MHAudio.sfx("invalid", -10.0)
		return
	if not _worn(slot).is_empty():
		_said = "Take the %s off first: drag it into the pack." % MHItems.label("gear:" + _worn(slot)).to_lower()
		MHAudio.sfx("invalid", -10.0)
		return
	MHItems.carried.erase(kind)
	MHPack.placed.erase(key)
	MHPack.sync()
	suit.wear(addon)
	_said = "Wearing the %s." % MHItems.label(kind).to_lower()

## A worn piece dragged into the pack: off, and it sits where you dropped it.
func _take_off(slot: String, at: Vector2i) -> void:
	var addon := _worn(slot)
	var suit := _suit()
	if addon.is_empty() or suit == null: return
	var kind := "gear:" + addon
	if not MHPack.fits_at(MHItems.shape(kind), at, _held_turned):
		_said = "It doesn't fit there."
		MHAudio.sfx("invalid", -10.0)
		return
	suit.unwear(addon)
	var n := MHItems.carried.count(kind)
	MHItems.carried.append(kind)
	MHPack.placed["i:%s#%d" % [kind, n]] = {"x": at.x, "y": at.y, "turned": _held_turned}
	MHPack.sync()
	_said = "Took off the %s." % MHItems.label(kind).to_lower()

## Stow all (the locker's button, or S).
func stow_all() -> void:
	if locker.is_empty(): return
	var notes := MHLocker.stow_all(locker)
	_held = ""
	_card = ""
	_said = str(notes[0].title) if not notes.is_empty() else ""
	MHAudio.sfx("place", -6.0)
	if world != null: world.call("show_chapter_messages", notes)

# ---------- loose things (no room on the grid) ----------

func _loose_rects() -> Array:
	var out: Array = []
	var x := _origin("pack").x
	var y := _origin("pack").y + MHPack.size.y * _cell() + 40.0
	for it in MHPack.unplaced():
		var s: Vector2i = it.shape
		var r := Rect2(Vector2(x, y), Vector2(s.x, s.y) * _cell() * .6)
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
	var two := not locker.is_empty()
	var o := _origin("pack")
	draw_string(font, Vector2(o.x, 30), "SUIT PACK · %d × %d" % [MHPack.size.x, MHPack.size.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, MHStyle.TEXT_PRIMARY)
	if two:
		var lo := _origin("locker")
		var ls := _size("locker")
		draw_string(font, Vector2(lo.x, 30), "%s · %d × %d" % [MHLocker.label_of(locker), ls.x, ls.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, MHStyle.TEXT_PRIMARY)
		draw_string(font, Vector2(o.x + MHPack.size.x * _cell() + 10, o.y + MHPack.size.y * _cell() * .5), "⇄", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, MHStyle.TEXT_MUTED)
	else:
		draw_string(font, Vector2(o.x + 300, 30), "Drag to move · R turn · Q leave behind · E use (pouch, meal, candle) · right click: what it is", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MHStyle.TEXT_MUTED)
	for grid in (["pack", "locker"] if two else ["pack"]):
		_draw_grid(grid)
	# Loose things below the pack, if any.
	var loose := _loose_rects()
	var pack_items := {}
	for it in MHPack.items(): pack_items[str(it.key)] = it
	if not loose.is_empty():
		draw_string(font, Vector2(o.x, o.y + MHPack.size.y * _cell() + 30), "LOOSE · NO ROOM" + ("" if two else ": make space, or leave one (Q)"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MHStyle.WARN)
		for entry in loose:
			if str(entry[0]) == _held or not pack_items.has(str(entry[0])): continue
			_draw_item(pack_items[str(entry[0])], (entry[1] as Rect2).position, false, 1.0, _cell() * .6)
	# The one you hold follows the mouse, green where it fits, red where it doesn't.
	var held_items := {}
	if _held_from == "worn":
		if not _held.is_empty() and not _worn(_held).is_empty():
			var wk := "gear:" + _worn(_held)
			held_items[_held] = {"key": _held, "kind": wk, "label": MHItems.label(wk), "shape": MHItems.shape(wk), "source": "item", "ref": wk}
	else:
		for it in _items(_held_from): held_items[str(it.key)] = it
	if not _held.is_empty() and held_items.has(_held):
		var it: Dictionary = held_items[_held]
		var grid := _grid_at(_mouse)
		if not grid.is_empty():
			var at := _cell_in(grid, _mouse) - _grab
			var ok := _fits(grid, it.shape, at, _held_turned, _held if grid == _held_from else "") and not (_held_from == "worn" and grid == "locker")
			var s := _size(grid)
			for c in MHPack.cells_of(it.shape, at, _held_turned):
				if c.x >= 0 and c.y >= 0 and c.x < s.x and c.y < s.y:
					draw_rect(Rect2(_origin(grid) + Vector2(c) * _cell(), Vector2(_cell(), _cell())), Color(.3, .9, .5, .25) if ok else Color(1, .3, .25, .25))
		_draw_item(it, _mouse - (Vector2(_grab) + Vector2(.5, .5)) * _cell(), _held_turned, .85, _cell())
	if two: _draw_locker_side(font)
	else: _draw_card_side(font, Vector2(o.x + MHPack.size.x * CELL + 30, o.y))

func _draw_grid(grid: String) -> void:
	var o := _origin(grid)
	var s := _size(grid)
	var c := _cell()
	for y in s.y:
		for x in s.x:
			draw_rect(Rect2(o + Vector2(x, y) * c + Vector2(GAP, GAP) * .5, Vector2(c, c) - Vector2(GAP, GAP)), Color(1, 1, 1, .05))
			draw_rect(Rect2(o + Vector2(x, y) * c + Vector2(GAP, GAP) * .5, Vector2(c, c) - Vector2(GAP, GAP)), Color(1, 1, 1, .12), false, 1.0)
	var items := {}
	for it in _items(grid): items[str(it.key)] = it
	var spots := _placed(grid)
	for key in spots:
		if (key == _held and grid == _held_from) or not items.has(key): continue
		var spot: Dictionary = spots[key]
		_draw_item(items[key], o + Vector2(int(spot.x), int(spot.y)) * c, bool(spot.turned), 1.0, c, grid == _card_from)

## Pack alone: the line, the card, the belt to the right of the grid.
func _draw_card_side(font: Font, side: Vector2) -> void:
	draw_multiline_string(font, side + Vector2(0, 10), MHPack.line(), HORIZONTAL_ALIGNMENT_LEFT, 420, 16, 2, MHStyle.TEXT_MUTED)
	var it := _card_item()
	if not it.is_empty():
		draw_string(font, side + Vector2(0, 64), str(it.label), HORIZONTAL_ALIGNMENT_LEFT, 420, 21, MHStyle.TEXT_PRIMARY)
		draw_multiline_string(font, side + Vector2(0, 94), _what(it), HORIZONTAL_ALIGNMENT_LEFT, 400, 16, -1, MHStyle.TEXT_MUTED)
	if not _said.is_empty():
		draw_string(font, side + Vector2(0, 250), _said, HORIZONTAL_ALIGNMENT_LEFT, 420, 17, MHStyle.WARN)
	var belt := "Belt (1–6): your tools, the jump pack (%d of %d charges). They don't take pack space." % [MHRepairKit.jump_charges, MHRepairKit.jump_capacity]
	draw_multiline_string(font, side + Vector2(0, 280), belt, HORIZONTAL_ALIGNMENT_LEFT, 400, 15, -1, MHStyle.TEXT_MUTED)
	draw_string(font, side + Vector2(0, 334), "WORN · drag printed gear onto its slot", HORIZONTAL_ALIGNMENT_LEFT, 420, 14, MHStyle.TEXT_SECONDARY)
	for i in MHItems.SLOTS.size():
		var slot := str(MHItems.SLOTS[i])
		var r := _slot_rect(i)
		var worn := _worn(slot)
		var hot := r.has_point(_mouse) and not _held.is_empty()
		draw_rect(r, Color(1, 1, 1, .1 if hot else .05))
		draw_rect(r, GEAR_COLOUR if not worn.is_empty() else Color(1, 1, 1, .18), false, 2.0 if not worn.is_empty() else 1.0)
		if not worn.is_empty() and not (_held_from == "worn" and _held == slot):
			draw_rect(r.grow(-5), GEAR_COLOUR.darkened(.45))
			draw_multiline_string(font, r.position + Vector2(7, 20), MHItems.label("gear:" + worn), HORIZONTAL_ALIGNMENT_LEFT, SLOT_PX - 12, 11, 3, Color.WHITE)
		draw_string(font, r.position + Vector2(0, SLOT_PX + 14), str(MHItems.SLOT_LABELS[slot]), HORIZONTAL_ALIGNMENT_LEFT, SLOT_PX, 12, MHStyle.TEXT_MUTED)

## Two-sided: Stow all under the locker, the lines and the card along the bottom.
func _draw_locker_side(font: Font) -> void:
	var r := _stow_rect()
	var hot := r.has_point(_mouse)
	draw_rect(r, MHStyle.accent.darkened(.35 if hot else .55))
	draw_rect(r, MHStyle.accent, false, 2.0)
	draw_string(font, r.position + Vector2(14, 24), "Stow all", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, MHStyle.TEXT_PRIMARY)
	draw_multiline_string(font, r.position + Vector2(r.size.x + 14, 15), "Samples to the store, rock to the ore store, parts in here.", HORIZONTAL_ALIGNMENT_LEFT, 330, 14, 2, MHStyle.TEXT_MUTED)
	var base_y := r.end.y + 26
	var x := _origin("pack").x
	draw_string(font, Vector2(x, base_y), MHPack.line() + "   ·   " + MHLocker.line(locker), HORIZONTAL_ALIGNMENT_LEFT, 900, 15, MHStyle.TEXT_MUTED)
	var it := _card_item()
	if not it.is_empty():
		draw_string(font, Vector2(x, base_y + 28), str(it.label), HORIZONTAL_ALIGNMENT_LEFT, 900, 18, MHStyle.TEXT_PRIMARY)
		draw_multiline_string(font, Vector2(x, base_y + 50), _what(it), HORIZONTAL_ALIGNMENT_LEFT, 880, 14, 2, MHStyle.TEXT_MUTED)
	elif not _said.is_empty():
		draw_string(font, Vector2(x, base_y + 28), _said, HORIZONTAL_ALIGNMENT_LEFT, 900, 16, MHStyle.WARN)
	else:
		draw_string(font, Vector2(x, base_y + 28), "Drag across to move things · R turn · right click: what it is", HORIZONTAL_ALIGNMENT_LEFT, 900, 14, MHStyle.TEXT_MUTED)

func _card_item() -> Dictionary:
	if _card.is_empty(): return {}
	for it in _items(_card_from):
		if str(it.key) == _card: return it
	return {}

func _draw_item(it: Dictionary, at: Vector2, turned: bool, alpha: float, cell: float, card_grid := true) -> void:
	var s: Vector2i = it.shape
	var w := Vector2(s.y, s.x) if turned else Vector2(s.x, s.y)
	var r := Rect2(at + Vector2(GAP, GAP), w * cell - Vector2(GAP, GAP) * 2.0)
	var colour: Color = GEAR_COLOUR if str(it.kind).begins_with("gear:") else COLOURS.get(str(it.kind), Color.WHITE)
	if bool(it.get("scrap", false)): colour = Color("#5a4f45")
	colour.a = alpha
	draw_rect(r, colour.darkened(.45))
	draw_rect(r, colour, false, 2.0)
	if str(it.key) == _card and card_grid: draw_rect(r.grow(2), MHStyle.accent, false, 2.0)
	var font := get_theme_default_font()
	var words := _short(it)
	var size_px := (14 if w.x >= 2.0 else 12) if cell >= CELL else (12 if w.x >= 2.0 else 10)
	draw_multiline_string(font, r.position + Vector2(5, 16), words, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, size_px, 3, Color(1, 1, 1, alpha))

func _short(it: Dictionary) -> String:
	match str(it.kind):
		"part": return ("Scrap " + str(it.ref).trim_prefix("bad:").replace("_", " ")) if bool(it.get("scrap", false)) else str(it.label)
		"ore": return "Iron-rich rock"
		"ice_core": return "Ice core"
		"rock": return "Rock chip"
		"regolith": return "Regolith"
		"copper": return "Copper wire"
		"basalt": return "Basalt"
		"salt": return "Salt"
		"silica": return "Silica"
	return str(it.label)

func _what(it: Dictionary) -> String:
	match str(it.source):
		"sample": return "A sample for the Lab, labelled with where and when you took it. The Lab takes it from your pack or a locker nearby; Stow all sends it to the store."
		"part":
			if bool(it.get("scrap", false)): return "Scorched: no good in a machine. Scrap."
			return "A spare for repairs. Fit it where a machine's screen wants one."
		"ore": return "A %d kg lump: the iron in the lander printer's recipes. The Print Shop's hopper takes it from your pack or a locker nearby; Stow all sends it to the ore store." % int(MHPack.ORE_LUMP_KG)
		"item":
			var what := str(MHItems.KINDS.get(str(it.kind), {}).get("what", ""))
			if str(it.kind).begins_with("gear:"): what += " Drag it onto its Worn slot to wear it."
			return what
	return ""
