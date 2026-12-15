extends StaticBody3D

## The power module (opening slice, docs/archive/design-notes/opening-slice.md §4a Scenes 3-4):
## one heavy unit in the power pallet. It wakes Walker 1, whose own battery
## the storm ran flat, then rides home inside it and becomes the core's power
## and basic life support when it folds. One object, two jobs. It replaces
## the old air cartridge and solar blanket (scripts/o2_cartridge.gd,
## scripts/power_pack.gd), which version 3 never spawns.
##
## where: "pallet" (until the lid's off), "ground", "carried" (slow: it's
## heavy), "sled" (behind GAR-Y, once its hitch is fitted) or "plugged"
## (into Walker 1's frame socket; from then on it's the walker's).
##
## The model (asset_packs/outpost_chunk1_v1/Power_Module): a ruggedised box
## on runners, its keyed plug (SocketFace) at one end, a tow eye at the
## other, grab bars and a StatusLamp (off asleep, steady amber plugged in).
## Turned so the plug faces +X, the side that meets Walker 1's socket.

const MHPalette := preload("res://scripts/mh_palette.gd")
const MODEL := "res://assets/models/chunk1/power_module.glb"
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const HELD_AT := Vector3(.25, -.55, -.85)
const SIZE := Vector3(1.0, .5, .6)
const KG := 45.0
const PLUG_REACH := 4.0          # this near Walker 1's socket (carried or set down) to plug it in
const SLED_PLUG_REACH := 14.0    # ... or GAR-Y this near the walker with it on the sled

var site: Node
var world: Node
var where := "pallet"
var _box: Node3D
var _lamp: MeshInstance3D
var _lamp_mat: StandardMaterial3D
var _shape: CollisionShape3D

func setup(target_site: Node, start: String) -> void:
	site = target_site
	world = site.world
	name = "PowerModule"
	add_to_group("power_module")
	add_to_group("interaction_claims")   # GAR-Y's sled takes it while you carry it
	set_meta("interaction_target", self)
	_box = _build()
	add_child(_box)
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SIZE
	_shape.shape = box
	_shape.position = Vector3(0, SIZE.y * .5, 0)
	add_child(_shape)
	where = start
	match start:
		"pallet":
			global_position = site.pallet.inside_point()
			global_basis = site.pallet.global_basis
			reachable(site.pallet.opened)
		"plugged":
			visible = false
			reachable(false)

func reachable(on: bool) -> void:
	_shape.disabled = not on

func kg() -> float:
	return KG

func _build() -> Node3D:
	var scene: PackedScene = load(MODEL) if ResourceLoader.exists(MODEL) else null
	if scene == null: return _build_stand_in()
	var model := scene.instantiate() as Node3D
	model.name = "Box"
	model.rotation.y = -PI * .5   # its plug end (-Z) to +X
	MHPalette.apply(model)
	_lamp = model.find_child("StatusLamp", true, false) as MeshInstance3D
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.albedo_color = Color(.12, .11, .1)
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color.BLACK
	if _lamp != null: _lamp.material_override = _lamp_mat
	return model

## The old block-out, if the model's missing.
func _build_stand_in() -> Node3D:
	var root := Node3D.new()
	root.name = "Box"
	var body := _block(SIZE, "white_painted")
	body.position = Vector3(0, SIZE.y * .5, 0)
	root.add_child(body)
	var face := _block(Vector3(.06, .34, .4), "graphite")   # SocketFace: the keyed plug
	face.name = "SocketFace"
	face.position = Vector3(SIZE.x * .5 + .03, SIZE.y * .5, 0)
	root.add_child(face)
	for side in [-1.0, 1.0]:
		var bar := _block(Vector3(.7, .04, .04), "dark_alloy")   # Handles
		bar.position = Vector3(0, SIZE.y + .05, side * .22)
		root.add_child(bar)
		var skid := _block(Vector3(SIZE.x + .1, .05, .06), "graphite")   # Skid
		skid.position = Vector3(0, .02, side * .24)
		root.add_child(skid)
	_lamp = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = .035
	sphere.height = .07
	_lamp.mesh = sphere
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.emission_enabled = true
	_lamp_mat.albedo_color = Color(.1, .1, .1)
	_lamp_mat.emission = Color.BLACK
	_lamp.material_override = _lamp_mat
	_lamp.position = Vector3(SIZE.x * .5 - .1, SIZE.y + .02, .2)
	root.add_child(_lamp)
	return root

