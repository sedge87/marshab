extends Node
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const OUTCROPS := preload("res://scripts/outcrops.gd")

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
## Loop slice 2: three far materials on real ground, from the map's anchors
## (scripts/region_anchors.gd), so the map itself is the progression:
## - gypsum veins in the dry channel's walls (about 600 m from the plains);
## - clay on the raised riverbeds (about 1.5 km);
## - magnetite sand on the dark dune sea (about 2.7 km).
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
## Loop slice 2: kind, model, count, from anchor, to anchor (or "" for round
## the first), spread across (m). Placed along the line between the anchors.
const FAR := [
	["gypsum", "gypsum_vein", 7, "channel.start", "channel.end", 30.0],
	["clay", "clay_lump", 6, "raised_riverbeds.start", "raised_riverbeds.end", 14.0],
	["magnetite", "magnetite_sand", 6, "dune_sea.centre", "", 260.0],
]
## Loop slice 3: the first print's makings, always just outside the hatch
## (added after the others, so older saves' spot numbers still match).
const BY_HATCH := [["copper", "copper_scrap"], ["basalt", "basalt_chip"], ["copper", "copper_scrap"], ["basalt", "basalt_chip"]]
const PLACES := {"gypsum": "in the dry channel's walls", "clay": "on the raised riverbeds", "magnetite": "on the dark dune sea"}

var world: Node
var taken := {}                 # spot index -> true (saved)
var beacons: Array = []         # planted: [Vector3] (saved)
## 6 Dec: your beacons are named and coloured when you plant them, and they're
## what the compass marks out there (Subnautica's beacons). Same order as beacons.
var beacon_names: Array = []    # (saved)
var beacon_colours: Array = []  # keys of BEACON_COLOURS (saved)
const BEACON_COLOURS := {"amber": Color("#FF9A4A"), "white": Color("#E6F1F3"), "teal": Color("#6FD3DF"), "green": Color("#7FE08A"), "red": Color("#FF5A4A")}
const BEACON_ORDER := ["amber", "white", "teal", "green", "red"]
var spots: Array = []           # [{kind, model, at}]
var _nodes := {}                # spot index -> node
var _beacon_nodes: Array = []
var outcrops: Node              # slice 7: rock outcrops you break (scripts/outcrops.gd)
var _outcrops_state := {}

func setup(target_world: Node, saved: Dictionary) -> Node:
	world = target_world
	name = "ItemField"
	add_to_group("item_field")
	for i in saved.get("taken", []): taken[int(i)] = true
	for p in saved.get("beacons", []): beacons.append(Vector3(float(p[0]), float(p[1]), float(p[2])))
	var names: Array = saved.get("beacon_names", [])
	var colours: Array = saved.get("beacon_colours", [])
	for i in beacons.size():   # older saves: "Beacon N", amber
		beacon_names.append(str(names[i]) if i < names.size() else "Beacon %d" % (i + 1))
		beacon_colours.append(str(colours[i]) if i < colours.size() and BEACON_COLOURS.has(str(colours[i])) else "amber")
	_outcrops_state = saved.get("outcrops", {})
	return self

func _ready() -> void:
	_place.call_deferred()

func export_state() -> Dictionary:
	return {"taken": taken.keys(), "beacons": beacons.map(func(p: Vector3): return [p.x, p.y, p.z]), "beacon_names": beacon_names.duplicate(), "beacon_colours": beacon_colours.duplicate(), "outcrops": outcrops.export_state() if outcrops != null else _outcrops_state}

func _home() -> Vector3:
	var lander: Node3D = world.get("lander")
	return lander.global_position if lander != null else Vector3.ZERO

