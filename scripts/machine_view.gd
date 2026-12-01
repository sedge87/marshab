extends Control

## A machine's working display, up close (the repair kit, docs/silent-
## outposts.md §13): the camera moves in to the screen, as at a Lab station
## (scripts/lab_station_view.gd), and the screen is drawn in a SubViewport on
## a panel there. It shows the machine's lines (scripts/machine.gd
## screen_lines), a diagram of its power path (how far the volts get, what's
## open, where it's faulted or a "?" to go and look), and below a short menu:
## its next restart step, and whatever the owner adds (the Depot's
## last-heard list and library, Walker 1's pads). W/S or the arrows choose,
## E or Enter does it, Esc steps back.
##
## Two jobs are done here with your hands (1 Dec playtest: "rather than
## waiting the 30 second or 60 second timer"):
## - The jump pack, on a dead screen: clip its leads onto the service port,
##   red to plus (wrong way round blows its fuse), then hold its dial so the
##   needle stays in the green while the controller boots and its draw kicks
##   about. Too high trips its protection; too low and it browns out. Booted,
##   it runs as long as the leads stay on: Esc unclips.
## - The pre-charge, when the batteries come back: hold E to bring the bus up
##   through the pre-charge resistor, and close the contactor (Space) once it
##   meets the bank. Too soon and it bangs open.
## Opened through mars_world's live view, so you stand still while you read.

signal closed

const PANEL_SIZE := Vector2(.58, .3625)   # the display's glass (scripts/machine_piece.gd), 16:10
const CAMERA_BACK := .42                  # close enough that the screen fills the view
const INK := Color(.45, .95, .65)
const DIM := Color(.3, .55, .42)
const DARK := Color(.16, .26, .21)
const WARN := Color(1.0, .7, .3)
const BAD := Color(1.0, .38, .3)
const RED_LEAD := Color(.86, .2, .16)
const BLACK_LEAD := Color(.12, .12, .13)
## The jump pack's boot: the controller wants this band (volts) for BOOT_NEED
## seconds in all; over TRIP_AT it trips, under BROWN_AT it browns out.
const BAND := Vector2(26.0, 30.0)
const TRIP_AT := 32.5
const BROWN_AT := 23.0
const BOOT_NEED := 4.5
const DIAL_RATE := 9.0                    # volts a second the dial turns while held
const BOOT_LINES := ["POWER-ON SELF TEST", "RAM 512M · OK", "CLOCK · NO SYNC · FREE RUN", "BUS SENSE · 0.0 V", "LOG STORE · MOUNTED", "LAST LOG ·"]

var world: Node
var piece: Node3D
var machine: MHMachine
## The owner's extra menu: a Callable returning [{label, run: Callable, off: bool}].
var extra_menu: Callable
## The owner's extra lines under the machine's (a Callable returning Array of strings).
var extra_lines: Callable
var _viewport: SubViewport
var _bg: ColorRect
var _panel: MeshInstance3D
var _camera: Camera3D
var _from: Transform3D
var _leaving := false
var _text: RichTextLabel
var _diagram: Control
var _kit: Control            # the jump pack / pre-charge, in your hands, on your own screen
var _choice := 0
var _menu: Array = []
var _redraw := 0.0
var _said := ""
var _t := 0.0

## "": reading. "clip": leads in hand at the port. "fuse": it blew, fit the
## spare. "boot": the dial. "precharge": bus up, contactor.
var mode := ""
var plus_on_left := false    # where this port's + terminal is
var _lead_left := true       # where the red lead hovers
var _dial := 0.0             # the pack's set volts
var _needle := 0.0           # what reaches the controller
var _sag := 0.0              # the controller's draw pulling the needle down
var _kick := 0.0
var _booted := 0.0           # seconds in the band
var _over := 0.0
var _under := 0.0
var _boot_lines := 0
var _flicker := 0.0
var _bus := 0.0              # pre-charge: the bus side's volts
var _banged := 0.0

