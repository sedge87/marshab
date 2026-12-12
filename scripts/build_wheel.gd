extends Control

## The builder wheel (6 Dec playtest, option A of docs/mockups-print-shop-
## 2026-12-06.html): press B and a ring of categories opens round the middle
## of the screen, holding what you've printed and not placed yet. Point at a
## category and its things show in the middle; click one and a ghost follows
## your aim. The same wheel inside a base (scripts/interior_build_controller.gd)
## and outside (scripts/surface_build_controller.gd), with the Print Shop's
## categories (scripts/fabricator_screen.gd RAIL).
##
## groups: [{id, label, icon, items: [{id, label, icon, line, ok, why}]}]
## on_pick(id) when a thing is clicked (also a greyed one: the caller says why
## not), on_close() when you click off the wheel.
## 6 Dec playtest: Remove is its own button under the box of things, in every
## category, not a tile among them: on_remove() (set with removal()).

const RADIUS := 330.0
const HUB := Vector2(560, 300)
const TILE := Vector2(124, 112)

var groups: Array = []
var on_pick: Callable
var on_close: Callable
var hint := ""
var _active := ""
var _ring: Control
var _hub: PanelContainer
var _hub_title: Label
var _hub_items: HFlowContainer
var _hint: Label
var on_remove: Callable
var removing := false
var _remove: Button

func setup(target_groups: Array, pick: Callable, close: Callable, hint_text := "", start := "") -> Control:
	groups = target_groups
	on_pick = pick
	on_close = close
	hint = hint_text
	_active = start
	return self

## The Remove button under the box: on_remove() when it's clicked; `on` shows
## it lit while you're removing already.
func removal(remove: Callable, on := false) -> Control:
	on_remove = remove
	removing = on
	return self

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = MHStyle.theme()
	var dim := ColorRect.new()
	dim.color = Color(.02, .03, .035, .55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_ring = Control.new()
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_ring)
	_hub = PanelContainer.new()
	_hub.mouse_filter = Control.MOUSE_FILTER_STOP
	_hub.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.SURFACE_HUD_STRONG, MHStyle.BORDER_SUBTLE, 10, 1, Vector4(18, 16, 18, 16)))
	add_child(_hub)
	var col := MHStyle.vbox(10)
	_hub.add_child(col)
	_hub_title = MHStyle.eyebrow("", MHStyle.accent, 13)
	col.add_child(_hub_title)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(HUB.x - 36, HUB.y - 70)
	col.add_child(scroll)
	_hub_items = HFlowContainer.new()
	_hub_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_items.add_theme_constant_override("h_separation", 8)
	_hub_items.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_hub_items)
	if on_remove.is_valid():
		_remove = MHStyle.button("Remove   ·   X", "danger" if removing else "secondary", "trash-2", 46)
		_remove.focus_mode = Control.FOCUS_NONE
		_remove.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_remove.tooltip_text = "Aim at something you've built and click to take it down. What it cost comes back."
		_remove.pressed.connect(func() -> void: on_remove.call())
		add_child(_remove)
	_hint = MHStyle.mono(hint, 13, MHStyle.TEXT_SECONDARY)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	if _active.is_empty() or _group(_active).is_empty():
		for g in groups:
			if not (g.items as Array).is_empty(): _active = str(g.id); break
	if _active.is_empty() and not groups.is_empty(): _active = str(groups[0].id)
	_layout()
	resized.connect(_layout)

func _group(id: String) -> Dictionary:
	for g in groups:
		if str(g.id) == id: return g
	return {}

func _centre() -> Vector2:
	return size * .5

func _layout() -> void:
	for child in get_children():
		if child.has_meta("wheel_spoke"): child.queue_free()
	var c := _centre()
	var n := maxi(1, groups.size())
	for i in groups.size():
		var g: Dictionary = groups[i]
		var angle := -PI * .5 + TAU * float(i) / float(n)
		var at := c + Vector2(cos(angle) * RADIUS * 1.45, sin(angle) * RADIUS)
		var b := _spoke(g)
		b.position = at - b.custom_minimum_size * .5
		add_child(b)
	_hub.position = c - HUB * .5
	_hub.size = HUB
	if _remove != null:
		_remove.position = c + Vector2(-HUB.x * .5, HUB.y * .5 + 12)
		_remove.size = Vector2(HUB.x, 46)
	_hint.position = Vector2(0, c.y + RADIUS + 70)
	_hint.size = Vector2(size.x, 24)
	_render_hub()
	_ring.queue_redraw()

