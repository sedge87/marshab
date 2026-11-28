extends Control

## Sitting at a Lab station (docs/lab-minigames.md §1): the camera moves in
## to the instrument and its screen shows the game (scripts/lab_*.gd), drawn
## in a SubViewport onto a panel at the station. Some stations run two in
## turn (the spectrometer bench: the spectrum, then the oven). R tries
## again, Enter keeps the best read and goes on, Esc steps back and keeps
## whatever reads you've got. Opened through mars_world's live view, so the
## player is frozen while you sit.

signal closed
signal kept(reads: Dictionary)

const PANEL_SIZE := Vector2(.8, .496)
const CAMERA_BACK := .7

var world: Node
var station: Node3D
var games: Array = []
var index := 0
var reads := {}
var _viewport: SubViewport
var _panel: MeshInstance3D
var _camera: Camera3D
var _from: Transform3D
var _leaving := false

func setup(target_world: Node, station_node: Node3D, instrument_games: Array) -> Control:
	world = target_world
	station = station_node
	games = instrument_games
	return self

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The games read the mouse's movement (lamp, sweep): keep it captured so it never stops at the screen's edge.
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1000, 620)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	# The panel at the station, facing where you stand.
	var player_camera: Camera3D = world.player.get_node("Head/Camera3D")
	_from = player_camera.global_transform
	var base := station.global_position
	var toward := Vector3(_from.origin.x - base.x, 0.0, _from.origin.z - base.z)
	toward = toward.normalized() if toward.length() > .01 else Vector3.BACK
	var centre := base + toward * .75 + Vector3.UP * 1.25
	_panel = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = PANEL_SIZE
	_panel.mesh = quad
	var screen := StandardMaterial3D.new()
	screen.resource_name = "lab_screen"
	screen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen.albedo_texture = _viewport.get_texture()
	_panel.material_override = screen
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
	_show(0)

func _show(i: int) -> void:
	index = i
	for child in _viewport.get_children(): _viewport.remove_child(child)
	_viewport.add_child(games[i])

func _input(event: InputEvent) -> void:
	if _leaving: return
	var game: Control = games[index]
	if event.is_action_pressed("ui_cancel"):
		_leave()
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and not game.running:
		game.start_try()
	elif event is InputEventKey and event.pressed and not event.echo and ((event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]) and not game.running:
		_keep()
	elif not game.handle(event):
		return
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _leaving or games.is_empty(): return
	var game: Control = games[index]
	game.step(delta)

func _keep() -> void:
	var game: Control = games[index]
	if float(game.best_q) >= 0.0: reads[str(game.kind)] = game.best
	if index + 1 < games.size():
		MHAudio.sfx("ui_click")
		_show(index + 1)
	else:
		_leave()

func _leave() -> void:
	if _leaving: return
	_leaving = true
	for game in games:
		if float(game.best_q) >= 0.0 and not reads.has(str(game.kind)): reads[str(game.kind)] = game.best
	kept.emit(reads)
	var back := create_tween()
	back.tween_property(_camera, "global_transform", _from, .4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	back.tween_callback(func() -> void:
		(world.player.get_node("Head/Camera3D") as Camera3D).make_current()
		_camera.queue_free()
		_panel.queue_free()
		for game in games:
			if is_instance_valid(game) and (game as Node).get_parent() == null: (game as Node).queue_free()
		closed.emit()
		queue_free())