func setup(target_world: Node, display_piece: Node3D, target_machine: MHMachine, menu := Callable(), lines := Callable()) -> Control:
	world = target_world
	piece = display_piece
	machine = target_machine
	extra_menu = menu
	extra_lines = lines
	plus_on_left = hash(machine.id) % 2 == 0
	return self

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1280, 800)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	_bg = ColorRect.new()
	_bg.color = Color(.03, .06, .05)
	_bg.size = Vector2(1280, 800)
	_viewport.add_child(_bg)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.position = Vector2(48, 32)
	_text.size = Vector2(1184, 500)
	_text.add_theme_font_size_override("normal_font_size", 30)
	_text.add_theme_font_size_override("bold_font_size", 30)
	_text.add_theme_color_override("default_color", INK)
	_text.scroll_active = false
	_viewport.add_child(_text)
	_diagram = Control.new()
	_diagram.position = Vector2(40, 540)
	_diagram.size = Vector2(1200, 230)
	_diagram.draw.connect(_draw_diagram)
	_viewport.add_child(_diagram)
	_kit = Control.new()
	_kit.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kit.draw.connect(_draw_kit)
	add_child(_kit)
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
	if machine.display_state() == "dark": mode = "clip" if MHRepairKit.jump_charges > 0 else ""
	if machine.display_state() != "dark": machine.note_screen()
	_draw_screen()

# ---------- each frame ----------

func _process(delta: float) -> void:
	_t += delta
	_flicker = maxf(0.0, _flicker - delta)
	_banged = maxf(0.0, _banged - delta)
	match mode:
		"boot": _boot_tick(delta)
		"precharge": _precharge_tick(delta)
	# The screen's glass: dark, flickering as it boots, steady when up.
	var lit := machine.display_state() != "dark" or mode == "boot"
	var glow := .03
	if lit: glow = .06
	if _flicker > 0.0: glow = .02 + randf() * .1
	_bg.color = Color(glow * .5, glow, glow * .85)
	_text.visible = lit and not (_flicker > 0.0 and randf() < .4)
	_diagram.visible = machine.display_state() != "dark"
	_diagram.queue_redraw()
	_kit.queue_redraw()
	_redraw -= delta
	if _redraw <= 0.0:
		_redraw = .25
		_draw_screen()

# ---------- the jump pack: clip on, then hold the dial ----------

func _clip() -> void:
	var right := _lead_left == plus_on_left
	_spark(.35 if right else 1.0, Color(.65, .8, 1.0) if right else Color(1.0, .75, .4))
	if not right:
		# Reversed: the pack's own fuse saves the controller.
		MHAudio.sfx("warn", -4.0)
		MHAudio.sfx_at("suit_clamp", piece, 2.0, .5)
		_shake(.012)
		_said = "REVERSE POLARITY · PACK FUSE BLOWN"
		mode = "fuse"
		var notes: Node = world.get("notes")
		if notes != null: notes.think("jump_pack")
		return
	MHAudio.sfx_at("suit_clamp", piece, -2.0, 1.2)
	_said = ""
	mode = "boot"
	_dial = 12.0
	_needle = 0.0
	_booted = 0.0
	_over = 0.0
	_under = 0.0
	_boot_lines = 0
	_flicker = .5

func _boot_tick(delta: float) -> void:
	var up := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var down := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	_dial = clampf(_dial + (DIAL_RATE if up else 0.0) * delta - (DIAL_RATE if down else 0.0) * delta, 0.0, 40.0)
	# The controller's draw: a slow wander, and kicks as its relays and drives come on.
	var stage := _booted / BOOT_NEED
	_kick = move_toward(_kick, 0.0, delta * 6.0)
	if randf() < delta * (.5 + 1.5 * stage):
		_kick = randf_range(1.5, 3.5) * (1.0 if randf() < .75 else -.6)
		MHAudio.sfx_at("suit_clamp", piece, -14.0, randf_range(.5, .8))   # a relay clunks in
	_sag = 1.5 + sin(_t * 1.7) * .9 + sin(_t * 4.3 + 1.0) * .5 + _kick
	_needle = move_toward(_needle, maxf(0.0, _dial - _sag), delta * 30.0)
	if _needle >= BAND.x and _needle <= BAND.y:
		_booted += delta
		var lines := clampi(int(_booted / BOOT_NEED * BOOT_LINES.size()) + 1, 1, BOOT_LINES.size())
		if lines > _boot_lines:
			_boot_lines = lines
			MHAudio.sfx("ui_hover", -6.0)
	_over = _over + delta if _needle > TRIP_AT else 0.0
	_under = _under + delta if _needle < BROWN_AT and _booted > .2 else 0.0
	if _over > .35:
		_spark(.8, Color(1.0, .8, .5))
		MHAudio.sfx("warn", -6.0)
		_shake(.008)
		_said = "OVERVOLT · CONTROLLER PROTECTED · TRY AGAIN"
		_booted = 0.0
		_boot_lines = 0
		_dial = 18.0
		_over = 0.0
		_flicker = .6
	elif _under > .6:
		MHAudio.sfx("invalid", -6.0)
		_said = "BROWNOUT · REBOOTING"
		_booted = maxf(0.0, _booted - 2.0)
		_boot_lines = 0
		_under = 0.0
		_flicker = .8
	if _booted >= BOOT_NEED: _booted_up()

