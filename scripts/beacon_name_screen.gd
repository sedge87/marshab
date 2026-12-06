extends "res://scripts/small_screen.gd"

## Name a beacon (6 Dec, Subnautica's beacons): opens as you plant a stake, and
## on E at a planted one. The box starts with a guess (scripts/item_field.gd
## guess_name); Enter keeps what's there. Five lamp colours; the stake's light
## and its compass mark both take it. Esc keeps the name it has.

var index := -1
var _text := ""
var _colour := "amber"
var _edit: LineEdit

func for_beacon(i: int) -> Control:
	index = i
	return self

func _field() -> Node: return world.get("item_field")

func _eyebrow() -> String: return "BEACON"
func _title() -> String: return "Name this beacon"

func _ready() -> void:
	var field := _field()
	if field != null and index >= 0 and index < (field.beacons as Array).size():
		_text = str(field.beacon_names[index])
		_colour = str(field.beacon_colours[index])
	super._ready()

func _signature() -> String: return _colour

func _fill(into: VBoxContainer) -> void:
	into.add_child(MHStyle.body("It shows on your compass by this name, at any distance.", 15, MHStyle.TEXT_MUTED))
	_edit = LineEdit.new()
	_edit.text = _text
	_edit.max_length = 32
	_edit.custom_minimum_size = Vector2(0, 48)
	_edit.add_theme_font_size_override("font_size", 22)
	_edit.text_changed.connect(func(t: String) -> void: _text = t)
	_edit.text_submitted.connect(func(_t: String) -> void: _save())
	into.add_child(_edit)
	var swatches := MHStyle.hbox(10)
	var field := _field()
	for key in field.BEACON_ORDER:
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(56, 40)
		swatch.tooltip_text = str(key).capitalize()
		var box := StyleBoxFlat.new()
		box.bg_color = field.BEACON_COLOURS[key]
		box.set_corner_radius_all(6)
		if str(key) == _colour:
			box.border_color = Color.WHITE
			box.set_border_width_all(3)
		for state in ["normal", "hover", "pressed", "focus"]: swatch.add_theme_stylebox_override(state, box)
		var k := str(key)
		swatch.pressed.connect(func() -> void: _colour = k)
		swatches.add_child(swatch)
	into.add_child(swatches)
	var save := MHStyle.button("Save  Enter", "primary", "check", 44)
	save.pressed.connect(_save)
	into.add_child(save)
	_edit.grab_focus.call_deferred()
	_edit.select_all.call_deferred()

func _save() -> void:
	var field := _field()
	if field != null: field.set_beacon(index, _text, _colour)
	_close()
