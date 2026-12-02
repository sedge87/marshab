extends Node3D

## Footprints and wheel tracks in the dust (1 Dec, the user: "i really like
## that we can leave footprints"). Your boots leave a trail wherever you walk
## on open ground (further apart when you lope), and GAR-Y's wheels leave two
## treads. Mars takes them back: the wind softens them over several sols, a
## dust storm much faster, and a dust devil wipes its path clean (scripts/
## site_weather.gd). Useful too: follow your own trail home, or see where
## GAR-Y has been. The first step's print is its own decal (scripts/first_step.gd).
##
## Each kind is one MultiMesh of flat prints laid on the ground's slope, in a
## ring buffer: the oldest go when it's full.

const FIRST_STEP := preload("res://scripts/first_step.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const MAX := {"boot": 3000, "wheel": 2400}
const SIZE := {"boot": Vector2(.15, .32), "wheel": Vector2(.13, .5)}
const LIFE_HOURS := {"boot": 24.0 * 8.0, "wheel": 24.0 * 10.0}   # calm weather
const STORM_RATE := 25.0          # a full storm ages them this much faster
const COLOUR := Color(.40, .23, .14, .78)
const WALK_STRIDE := .72          # metres between prints, walking
const LOPE_STRIDE := 1.55         # ... loping
const FOOT_SIDE := .11            # each foot's offset from your line
const WHEEL_STEP := .5            # metres between GAR-Y's tread marks
const WHEEL_SIDE := .4            # his wheels' half-span
const ON_GROUND := .45            # feet this near the open ground (not a roof, a rock, a cave)
const SAVE_MAX := 1500            # newest prints of each kind kept in a save

var world: Node
var _mm: Dictionary = {}          # kind -> MultiMesh
var _pos: Dictionary = {}         # kind -> PackedVector3Array (x, y, z)
var _yaw: Dictionary = {}         # kind -> PackedFloat32Array
var _age: Dictionary = {}         # kind -> PackedFloat32Array (hours, weather-scaled)
var _head: Dictionary = {}        # kind -> next slot
var _count: Dictionary = {}       # kind -> slots in use
var _last_you := Vector3.INF
var _left := true
var _last_gary := Vector3.INF
var _last_hour := -1.0
var _fade_check := 0.0

func setup(target_world: Node, saved: Dictionary) -> void:
	world = target_world
	name = "Footprints"
	add_to_group("footprints")
	for kind in MAX:
		_build(kind)
	for kind in MAX:
		var flat: Array = saved.get(kind, [])
		for i in range(0, flat.size() - 4, 5):
			_add(kind, Vector3(float(flat[i]), float(flat[i + 1]), float(flat[i + 2])), float(flat[i + 3]), float(flat[i + 4]))
	_refade()
	_hook_player.call_deferred()

func export_state() -> Dictionary:
	var out := {}
	for kind in MAX:
		var flat: Array = []
		var n: int = _count[kind]
		var start := maxi(0, n - SAVE_MAX)
		for k in range(start, n):
			var i := _slot(kind, k)
			var p: Vector3 = _pos[kind][i]
			flat.append_array([snappedf(p.x, .01), snappedf(p.y, .01), snappedf(p.z, .01), snappedf(_yaw[kind][i], .01), snappedf(_age[kind][i], .1)])
		out[kind] = flat
	return out

## The k-th oldest slot in use.
func _slot(kind: String, k: int) -> int:
	var n: int = _count[kind]
	var size: int = MAX[kind]
	return (int(_head[kind]) - n + k + size) % size

func count(kind := "boot") -> int:
	return int(_count[kind])

func _build(kind: String) -> void:
	var size: Vector2 = SIZE[kind]
	var plane := PlaneMesh.new()
	plane.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = FIRST_STEP._print_texture() if kind == "boot" else _tread_texture()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	plane.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = plane
	mm.instance_count = int(MAX[kind])
	mm.visible_instance_count = 0
	var holder := MultiMeshInstance3D.new()
	holder.name = "Prints_" + kind
	holder.multimesh = mm
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(holder)
	_mm[kind] = mm
	_pos[kind] = PackedVector3Array()
	_pos[kind].resize(int(MAX[kind]))
	_yaw[kind] = PackedFloat32Array()
	_yaw[kind].resize(int(MAX[kind]))
	_age[kind] = PackedFloat32Array()
	_age[kind].resize(int(MAX[kind]))
	_head[kind] = 0
	_count[kind] = 0

## A tyre's tread: blocks across a strip.
static func _tread_texture() -> ImageTexture:
	var w := 24
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		for x in w:
			var edge := minf(x, w - 1 - x)
			if edge < 1: continue
			var block := 1.0 if (int(y / 4.0) % 2 == 0) else .35
			img.set_pixel(x, y, Color(1, 1, 1, block * (.6 if edge < 3 else 1.0)))
	return ImageTexture.create_from_image(img)

## One print at `at` (on the ground), facing `yaw`, `age` hours old.
func _add(kind: String, at: Vector3, yaw: float, age := 0.0) -> void:
	var i: int = _head[kind]
	_pos[kind][i] = at
	_yaw[kind][i] = yaw
	_age[kind][i] = age
	var mm: MultiMesh = _mm[kind]
	mm.set_instance_transform(i, _lay(at, yaw))
	mm.set_instance_color(i, _colour(kind, age))
	_head[kind] = (i + 1) % int(MAX[kind])
	_count[kind] = mini(int(_count[kind]) + 1, int(MAX[kind]))
	mm.visible_instance_count = int(MAX[kind]) if int(_count[kind]) >= int(MAX[kind]) else int(_head[kind])

## Flat on the ground's slope, a hair above it.
static func _lay(at: Vector3, yaw: float) -> Transform3D:
	var e := .3
	var dx := MHSiteTerrain.height(at.x + e, at.z) - MHSiteTerrain.height(at.x - e, at.z)
	var dz := MHSiteTerrain.height(at.x, at.z + e) - MHSiteTerrain.height(at.x, at.z - e)
	var normal := Vector3(-dx, 2.0 * e, -dz).normalized()
	var tilt := Basis(Quaternion(Vector3.UP, normal)) if normal.dot(Vector3.UP) < .9999 else Basis.IDENTITY
	return Transform3D(tilt * Basis(Vector3.UP, yaw), at + normal * .018)

func _colour(kind: String, age: float) -> Color:
	var left := clampf(1.0 - age / float(LIFE_HOURS[kind]), 0.0, 1.0)
	var c := COLOUR
	c.a *= left * left * (3.0 - 2.0 * left)   # holds crisp a while, then goes
	return c

# ---------- laying them ----------

func _process(delta: float) -> void:
	_step_you()
	_step_gary()
	# Mars takes them back: in game hours, faster in a storm.
	var hour := MHGame.sol_hour
	if _last_hour >= 0.0:
		var hours := fposmod(hour - _last_hour, 24.0)
		if hours < 6.0: _weather(hours)
	_last_hour = hour
	_fade_check -= delta
	if _fade_check <= 0.0:
		_fade_check = 2.0
		_refade()

var _pending_hours := 0.0
func _weather(hours: float) -> void:
	var storm := 0.0
	var weather: Node = world.get("weather")
	if weather != null: storm = clampf(float(weather.get("_level")), 0.0, 1.0)
	_pending_hours += hours * (1.0 + STORM_RATE * storm)

## Apply the weathering and recolour (every couple of seconds).
func _refade() -> void:
	var add := _pending_hours
	_pending_hours = 0.0
	for kind in MAX:
		var mm: MultiMesh = _mm[kind]
		for k in int(_count[kind]):
			var i := _slot(kind, k)
			_age[kind][i] = _age[kind][i] + add
			mm.set_instance_color(i, _colour(kind, _age[kind][i]))

## Your boots, outside on open ground.
func _step_you() -> void:
	var player := world.get("player") as CharacterBody3D
	if player == null: return
	var you := player.global_position
	if not _can_print(player, you):
		_last_you = Vector3.INF
		return
	var above := you.y - MHSiteTerrain.height(you.x, you.z)
	# Mid-bound (a lope, a jump): no print, but keep the last one so the
	# landing is printed (2 Dec: a lope's every landing reset the count, so
	# loping left no prints at all).
	if not player.is_on_floor() and above > .12 and above < 3.0: return   # mid-bound: the landing prints (_landed)
	if absf(above) > ON_GROUND:   # on a roof, a rock, a deck: not the dust
		_last_you = Vector3.INF
		return
	# Prints point the way you face, left and right of your own line
	# (2 Dec: they pointed the way you moved, so backing up looked wrong).
	var facing := player.global_rotation.y
	var forward := Vector3(-sin(facing), 0, -cos(facing))
	var right := Vector3(-forward.z, 0, forward.x)
	if is_inf(_last_you.x):
		_last_you = you
		return
	var move := Vector3(you.x - _last_you.x, 0, you.z - _last_you.z)
	var stride := LOPE_STRIDE if bool(player.get("loping")) else WALK_STRIDE
	if move.length() < stride: return
	if move.length() > stride * 4.0:   # a jump in position (a load, a put-back): start afresh
		_last_you = you
		return
	var at := you + right * (-FOOT_SIDE if _left else FOOT_SIDE)
	_left = not _left
	at.y = MHSiteTerrain.height(at.x, at.z)
	_add("boot", at, facing)
	_last_you = you

func _hook_player() -> void:
	var player: Node = world.get("player")
	if player != null and player.has_signal("landed") and not player.landed.is_connected(_landed): player.landed.connect(_landed)

## A lope's landing (the player's `landed`): both boots, one a little ahead.
func _landed() -> void:
	var player := world.get("player") as CharacterBody3D
	if player == null: return
	var you := player.global_position
	if not _can_print(player, you) or absf(you.y - MHSiteTerrain.height(you.x, you.z)) > ON_GROUND:
		_last_you = Vector3.INF
		return
	var facing := player.global_rotation.y
	var forward := Vector3(-sin(facing), 0, -cos(facing))
	var right := Vector3(-forward.z, 0, forward.x)
	for foot in [-1.0, 1.0]:
		var at: Vector3 = you + right * FOOT_SIDE * 1.4 * foot + forward * (.09 if foot > 0.0 else -.09)
		at.y = MHSiteTerrain.height(at.x, at.z)
		_add("boot", at, facing)
	_last_you = you

func _can_print(player: CharacterBody3D, you: Vector3) -> bool:
	for meta in ["driving", "riding", "on_rope", "strapped"]:
		if bool(player.get_meta(meta, false)): return false
	var builder: Node = world.get("builder")
	if builder != null and builder.is_inside(you): return false
	var lander: Node = world.get("lander")
	if lander != null and lander.has_method("cabin_contains") and bool(lander.cabin_contains(you)): return false
	return true

## GAR-Y's two treads.
func _step_gary() -> void:
	var g := world.get("scout_rover") as Node3D
	if g == null or not is_instance_valid(g):
		_last_gary = Vector3.INF
		return
	var at := g.global_position
	var grounded := not (g is CharacterBody3D) or (g as CharacterBody3D).is_on_floor()
	var builder: Node = world.get("builder")
	if not grounded or absf(at.y - MHSiteTerrain.height(at.x, at.z)) > ON_GROUND or (builder != null and builder.is_inside(at)):
		_last_gary = Vector3.INF
		return
	if is_inf(_last_gary.x):
		_last_gary = at
		return
	var move := Vector3(at.x - _last_gary.x, 0, at.z - _last_gary.z)
	if move.length() < WHEEL_STEP: return
	if move.length() > 6.0:
		_last_gary = at
		return
	var dir := move.normalized()
	var across := Vector3(-dir.z, 0, dir.x) * WHEEL_SIDE
	var mid := (at + _last_gary) * .5
	for s in [1.0, -1.0]:
		var p: Vector3 = mid + across * s
		p.y = MHSiteTerrain.height(p.x, p.z)
		_add("wheel", p, atan2(-dir.x, -dir.z))
	_last_gary = at

# ---------- the wind's work ----------

## A dust devil passed from a to b (world x, z): its path is swept clean.
func wipe(a: Vector2, b: Vector2, width := 6.0) -> void:
	var ab := b - a
	for kind in MAX:
		var mm: MultiMesh = _mm[kind]
		for k in int(_count[kind]):
			var i := _slot(kind, k)
			var p: Vector3 = _pos[kind][i]
			var q := Vector2(p.x, p.z)
			var t := 0.0 if ab.length_squared() < .001 else clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if q.distance_to(a + ab * t) < width:
				_age[kind][i] = float(LIFE_HOURS[kind])
				mm.set_instance_color(i, _colour(kind, _age[kind][i]))