func _block(size: Vector3, role: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var source := StandardMaterial3D.new()
	source.resource_name = role
	mesh.material_override = MHPalette.material(source)
	return mesh

# ---------- where it goes ----------

func _walker() -> Node3D:
	var walker: Node3D = world.get("walker")
	return walker if walker != null and str(walker.state) == "stalled" else null

func _at() -> Vector3:
	return (world.player as Node3D).global_position if where == "carried" else global_position

func near_walker() -> bool:
	var walker := _walker()
	if walker == null: return false
	var socket: Vector3 = walker.power_socket()
	var at := _at()
	var reach := PLUG_REACH
	if where == "sled":
		at = (get_parent() as Node3D).global_position
		reach = SLED_PLUG_REACH
	return Vector2(at.x - socket.x, at.z - socket.z).length() < reach

func interaction_prompt() -> Dictionary:
	var label := "Power module · %d kg" % roundi(kg())
	var pod: Node = world.get("lifepod")
	if where == "ground" and pod != null and not (pod.prints as Dictionary).has("hitch"): label += " · GAR-Y could tow it, with a hitch"
	if where == "ground" and near_walker(): return {"label": label, "primary": "Plug it into Walker 1"}
	return {"label": label, "primary": "Pick up (heavy)"}

func interact(_player: Node = null) -> bool:
	if where in ["carried", "sled", "plugged"]: return false
	if where == "ground" and near_walker():
		plug_in()
		return true
	pick_up()
	return true

func pick_up() -> void:
	var camera := world.player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null: return
	where = "carried"
	reachable(false)
	var known_left: Node = world.get("known")
	if known_left != null: known_left.picked_up(LEFT_ID)
	get_parent().remove_child(self)
	camera.add_child(self)
	position = HELD_AT
	rotation = Vector3(0, deg_to_rad(80), deg_to_rad(-6))
	world.player.set_meta("load_speed", lerpf(1.0, .45, clampf(kg() / 50.0, 0.0, 1.0)))
	MHAudio.sfx("suit_clamp", -6.0)
	var hud: Node = world.get("explore_hud")
	if hud != null: hud.show_equipment_note("Carrying the power module", "Heavy. Q sets it down." + (" E on GAR-Y loads it on its sled." if _hitched() else ""))

const LEFT_ID := "left:power_module"   # its mark on the compass while it's on the ground

func put_down() -> void:
	if where != "carried": return
	var player: Node3D = world.player
	get_parent().remove_child(self)
	site.add_child(self)
	var ahead := player.global_position - player.global_transform.basis.z * 1.0
	global_position = Vector3(ahead.x, MHSiteTerrain.height(ahead.x, ahead.z), ahead.z)
	rotation = Vector3(0, player.rotation.y + PI * .5, 0)
	where = "ground"
	reachable(true)
	var known_left: Node = world.get("known")
	if known_left != null: known_left.set_down(LEFT_ID, "Power module", global_position)
	player.set_meta("load_speed", 1.0)
	MHAudio.sfx("place", -6.0)
	var hud: Node = world.get("explore_hud")
	if hud != null: hud.hide_equipment_note("Carrying")

func _hitched() -> bool:
	var pod: Node = world.get("lifepod")
	return pod != null and (pod.prints as Dictionary).has("hitch")

## Into Walker 1's frame socket: its lamp goes steady and it wakes.
func plug_in() -> void:
	var walker := _walker()
	if walker == null: return
	if where == "carried": world.player.set_meta("load_speed", 1.0)
	var known_left: Node = world.get("known")
	if known_left != null: known_left.picked_up(LEFT_ID)
	if where == "sled":
		var pod: Node = world.get("lifepod")
		if pod != null: (pod.sled_cargo as Array).erase(self)
	var hud: Node = world.get("explore_hud")
	if hud != null: hud.hide_equipment_note("Carrying")
	# 23 Nov playtest: plugged in, it hung off the walker's side. Now it lines
	# up with the socket (where its outline showed), then slides into the
	# frame's berth and out of sight: it rides inside from here on.
	var target := plugged_transform(walker)
	var from := global_transform
	get_parent().remove_child(self)
	walker.add_child(self)
	global_transform = from
	where = "plugged"
	reachable(false)
	_show_ghost(false)
	var socket: Transform3D = walker.socket_transform()
	var inward := socket.basis.z.normalized()   # the socket's -Z points out of it
	var local_target := walker.global_transform.affine_inverse() * target
	var local_in := walker.global_transform.affine_inverse() * Transform3D(target.basis, target.origin + inward * 1.2)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "transform", local_target, .6)
	tween.tween_interval(.25)
	tween.tween_property(self, "transform", local_in, .7).set_ease(Tween.EASE_IN)
	tween.tween_callback(func(): visible = false)
	_lamp_mat.albedo_color = Color("#ffb449")
	_lamp_mat.emission = Color("#ffb449")
	_lamp_mat.emission_energy_multiplier = 1.25
	MHAudio.sfx("suit_clamp", -2.0)
	walker.power_in()