func _booted_up() -> void:
	if not MHRepairKit.use_jump():
		mode = ""
		return
	mode = ""
	_said = ""
	machine.wake()
	machine.note_screen()
	_flicker = .35
	MHAudio.sfx_at("mode_build", piece, -4.0, .8)
	MHAudio.sfx("ui_confirm", -4.0)
	_shake(.004)
	var notes: Node = world.get("notes")
	if notes != null: notes.think("jump_pack")

# ---------- the pre-charge ----------

func _start_precharge() -> void:
	mode = "precharge"
	_bus = 0.0
	_said = ""

func _precharge_tick(delta: float) -> void:
	if not machine.wants_precharge():
		mode = ""
		return
	var bank := MHMachine.BANK_VOLTS
	# Through the resistor the bus creeps up on the bank, slower as it nears;
	# let go and it bleeds away. The controller's ripple rides on it.
	if Input.is_key_pressed(KEY_E): _bus += (bank - _bus) * (1.0 - exp(-delta / 1.3))
	else: _bus = maxf(0.0, _bus - delta * 3.0)

func _bus_now() -> float:
	return _bus + sin(_t * 5.0) * .6 * clampf(_bus / 20.0, 0.0, 1.0)

func _close_contactor() -> void:
	var v := _bus_now()
	if machine.close_contactor(v):
		MHAudio.sfx_at("suit_clamp", piece, 4.0, .45)
		MHAudio.sfx("ui_confirm", -2.0)
		_shake(.006)
		_said = ""
		mode = ""
		return
	# Too far apart: the inrush bangs the contactor open again.
	_spark(1.0, Color(1.0, .85, .6))
	MHAudio.sfx_at("suit_clamp", piece, 6.0, .35)
	MHAudio.sfx("warn", -4.0)
	_shake(.015)
	_banged = 1.2
	_said = "INRUSH · CONTACTOR OPENED · %d V APART" % roundi(absf(MHMachine.BANK_VOLTS - v))
	_bus = 0.0

# ---------- effects ----------

## A flash at the port (the machine's display) and a crack.
func _spark(energy: float, colour: Color) -> void:
	var flash := OmniLight3D.new()
	flash.light_color = colour
	flash.light_energy = 5.0 * energy
	flash.omni_range = 2.5
	world.add_child(flash)
	flash.global_position = piece.to_global(Vector3(.25, .5, -.25))
	create_tween().tween_property(flash, "light_energy", 0.0, .3).finished.connect(flash.queue_free)

func _shake(amount: float) -> void:
	if _camera == null: return
	var home := _camera.global_transform
	var shake := create_tween()
	for i in 5:
		var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * amount * (1.0 - i / 5.0)
		shake.tween_property(_camera, "global_transform", Transform3D(home.basis, home.origin + home.basis * off), .03)
	shake.tween_property(_camera, "global_transform", home, .04)

# ---------- the screen ----------

## The menu now: the machine's next step, then the owner's.
func _build_menu() -> Array:
	var out: Array = []
	if mode != "": return out
	if machine.display_state() == "live":
		var s := machine.current_step()
		if machine.wants_precharge():
			out.append({"label": str(s.get("label", "Pre-charge")), "run": func() -> void: _start_precharge()})
		elif not s.is_empty() and bool(s.get("press", false)):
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
	if machine.display_state() != "dark" and mode == "": machine.note_screen()   # what it shows goes on the repair card
	_menu = _build_menu()
	_choice = clampi(_choice, 0, maxi(0, _menu.size() - 1))
	var lines: Array = []
	if mode == "boot":
		lines.append("[b]%s · BOOTING ON THE JUMP PACK[/b]" % machine.name.to_upper())
		for i in _boot_lines: lines.append(BOOT_LINES[i])
		lines.append("[color=#%s]%s[/color]" % [DIM.to_html(false), "▮".repeat(roundi(_booted / BOOT_NEED * 24.0)) + "▯".repeat(24 - roundi(_booted / BOOT_NEED * 24.0))])
	else:
		var screen := machine.screen_lines()
		for i in screen.size():
			var line := str(screen[i])
			lines.append(("[b]%s[/b]" % line) if i == 0 else line)
		if extra_lines.is_valid() and machine.display_state() == "live":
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
	_text.text = "\n".join(lines)

