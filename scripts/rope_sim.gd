extends MeshInstance3D

## One rigged rope as a real rope (docs/archive/design-notes/pit-prototype.md §13): short links on
## Mars gravity, hanging from its anchor, draped over the lip and lying on the
## rock (scripts/pit_walls.gd ground(), the pit's model included), never through
## it. Whatever the drop doesn't need lies coiled at the foot. It sways a little,
## moves aside when you brush it, and goes taut over the lip under a load (you on
## it, or GAR-Y winching). It never fails: no hazards (the user, 30 Nov).
## It sleeps when nothing is near or moving. Site metres.

const PIT_WALLS := preload("res://scripts/pit_walls.gd")
const SHADER := preload("res://shaders/rope_braid.gdshader")
const LINK := .25             # m between points
const RADIUS := .007          # a stout 14 mm static rope
const CLEAR := RADIUS + .03   # how far off the rock it rests
const WALL_OFF := .3          # and off a wall: the modelled face stands in front of the ground samples
const SLACK := .985           # laid 1.5% short of its length: it settles into hollows
const EXTRA := 1.5            # m past the foot before the coil
const GRAVITY := 3.71
const ITERATIONS := 10
const DAMP := .6              # velocity kept per second, as exp(-DAMP)
const SIDES := 8
const AWAKE_M := 22.0         # within this of you it moves (and sways)
const WIND := .06

var world: Node                # mars_world, for where you are
var length := 0.0             # m simulated, anchor to the coil
var _pos := PackedVector3Array()
var _prev := PackedVector3Array()
var _inward := Vector3.FORWARD
var _floor_at := PackedVector2Array()   # where each point's floor was last read
var _floor_y := PackedFloat32Array()     # and what it was: the rock is costly to read
var _load := -1               # a point held by a load, or -1
var _load_at := Vector3.ZERO
var _quiet := 0.0             # seconds it's been still
var _awake := true
var _t := 0.0
var _foot := Vector3.ZERO
var _heap := MeshInstance3D.new()
var _material: ShaderMaterial

## Lay the rope along the taut line (rope_routes.gd path_of), its top at `top`.
func setup(guide: PackedVector3Array, top: Vector3, inward: Vector3, rope_m: float, colour: Color) -> void:
	_inward = Vector3(inward.x, 0, inward.z).normalized()
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("base", colour)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# The taut line, then on along the floor past the foot.
	var line := PackedVector3Array([top])
	for i in range(1, guide.size()): line.append(guide[i])
	var end := guide[guide.size() - 1] + _inward * EXTRA
	end.y = PIT_WALLS.ground(end.x, end.z) + CLEAR
	line.append(end)
	var run := 0.0
	for i in line.size() - 1: run += line[i].distance_to(line[i + 1])
	var count := maxi(3, ceili(run / (LINK * SLACK)) + 1)
	length = (count - 1) * LINK
	for k in count:
		var p := _along(line, minf(k * LINK * SLACK, run))
		_pos.append(p)
		_prev.append(p)
		_floor_at.append(Vector2(INF, INF))
		_floor_y.append(0.0)
	# Settle before anyone sees it.
	for i in 150: _step(1.0 / 30.0, false)
	_foot = _pos[_pos.size() - 1]
	_rebuild()
	_build_heap(maxf(0.0, rope_m - length))

static func _along(line: PackedVector3Array, s: float) -> Vector3:
	var left := s
	for i in line.size() - 1:
		var piece := line[i].distance_to(line[i + 1])
		if left <= piece or i == line.size() - 2: return line[i].lerp(line[i + 1], clampf(left / maxf(piece, .001), 0.0, 1.0))
		left -= piece
	return line[line.size() - 1]

func point_count() -> int:
	return _pos.size()

func point(i: int) -> Vector3:
	return _pos[clampi(i, 0, _pos.size() - 1)]

## Hold the rope at `s` metres from the anchor at `at` (a harness, GAR-Y's winch).
func set_load(s: float, at: Vector3) -> void:
	_load = clampi(roundi(s / LINK), 1, _pos.size() - 2)
	_load_at = at
	_wake()

func clear_load() -> void:
	if _load >= 0: _wake()
	_load = -1

## The point nearest `at`, as metres from the anchor.
func nearest_s(at: Vector3) -> float:
	var best := 0
	var best_d := INF
	for i in _pos.size():
		var d := _pos[i].distance_squared_to(at)
		if d < best_d:
			best_d = d
			best = i
	return best * LINK

func _wake() -> void:
	_awake = true
	_quiet = 0.0

func _physics_process(delta: float) -> void:
	var player := _player()
	var near := player != null and player.global_position.distance_to(_pos[_pos.size() >> 1]) < AWAKE_M + length * .5
	if near or _load >= 0: _wake()
	if not _awake: return
	_t += delta
	var moved := _step(delta, true, player)
	_rebuild()
	_quiet = _quiet + delta if moved < .002 and _load < 0 else 0.0
	if _quiet > 1.5 and not near: _awake = false

func _player() -> Node3D:
	return world.get("player") as Node3D if world != null else null