## The spots, worked out the same way every time from where you landed.
func make_spots(home: Vector3, origin := Vector2.ZERO) -> Array:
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
	# The far materials: fixed to the land, not to where you landed.
	var far_rng := RandomNumberGenerator.new()
	far_rng.seed = 5122025
	for spec in FAR:
		var a := MHRegion.anchor_position(str(spec[3]))
		if is_inf(a.x): continue
		var b := MHRegion.anchor_position(str(spec[4])) if str(spec[4]) != "" else a
		var along := (b - a).normalized() if b != a else Vector2.RIGHT
		var side := Vector2(-along.y, along.x)
		for n in int(spec[2]):
			var p: Vector2
			if b == a:
				p = a + Vector2.from_angle(far_rng.randf() * TAU) * sqrt(far_rng.randf()) * float(spec[5])
			else:
				var t := (n + .5) / float(spec[2]) + far_rng.randf_range(-.04, .04)
				var off := far_rng.randf_range(.5, 1.0) * float(spec[5]) * (1.0 if n % 2 == 0 else -1.0)
				p = a.lerp(b, t) + side * off
			p -= origin
			out.append({"kind": str(spec[0]), "model": str(spec[1]), "at": Vector3(p.x, MHSiteTerrain.height(p.x, p.y), p.y), "yaw": far_rng.randf() * TAU})
	for n in BY_HATCH.size():
		var a := TAU * (n + .3) / BY_HATCH.size() + rng.randf_range(-.4, .4)
		var r := rng.randf_range(12.0, 35.0)
		var p := Vector3(home.x + sin(a) * r, 0, home.z + cos(a) * r)
		p.y = MHSiteTerrain.height(p.x, p.z)
		out.append({"kind": str(BY_HATCH[n][0]), "model": str(BY_HATCH[n][1]), "at": p, "yaw": rng.randf() * TAU})
	return out

## The landing zone's centre, region metres (the world is centred on it).
func _origin() -> Vector2:
	var known: Node = world.get("known") if world != null else null
	return known.origin as Vector2 if known != null else Vector2.ZERO

func _place() -> void:
	spots = make_spots(_home(), _origin())
	for i in spots.size():
		if taken.has(i): continue
		_nodes[i] = _spawn(i)
	for i in beacons.size(): _beacon_nodes.append(_spawn_beacon(beacons[i], i))
	outcrops = OUTCROPS.new().setup(self, _outcrops_state)
	add_child(outcrops)
	outcrops.place(_home(), _origin(), _pale_patch())

## The pale ground's middle: where the loose silica lies.
func _pale_patch() -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for s in spots:
		if str(s.kind) == "silica":
			sum += s.at
			n += 1
	return sum / n if n > 0 else Vector3.INF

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
	if not give(str(spots[i].kind), COPPER_PER_SCRAP if str(spots[i].kind) == "copper" else 1): return false
	taken[i] = true
	var node: Node = _nodes.get(i)
	if node != null and is_instance_valid(node): node.queue_free()
	_nodes.erase(i)
	return true

## A find of `kind` into the pack (a loose one, or a chunk off an outcrop,
## scripts/outcrops.gd), with its note. False if there's no room.
func give(kind: String, n := 1) -> bool:
	var notes: Array = []
	if kind == "ore":
		if not MHPack.room_for("ore"):
			world.call("show_chapter_messages", [MHPack.full_message("a lump of haematite")])
			return false
		MHMaterials.carried["hematite"] = float(MHMaterials.carried.get("hematite", 0.0)) + MHPack.ORE_LUMP_KG
		notes.append({"id": "picked", "title": "Haematite: iron", "text": "%s lump of blueberries in the pack. %s" % [MHStyle.kg(roundi(MHPack.ORE_LUMP_KG)), MHPack.line()], "tone": "valid"})
	else:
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
	# Slice 7: an outcrop of it counts too.
	if outcrops != null:
		var rock: Dictionary = outcrops.nearest(kind, home, INF)
		if not rock.is_empty() and (rock.at as Vector3).distance_to(home) < best:
			best = (rock.at as Vector3).distance_to(home)
			best_at = rock.at
	if is_inf(best): return ""
	var off := Vector2(best_at.x - home.x, best_at.z - home.z)
	var names := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
	# The world's north is -Z.
	var bearing := fposmod(atan2(off.x, -off.y), TAU)
	var dir: String = names[roundi(bearing / (TAU / 8.0)) % 8]
	var dist := "%d m" % (roundi(best / 50.0) * 50) if best >= 100.0 else "close by"
	var place := (", " + str(PLACES[kind])) if PLACES.has(kind) else ""
	return ("about %s %s of the lander%s" % [dist, dir, place]) if best >= 100.0 else "close by the lander"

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
	var guess := guess_name(at)
	beacons.append(at)
	beacon_names.append(guess)
	beacon_colours.append(beacon_colours[beacon_colours.size() - 1] if not beacon_colours.is_empty() else "amber")
	_beacon_nodes.append(_spawn_beacon(at, beacons.size() - 1))
	MHAudio.sfx("suit_clamp", -6.0)
	var notes: Node = world.get("notes")
	if notes != null: notes.answer("plant_home")
	# Name it (scripts/beacon_name_screen.gd): the guess is already in the box.
	if world.has_method("open_beacon_namer"): world.call_deferred("open_beacon_namer", beacons.size() - 1)