## The power path, left to right: source, boxes, breakers, the batteries.
## Lit green as far as the volts get; amber where it's faulted or open; a
## blinking "?" where the controller can't see what's wrong.
func _draw_diagram() -> void:
	var path := machine.path_view()
	if path.is_empty(): return
	var font := ThemeDB.fallback_font
	var w := _diagram.size.x
	var n := path.size()
	var step := w / float(n)
	var y := 90.0
	var blink := fmod(_t, 1.0) < .6
	_diagram.draw_string(font, Vector2(0, 24), "POWER PATH", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, DIM)
	for i in n:
		var e: Dictionary = path[i]
		var x := step * (i + .5)
		var lit := bool(e.get("lit", false))
		var flag := str(e.get("flag", ""))
		# The wire on to the next piece.
		if i < n - 1:
			var next: Dictionary = path[i + 1]
			var wire_lit := lit and bool(next.get("lit", false))
			var wire := INK if wire_lit else DARK
			if str(next.get("flag", "")) == "unknown" and blink: wire = WARN
			_diagram.draw_line(Vector2(x + 34, y), Vector2(x + step - 34, y), wire, 5.0)
		var colour := INK if lit else DARK
		match flag:
			"fault": colour = BAD if blink else WARN
			"open": colour = WARN
			"tripped": colour = BAD if blink else WARN
		match str(e.get("kind", "")):
			"breaker":
				_diagram.draw_circle(Vector2(x - 26, y), 6, colour)
				_diagram.draw_circle(Vector2(x + 26, y), 6, colour)
				var tip := Vector2(x + 24, y - (26 if flag != "" else 2))
				_diagram.draw_line(Vector2(x - 26, y), tip, colour, 5.0)
			"source":
				_diagram.draw_rect(Rect2(x - 32, y - 26, 64, 52), colour, false, 4.0)
				for k in 3: _diagram.draw_line(Vector2(x - 32 + 16 * (k + 1), y - 26), Vector2(x - 32 + 16 * (k + 1), y + 26), colour, 2.0)
			"end":
				for k in 3: _diagram.draw_rect(Rect2(x - 30 + k * 22, y - 22, 16, 44), colour, k == 0 or lit, 3.0)
			_:
				if flag == "unknown":
					_diagram.draw_rect(Rect2(x - 30, y - 30, 60, 60), WARN if blink else DARK, false, 4.0)
					_diagram.draw_string(font, Vector2(x - 12, y + 16), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, WARN if blink else DIM)
				else:
					_diagram.draw_rect(Rect2(x - 30, y - 30, 60, 60), colour, false, 4.0)
		var tag := str(e.get("label", ""))
		var under: String = {"fault": " · FAULT", "open": " · OPEN", "tripped": " · TRIPPED"}.get(flag, "")
		_diagram.draw_string(font, Vector2(x - step * .5, y + 66), tag, HORIZONTAL_ALIGNMENT_CENTER, step, 20, colour if flag != "" else (INK if lit else DIM))
		if under != "": _diagram.draw_string(font, Vector2(x - step * .5, y + 92), under.trim_prefix(" · "), HORIZONTAL_ALIGNMENT_CENTER, step, 18, colour)

# ---------- in your hands: the pack, the pre-charge ----------

