extends Control

## A close look at the Lab's display case (docs/archive/design-notes/lab-minigames.md §6): the
## camera moves to the case and then to each sample in turn; a card beside
## it says what it is, where it came from, its best reads and the discovery
## it proved. A/D (or the arrows) step through them, Esc steps back. Opened
## through mars_world's live view, so the player is frozen while you look.

signal closed

const DISPLAY := preload("res://scripts/sample_display.gd")

var world: Node
var case_node: Node3D        # the node holding the specimens (sample_display.gd)
var entries: Array = []
var index := 0
var _camera: Camera3D
var _from: Transform3D
var _ring: MeshInstance3D
var _card: PanelContainer
var _words: VBoxContainer
var _leaving := false

func setup(target_world: Node, display: Node3D) -> Control:
	world = target_world
	case_node = display
	return self

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport().get_visible_rect().size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	entries = DISPLAY.layout()
	var player_camera: Camera3D = world.player.get_node("Head/Camera3D")
	_from = player_camera.global_transform
	_camera = Camera3D.new()
	_camera.fov = 45.0
	world.add_child(_camera)
	_camera.global_transform = _from
	_camera.make_current()
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = .062
	torus.outer_radius = .07
	_ring.mesh = torus
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = MHStyle.CELL_LINE
	_ring.material_override = glow
	case_node.add_child(_ring)
	_build_card()
	_select(0)

func _front() -> Vector3:
	var f := case_node.global_transform.basis * Vector3(0, 0, -1)
	f.y = 0.0
	return f.normalized() if f.length() > .01 else Vector3.BACK

func _select(i: int) -> void:
	var target: Transform3D
	var front := _front()
	if entries.is_empty():
		var centre := case_node.global_position + Vector3.UP * 1.35
		target = Transform3D(Basis.looking_at(-front, Vector3.UP), centre + front * 1.4)
		_ring.visible = false
	else:
		index = posmod(i, entries.size())
		var entry: Dictionary = entries[index]
		var local := DISPLAY.slot_position(entry)
		var at := case_node.to_global(local + Vector3(0, .05, 0))
		_ring.visible = true
		_ring.position = local + Vector3(0, .002, 0)
		var eye := at + front * .55 + Vector3.UP * .1
		target = Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)
	create_tween().tween_property(_camera, "global_transform", target, .45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fill_card()

func _build_card() -> void:
	_card = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = MHStyle.SURFACE_HUD_STRONG
	style.border_color = MHStyle.BORDER_STRONG
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(18)
	_card.add_theme_stylebox_override("panel", style)
	_card.anchor_left = 1.0
	_card.anchor_right = 1.0
	_card.anchor_top = .5
	_card.anchor_bottom = .5
	_card.offset_left = -470
	_card.offset_right = -40
	_card.offset_top = -170
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_card)
	_words = VBoxContainer.new()
	_words.add_theme_constant_override("separation", 8)
	_card.add_child(_words)

func _line(text: String, size: int, colour: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 400
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	_words.add_child(label)

func _fill_card() -> void:
	for child in _words.get_children(): child.queue_free()
	if entries.is_empty():
		_line("The display case", 22, MHStyle.TEXT_PRIMARY)
		_line("Empty for now. Every sample you analyse in the Lab goes on a shelf here; the ones that prove a discovery go on the top shelf.", 15, MHStyle.TEXT_SECONDARY)
	else:
		var entry: Dictionary = entries[index]
		var record: Dictionary = entry.record
		_line("%d of %d" % [index + 1, entries.size()], 13, MHStyle.TEXT_MUTED)
		_line(DISPLAY.title(record), 22, MHStyle.TEXT_PRIMARY)
		_line(DISPLAY.taken(record), 14, MHStyle.TEXT_SECONDARY)
		var known := preload("res://scripts/know_bar.gd").make(MHSamples.knowledge_segments(record))
		known.custom_minimum_size.x = 400
		_words.add_child(known)
		_line(MHSamples.next_line(record), 14, MHStyle.accent)
		var proved := DISPLAY.discovery_line(str(entry.discovery))
		if not proved.is_empty(): _line(proved, 16, MHStyle.SAFETY_ORANGE)
		for line in DISPLAY.read_lines(record): _line(line, 15, MHStyle.TEXT_PRIMARY)
	_line("A / D: next sample   ·   Esc: step back", 13, MHStyle.TEXT_MUTED)

func _input(event: InputEvent) -> void:
	if _leaving: return
	if event.is_action_pressed("ui_cancel"):
		_leave()
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode in [KEY_D, KEY_RIGHT]:
		MHAudio.sfx("ui_click")
		_select(index + 1)
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode in [KEY_A, KEY_LEFT]:
		MHAudio.sfx("ui_click")
		_select(index - 1)
	else:
		return
	get_viewport().set_input_as_handled()

func _leave() -> void:
	if _leaving: return
	_leaving = true
	_card.visible = false
	var back := create_tween()
	back.tween_property(_camera, "global_transform", _from, .4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	back.tween_callback(func() -> void:
		(world.player.get_node("Head/Camera3D") as Camera3D).make_current()
		_camera.queue_free()
		_ring.queue_free()
		closed.emit()
		queue_free())