## Where it sits plugged in: its plug (SocketFace) face to face with the
## walker's PowerSocket.
func plugged_transform(walker: Node3D) -> Transform3D:
	var face := _box.find_child("SocketFace", true, false) as Node3D
	if face == null: return Transform3D(walker.global_basis, walker.to_global(walker.SOCKET_LOCAL))
	var in_case := global_transform.affine_inverse() * face.global_transform
	return (walker.socket_transform() * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)) * in_case.affine_inverse()

## 23 Nov playtest: it wasn't clear where the module goes. Within reach of
## Walker 1, a glowing outline of it shows in the socket.
var _ghost: Node3D
var _ghost_check := 0.0
func _process(delta: float) -> void:
	if where == "plugged":
		set_process(false)
		return
	_ghost_check -= delta
	if _ghost_check > 0.0: return
	_ghost_check = .2
	var want := near_walker()
	_show_ghost(want)
	if want: _ghost.global_transform = plugged_transform(_walker())

func _show_ghost(on: bool) -> void:
	if not on:
		if _ghost != null: _ghost.visible = false
		return
	if _ghost == null:
		_ghost = _box.duplicate() as Node3D
		_ghost.name = "SocketOutline"
		_ghost.top_level = true
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, .62, .2, .28)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.no_depth_test = false
		for mesh in _ghost.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_override = mat
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _ghost is MeshInstance3D: (_ghost as MeshInstance3D).material_override = mat
		var walker := _walker()
		(walker if walker != null else site).add_child(_ghost)
	_ghost.visible = true

# ---------- GAR-Y's sled claims E while you carry it ----------

func claim(target: Node, method_name: String) -> bool:
	if method_name != "interact": return false
	# With it on GAR-Y's sled near the walker, E on the walker plugs it in.
	if where == "sled" and target == world.get("walker") and near_walker():
		plug_in()
		return true
	if where == "carried" and target == world.get("walker") and near_walker():
		plug_in()
		return true
	if where != "carried": return false
	var pod: Node = world.get("lifepod")
	if pod == null or not pod.sled_takes(target): return false
	pod.load_on_sled(self, target)
	return true

func claim_label(target: Node) -> String:
	if where in ["sled", "carried"] and target == world.get("walker") and near_walker(): return "Plug the power module into Walker 1"
	var pod: Node = world.get("lifepod")
	return "Load it on GAR-Y's sled" if where == "carried" and pod != null and pod.sled_takes(target) else ""

func _unhandled_input(event: InputEvent) -> void:
	if where != "carried": return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
		put_down()
		get_viewport().set_input_as_handled()

func export_state() -> Dictionary:
	var at := global_position
	return {"where": where if where != "carried" and where != "sled" else "ground", "at": [at.x, at.y, at.z]}
