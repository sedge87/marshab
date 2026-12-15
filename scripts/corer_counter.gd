extends Node

## The corer's neutron counter (docs/archive/design-notes/silent-outposts.md §16, phase 3): a
## small detector in the MC-01's probe, from the crew field kit on the last
## drop's pallet. Hold the corer out (key 1) and it counts neutrons coming up
## out of the ground: cosmic rays knock them loose, and hydrogen (buried ice)
## soaks them up, so over ice the count FALLS. That's the real technique of
## DAN on Curiosity. The rate shows on the corer's own little screen, held
## low, as a number and a strip chart as you walk, and you hear it: a steady
## crackle that thins out over ice. Stop at the bottom of a dip and core
## there to prove it: a dip lets you core without GAR-Y's survey
## (scripts/hand_corer.gd). Saved under "corer_counter".

const FIELD_KIT := preload("res://scripts/field_kit.gd")
const BACKGROUND := 420.0        # counts a second over dry ground
const ICE_DROP := 200.0          # how far shallow, clean ice pulls it down
const SENSE_DEPTH := 9.0         # m: ice this deep barely shows
const FULL_RICHNESS := .25       # ice this rich (and shallow) gives the full drop
const WINDOW := .25              # s per count
const HISTORY := 240             # windows on the strip chart (a minute)
const DIP := .9                  # of the background: below this is a dip
const DIP_REACH := 5.0           # m: a core this near a dip is allowed
const LCD := Vector2i(400, 240)

var world: Node
var fitted := false
var lows: Array = []             # [x, z] where it dipped (region of site metres)
var history := PackedFloat32Array()
var rate := BACKGROUND
var lowest := INF
var _window := 0.0
var _counts: Array = []          # the last few windows' counts
var _rng := RandomNumberGenerator.new()
var _view: SubViewport
var _screen: MeshInstance3D
var _lcd: Control
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _click := 0                  # samples left of the current click
var _thought := false

func setup(target_world: Node, saved: Dictionary) -> Node:
	world = target_world
	name = "CorerCounter"
	add_to_group("corer_counter")
	# The outposts opening: it comes in the field kit on the last drop.
	# Other games: it's in the corer from the start.
	fitted = bool(saved.get("fitted", world.get("outposts") == null and int(world.get("opening_version")) != 5))
	lows = (saved.get("lows", []) as Array).duplicate(true)
	return self

func export_state() -> Dictionary:
	return {"fitted": fitted, "lows": lows.duplicate(true)}

func fit() -> void:
	if fitted: return
	fitted = true
	MHNotices.post("valid", "Neutron counter", "Clipped into the corer's probe. Hold the corer out (1) and watch its little screen: the count falls over buried ice.", "log")
	var notes: Node = world.get("notes")
	if notes != null: notes.think("neutron_counter")

func _ready() -> void:
	history.resize(HISTORY)
	history.fill(BACKGROUND)
	_counts = [BACKGROUND * WINDOW, BACKGROUND * WINDOW, BACKGROUND * WINDOW, BACKGROUND * WINDOW]

## Out and counting: fitted, the corer in your hand and not planted, outside.
func on() -> bool:
	if not fitted or world.get("player") == null: return false
	var kit: Node = world.get("field_kit")
	if kit == null or str(kit.held) != "corer": return false
	var corer: Node = world.get("hand_corer")
	if corer != null and not str(corer.stage).is_empty(): return false
	var player: Node3D = world.player
	if bool(player.get_meta("driving", false)) or bool(player.get_meta("riding", false)): return false
	if world.builder.is_inside(player.global_position): return false
	if world.lander != null and world.lander.cabin_contains(player.global_position): return false
	return true

## The probe's point on the ground, just ahead of your feet.
func probe() -> Vector2:
	var player: Node3D = world.player
	var at := player.global_position - player.global_transform.basis.z * .6
	return Vector2(at.x, at.z)

## The rate the ground here really gives (no counting noise).
func true_rate(point: Vector2) -> float:
	var richness := float(world.builder._ice_richness_at_point(point)) if world.get("builder") != null else 0.0
	var core := MHChapterOne.core_at(point, richness)
	if bool(core.dry): return BACKGROUND
	# Any ice worth coring shows clearly above the counting noise (about
	# ±20 n/s over a second); richer, shallower ice pulls it further down.
	var strength := clampf(richness / FULL_RICHNESS, 0.0, 1.0) * clampf(1.0 - float(core.depth_m) / SENSE_DEPTH, 0.0, 1.0)
	return BACKGROUND - ICE_DROP * strength

## Whether a core at `point` stands on a dip you've found.
func allows_core(point: Vector2) -> bool:
	for low in lows:
		if Vector2(float(low[0]), float(low[1])).distance_to(point) < DIP_REACH: return true
	return false

