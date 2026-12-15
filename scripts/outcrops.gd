extends Node

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const FIELD_KIT := preload("res://scripts/field_kit.gd")

## Loop slice 7 (docs/archive/design-notes/subnautica-loop-gap.md, 5 Dec playtest: "break off
## chunks with the multitool, then pick them up, like Subnautica"): rock
## outcrops of each Mars material, big enough to see from a way off. With the
## rock hammer in hand (2), hold the left mouse on one: a chunk cracks off and
## drops at its foot, and E picks it up like a loose find (scripts/item_field.gd).
## Each holds 6-8 chunks (6 Dec), then it's rubble for good. Outcrops don't grow back;
## plenty out there, but it's finite (taking down what you built gives back).
## GAR-Y's rock survey (scripts/companion_rover.gd) marks the nearest of each.
##
## The spots follow the same ground as the loose finds: basalt near, haematite
## a little further, salt in the low spots, silica on the pale patch, gypsum,
## clay and magnetite on their far ground. Ids are append-only ("oc_<kind>_<n>").
## Models: assets/models/loop/outcrop_<kind>.glb (stand-in lumps until then).

const MODELS := "res://assets/models/loop/%s.glb"
const BREAK_SECONDS := 1.8
const REACH := 6.0
## kind -> name, model suffix, stand-in colour, size (x, height, z)
const KINDS := {
	"basalt": {"name": "Basalt outcrop", "model": "basalt", "colour": Color("#3E3B3A"), "size": Vector3(2.6, 1.6, 2.2)},
	"ore": {"name": "Haematite outcrop", "model": "haematite", "colour": Color("#5A2E26"), "size": Vector3(2.8, 1.2, 2.0)},
	"salt": {"name": "Salt crust", "model": "salt", "colour": Color("#E6DFCF"), "size": Vector3(3.0, .8, 2.6)},
	"silica": {"name": "Silica outcrop", "model": "silica", "colour": Color("#BDB8AE"), "size": Vector3(2.2, 1.4, 1.8)},
	"gypsum": {"name": "Gypsum-veined slab", "model": "gypsum", "colour": Color("#8E5641"), "size": Vector3(2.6, 1.8, 1.6)},
	"clay": {"name": "Clay mound", "model": "clay", "colour": Color("#9C8A72"), "size": Vector3(2.8, 1.1, 2.4)},
	"magnetite": {"name": "Magnetite drift", "model": "magnetite", "colour": Color("#1E1D1F"), "size": Vector3(3.2, 1.2, 1.8)},
}
## Near the lander: kind, count, nearest, furthest (m).
const NEAR := [["basalt", 8, 40.0, 400.0], ["ore", 10, 150.0, 700.0], ["salt", 5, 200.0, 750.0], ["silica", 4, 0.0, 0.0]]
## On the far ground (scripts/item_field.gd FAR): kind, count, from anchor, to anchor, spread (m).
## 6 Dec resources pass: more near home (kind, count, nearest, furthest),
## and every outcrop holds 3 more chunks (6-8, was 3-5).
const NEAR_MORE := [["ore", 10, 120.0, 650.0], ["basalt", 6, 40.0, 400.0]]
const CHUNKS_MORE := 3
const FAR := [["gypsum", 4, "channel.start", "channel.end", 40.0], ["clay", 4, "raised_riverbeds.start", "raised_riverbeds.end", 20.0], ["magnetite", 4, "dune_sea.centre", "", 300.0]]

var field: Node                 # scripts/item_field.gd
var world: Node
var spots: Array = []           # [{id, kind, at, yaw, chunks}]
var state := {}                 # id -> {left, dropped} (saved; only touched ones)
var _nodes := {}                # id -> Outcrop
var _chunks: Array = []         # loose chunk nodes

func setup(target_field: Node, saved: Dictionary) -> Node:
	field = target_field
	world = field.world
	name = "Outcrops"
	add_to_group("outcrops")
	for id in saved: state[str(id)] = {"left": int(saved[id].get("left", 0)), "dropped": int(saved[id].get("dropped", 0))}
	return self

func export_state() -> Dictionary:
	return state.duplicate(true)

