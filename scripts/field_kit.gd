extends Node

## The field kit's four slots (opening slice, docs/archive/design-notes/opening-slice.md §4a
## Scene 3): what's in your hand is what you chose, with 1–5, never guessed
## from what you're looking at. 1 the hand corer, 2 the rock hammer, 3 the
## sample scoop, 4 the survey stakes (chunk 2). The same key again puts it
## away. Only a version 3 game gates the tools; older games keep working the
## tool by context (holding() is always true there).
##
## What's in your hand shows in your hand, low on the right: the corer is the
## MC-01 model, the hammer, scoop and survey stake their own models.

const MC01 := "res://assets/models/field/mc01_corer.glb"
const HAMMER := "res://assets/models/chunk1/rock_hammer.glb"
const SCOOP := "res://assets/models/chunk1/sample_scoop.glb"
const STAKE := "res://assets/models/chunk2/survey_stake.glb"
const STAKE_GRIP := .506
const MHPalette := preload("res://scripts/mh_palette.gd")
const SLOTS := [
	["corer", "Hand corer"],
	["hammer", "Rock hammer"],
	["scoop", "Sample scoop"],
	["stakes", "Survey stakes"],
	["logger", "Wind logger"],   # chunk 4: printed after Devan's ask
	["line", "Line kit"],        # the Pit prototype: rope and anchors (scripts/rope_routes.gd)
]
const HELD_AT := Vector3(.32, -.34, -.62)

var world: Node
var held := ""
var _model: Node3D
var _rest_rot := Vector3.ZERO     # the tool's pose in hand, to come back to
var _motion: Tween
var _check := 0.0

func setup(target_world: Node, saved: Dictionary) -> void:
	world = target_world
	name = "FieldKit"
	add_to_group("field_kit")
	held = str(saved.get("held", ""))
	_restore.call_deferred()   # once the save's chapter-one state (what you've got) is loaded

func _restore() -> void:
	if not has(held): held = ""
	_show()

func export_state() -> Dictionary:
	return {"held": held}

static func gates(target_world: Node) -> bool:
	return target_world != null and int(target_world.get("opening_version")) >= 3

## A tool may work now: it's in your hand (or this game doesn't gate tools).
static func holding_in(target_world: Node, id: String) -> bool:
	if not gates(target_world): return true
	var kit: Node = target_world.get_tree().get_first_node_in_group("field_kit")
	return kit == null or str(kit.held) == id

## You've got this tool (it's in the kit, whether in hand or not).
func has(id: String) -> bool:
	match id:
		"corer", "scoop": return MHChapterOne.has_corer
		"hammer": return MHChapterOne.has_hammer
		"stakes":   # the survey line (chunk 2, scripts/survey_line.gd): the bundle's in the stores pallet
			var line: Node = get_tree().get_first_node_in_group("survey_line") if is_inside_tree() else null
			return line != null and bool(line.have_stakes())
		"logger": return MHChapterOne.parts.has("wind_logger")
		"line":
			var ropes: Node = get_tree().get_first_node_in_group("rope_routes") if is_inside_tree() else null
			return ropes != null and (int(ropes.ropes) > 0 or int(ropes.anchors) > 0 or preload("res://scripts/items.gd").carried.has("line_kit"))
	return false

func label(id: String) -> String:
	for slot in SLOTS:
		if str(slot[0]) == id: return str(slot[1])
	return ""

## Each slot as the slate's Kit page shows it: [key, id, label, have, in hand].
func slots() -> Array:
	var out := []
	for i in SLOTS.size():
		var id := str(SLOTS[i][0])
		out.append([i + 1, id, str(SLOTS[i][1]), has(id), held == id])
	return out

