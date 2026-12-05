extends Node
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

## Loop slice 1 (docs/subnautica-loop-gap.md, 5 Dec): Mars materials lying
## round the lander, to pick up for the lander's suit printer, and beacon
## stakes you plant.
##
## Where each lies follows the ground:
## - basalt chips everywhere near;
## - torn copper harnesses from the descent stage, near;
## - haematite "blueberries" a little further out;
## - salt crusts in the low spots;
## - opaline silica on one patch of pale ground about a kilometre out.
##
## The spots come from the lander's position (the same every load); what's
## taken and the planted stakes are saved. Models: asset_packs/outpost_loop_v1.

const MODELS := "res://assets/models/loop/%s.glb"
const PICKUP_SCALE := 1.6       # small things on a big plain: a touch larger than life
## kind, model, count, nearest, furthest
const SPREAD := [
	["basalt", "basalt_chip", 16, 25.0, 300.0],
	["copper", "copper_scrap", 8, 30.0, 250.0],
	["ore", "hematite_nodule", 8, 120.0, 600.0],
	["salt", "salt_crust", 6, 250.0, 700.0],
	["silica", "silica_nodule", 6, 850.0, 1050.0],
]
const COPPER_PER_SCRAP := 2

var world: Node
var taken := {}                 # spot index -> true (saved)
var beacons: Array = []         # planted: [Vector3] (saved)
var spots: Array = []           # [{kind, model, at}]
var _nodes := {}                # spot index -> node
var _beacon_nodes: Array = []

func setup(target_world: Node, saved: Dictionary) -> Node:
	world = target_world
	name = "ItemField"
	for i in saved.get("taken", []): taken[int(i)] = true
	for p in saved.get("beacons", []): beacons.append(Vector3(float(p[0]), float(p[1]), float(p[2])))
	return self

func _ready() -> void:
	_place.call_deferred()

func export_state() -> Dictionary:
	return {"taken": taken.keys(), "beacons": beacons.map(func(p: Vector3): return [p.x, p.y, p.z])}

func _home() -> Vector3:
	var lander: Node3D = world.get("lander")
	return lander.global_position if lander != null else Vector3.ZERO

## The spots, worked out the same way every time from where you landed.
func make_spots(home: Vector3) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(home.x), roundi(home.z)))
	var pale_bearing := rng.randf() * TAU    # where the silica ground lies
	for spec in SPREAD:
		for n in int(spec[2]):
			var at := Vector3.ZERO
			if str(spec[0]) == "silica":
				var centre := Vector2(sin(pale_bearing), cos(pale_bearing)) * rng.randf_range(float(spec[3]), float(spec[4]))
				var off := Vector2(rng.randf_range(-45, 45), rng.randf_range(-45, 45))
				at = Vector3(home.x + centre.x + off.x, 0, home.z + centre.y + off.y)
			elif str(spec[0]) == "salt":
				# The lowest of a few tries: salt crusts where water last stood.
				var best := INF
				for t in 8:
					var a := rng.randf() * TAU
					var r := rng.randf_range(float(spec[3]), float(spec[4]))
					var p := Vector3(home.x + sin(a) * r, 0, home.z + cos(a) * r)
					var h := MHSiteTerrain.height(p.x, p.z)
					if h < best:
						best = h
						at = p
			else:
				var a := rng.randf() * TAU
				var r := rng.randf_range(float(spec[3]), float(spec[4]))
				at = Vector3(home.x + sin(a) * r, 0, home.z + cos(a) * r)
			at.y = MHSiteTerrain.height(at.x, at.z)
			out.append({"kind": str(spec[0]), "model": str(spec[1]), "at": at, "yaw": rng.randf() * TAU})
	return out

func _place() -> void:
	spots = make_spots(_home())
	for i in spots.size():
		if taken.has(i): continue
		_nodes[i] = _spawn(i)
	for p in beacons: _beacon_nodes.append(_spawn_beacon(p))

func _model(id: String, parent: Node3D, scale_by := 1.0) -> void:
	var path := MODELS % id
	if ResourceLoader.exists(path):
		var scene: PackedScene = load(path)
		var model: Node3D = scene.instantiate()
		model.scale = Vector3.ONE * scale_by
		parent.add_child(model)
	else:
		MHStandIn.cylinder(parent, .08 * scale_by, .08 * scale_by, Vector3(0, .04 * scale_by, 0), "graphite")

func _spawn(i: int) -> Node3D:
	var spot: Dictionary = spots[i]
	var body := Pickup.new()
	body.field = self
	body.index = i
	body.kind = str(spot.kind)
	world.add_child(body)
	body.global_position = spot.at
	body.rotation.y = float(spot.yaw)
	_model(str(spot.model), body, PICKUP_SCALE)
	return body