## The spots, the same every time from where you landed.
## `silica_at`: the pale patch's middle (from the loose silica).
static func make_spots(home: Vector3, origin: Vector2, silica_at: Vector3) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(home.x), roundi(home.z))) + 7
	for spec in NEAR:
		var kind := str(spec[0])
		for n in int(spec[1]):
			var at := Vector3.ZERO
			if kind == "silica":
				var c := silica_at if not is_inf(silica_at.x) else home + Vector3(900, 0, 0)
				at = c + Vector3(rng.randf_range(-60, 60), 0, rng.randf_range(-60, 60))
			elif kind == "salt":
				var best := INF
				for t in 8:
					var a := rng.randf() * TAU
					var r := rng.randf_range(float(spec[2]), float(spec[3]))
					var p := Vector3(home.x + sin(a) * r, 0, home.z + cos(a) * r)
					var h := MHSiteTerrain.height(p.x, p.z)
					if h < best:
						best = h
						at = p
			else:
				var a := rng.randf() * TAU
				var r := rng.randf_range(float(spec[2]), float(spec[3]))
				at = Vector3(home.x + sin(a) * r, 0, home.z + cos(a) * r)
			at.y = MHSiteTerrain.height(at.x, at.z)
			out.append({"id": "oc_%s_%d" % [kind, n], "kind": kind, "at": at, "yaw": rng.randf() * TAU, "chunks": rng.randi_range(3, 5) + CHUNKS_MORE})
	var far_rng := RandomNumberGenerator.new()
	far_rng.seed = 5122026
	for spec in FAR:
		var a := MHRegion.anchor_position(str(spec[2]))
		if is_inf(a.x): continue
		var b := MHRegion.anchor_position(str(spec[3])) if str(spec[3]) != "" else a
		var along := (b - a).normalized() if b != a else Vector2.RIGHT
		var side := Vector2(-along.y, along.x)
		for n in int(spec[1]):
			var p: Vector2
			if b == a: p = a + Vector2.from_angle(far_rng.randf() * TAU) * sqrt(far_rng.randf()) * float(spec[4])
			else:
				var t := (n + .5) / float(spec[1]) + far_rng.randf_range(-.05, .05)
				p = a.lerp(b, t) + side * far_rng.randf_range(.6, 1.0) * float(spec[4]) * (1.0 if n % 2 == 0 else -1.0)
			p -= origin
			out.append({"id": "oc_%s_%d" % [str(spec[0]), n], "kind": str(spec[0]), "at": Vector3(p.x, MHSiteTerrain.height(p.x, p.y), p.y), "yaw": far_rng.randf() * TAU, "chunks": far_rng.randi_range(3, 5) + CHUNKS_MORE})
	# 6 Dec: more near home, on their own random stream; ids carry on from NEAR's.
	var more_rng := RandomNumberGenerator.new()
	more_rng.seed = hash(Vector2i(roundi(home.x), roundi(home.z))) + 53
	for spec in NEAR_MORE:
		var first := 0
		for s in NEAR:
			if str(s[0]) == str(spec[0]): first = int(s[1])
		for n in int(spec[1]):
			var a := more_rng.randf() * TAU
			var r := more_rng.randf_range(float(spec[2]), float(spec[3]))
			var at := Vector3(home.x + sin(a) * r, 0, home.z + cos(a) * r)
			at.y = MHSiteTerrain.height(at.x, at.z)
			out.append({"id": "oc_%s_%d" % [str(spec[0]), first + n], "kind": str(spec[0]), "at": at, "yaw": more_rng.randf() * TAU, "chunks": more_rng.randi_range(3, 5) + CHUNKS_MORE})
	return out

func place(home: Vector3, origin: Vector2, silica_at: Vector3) -> void:
	spots = make_spots(home, origin, silica_at)
	for spot in spots:
		_nodes[str(spot.id)] = _spawn(spot)
		for k in int(state.get(str(spot.id), {}).get("dropped", 0)): _drop_chunk(spot, k)

func spot(id: String) -> Dictionary:
	for s in spots:
		if str(s.id) == id: return s
	return {}

## Chunks still in it.
func left(id: String) -> int:
	if state.has(id): return int(state[id].left)
	return int(spot(id).get("chunks", 0))

func spent(id: String) -> bool:
	return left(id) <= 0