func _spoke(g: Dictionary) -> Button:
	var count := (g.items as Array).size()
	var on := str(g.id) == _active
	var b := Button.new()
	b.set_meta("wheel_spoke", true)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(196, 60)
	b.text = "  %s%s" % [str(g.label), ("   %d" % count) if count > 0 else ""]
	b.icon = MHIcons.texture(str(g.icon), 20)
	b.add_theme_font_size_override("font_size", 16)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var pad := Vector4(12, 8, 14, 8)
	b.add_theme_stylebox_override("normal", MHStyle.box(MHStyle.tint(MHStyle.accent, .24) if on else MHStyle.SURFACE_HUD_STRONG, MHStyle.accent if on else MHStyle.BORDER_SUBTLE, 30, 2 if on else 1, pad))
	b.add_theme_stylebox_override("hover", MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER, MHStyle.accent, 30, 2, pad))
	b.add_theme_stylebox_override("pressed", b.get_theme_stylebox("hover"))
	if count == 0 and not on: b.modulate.a = .45
	b.tooltip_text = str(g.label) if count > 0 else "%s · nothing printed for here yet" % str(g.label)
	b.mouse_entered.connect(_show.bind(str(g.id)))
	b.pressed.connect(_show.bind(str(g.id)))
	return b

func _show(id: String) -> void:
	if id == _active: return
	_active = id
	MHAudio.sfx("ui_click", -10.0)
	_layout()

func _render_hub() -> void:
	for child in _hub_items.get_children(): child.queue_free()
	var g := _group(_active)
	if g.is_empty(): return
	var items: Array = g.items
	_hub_title.text = "%s · %d" % [str(g.label).to_upper(), items.size()]
	if items.is_empty():
		var note := MHStyle.body(str(g.get("empty", "Nothing here yet. Print it at the Print Shop, then it's on the wheel.")), 15, MHStyle.TEXT_MUTED)
		note.custom_minimum_size = Vector2(HUB.x - 48, 0)
		_hub_items.add_child(note)
		return
	for item in items: _hub_items.add_child(_tile(item))

func _tile(item: Dictionary) -> Button:
	var ok := bool(item.get("ok", true))
	var picked := bool(item.get("picked", false))
	var t := Button.new()
	t.focus_mode = Control.FOCUS_NONE
	t.custom_minimum_size = TILE
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	t.tooltip_text = str(item.get("why", "")) if not ok else str(item.label)
	var border := MHStyle.accent if picked else MHStyle.BORDER_SUBTLE
	t.add_theme_stylebox_override("normal", MHStyle.box(MHStyle.tint(MHStyle.accent, .16) if picked else MHStyle.SURFACE_CONTROL, border, 8, 2 if picked else 1, Vector4(6, 8, 6, 6)))
	t.add_theme_stylebox_override("hover", MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER, MHStyle.BORDER_STRONG, 8, 1, Vector4(6, 8, 6, 6)))
	t.add_theme_stylebox_override("pressed", t.get_theme_stylebox("hover"))
	var col := MHStyle.vbox(4)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 6; col.offset_top = 8; col.offset_right = -6; col.offset_bottom = -6
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := MHStyle.icon(str(item.get("icon", "package")), 34, MHStyle.accent if ok else MHStyle.STRUCTURAL_WHITE)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(icon)
	var name_label := MHStyle.label(str(item.label), 13, MHStyle.TEXT_PRIMARY, 600, false, 1)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.max_lines_visible = 2
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_label)
	var line := str(item.get("line", ""))
	if not line.is_empty():
		var sub := MHStyle.mono(line, 11, MHStyle.TEXT_MUTED)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.clip_text = true
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(sub)
	t.add_child(col)
	if not ok: t.modulate.a = .45
	t.pressed.connect(func() -> void: if on_pick.is_valid(): on_pick.call(str(item.id)))
	return t

func _draw_ring() -> void:
	var c := _centre()
	var points := PackedVector2Array()
	for i in 97:
		var a := TAU * float(i) / 96.0
		points.append(c + Vector2(cos(a) * RADIUS * 1.45, sin(a) * RADIUS))
	_ring.draw_polyline(points, Color(MHStyle.accent, .25), 2.0, true)

## A click off the hub and the spokes closes the wheel.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		accept_event()
		if on_close.is_valid(): on_close.call()