## E on a pickup: into the pack if there's room.
func pick_up(i: int) -> bool:
	if taken.has(i) or i >= spots.size(): return false
	var kind := str(spots[i].kind)
	var notes: Array = []
	if kind == "ore":
		if not MHPack.room_for("ore"):
			world.call("show_chapter_messages", [MHPack.full_message("a lump of haematite")])
			return false
		MHMaterials.carried["hematite"] = float(MHMaterials.carried.get("hematite", 0.0)) + MHPack.ORE_LUMP_KG
		notes.append({"id": "picked", "title": "Haematite: iron", "text": "%s lump of blueberries in the pack. %s" % [MHStyle.kg(roundi(MHPack.ORE_LUMP_KG)), MHPack.line()], "tone": "valid"})
	else:
		var n := COPPER_PER_SCRAP if kind == "copper" else 1
		var got := 0
		for k in n:
			if not MHPack.room_for(kind): break
			MHItems.carried.append(kind)
			MHPack.sync()
			got += 1
		if got == 0:
			world.call("show_chapter_messages", [MHPack.full_message(MHItems.label(kind).to_lower())])
			return false
		notes.append({"id": "picked", "title": "%s%s" % [MHItems.label(kind), (" × %d" % got) if got > 1 else ""], "text": MHPack.line(), "tone": "valid"})
	MHPack.sync()
	taken[i] = true
	var node: Node = _nodes.get(i)
	if node != null and is_instance_valid(node): node.queue_free()
	_nodes.erase(i)
	MHAudio.sfx("pick_up" if ResourceLoader.exists("res://assets/audio/sfx/pick_up.wav") else "place", -6.0)
	world.call("show_chapter_messages", notes)
	return true

## Where the nearest of a kind still lies, from the lander: "about 900 m north-east". "" if none.
func hint(kind: String) -> String:
	var home := _home()
	var best := INF
	var best_at := Vector3.INF
	for i in spots.size():
		if taken.has(i) or str(spots[i].kind) != kind: continue
		var d: float = (spots[i].at as Vector3).distance_to(home)
		if d < best:
			best = d
			best_at = spots[i].at
	if is_inf(best): return ""
	var off := Vector2(best_at.x - home.x, best_at.z - home.z)
	var names := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
	# The world's north is -Z.
	var bearing := fposmod(atan2(off.x, -off.y), TAU)
	var dir: String = names[roundi(bearing / (TAU / 8.0)) % 8]
	var dist := "%d m" % (roundi(best / 50.0) * 50) if best >= 100.0 else "close by"
	return "about %s %s of the lander" % [dist, dir] if best >= 100.0 else "close by the lander"

# ---------- beacon stakes ----------

func can_plant() -> bool:
	var player: Node3D = world.get("player")
	if player == null: return false
	var builder: Node = world.get("builder")
	if builder != null and bool(builder.is_inside(player.global_position)): return false
	var lander: Node = world.get("lander")
	if lander != null and lander.has_method("cabin_contains") and bool(lander.cabin_contains(player.global_position)): return false
	return true

func plant_beacon() -> void:
	var player: Node3D = world.get("player")
	if player == null: return
	var ahead := -player.global_transform.basis.z
	ahead.y = 0
	var at := player.global_position + ahead.normalized() * .9
	at.y = MHSiteTerrain.height(at.x, at.z)
	beacons.append(at)
	_beacon_nodes.append(_spawn_beacon(at))
	MHAudio.sfx("suit_clamp", -6.0)

func _spawn_beacon(at: Vector3) -> Node3D:
	var body := Beacon.new()
	body.field = self
	world.add_child(body)
	body.global_position = at
	_model("beacon_stake", body)
	(body.get_child(body.get_child_count() - 1) as Node3D).position.y = -.06   # the spike's tip in the ground
	var glow := OmniLight3D.new()
	glow.light_color = Color("#FF9A4A")
	glow.light_energy = .8
	glow.omni_range = 4.0
	glow.position = Vector3(0, 1.3, 0)
	body.add_child(glow)
	body.set_meta("landmark_label", "BEACON %d" % beacons.size())
	body.add_to_group("landmark")
	return body

func pull_up(beacon: Node3D) -> bool:
	if not MHPack.room_for("beacon"):
		world.call("show_chapter_messages", [MHPack.full_message("the beacon stake")])
		return false
	var i := _beacon_nodes.find(beacon)
	if i < 0: return false
	beacons.remove_at(i)
	_beacon_nodes.remove_at(i)
	beacon.queue_free()
	MHItems.carried.append("beacon")
	MHPack.sync()
	MHAudio.sfx("suit_clamp", -8.0)
	return true

class Pickup extends StaticBody3D:
	var field: Node
	var index := 0
	var kind := ""

	func _ready() -> void:
		set_meta("interaction_target", self)
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = .35
		shape.shape = sphere
		shape.position = Vector3(0, .15, 0)
		add_child(shape)

	func interaction_prompt() -> Dictionary:
		var words: String = "Haematite (iron)" if kind == "ore" else MHItems.label(kind)
		return {"label": words, "primary": "Pick up"}

	func interact(_player: Node = null) -> bool:
		return bool(field.pick_up(index))

class Beacon extends StaticBody3D:
	var field: Node

	func _ready() -> void:
		set_meta("interaction_target", self)
		var shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = .15
		capsule.height = 1.4
		shape.shape = capsule
		shape.position = Vector3(0, .7, 0)
		add_child(shape)

	func interaction_prompt() -> Dictionary:
		return {"label": "Beacon stake", "primary": "Pull it up"}

	func interact(_player: Node = null) -> bool:
		return bool(field.pull_up(self))