## One step of the links: verlet, then the lengths, the pins and the rock.
## The most any point moved (m).
func _step(delta: float, live: bool, player: Node3D = null) -> float:
	var n := _pos.size()
	var keep := exp(-DAMP * delta)
	var fall := Vector3.DOWN * GRAVITY * delta * delta
	var body := player.global_position if player != null and not bool(player.get_meta("on_rope", false)) else Vector3.INF
	var most := 0.0
	for i in range(1, n - 1):
		var p := _pos[i]
		var v := (p - _prev[i]) * keep
		_prev[i] = p
		var push := fall
		if live:
			push += Vector3(sin(_t * .7 + i * .11), 0, cos(_t * .53 + i * .07)) * WIND * delta * delta
		_pos[i] = p + v + push
	for it in ITERATIONS:
		for i in n - 1:
			var a := _pos[i]
			var b := _pos[i + 1]
			var d := b - a
			var len := d.length()
			if len < .0001: continue
			var fix := d * ((len - LINK) / len) * .5
			var pin_a := i == 0 or i == _load
			var pin_b := i + 1 == n - 1 or i + 1 == _load
			if pin_a and pin_b: continue
			if pin_a: _pos[i + 1] = b - fix * 2.0
			elif pin_b: _pos[i] = a + fix * 2.0
			else:
				_pos[i] = a + fix
				_pos[i + 1] = b - fix
		if _load >= 0: _pos[_load] = _load_at
		if it % 3 == 2 or it == ITERATIONS - 1:
			for i in range(1, n - 1): _collide(i, body)
	for i in range(1, n - 1): most = maxf(most, _pos[i].distance_to(_prev[i]))
	return most

## Out of the rock (straight up, or out from the wall into the pit, whichever
## is less), with friction where it lies; and aside from your legs.
func _collide(i: int, body: Vector3) -> void:
	var p := _pos[i]
	if body != Vector3.INF:
		var flat := Vector2(p.x - body.x, p.z - body.z)
		if p.y > body.y - 1.1 and p.y < body.y + .8 and flat.length() < .35:
			var out := flat.normalized() * .35 if flat.length() > .001 else Vector2(.35, 0)
			p.x = body.x + out.x
			p.z = body.z + out.y
	var here := Vector2(p.x, p.z)
	if here.distance_squared_to(_floor_at[i]) > .0004:   # 2 cm (5 cm let a link dip on a steep face)
		_floor_at[i] = here
		_floor_y[i] = _floor(p)
	var floor_y := _floor_y[i]
	if p.y < floor_y:
		var up := floor_y - p.y
		var best := p + Vector3.UP * up
		var s := .1
		while s < minf(up, 1.2):
			var q := p + _inward * s
			if _floor(q) <= p.y:
				best = q
				break
			s += .1
		p = best
		# Friction: it lies where it touched.
		var prev := _prev[i]
		_prev[i] = Vector3(lerpf(prev.x, p.x, .6), prev.y, lerpf(prev.z, p.z, .6))
	_pos[i] = p

## The lowest it can lie here: on the ground, and a hand's width off any wall.
static func _floor(p: Vector3) -> float:
	var h := PIT_WALLS.ground(p.x, p.z)
	for side in [Vector2(WALL_OFF, 0), Vector2(-WALL_OFF, 0), Vector2(0, WALL_OFF), Vector2(0, -WALL_OFF)]:
		h = maxf(h, PIT_WALLS.ground(p.x + side.x, p.z + side.y) - .15)
	return h + CLEAR

# ---------- the look ----------

func _rebuild() -> void:
	mesh = _tube(_pos, mesh as ArrayMesh)

## A round tube along points, its UVs metres along by once round.
static func _tube(points: PackedVector3Array, into: ArrayMesh = null) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var n := points.size()
	var side := Vector3.ZERO
	var s := 0.0
	for i in n:
		var along := (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		if along == Vector3.ZERO: along = Vector3.DOWN
		if side == Vector3.ZERO or absf(side.dot(along)) > .9:
			side = along.cross(Vector3.UP if absf(along.y) < .9 else Vector3.RIGHT).normalized()
		side = (side - along * side.dot(along)).normalized()   # carried along, so it doesn't twist
		var up := along.cross(side)
		if i > 0: s += points[i].distance_to(points[i - 1])
		for k in SIDES + 1:
			var t := TAU * k / SIDES
			var normal := side * cos(t) + up * sin(t)
			verts.append(points[i] + normal * RADIUS)
			normals.append(normal)
			uvs.append(Vector2(s, float(k) / SIDES))
	for i in n - 1:
		for k in SIDES:
			var a := i * (SIDES + 1) + k
			var b := a + SIDES + 1
			index.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var out := into if into != null else ArrayMesh.new()
	out.clear_surfaces()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

## The rope the drop didn't need, in a loose heap at the foot.
func _build_heap(metres: float) -> void:
	if metres < .5: return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_foot.snapped(Vector3.ONE * .1))
	var points := PackedVector3Array([_foot])
	var centre := _foot + _inward * .3
	var ground := PIT_WALLS.ground(centre.x, centre.z)
	var made := 0.0
	var angle := atan2(_foot.z - centre.z, _foot.x - centre.x)
	var rise := 0.0
	var wobble := Vector2.ZERO
	var loop := 0
	while made < metres:
		var r := .26 + .02 * sin(angle * 2.3 + loop) + rng.randf_range(-.006, .006)
		angle += .3
		if angle >= TAU * (loop + 1) + atan2(_foot.z - centre.z, _foot.x - centre.x):
			loop += 1
			wobble = Vector2(rng.randf_range(-.06, .06), rng.randf_range(-.06, .06))
		rise = minf(loop, 6) * RADIUS * 1.6 + (loop / 7) * RADIUS * 2.0
		var q := centre + Vector3(cos(angle) * r + wobble.x, 0, sin(angle) * r + wobble.y)
		q.y = maxf(ground, PIT_WALLS.ground(q.x, q.z)) + RADIUS + rise
		made += q.distance_to(points[points.size() - 1])
		points.append(q)
	_heap.mesh = _tube(points)
	_heap.material_override = _material
	_heap.name = "Coil"
	add_child(_heap)
	_heap.top_level = true
	_heap.global_transform = Transform3D.IDENTITY