func label(kind: String) -> String:
	return str(KINDS.get(kind, {}).get("name", "Outcrop"))

## A chunk cracks off (the hold's done): it drops at the foot, toward you.
func break_chunk(id: String) -> bool:
	var s := spot(id)
	if s.is_empty() or spent(id): return false
	var n := left(id) - 1
	var dropped := int(state.get(id, {}).get("dropped", 0))
	state[id] = {"left": n, "dropped": dropped + 1}
	_drop_chunk(s, dropped)
	MHAudio.sfx_at("place", _nodes.get(id), -2.0, .6)
	if n <= 0:
		var node: Node3D = _nodes.get(id)
		if node != null and is_instance_valid(node): node.crumble()
		var known: Node = world.get("known")
		if known != null: known.finish(id)
		world.call("show_chapter_messages", [{"id": "outcrop_spent", "title": label(str(s.kind)) + ": spent", "text": "That was the last good piece of it. There's more out there: GAR-Y's rock survey (hold G) finds the nearest.", "tone": "info"}])
	return true

## E on a dropped chunk: into the pack (item_field.give), or it stays put.
func pick_chunk(chunk: Node3D) -> bool:
	if not bool(field.give(str(chunk.kind))): return false
	var id := str(chunk.outcrop)
	if state.has(id): state[id].dropped = maxi(0, int(state[id].dropped) - 1)
	_chunks.erase(chunk)
	chunk.queue_free()
	return true

