extends CanvasLayer

## The base's power at a glance (6 Dec playtest, Subnautica-style): inside a
## base or the lander, top left, the battery as a bar, and an arrow that says
## whether it's filling or draining and how fast. Hidden outside. The slate's
## Base page (M) lists what's making and using it (scripts/base_power.gd).

const BASE_POWER := preload("res://scripts/base_power.gd")
const EVERY := .5

var world: Node
var _box: PanelContainer
var _fill: ColorRect
var _track: Control
var _words: Label
var _rate: Label
var _left := 0.0

func setup(target_world: Node) -> CanvasLayer:
	world = target_world
	name = "PowerBar"
	layer = 12
	return self

func _ready() -> void:
	_box = PanelContainer.new()
	_box.position = Vector2(24, 24)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.04, .05, .055, .82)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12; style.content_margin_right = 12; style.content_margin_top = 8; style.content_margin_bottom = 8
	_box.add_theme_stylebox_override("panel", style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	_box.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(MHStyle.icon("zap", 16, MHStyle.accent))
	_words = MHStyle.mono("", 14, MHStyle.TEXT_PRIMARY, 600)
	row.add_child(_words)
	_rate = MHStyle.mono("", 14, MHStyle.TEXT_SECONDARY, 600)
	row.add_child(_rate)
	_track = Control.new()
	_track.custom_minimum_size = Vector2(200, 6)
	col.add_child(_track)
	var back := ColorRect.new()
	back.color = Color(1, 1, 1, .12)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_track.add_child(back)
	_fill = ColorRect.new()
	_fill.size = Vector2(0, 6)
	_track.add_child(_fill)
	_box.visible = false

## The base whose battery you're inside now, or null.
func life_here() -> Node:
	if world == null or world.get("player") == null or not MHGame.simulation_on(): return null
	var core: Node = world.core_here() if world.has_method("core_here") else null
	if core != null and core.running() and bool(core.get("commissioned")) and core.player_inside(): return core
	var cabin: Node = world.get("cabin_life")
	var lander: Node = world.get("lander")
	if cabin != null and cabin.running() and lander != null and lander.cabin_contains((world.player as Node3D).global_position): return cabin
	return null

func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0: return
	_left = EVERY
	var life := life_here()
	_box.visible = life != null
	if life == null: return
	var p := BASE_POWER.now(life)
	var pct := float(p.pct)
	_words.text = "%d%%" % roundi(pct)
	var net := float(p.net)
	var arrow := "▲" if net > .01 else ("▼" if net < -.01 else "■")
	var tail := ""
	if float(p.hours) >= 0.0: tail = " · flat in %s" % (("%d h" % roundi(float(p.hours))) if float(p.hours) >= 1.0 else "%d min" % roundi(float(p.hours) * 60.0))
	elif pct >= 99.5: tail = " · full"
	_rate.text = "%s %+.1f kW%s" % [arrow, net, tail]
	var colour := MHStyle.VALID if pct > 40.0 else (MHStyle.WARN if pct > 15.0 else MHStyle.DANGER)
	_fill.color = colour
	_fill.size = Vector2(_track.size.x * clampf(pct / 100.0, 0.0, 1.0), 6)
	_rate.add_theme_color_override("font_color", MHStyle.VALID if net > .01 else (MHStyle.WARN if net < -.01 else MHStyle.TEXT_SECONDARY))