func select(index: int) -> void:
	if index < 0 or index >= SLOTS.size(): return
	var id := str(SLOTS[index][0])
	var hud: Node = world.get("explore_hud")
	if not has(id):
		MHAudio.sfx("invalid", -8.0)
		if hud != null: hud.show_equipment_note("Kit", "Slot %d is empty." % (index + 1))
		return
	held = "" if held == id else id
	MHAudio.sfx("suit_clamp", -10.0)
	if held == "corer" and gates(world) and world.get("radio") != null: world.radio.ring("corer_hand")   # Kai talks you through it (data/radio/slice/corer.txt)
	_show()
	if hud != null:
		if held.is_empty(): hud.hide_equipment_note("In hand")
		elif held == "line":
			var ropes: Node = get_tree().get_first_node_in_group("rope_routes")
			hud.show_equipment_note("In hand: Line kit", "%s Aim at bare rock near an edge: click to test it, hold the left mouse to set an anchor. 6 again puts it away." % (str(ropes.kit_text()) if ropes != null else ""))
		else: hud.show_equipment_note("In hand: " + label(held), "%d again puts it away." % (index + 1))

func _unhandled_input(event: InputEvent) -> void:
	if not gates(world) or not (event is InputEventKey) or not event.pressed or event.echo: return
	var key := (event as InputEventKey).keycode
	if key < KEY_1 or key > KEY_6 or (event as InputEventKey).ctrl_pressed: return
	var player: Node = world.get("player")
	if player == null or bool(player.get_meta("ui_freeze", false)) or bool(player.get_meta("driving", false)) or player._any_build_mode_active(): return
	var pda: Node = world.get("pda")
	if pda != null and bool(pda.get("is_open")): return
	select(key - KEY_1)
	get_viewport().set_input_as_handled()

# ---------- in your hand ----------