func _draw_kit() -> void:
	var font := ThemeDB.fallback_font
	var vw := _kit.get_viewport_rect().size
	var box := Rect2(vw.x - 600, vw.y - 290, 560, 240)   # bottom right, clear of the radio captions
	var hint := ""
	match mode:
		"clip", "fuse":
			_kit.draw_rect(box, Color(.05, .05, .06, .88))
			# The service port: two posts, + and −.
			var lx := box.position.x + 170
			var rx := box.position.x + 400
			var py := box.position.y + 140
			for side in [[lx, plus_on_left], [rx, not plus_on_left]]:
				_kit.draw_circle(Vector2(side[0], py), 22, Color(.55, .55, .5))
				_kit.draw_circle(Vector2(side[0], py), 10, Color(.25, .25, .25))
				# Its sign stamped beside the post: + or -, drawn as strokes.
				var mark := Vector2(float(side[0]) + 40, py - 30)
				_kit.draw_line(mark - Vector2(11, 0), mark + Vector2(11, 0), Color(.9, .9, .85), 4.0)
				if side[1]: _kit.draw_line(mark - Vector2(0, 11), mark + Vector2(0, 11), Color(.9, .9, .85), 4.0)
			# The red lead hovering over a post; the black one waits.
			var over := lx if _lead_left else rx
			var bob := sin(_t * 4.0) * 4.0
			_kit.draw_line(Vector2(over, box.position.y + 20), Vector2(over, py - 30 + bob), RED_LEAD, 10.0)
			_kit.draw_rect(Rect2(over - 16, py - 44 + bob, 32, 18), RED_LEAD)
			var other := rx if _lead_left else lx
			_kit.draw_line(Vector2(other + 60, box.position.y + 20), Vector2(other + 40, box.position.y + 70), BLACK_LEAD.lightened(.2), 10.0)
			_pack_leds(Vector2(box.position.x + 40, box.position.y + 40))
			if mode == "fuse":
				_kit.draw_string(font, Vector2(box.position.x + 24, box.position.y + 226), "Fuse blown: the leads were the wrong way round.", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, WARN)
				hint = "E  FIT THE SPARE FUSE FROM THE LID   ·   ESC  STEP BACK"
			else: hint = "A / D  MOVE THE RED LEAD   ·   E  CLIP ON (RED TO +)   ·   ESC  STEP BACK"
		"boot":
			_kit.draw_rect(box, Color(.05, .05, .06, .88))
			_gauge(Vector2(box.position.x + 270, box.position.y + 180), 140, 0.0, 40.0, _needle, BAND, Color(.3, .85, .45), [[TRIP_AT, 40.0, BAD], [0.0, BROWN_AT, Color(.5, .4, .3)]])
			_kit.draw_string(font, Vector2(box.position.x + 170, box.position.y + 215), "%.1f V" % _needle, HORIZONTAL_ALIGNMENT_CENTER, 200, 22, Color.WHITE)
			_pack_leds(Vector2(box.position.x + 40, box.position.y + 40))
			# The boot's progress, on the pack's own strip.
			_kit.draw_rect(Rect2(box.position.x + 500, box.position.y + 40, 24, 150), Color(.15, .15, .15))
			var f := clampf(_booted / BOOT_NEED, 0.0, 1.0)
			_kit.draw_rect(Rect2(box.position.x + 500, box.position.y + 40 + 150 * (1.0 - f), 24, 150 * f), Color(.3, .85, .45))
			hint = "HOLD W / S  TURN THE DIAL: KEEP THE NEEDLE IN THE GREEN   ·   ESC  UNCLIP"
		"precharge":
			_kit.draw_rect(box, Color(.05, .05, .06, .88))
			var bus := _bus_now()
			_gauge(Vector2(box.position.x + 280, box.position.y + 180), 140, 0.0, 60.0, bus, Vector2(MHMachine.BANK_VOLTS - MHMachine.CLOSE_WITHIN, MHMachine.BANK_VOLTS + MHMachine.CLOSE_WITHIN), Color(.3, .85, .45), [], MHMachine.BANK_VOLTS)
			_kit.draw_string(font, Vector2(box.position.x, box.position.y + 215), "BUS %.1f V  ·  BANK %d V" % [bus, roundi(MHMachine.BANK_VOLTS)], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 20, Color.WHITE)
			if _banged > 0.0: _kit.draw_rect(Rect2(Vector2.ZERO, vw), Color(1, .9, .7, _banged * .25))
			hint = "HOLD E  PRE-CHARGE THE BUS   ·   SPACE  CLOSE THE CONTACTOR WHEN THEY MEET   ·   ESC  STEP BACK"
		_:
			var on_pack := machine.clipped and machine.display_state() == "woken"
			if on_pack: hint = "ON THE JUMP PACK   ·   ESC  UNCLIP AND STEP BACK"
			elif machine.display_state() == "dark": hint = "THE JUMP PACK'S FLAT: IT CHARGES AT HOME, OR ANYWHERE WITH POWER   ·   ESC  STEP BACK"
			else: hint = ("W / S  CHOOSE   ·   E  DO IT   ·   " if not _menu.is_empty() else "") + "ESC  STEP BACK"
	_kit.draw_string(font, Vector2(0, vw.y - 14), hint, HORIZONTAL_ALIGNMENT_CENTER, vw.x, 18, Color(.85, .85, .8))

