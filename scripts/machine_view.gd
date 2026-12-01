extends Control

## A machine's working display, up close (the repair kit, docs/silent-
## outposts.md §13): the camera moves in to the screen, as at a Lab station
## (scripts/lab_station_view.gd), and the screen is drawn in a SubViewport on
## a panel there. It shows the machine's lines (scripts/machine.gd
## screen_lines) and, below, a short menu: its next restart step, and
## whatever the owner adds (the Depot's last-heard list and library, Walker
## 1's pads). W/S or the arrows choose, E or Enter does it, Esc steps back.
## Opened through mars_world's live view, so you stand still while you read.

signal closed

const PANEL_SIZE := Vector2(.58, .3625)   # the display's glass (scripts/machine_piece.gd), 16:10
const CAMERA_BACK := .42                  # close enough that the screen fills the view
const INK := Color(.45, .95, .65)
const DIM := Color(.3, .55, .42)
const WARN := Color(1.0, .7, .3)

var world: Node
var piece: Node3D
var machine: MHMachine
## The owner's extra menu: a Callable returning [{label, run: Callable, off: bool}].
var extra_menu: Callable
## The owner's extra lines under the machine's (a Callable returning Array of strings).
var extra_lines: Callable
var _viewport: SubViewport
var _panel: MeshInstance3D
var _camera: Camera3D
var _from: Transform3D
var _leaving := false
var _text: RichTextLabel
var _choice := 0
var _menu: Array = []
var _redraw := 0.0
var _said := ""

func setup(target_world: Node, display_piece: Node3D, target_machine: MHMachine, menu := Callable(), lines := Callable()) -> Control:
	world = target_world
	piece = display_piece
	machine = target_machine
	extra_menu = menu
	extra_lines = lines
	return self

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1280, 800)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	var bg := ColorRect.new()
	bg.color = Color(.03, .06, .05)
	bg.size = Vector2(1280, 800)
	_viewport.add_child(bg)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.position = Vector2(48, 40)
	_text.size = Vector2(1184, 720)
	_text.add_theme_font_size_override("normal_font_size", 34)
	_text.add_theme_font_size_override("bold_font_size", 34)
	_text.add_theme_color_override("default_color", INK)
	_text.scroll_active = false
	_viewport.add_child(_text)
	var player_camera: Camera3D = world.player.get_node("Head/Camera3D")
	_from = player_camera.global_transform
	# The panel lies over the machine's own screen (on the display's face, its
	# -Z), and the camera comes in square to it, whichever side you walked up
	# from. 1 Dec playtest: lined up on where you stood, the shelter wall and
	# the cabinet door got between the camera and the screen.
	var screen := piece.to_global(Vector3(0, 1.05, -.14))
	var toward := -piece.global_basis.z
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > .01 else Vector3.BACK
	var centre := screen + toward * .015
	_panel = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = PANEL_SIZE
	_panel.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _viewport.get_texture()
	_panel.material_override = mat
	world.add_child(_panel)
	_panel.global_position = centre
	_panel.look_at(centre - toward, Vector3.UP)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	world.add_child(_camera)
	_camera.global_transform = _from
	_camera.make_current()
	var target := Transform3D(Basis.looking_at(-toward, Vector3.UP), centre + toward * CAMERA_BACK)
	create_tween().tween_property(_camera, "global_transform", target, .55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	machine.changed.connect(_draw_screen)
	_draw_screen()

func _process(delta: float) -> void:
	_redraw -= delta
	if _redraw <= 0.0:
		_redraw = .5
		_draw_screen()

## The menu now: the machine's next press step, then the owner's.
func _build_menu() -> Array:
	var out: Array = []
	if machine.display_state() == "live":
		var s := machine.current_step()
		if not s.is_empty() and bool(s.get("press", false)):
			out.append({"label": str(s.get("label", "Next step")), "run": func() -> void: _press()})
	if extra_menu.is_valid(): out.append_array(extra_menu.call())
	return out

func _press() -> void:
	var said := machine.press()
	if said == "done":
		MHAudio.sfx("ui_confirm", -4.0)
		_said = ""
	elif not said.is_empty():
		MHAudio.sfx("warn", -8.0)
		_said = said

func _draw_screen() -> void:
	if _text == null: return
	_menu = _build_menu()
	_choice = clampi(_choice, 0, maxi(0, _menu.size() - 1))
	var lines: Array = []
	var screen := machine.screen_lines()
	if screen.is_empty(): lines.append("[color=#%s](no signal)[/color]" % DIM.to_html(false))
	for i in screen.size():
		var line := str(screen[i])
		lines.append(("[b]%s[/b]" % line) if i == 0 else line)
	var s := machine.current_step()
	if machine.display_state() == "live" and s.has("seconds") and machine.step_left() > 0.0 and machine.bus_live():
		lines.append("[color=#%s]%s · %ds[/color]" % [WARN.to_html(false), str(s.label).to_upper(), ceili(machine.step_left())])
	if extra_lines.is_valid():
		for line in extra_lines.call(): lines.append(str(line))
	if not _said.is_empty(): lines.append("[color=#%s]%s[/color]" % [WARN.to_html(false), _said])
	if not _menu.is_empty():
		lines.append("")
		for i in _menu.size():
			var item: Dictionary = _menu[i]
			var off := bool(item.get("off", false))
			var mark := "> " if i == _choice else "  "
			var colour := DIM if off else (Color.WHITE if i == _choice else INK)
			lines.append("[color=#%s]%s%s[/color]" % [colour.to_html(false), mark, str(item.label).to_upper()])
	lines.append("")
	lines.append("[color=#%s]%s[/color]" % [DIM.to_html(false), ("W/S CHOOSE · E DO IT · " if not _menu.is_empty() else "") + "ESC STEP BACK"])
	_text.text = "\n".join(lines)

func _input(event: InputEvent) -> void:
	if _leaving: return
	if event.is_action_pressed("ui_cancel"):
		_leave()
	elif event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key in [KEY_W, KEY_UP]:
			_choice = maxi(0, _choice - 1)
			MHAudio.sfx("ui_hover", -10.0)
			_draw_screen()
		elif key in [KEY_S, KEY_DOWN]:
			_choice = mini(maxi(0, _menu.size() - 1), _choice + 1)
			MHAudio.sfx("ui_hover", -10.0)
			_draw_screen()
		elif key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			if _choice < _menu.size() and not bool(_menu[_choice].get("off", false)):
				(_menu[_choice].run as Callable).call()
				_draw_screen()
			else: MHAudio.sfx("invalid", -8.0)
		else: return
	else: return
	get_viewport().set_input_as_handled()

func close_now() -> void:
	_leave()

func _leave() -> void:
	if _leaving: return
	_leaving = true
	var back := create_tween()
	back.tween_property(_camera, "global_transform", _from, .4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	back.tween_callback(func() -> void:
		(world.player.get_node("Head/Camera3D") as Camera3D).make_current()
		_camera.queue_free()
		_panel.queue_free()
		closed.emit()
		queue_free())
