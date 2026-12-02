extends Node

## Cutting an ice block by hand (28 Nov playtest: holding E was boring).
## Tap E on ice with the hammer in hand: a block's outline goes on the wall
## and a chisel sets against it. Aim at each of its four sides and strike
## (E): a ring closes on the crosshair, and striking while it's in the band
## cuts clean; off the beat, a crack runs out from that side. All four cut,
## hold E to prise the block free: it comes out to you and into the case.
## Clean all round: an intact block. Two or more cracks: a cracked one (the
## Lab reads less from it). Walk off and you leave it.
## Driven by scripts/sample_tools.gd, which takes the sample at the end.

const MHPalette := preload("res://scripts/mh_palette.gd")
const SIZE := Vector2(.26, .16)     # the block on the wall, m
const BEAT := 1.1                   # s: one closing of the ring
const SWEET := Vector2(.72, .94)    # the part of the beat that cuts clean
const PRY_SECONDS := 1.0
const LEAVE_M := 2.8
const SIDES := ["top", "right", "bottom", "left"]

signal finished(rock: Dictionary, intact: bool)

var world: Node
var active := false
var _rock: Dictionary = {}
var _centre := Vector3.ZERO
var _normal := Vector3.FORWARD
var _right := Vector3.RIGHT
var _up := Vector3.UP
var _cut := {}                       # side -> "clean" or "cracked"
var _aimed := ""
var _beat := 0.0
var _pry := 0.0
var _was_down := false
var _root: Node3D
var _lines := {}                     # side -> MeshInstance3D
var _chisel: Node3D
var _ring: Control
var _block: MeshInstance3D

func setup(target_world: Node) -> Node:
	world = target_world
	name = "IceCut"
	add_to_group("ice_cut")
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	_ring = Control.new()
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.visible = false
	_ring.draw.connect(_draw_ring)
	layer.add_child(_ring)
	return self

## Starts a cut on the ice you're looking at. False if there's no wall face here.
func begin(rock: Dictionary) -> bool:
	var camera := _camera()
	if camera == null or active: return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_transform.basis.z * 3.2)
	query.exclude = [world.player.get_rid()]
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return false
	_rock = rock
	_centre = hit.position
	# The face toward you: the ground's normal, leaned toward the camera so a
	# steep wall reads as a wall.
	var toward := (camera.global_position - _centre)
	toward.y *= .3
	_normal = ((hit.normal as Vector3) * .4 + toward.normalized() * .6).normalized()
	_right = Vector3.UP.cross(_normal).normalized()
	if _right.length() < .1: _right = Vector3.RIGHT
	_up = _normal.cross(_right).normalized()
	_cut.clear()
	_pry = 0.0
	_beat = 0.0
	active = true
	_build()
	_ring.visible = true
	MHAudio.sfx_at("suit_clamp", world.player, -8.0, 1.4)
	_note("Cut a block", "Aim at each side of the outline and strike (left mouse) as the ring closes on the band. Then hold the left mouse to prise it out.")
	return true

func abandon() -> void:
	if not active: return
	active = false
	_ring.visible = false
	if _root != null: _root.queue_free()
	_root = null

func _process(delta: float) -> void:
	if not active: return
	var player: Node3D = world.player
	if player == null or player.global_position.distance_to(_centre) > LEAVE_M:
		abandon()
		_note("Left it", "You walked off the cut.")
		return
	_beat = fmod(_beat + delta / BEAT, 1.0)
	_aimed = _side_aimed()
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_tree().paused
	var down := captured and MHInput.held("tool")
	var pressed := down and not _was_down
	_was_down = down
	if _cut.size() < 4:
		if pressed and not _aimed.is_empty() and not _cut.has(_aimed): _strike(_aimed)
	elif down:
		_pry += delta
		_wiggle()
		if _pry >= PRY_SECONDS: _free()
	else:
		_pry = maxf(0.0, _pry - delta)
	_show_lines()
	_ring.queue_redraw()

