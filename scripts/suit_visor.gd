extends Node
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

## Slice 8 (6 Dec): what the equipment bench's visors and the UV lamp head do
## (scripts/equipment_bench.gd). A working display in the visor, so text is fine.
## - Rangefinder visor: the distance to what you look at, under the crosshair
##   (and every compass mark shows its distance: scripts/explore_hud.gd).
## - Mineral visor: look at a rock, a chunk or the ground within 30 m and it
##   names it (a reflectance spectrometer's read).
## - UV lamp head: at night, with the lamp on, gypsum and opal silica outcrops
##   (and their chunks) in the beam within 40 m fluoresce: gypsum blue-white,
##   opal green. Out of the beam, or by day, they're plain rock again.

const RANGE_M := 400.0
const MINERAL_M := 30.0
const UV_M := 40.0
const UV_CONE_DEG := 32.0
const DARK := .2                 # below this much sunlight, the UV glow shows
const LOOK_EVERY := .1
const UV_EVERY := .25
const GLOWS := {"gypsum": Color(.72, .86, 1.0), "silica": Color(.45, 1.0, .55)}
const WORDS := {"ore": "haematite (iron oxide)", "basalt": "basalt", "salt": "chloride salt", "silica": "opaline silica", "gypsum": "gypsum (calcium sulphate)", "clay": "smectite clay", "magnetite": "magnetite"}

var world: Node
var _layer: CanvasLayer
var _label: Label
var _look := 0.0
var _uv := 0.0
var _glowing := {}               # node -> true, lit by the UV head now
var _overlays := {}              # glow colour -> material

func setup(target_world: Node) -> Node:
	world = target_world
	name = "SuitVisor"
	return self

func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_label = Label.new()
	_label.anchor_left = .5
	_label.anchor_right = .5
	_label.anchor_top = .5
	_label.anchor_bottom = .5
	_label.offset_left = -220
	_label.offset_right = 220
	_label.offset_top = 34
	_label.offset_bottom = 90
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 17)
	_label.add_theme_color_override("font_color", Color(.78, .95, 1.0, .92))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .6))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_label)
	_label.visible = false

func _suit() -> Node:
	return world.get("suit") if world != null else null

func _player() -> Node3D:
	return world.get("player") as Node3D if world != null else null

func visor() -> String:
	var suit := _suit()
	return str(suit.call("visor")) if suit != null and suit.has_method("visor") else ""

func lamp_head() -> String:
	var suit := _suit()
	return str(suit.call("lamp_head")) if suit != null and suit.has_method("lamp_head") else ""

## The helmet's on (outside, or suited up anywhere).
func _helmet_on() -> bool:
	var suit := _suit()
	if suit == null: return false
	if str(suit.get("where")) == "outside": return true
	return suit.has_method("wearing") and bool(suit.call("wearing"))

func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_EVERY
		_label.text = readout()
		_label.visible = not _label.text.is_empty()
	_uv -= delta
	if _uv <= 0.0:
		_uv = UV_EVERY
		_update_uv()

## The visor's line under the crosshair ("" for nothing to show).
func readout() -> String:
	var which := visor()
	if which.is_empty() or not _helmet_on(): return ""
	var hit := _ray(RANGE_M if which == "visor_range" else MINERAL_M)
	if which == "visor_range":
		if hit.is_empty(): return "RANGE  ---"
		return "RANGE  %d m" % roundi(float(hit.distance))
	if hit.is_empty(): return "MINERAL  no read"
	return "MINERAL  " + mineral_of(hit.collider, hit.position)

## What the mineral visor names a thing as.
func mineral_of(collider: Object, at: Vector3) -> String:
	var kind := ""
	var node := collider as Node
	while node != null and kind.is_empty():
		if node.get("outcrops") != null and node.get("kind") != null: kind = str(node.get("kind"))
		node = node.get_parent()
	if not kind.is_empty(): return str(WORDS.get(kind, kind))
	var unit: String = MHSiteTerrain.geology_unit(at.x, at.z)
	if not unit.is_empty(): return "ground · " + MHSamples.unit_label(unit)
	return "no read"

## The first thing in front of the camera within `reach`: {collider, position, distance} or {}.
func _ray(reach: float) -> Dictionary:
	var player := _player()
	if player == null or not player.is_inside_tree(): return {}
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null: return {}
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to)
	if player is CollisionObject3D: query.exclude = [(player as CollisionObject3D).get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return {}
	return {"collider": hit.collider, "position": hit.position, "distance": from.distance_to(hit.position)}

# ---------- the UV head ----------

func uv_on() -> bool:
	if lamp_head() != "lamp_uv" or MHGame.sunlight_fraction >= DARK: return false
	var player := _player()
	return player != null and player.has_method("flashlight_enabled") and bool(player.call("flashlight_enabled"))

## The outcrops and chunks the beam is on now.
func lit_by_uv() -> Array:
	var out: Array = []
	if not uv_on(): return out
	var player := _player()
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null: return out
	var eye := camera.global_position
	var ahead := -camera.global_transform.basis.z
	for group in get_tree().get_nodes_in_group("outcrops"):
		var bodies: Array = (group.get("_nodes") as Dictionary).values() + (group.get("_chunks") as Array)
		for body in bodies:
			if not is_instance_valid(body) or not GLOWS.has(str(body.get("kind"))): continue
			var to: Vector3 = (body as Node3D).global_position + Vector3(0, .5, 0) - eye
			if to.length() > UV_M: continue
			if rad_to_deg(ahead.angle_to(to.normalized())) > UV_CONE_DEG: continue
			out.append(body)
	return out

func _update_uv() -> void:
	var now := {}
	for body in lit_by_uv(): now[body] = true
	for body in _glowing.keys():
		if not now.has(body): _glow(body, false)
	for body in now:
		if not _glowing.has(body): _glow(body, true)
	_glowing = now

func _glow(body: Node, on: bool) -> void:
	if not is_instance_valid(body): return
	var colour: Color = GLOWS.get(str(body.get("kind")), Color.WHITE)
	var overlay: Material = _overlay(colour) if on else null
	for mesh in body.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = overlay
	var light := body.get_node_or_null("UVGlow") as OmniLight3D
	if on and light == null:
		light = OmniLight3D.new()
		light.name = "UVGlow"
		light.light_color = colour
		light.light_energy = .8
		light.omni_range = 3.0
		light.position = Vector3(0, .6, 0)
		light.shadow_enabled = false
		body.add_child(light)
	elif not on and light != null:
		light.queue_free()

func _overlay(colour: Color) -> Material:
	var key := colour.to_html()
	if _overlays.has(key): return _overlays[key]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(colour, .38)
	_overlays[key] = mat
	return mat