## The nearest unspent outcrop of a kind within `reach` of `from`, or {}.
func nearest(kind: String, from: Vector3, reach: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := reach
	for s in spots:
		if str(s.kind) != kind or spent(str(s.id)): continue
		var d := Vector2(s.at.x - from.x, s.at.z - from.z).length()
		if d <= best_d:
			best_d = d
			best = s
	return best

# ---------- the bodies ----------

func _spawn(s: Dictionary) -> Node3D:
	var body := Outcrop.new()
	body.outcrops = self
	body.id = str(s.id)
	body.kind = str(s.kind)
	world.add_child(body)
	body.global_position = s.at
	body.rotation.y = float(s.yaw)
	body.build(spent(str(s.id)))
	return body

func _drop_chunk(s: Dictionary, k: int) -> void:
	var size: Vector3 = KINDS[str(s.kind)].size
	var a := float(s.yaw) + 1.3 + k * 1.1
	var r := maxf(size.x, size.z) * .5 + .5 + .15 * k
	var at: Vector3 = s.at + Vector3(sin(a) * r, 0, cos(a) * r)
	at.y = MHSiteTerrain.height(at.x, at.z)
	var chunk := Chunk.new()
	chunk.outcrops = self
	chunk.outcrop = str(s.id)
	chunk.kind = str(s.kind)
	world.add_child(chunk)
	chunk.global_position = at
	chunk.rotation.y = a * 2.3
	if not _model("chunk_" + str(KINDS[str(s.kind)].model), chunk):
		_lump(chunk, Vector3(.3, .18, .22), KINDS[str(s.kind)].colour, k)
	_chunks.append(chunk)

static func _model(file: String, parent: Node3D) -> bool:
	var path := MODELS % file
	if not ResourceLoader.exists(path): return false
	parent.add_child((load(path) as PackedScene).instantiate())
	return true

## A stand-in lump of rock: a few squashed spheres in the kind's colour.
static func _lump(parent: Node3D, size: Vector3, colour: Color, seed_n: int, pieces := 1) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = .95
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n * 31 + 5
	for i in pieces:
		var mesh := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radial_segments = 10
		sphere.rings = 6
		var s := size * (1.0 if i == 0 else rng.randf_range(.45, .7))
		sphere.radius = .5
		sphere.height = 1.0
		mesh.mesh = sphere
		mesh.material_override = mat
		mesh.scale = s
		var off := Vector3.ZERO if i == 0 else Vector3(rng.randf_range(-.5, .5) * size.x, 0, rng.randf_range(-.5, .5) * size.z)
		mesh.position = off + Vector3(0, s.y * .4, 0)
		mesh.rotation.y = rng.randf() * TAU
		parent.add_child(mesh)

class Outcrop extends StaticBody3D:
	var outcrops: Node
	var id := ""
	var kind := ""
	var _holding := false
	var _held := 0.0
	var _tick := 0
	var _look: Node3D

	func build(is_spent: bool) -> void:
		set_meta("interaction_target", self)
		add_to_group("outcrop")
		var size: Vector3 = KINDS[kind].size
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(size.x * .8, size.y, size.z * .8) if not is_spent else Vector3(1.2, .3, 1.0)
		shape.shape = box
		shape.position = Vector3(0, box.size.y * .5, 0)
		shape.name = "Shape"
		add_child(shape)
		_look = Node3D.new()
		add_child(_look)
		if is_spent: _rubble()
		elif not outcrops._model("outcrop_" + str(KINDS[kind].model), _look):
			outcrops._lump(_look, size, KINDS[kind].colour, hash(id), 4)

	func _rubble() -> void:
		for child in _look.get_children(): child.queue_free()
		if not outcrops._model("outcrop_rubble", _look): outcrops._lump(_look, Vector3(1.3, .3, 1.1), (KINDS[kind].colour as Color).lerp(Color("#8E6A52"), .4), hash(id), 5)

	## The last chunk's gone: rubble, and a low collider.
	func crumble() -> void:
		_holding = false
		_rubble()
		var shape := get_node_or_null("Shape") as CollisionShape3D
		if shape != null:
			(shape.shape as BoxShape3D).size = Vector3(1.2, .3, 1.0)
			shape.position = Vector3(0, .15, 0)

	func _hammer() -> bool:
		return MHChapterOne.has_hammer and FIELD_KIT.holding_in(outcrops.world, "hammer")

	func interaction_prompt() -> Dictionary:
		var name_is: String = outcrops.label(kind)
		if outcrops.spent(id): return {"label": name_is + " · broken up: nothing worth taking"}
		if not _hammer(): return {"label": name_is + " · bring out the rock hammer (2) to break a chunk off"}
		if _holding: return {"label": name_is, "tool": "Breaking…"}
		return {"label": "%s · %d good piece%s left" % [name_is, outcrops.left(id), "" if outcrops.left(id) == 1 else "s"], "tool": "Hold: break off a chunk"}

	func interact_tool(_player: Node = null) -> bool:
		if outcrops.spent(id) or not _hammer(): return false
		_holding = true
		_held = 0.0
		_tick = 0
		return true

	func _process(delta: float) -> void:
		if not _holding: return
		var player: Node3D = outcrops.world.get("player")
		if player == null or not MHInput.held("tool") or player.global_position.distance_to(global_position) > REACH + maxf(KINDS[kind].size.x, KINDS[kind].size.z) * .5:
			_holding = false
			return
		hit_for(delta * float(player.get_meta("hands_speed", 1.0)))

	## Hammer blows while held; the chunk comes away at the end.
	func hit_for(delta: float) -> bool:
		var before := _held
		_held += delta
		if before == 0.0 or int(before / .45) != int(_held / .45):
			var kit: Node = FIELD_KIT.kit_in(outcrops.world)
			if kit != null: kit.work("tap")
		var blows := floori(_held / BREAK_SECONDS * 4.0)
		while _tick < blows:
			_tick += 1
			MHAudio.sfx_at("place", self, -7.0, .3)
		if _held < BREAK_SECONDS: return false
		_holding = false
		_held = 0.0
		_tick = 0
		return bool(outcrops.break_chunk(id))

class Chunk extends StaticBody3D:
	var outcrops: Node
	var outcrop := ""
	var kind := ""

	func _ready() -> void:
		set_meta("interaction_target", self)
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = .3
		shape.shape = sphere
		shape.position = Vector3(0, .12, 0)
		add_child(shape)

	func interaction_prompt() -> Dictionary:
		var words: String = {"ore": "Haematite chunk (iron)", "basalt": "Basalt chunk", "salt": "Salt crust chunk", "silica": "Silica chunk", "gypsum": "Gypsum vein chunk", "clay": "Clay chunk", "magnetite": "Magnetite sand crust"}.get(kind, "Rock chunk")
		return {"label": words, "primary": "Pick up"}

	func interact(_player: Node = null) -> bool:
		return bool(outcrops.pick_chunk(self))