## Which side's middle the crosshair is nearest, on the block's face.
func _side_aimed() -> String:
	var camera := _camera()
	if camera == null: return ""
	var from := camera.global_position
	var dir := -camera.global_transform.basis.z
	var denom := dir.dot(_normal)
	if absf(denom) < .001: return ""
	var t := (_centre - from).dot(_normal) / denom
	if t < 0.0: return ""
	var on := from + dir * t - _centre
	var u := on.dot(_right) / (SIZE.x * .5)
	var v := on.dot(_up) / (SIZE.y * .5)
	if Vector2(u, v).length() > 2.4: return ""
	if absf(u) > absf(v): return "right" if u > 0.0 else "left"
	return "top" if v > 0.0 else "bottom"

func _strike(side: String) -> void:
	var clean := _beat >= SWEET.x and _beat <= SWEET.y
	_cut[side] = "clean" if clean else "cracked"
	var kit := get_tree().get_first_node_in_group("field_kit")
	if kit != null and kit.has_method("swing"): kit.swing()
	_move_chisel(side)
	_chips(_mid(side), 14 if clean else 26)
	MHAudio.sfx_at("land", world.player, -10.0 if clean else -4.0, 1.9 if clean else 1.4)
	if not clean: _crack(side)
	if _cut.size() == 4:
		_note("Scored all round", "Hold the left mouse to prise it out." if _cracks() < 2 else "It's cracked in places. Hold the left mouse to prise out what's left.")

func _cracks() -> int:
	return _cut.values().count("cracked")

func _free() -> void:
	active = false
	_ring.visible = false
	var intact := _cracks() < 2
	MHAudio.sfx_at("suit_clamp", world.player, -4.0, .8)
	# The block comes out to you, then into the case.
	var camera := _camera()
	if _block != null and camera != null:
		var t := create_tween()
		t.tween_property(_block, "global_position", _centre + _normal * .35, .35).set_trans(Tween.TRANS_BACK)
		t.tween_property(_block, "global_position", camera.global_position + (-camera.global_transform.basis.z * .5) + Vector3.DOWN * .25, .45)
		t.parallel().tween_property(_block, "scale", Vector3.ONE * .4, .45)
		t.tween_callback(func() -> void:
			if _root != null: _root.queue_free()
			_root = null)
	else:
		if _root != null: _root.queue_free()
		_root = null
	finished.emit(_rock, intact)

# ---------- what you see ----------

func _mid(side: String) -> Vector3:
	match side:
		"top": return _centre + _up * SIZE.y * .5
		"bottom": return _centre - _up * SIZE.y * .5
		"right": return _centre + _right * SIZE.x * .5
		_: return _centre - _right * SIZE.x * .5

func _ends(side: String) -> Array:
	var hx := _right * SIZE.x * .5
	var hy := _up * SIZE.y * .5
	match side:
		"top": return [_centre - hx + hy, _centre + hx + hy]
		"bottom": return [_centre - hx - hy, _centre + hx - hy]
		"right": return [_centre + hx - hy, _centre + hx + hy]
		_: return [_centre - hx - hy, _centre - hx + hy]

func _build() -> void:
	if _root != null: _root.queue_free()
	_root = Node3D.new()
	_root.name = "IceCutView"
	world.add_child(_root)
	_lines.clear()
	for side in SIDES:
		var line := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		# 29 Nov playtest: on the pale band the outline vanished. Always drawn
		# over the face, dark and thicker.
		mat.no_depth_test = true
		mat.render_priority = 2
		line.material_override = mat
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(line)
		_lines[side] = line
	# The block itself, a hair proud of the face: glassy ice.
	_block = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(SIZE.x * .96, SIZE.y * .96, .1)
	_block.mesh = box
	var ice := StandardMaterial3D.new()
	ice.resource_name = "ice_clean"
	ice.albedo_color = Color("#9FC4D6")   # glassier and bluer than the dusty band round it
	ice.roughness = .2
	_block.material_override = ice
	_root.add_child(_block)
	_block.global_transform = Transform3D(Basis(_right, _up, _normal), _centre - _normal * .03)
	# The chisel, set against the first side.
	_chisel = Node3D.new()
	var shaft := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = .011; cyl.bottom_radius = .011; cyl.height = .2
	shaft.mesh = cyl
	var steel := StandardMaterial3D.new()
	steel.resource_name = "steel"
	shaft.material_override = MHPalette.material(steel)
	_chisel.add_child(shaft)
	shaft.position = Vector3(0, .1, 0)
	_root.add_child(_chisel)
	_move_chisel("top")