## A name to start from: what's beside it (an outcrop within 15 m), else "Beacon N".
func guess_name(at: Vector3) -> String:
	if outcrops != null:
		for kind in outcrops.KINDS:
			var near: Dictionary = outcrops.nearest(str(kind), at, 15.0)
			if not near.is_empty(): return str(outcrops.label(str(kind)))
	var n := beacons.size() + 1
	var used := beacon_names.map(func(b): return str(b))
	while used.has("Beacon %d" % n): n += 1
	return "Beacon %d" % n

## Name and colour a planted beacon (the namer, or E on it later).
func set_beacon(i: int, beacon_name: String, colour: String) -> void:
	if i < 0 or i >= beacons.size(): return
	var clean := beacon_name.strip_edges().substr(0, 32)
	if not clean.is_empty(): beacon_names[i] = clean
	if BEACON_COLOURS.has(colour): beacon_colours[i] = colour
	var body: Node3D = _beacon_nodes[i]
	if is_instance_valid(body): _dress_beacon(body, i)

func beacon_index(body: Node) -> int:
	return _beacon_nodes.find(body)

## Your beacons for the compass, at any distance: [{bearing, label, distance, colour, always}].
func compass_markers(from: Vector3) -> Array:
	var out: Array = []
	for i in beacons.size():
		var offset: Vector3 = beacons[i] - from
		var d := Vector2(offset.x, offset.z).length()
		if d < 3.0: continue
		out.append({"bearing": wrapf(rad_to_deg(atan2(offset.x, -offset.z)), 0.0, 360.0), "label": str(beacon_names[i]).to_upper(), "distance": d, "colour": BEACON_COLOURS[beacon_colours[i]], "kind": "beacon", "always": true})
	return out

func _dress_beacon(body: Node3D, i: int) -> void:
	var glow := body.get_node_or_null("Glow") as OmniLight3D
	if glow != null: glow.light_color = BEACON_COLOURS[beacon_colours[i]]
	body.set_meta("beacon_name", str(beacon_names[i]))

func _spawn_beacon(at: Vector3, i: int) -> Node3D:
	var body := Beacon.new()
	body.field = self
	world.add_child(body)
	body.global_position = at
	_model("beacon_stake", body)
	(body.get_child(body.get_child_count() - 1) as Node3D).position.y = -.06   # the spike's tip in the ground
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = Color("#FF9A4A")
	glow.light_energy = .8
	glow.omni_range = 4.0
	glow.position = Vector3(0, 1.3, 0)
	body.add_child(glow)
	_dress_beacon(body, i)   # its own name and colour on the compass (compass_markers), not a landmark
	return body

func pull_up(beacon: Node3D) -> bool:
	if not MHPack.room_for("beacon"):
		world.call("show_chapter_messages", [MHPack.full_message("the beacon stake")])
		return false
	var i := _beacon_nodes.find(beacon)
	if i < 0: return false
	beacons.remove_at(i)
	beacon_names.remove_at(i)
	beacon_colours.remove_at(i)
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
		if kind == "gypsum": words = "Gypsum vein"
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
		return {"label": "Beacon · " + str(get_meta("beacon_name", "")), "primary": "Rename it", "secondary": "Pull it up"}

	func interact(_player: Node = null) -> bool:
		var world: Node = field.world
		if world == null or not world.has_method("open_beacon_namer"): return bool(field.pull_up(self))
		world.call("open_beacon_namer", int(field.beacon_index(self)))
		return true

	func interact_secondary(_actor: Node = null) -> bool:
		return bool(field.pull_up(self))