func _process(delta: float) -> void:
	var counting := on()
	_show(counting)
	if not counting: return
	_window += delta
	while _window >= WINDOW:
		_window -= WINDOW
		var point := probe()
		var expect := true_rate(point) * WINDOW
		var got := maxf(0.0, roundf(expect + _rng.randfn(0.0, sqrt(expect))))   # Poisson, near enough
		_counts.push_back(got)
		while _counts.size() > 4: _counts.pop_front()
		var sum := 0.0
		for n in _counts: sum += float(n)
		rate = sum / (_counts.size() * WINDOW)
		history.remove_at(0)
		history.append(rate)
		lowest = INF
		for v in history: lowest = minf(lowest, v)
		if rate < BACKGROUND * DIP and true_rate(point) < BACKGROUND * (DIP + .04): _note_low(point)
	if not _thought:
		_thought = true
		var notes: Node = world.get("notes")
		if notes != null: notes.think("neutron_counter")
	_feed_audio()
	if _lcd != null: _lcd.queue_redraw()

func _note_low(point: Vector2) -> void:
	for low in lows:
		if Vector2(float(low[0]), float(low[1])).distance_to(point) < 2.0: return
	lows.append([snappedf(point.x, .1), snappedf(point.y, .1)])
	while lows.size() > 300: lows.pop_front()
	if lows.size() == 1:
		var notes: Node = world.get("notes")
		if notes != null: notes.think("neutron_dip")

# ---------- the little screen ----------

func _show(counting: bool) -> void:
	if counting and _screen == null: _build()
	if _screen != null: _screen.visible = counting
	if _view != null: _view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if counting else SubViewport.UPDATE_DISABLED
	if _player != null and _player.playing != counting:
		if counting: _player.play(); _playback = _player.get_stream_playback()
		else: _player.stop()

func _build() -> void:
	var camera := world.player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null: return
	_view = SubViewport.new()
	_view.size = LCD
	_view.transparent_bg = false
	add_child(_view)
	_lcd = Control.new()
	_lcd.size = Vector2(LCD)
	_lcd.draw.connect(_draw_lcd)
	_view.add_child(_lcd)
	_screen = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(.13, .078)
	_screen.mesh = quad
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = _view.get_texture()
	material.albedo_color = Color(.72, .72, .72)   # an LCD, not a lamp: keep it from glaring
	_screen.material_override = material
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_screen.layers = 1 << 19   # the slate's layer: out of photos, out of the lamp
	# Low on the right, beside the corer's grip, tipped up at your eyes.
	_screen.position = Vector3(.24, -.17, -.44)
	_screen.rotation_degrees = Vector3(28, -14, 0)
	camera.add_child(_screen)
	# The case round it.
	var case := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(.15, .098, .02)
	case.mesh = box
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#4a4640")
	dark.roughness = .7
	case.material_override = dark
	case.position = Vector3(0, 0, -.011)
	case.layers = 1 << 19
	_screen.add_child(case)
	# The crackle.
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = .2
	_player.stream = gen
	_player.volume_db = -20.0
	_player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(_player)

func _draw_lcd() -> void:
	var ink := Color("#0e1408")
	var faint := Color(.1, .14, .08, .45)
	_lcd.draw_rect(Rect2(Vector2.ZERO, Vector2(LCD)), Color("#98a386"))
	var font := ThemeDB.fallback_font
	_lcd.draw_string(font, Vector2(14, 74), "%3d" % roundi(rate), HORIZONTAL_ALIGNMENT_LEFT, -1, 76, ink)
	_lcd.draw_string(font, Vector2(160, 72), "n/s", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
	if _click > 0: _lcd.draw_rect(Rect2(LCD.x - 40, 26, 22, 22), ink)
	_lcd.draw_string(font, Vector2(LCD.x - 104, 46), "TICK", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
	var l := 16.0
	var r := LCD.x - 16.0
	var t := 100.0
	var b := LCD.y - 20.0
	_lcd.draw_line(Vector2(l, b), Vector2(r, b), faint, 3.0)
	var bg_y := b - (b - t) * (BACKGROUND - 180.0) / 300.0
	for x in range(int(l), int(r), 12): _lcd.draw_line(Vector2(x, bg_y), Vector2(x + 5, bg_y), faint, 2.0)
	var pts := PackedVector2Array()
	for i in history.size():
		pts.append(Vector2(l + (r - l) * i / float(history.size() - 1), b - (b - t) * clampf((history[i] - 180.0) / 300.0, 0.0, 1.0)))
	_lcd.draw_polyline(pts, ink, 7.0)
	if lowest < BACKGROUND * DIP:
		_lcd.draw_string(font, Vector2(r - 110, t + 4), "LOW %d" % roundi(lowest), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)

## A Geiger-like crackle: short clicks at a share of the count rate.
func _feed_audio() -> void:
	if _playback == null: return
	var frames := _playback.get_frames_available()
	var per_sample := rate / 12.0 / 22050.0
	for i in frames:
		var v := 0.0
		if _click > 0:
			_click -= 1
			v = (_rng.randf() * 2.0 - 1.0) * (float(_click) / 40.0)
		elif _rng.randf() < per_sample:
			_click = 40
		_playback.push_frame(Vector2(v, v))