func _show() -> void:
	if _model != null and is_instance_valid(_model): _model.queue_free()
	_model = null
	if held.is_empty() or world.get("player") == null: return
	var camera := world.player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null: return
	match held:
		"corer":
			var scene: PackedScene = load(MC01) if ResourceLoader.exists(MC01) else null
			if scene != null:
				_model = scene.instantiate() as Node3D
				_model.scale = Vector3.ONE * .45
				_model.rotation_degrees = Vector3(-8, 20, -12)
		"hammer":
			_model = _hand_tool(HAMMER)
			if _model == null: _model = _stand_in([[Vector3(.04, .04, .36), Vector3(0, 0, .1), "dark_alloy"], [Vector3(.12, .05, .05), Vector3(0, 0, -.08), "graphite"]])
		"scoop":
			_model = _hand_tool(SCOOP)
			if _model == null: _model = _stand_in([[Vector3(.03, .03, .3), Vector3(0, 0, .1), "dark_alloy"], [Vector3(.1, .03, .12), Vector3(0, 0, -.1), "white_painted"]])
		"stakes":
			# One stake from the bundle, held at its glove grip (0.506 m up from the tip).
			var stake := _hand_tool(STAKE)
			if stake != null:
				_model = Node3D.new()
				_model.add_child(stake)
				stake.rotation_degrees = Vector3.ZERO
				stake.position = Vector3(0, -STAKE_GRIP, 0)
				_model.scale = Vector3.ONE * .7
				_model.rotation_degrees = Vector3(-12, 10, -8)
			else: _model = _stand_in([[Vector3(.02, .3, .02), Vector3.ZERO, "orange"]])
		"logger":
			# A folded tripod (a stand-in until the logger model comes): legs, a box, a cup head.
			_model = _stand_in([[Vector3(.03, .5, .03), Vector3(0, 0, .1), "dark_alloy"], [Vector3(.12, .08, .1), Vector3(0, -.12, .1), "graphite"], [Vector3(.07, .03, .07), Vector3(0, .26, .1), "white_painted"]])
		"line":
			# A coil of orange rope with an anchor bolt clipped to it.
			_model = Node3D.new()
			var coil := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = .09; torus.outer_radius = .14
			coil.mesh = torus
			var rope := StandardMaterial3D.new()
			rope.resource_name = "orange"
			coil.material_override = MHPalette.material(rope)
			coil.rotation_degrees = Vector3(80, 0, 0)
			_model.add_child(coil)
			var bolt := _stand_in([[Vector3(.03, .03, .12), Vector3(.12, -.02, 0), "steel"], [Vector3(.06, .06, .01), Vector3(.12, -.02, -.06), "graphite"]])
			bolt.rotation_degrees = Vector3.ZERO
			_model.add_child(bolt)
			_model.rotation_degrees = Vector3(-15, 20, -5)
	if _model == null: return
	_model.name = "InHand"
	camera.add_child(_model)
	_model.position = HELD_AT
	_rest_rot = _model.rotation_degrees
	for mesh in _model.find_children("*", "MeshInstance3D", true, false): (mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The hammer or scoop model (asset_packs/outpost_chunk1_v1): its origin is
## the grip, its head or pan out along -Z, held like the stand-ins were.
## A hammer blow (scripts/ice_cut.gd): the tool in hand swings and comes back.
func swing() -> void:
	work("tap")

## One stroke of work with the tool in hand, so you can see it going
## (2 Dec playtest): "tap" a hammer blow, "scrub" a brush or scoop back and
## forth. Held jobs call it again each stroke.
func work(style := "tap") -> void:
	if _model == null or not is_instance_valid(_model): return
	if _motion != null and _motion.is_valid(): _motion.kill()
	var rest := _rest_rot
	var home := HELD_AT
	_model.rotation_degrees = rest
	_model.position = home
	_motion = create_tween()
	match style:
		"scrub":
			_motion.set_parallel(true)
			_motion.tween_property(_model, "position", home + Vector3(-.05, -.01, -.02), .14).set_trans(Tween.TRANS_SINE)
			_motion.tween_property(_model, "rotation_degrees", rest + Vector3(10, 0, 14), .14).set_trans(Tween.TRANS_SINE)
			_motion.chain().tween_property(_model, "position", home + Vector3(.05, -.01, -.02), .18).set_trans(Tween.TRANS_SINE)
			_motion.parallel().tween_property(_model, "rotation_degrees", rest + Vector3(10, 0, -14), .18).set_trans(Tween.TRANS_SINE)
			_motion.chain().tween_property(_model, "position", home, .12).set_trans(Tween.TRANS_SINE)
			_motion.parallel().tween_property(_model, "rotation_degrees", rest, .12).set_trans(Tween.TRANS_SINE)
		_:
			_motion.tween_property(_model, "rotation_degrees", rest + Vector3(35, 0, -10), .08).set_trans(Tween.TRANS_QUAD)
			_motion.tween_property(_model, "rotation_degrees", rest + Vector3(-40, 0, 8), .07).set_trans(Tween.TRANS_QUAD)
			_motion.tween_property(_model, "rotation_degrees", rest, .22).set_trans(Tween.TRANS_SINE)

## The tool kit in this world, if there is one.
static func kit_in(target_world: Node) -> Node:
	return target_world.get_tree().get_first_node_in_group("field_kit") if target_world != null and target_world.is_inside_tree() else null

func _hand_tool(path: String) -> Node3D:
	var scene: PackedScene = load(path) if ResourceLoader.exists(path) else null
	if scene == null: return null
	var tool := scene.instantiate() as Node3D
	MHPalette.apply(tool)
	tool.rotation_degrees = Vector3(-20, 15, 0)
	return tool

func _stand_in(parts: Array) -> Node3D:
	var root := Node3D.new()
	for part in parts:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mesh.mesh = box
		var source := StandardMaterial3D.new()
		source.resource_name = str(part[2])
		mesh.material_override = MHPalette.material(source)
		mesh.position = part[1]
		root.add_child(mesh)
	root.rotation_degrees = Vector3(-20, 15, 0)
	return root

func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0 or _model == null or not is_instance_valid(_model): return
	_check = .2
	# Out of sight while your hands are full or the corer's planted.
	var player: Node = world.get("player")
	var carry: Node = get_tree().get_first_node_in_group("carry")
	var busy: bool = (carry != null and not (carry.carrying as Dictionary).is_empty()) or float(player.get_meta("load_speed", 1.0)) < 1.0
	var corer: Node = world.get("hand_corer")
	if corer != null and not str(corer.get("stage")).is_empty(): busy = true
	_model.visible = not busy and not bool(player.get_meta("riding", false))