func _pack_leds(at: Vector2) -> void:
	for i in MHRepairKit.JUMP_CHARGES:
		var on := i < MHRepairKit.jump_charges
		_kit.draw_circle(at + Vector2(i * 26, 0), 8, Color(.3, .9, .5) if on else Color(.2, .22, .2))

## A swing needle over an arc: the good band green, other bands their colour,
## and a fixed mark (the bank's volts) if given.
func _gauge(centre: Vector2, radius: float, lo: float, hi: float, value: float, band: Vector2, band_colour: Color, extra: Array, mark := -1.0) -> void:
	var a := func(v: float) -> float: return PI + PI * clampf((v - lo) / (hi - lo), 0.0, 1.0)
	_kit.draw_arc(centre, radius, PI, TAU, 48, Color(.4, .4, .4), 3.0)
	_kit.draw_arc(centre, radius - 8, a.call(band.x), a.call(band.y), 16, band_colour, 12.0)
	for e in extra: _kit.draw_arc(centre, radius - 8, a.call(float(e[0])), a.call(float(e[1])), 16, e[2], 12.0)
	if mark >= 0.0:
		var m: float = a.call(mark)
		_kit.draw_line(centre + Vector2.from_angle(m) * (radius - 24), centre + Vector2.from_angle(m) * (radius + 6), WARN, 4.0)
	var na: float = a.call(value)
	_kit.draw_line(centre, centre + Vector2.from_angle(na) * (radius - 14), Color.WHITE, 4.0)
	_kit.draw_circle(centre, 8, Color(.8, .8, .8))

# ---------- keys ----------

func _input(event: InputEvent) -> void:
	if _leaving: return
	if event.is_action_pressed("ui_cancel"):
		if mode == "precharge" or mode == "fuse":
			mode = ""
		else: _leave()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo): return
	var key := (event as InputEventKey).keycode
	match mode:
		"clip":
			if key in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]:
				_lead_left = key in [KEY_A, KEY_LEFT]
				MHAudio.sfx("ui_hover", -10.0)
			elif key in [KEY_E, KEY_ENTER, KEY_KP_ENTER]: _clip()
			else: return
		"fuse":
			if key in [KEY_E, KEY_ENTER, KEY_KP_ENTER]:
				MHAudio.sfx("place", -6.0)
				_said = ""
				mode = "clip"
			else: return
		"boot":
			if key in [KEY_W, KEY_UP, KEY_S, KEY_DOWN]: pass   # held: read in _boot_tick
			else: return
		"precharge":
			if key == KEY_SPACE: _close_contactor()
			elif key == KEY_E: pass   # held: read in _precharge_tick
			else: return
		_:
			if key in [KEY_W, KEY_UP]:
				_choice = maxi(0, _choice - 1)
				MHAudio.sfx("ui_hover", -10.0)
			elif key in [KEY_S, KEY_DOWN]:
				_choice = mini(maxi(0, _menu.size() - 1), _choice + 1)
				MHAudio.sfx("ui_hover", -10.0)
			elif key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				if _choice < _menu.size() and not bool(_menu[_choice].get("off", false)):
					(_menu[_choice].run as Callable).call()
				else: MHAudio.sfx("invalid", -8.0)
			else: return
	_draw_screen()
	get_viewport().set_input_as_handled()

func close_now() -> void:
	_leave()

func _leave() -> void:
	if _leaving: return
	_leaving = true
	# The leads come off with you.
	if machine.clipped:
		machine.unclip()
		MHAudio.sfx_at("remove", piece, -6.0, 1.0)
	var back := create_tween()
	back.tween_property(_camera, "global_transform", _from, .4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	back.tween_callback(func() -> void:
		(world.player.get_node("Head/Camera3D") as Camera3D).make_current()
		_camera.queue_free()
		_panel.queue_free()
		closed.emit()
		queue_free())