func _move_chisel(side: String) -> void:
	if _chisel == null: return
	var at := _mid(side) + _normal * .02
	var out := (_normal * .8 + (_mid(side) - _centre).normalized() * .2).normalized()
	_chisel.global_position = at
	_chisel.look_at(at + out, _up if absf(out.dot(_up)) < .9 else _right)
	_chisel.rotate_object_local(Vector3.RIGHT, -PI * .5)

func _show_lines() -> void:
	for side in SIDES:
		var line: MeshInstance3D = _lines[side]
		var ends := _ends(side)
		var a: Vector3 = ends[0] + _normal * .012
		var b: Vector3 = ends[1] + _normal * .012
		var colour := Color(.12, .1, .09, .8)   # to cut: a dark scribed line
		var width := .012
		if _cut.get(side, "") == "clean": colour = Color(.1, .35, .45, 1.0); width = .016
		elif _cut.get(side, "") == "cracked": colour = Color(.55, .2, .1, 1.0); width = .016
		elif side == _aimed: colour = Color(MHStyle.accent, 1.0); width = .02
		line.mesh = _strip(a, b, width)
		(line.material_override as StandardMaterial3D).albedo_color = colour

func _strip(a: Vector3, b: Vector3, width: float) -> ArrayMesh:
	var across := (b - a).cross(_normal).normalized() * width * .5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [a - across, b - across, b + across, a - across, b + across, a + across]: st.add_vertex(v)
	return st.commit()

## A crack running out from a mistimed side: a jagged dark line on the face.
func _crack(side: String) -> void:
	var from := _mid(side)
	var out := (from - _centre).normalized()
	var points: Array = [from]
	var p := from
	for k in 4:
		p += out * randf_range(.03, .06) + (_right if absf(out.dot(_up)) > .5 else _up) * randf_range(-.03, .03)
		points.append(p)
	for k in points.size() - 1:
		var seg := MeshInstance3D.new()
		seg.mesh = _strip((points[k] as Vector3) + _normal * .013, (points[k + 1] as Vector3) + _normal * .013, .005)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(.3, .16, .1)
		seg.material_override = mat
		_root.add_child(seg)

## Ice chips off the strike.
func _chips(at: Vector3, count: int) -> void:
	var chips := CPUParticles3D.new()
	chips.one_shot = true
	chips.amount = count
	chips.lifetime = .9
	chips.explosiveness = .95
	chips.direction = _normal
	chips.spread = 55.0
	chips.initial_velocity_min = .8
	chips.initial_velocity_max = 2.0
	chips.gravity = Vector3(0, -3.71, 0)
	chips.scale_amount_min = .008
	chips.scale_amount_max = .018
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#E8F0F2")
	mesh.material = mat
	chips.mesh = mesh
	_root.add_child(chips)
	chips.global_position = at + _normal * .03
	chips.emitting = true

func _wiggle() -> void:
	if _block == null: return
	var j := sin(_pry * 40.0) * .004
	_block.global_position = _centre - _normal * .03 + _normal * (_pry / PRY_SECONDS) * .05 + _right * j

## The beat ring round the crosshair: the outer ring closes on the band.
func _draw_ring() -> void:
	var c := _ring.size * .5
	if _cut.size() >= 4:
		_ring.draw_arc(c, 34.0, 0.0, TAU, 48, Color(1, 1, 1, .25), 4.0, true)
		_ring.draw_arc(c, 34.0, -PI * .5, -PI * .5 + TAU * clampf(_pry / PRY_SECONDS, 0.0, 1.0), 48, MHStyle.accent, 4.0, true)
		return
	var inner := 16.0
	var band := Vector2(lerpf(64.0, inner, SWEET.y), lerpf(64.0, inner, SWEET.x))
	_ring.draw_arc(c, (band.x + band.y) * .5, 0.0, TAU, 48, Color(MHStyle.accent, .35), band.y - band.x, true)
	var r := lerpf(64.0, inner, _beat)
	var sweet := _beat >= SWEET.x and _beat <= SWEET.y
	_ring.draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, .9) if not sweet else MHStyle.accent, 2.5, true)

func _camera() -> Camera3D:
	return world.player.get_node_or_null("Head/Camera3D") as Camera3D if world != null and world.player != null else null

func _note(title: String, text: String) -> void:
	var hud: Node = world.get("explore_hud")
	if hud != null: hud.show_equipment_note(title, text)
