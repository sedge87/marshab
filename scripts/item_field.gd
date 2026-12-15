extends Node
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const OUTCROPS := preload("res://scripts/outcrops.gd")

## Loop slice 1 (docs/archive/design-notes/subnautica-loop-gap.md, 5 Dec): Mars materials lying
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
## 6 Dec resources pass (docs/archive/design-notes/resource-density-2026-12-06.md): patches near
## home, so one find leads to the next (Subnautica's Safe Shallows).
## kind, model, patches, least, most per patch, nearest, furthest (m), patch radius.
## Added after the others, so older saves' spot numbers still match.
const CLUSTERS := [
	["basalt", "basalt_chip", 6, 4, 7, 40.0, 450.0, 12.0],
	["ore", "hematite_nodule", 6, 4, 6, 100.0, 650.0, 15.0],
	["copper", "copper_scrap", 4, 3, 5, 40.0, 350.0, 10.0],
	["salt", "salt_crust", 3, 4, 6, 200.0, 700.0, 15.0],
]
## Storms and quakes turn up more (6 Dec): wind strips the dust off, ground
## shifts. Patches per event, how far out, and the most left lying at once.
const UNCOVER_PATCHES := {"storm": 2, "quake": 1}
const UNCOVER_NEAR := 150.0
const UNCOVER_FAR := 600.0
const UNCOVER_MAX_LYING := 40
const UNCOVER_KINDS := [["ore", "hematite_nodule", 4.0], ["basalt", "basalt_chip", 3.0], ["salt", "salt_crust", 1.5], ["copper", "copper_scrap", 1.5], ["salvage", "", 2.0]]
## 7 Dec playtest ("every salvage I pick up is copper wire"): Earth-made scrap
## (brackets, panels, boards off the descent stages and the robots) is its own
## find. E puts it straight into the salvage store, no pack room needed. Every
## second copper spot near home is scrap instead (not the two by the hatch);
## more lies round the landing in patches, and round every robot stop.
## Added after the others; older saves' later spot numbers are moved up (_place).
const SCRAP_KG := 10.0
const SCRAP_MODELS := ["res://assets/models/storm_cargo/debris_lid.glb", "res://assets/models/storm_cargo/debris_foam.glb", "res://assets/models/storm_cargo/debris_strip.glb"]
const SCRAP_SCALE := .45
## patches, least, most per patch, nearest, furthest (m), patch radius
const SCRAP_PATCHES := [6, 3, 5, 30.0, 450.0, 12.0]
const SCRAP_AT_STOPS := Vector2i(4, 6)
const SCRAP_STOP_RING := Vector2(5.0, 18.0)

var world: Node
var taken := {}                 # spot index -> true (saved)
var beacons: Array = []         # planted: [Vector3] (saved)
## 6 Dec: your beacons are named and coloured when you plant them, and they're
## what the compass marks out there (Subnautica's beacons). Same order as beacons.
var beacon_names: Array = []    # (saved)
var beacon_colours: Array = []  # keys of BEACON_COLOURS (saved)
const BEACON_COLOURS := {"amber": Color("#FF9A4A"), "white": Color("#E6F1F3"), "teal": Color("#6FD3DF"), "green": Color("#7FE08A"), "red": Color("#FF5A4A")}
const BEACON_ORDER := ["amber", "white", "teal", "green", "red"]
## 6 Dec: a jump-pack charge lights a beacon: it strobes for a sol, seen far
## off at night and through dust (a fixed-size flare), a real way home.
var beacon_lit: Array = []      # hours of strobe left, same order (saved)
const LIT_HOURS := 24.0
const LIT_CHARGES := 1
const STROBE_EVERY := 1.6       # s between flashes
const STROBE_ON := .14
var _last_hour := -1.0
var _strobe_t := 0.0
var spots: Array = []           # [{kind, model, at}]
var _nodes := {}                # spot index -> node
var _beacon_nodes: Array = []
## Pack step 3 (6 Dec): what you put down (Q on the pack page) lies where you
## left it, saved, and E picks it up again: {source, kind, label, ref, data, at}.
var dropped: Array = []
var _dropped_nodes: Array = []
const DROP_MODELS := {"water_pouch": "water_pouch", "ration": "ration_pack", "packed_meal": "packed_meal", "seed_tubers": "seed_tubers", "algae_culture": "algae_culture", "basalt": "basalt_chip", "copper": "copper_scrap", "ore": "hematite_nodule", "silica": "silica_nodule", "gypsum": "gypsum_vein", "clay": "clay_lump", "magnetite": "magnetite_sand", "salt": "salt_crust"}
## 6 Dec: relay stakes. Underground your slate has no link; each stake
## carries it RELAY_M, and a chain back to open ground (or to a rope
## anchor's relay, scripts/rope_routes.gd relays) brings the map back.
var relays: Array = []          # [Vector3] (saved)
var _relay_nodes: Array = []
const RELAY_M := 30.0
## What storms and quakes have turned up: [{kind, model, at, yaw}] (saved),
## appended to the spots after the fixed ones.
var uncovered: Array = []
## How many fixed spots the save was made with (7 Dec): when more are added,
## what you'd taken of the storm finds after them keeps its number. Older saves
## have none: theirs ended where the scrap now starts (_scrap_from).
var _saved_fixed := -1
## Scrap round each vehicle wreck (7 Dec): not numbered spots, keyed by the
## wreck ("wreck:buggy:2"), so taken ones stay taken (saved).
var extra_taken := {}
const WRECK_SCRAP := 6
const WRECK_RING := Vector2(4.0, 14.0)
var _scrap_from := -1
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
	var lit: Array = saved.get("beacon_lit", [])
	for i in beacons.size(): beacon_lit.append(float(lit[i]) if i < lit.size() else 0.0)
	for d in saved.get("dropped", []): dropped.append((d as Dictionary).duplicate(true))
	for r in saved.get("relays", []): relays.append(Vector3(float(r[0]), float(r[1]), float(r[2])))
	for u in saved.get("uncovered", []): uncovered.append({"kind": str(u.kind), "model": str(u.model), "at": Vector3(float(u.at[0]), float(u.at[1]), float(u.at[2])), "yaw": float(u.yaw)})
	_outcrops_state = saved.get("outcrops", {})
	_saved_fixed = int(saved.get("fixed", -1))
	for k in saved.get("extra_taken", []): extra_taken[str(k)] = true
	return self

func _ready() -> void:
	_place.call_deferred()

func export_state() -> Dictionary:
	return {"taken": taken.keys(), "beacons": beacons.map(func(p: Vector3): return [p.x, p.y, p.z]), "beacon_names": beacon_names.duplicate(), "beacon_colours": beacon_colours.duplicate(), "beacon_lit": beacon_lit.duplicate(), "dropped": dropped.duplicate(true), "relays": relays.map(func(r: Vector3): return [r.x, r.y, r.z]), "uncovered": uncovered.map(func(u): return {"kind": u.kind, "model": u.model, "at": [u.at.x, u.at.y, u.at.z], "yaw": u.yaw}), "outcrops": outcrops.export_state() if outcrops != null else _outcrops_state, "fixed": spots.size() - uncovered.size() if not spots.is_empty() else _saved_fixed, "extra_taken": extra_taken.keys()}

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
	var hatch_from := out.size()
	for n in BY_HATCH.size():
		var a := TAU * (n + .3) / BY_HATCH.size() + rng.randf_range(-.4, .4)
		var r := rng.randf_range(12.0, 35.0)
		var p := Vector3(home.x + sin(a) * r, 0, home.z + cos(a) * r)
		p.y = MHSiteTerrain.height(p.x, p.z)
		out.append({"kind": str(BY_HATCH[n][0]), "model": str(BY_HATCH[n][1]), "at": p, "yaw": rng.randf() * TAU})
	# 6 Dec: the patches (their own random stream, so nothing above moves).
	var patch_rng := RandomNumberGenerator.new()
	patch_rng.seed = hash(Vector2i(roundi(home.x), roundi(home.z))) + 31
	for spec in CLUSTERS:
		for n in int(spec[2]):
			out.append_array(_patch(patch_rng, home, str(spec[0]), str(spec[1]), patch_rng.randi_range(int(spec[3]), int(spec[4])), float(spec[5]), float(spec[6]), float(spec[7])))
	# 7 Dec: Earth-made scrap. Every second copper spot (not the hatch's two)...
	var nth := 0
	for i in out.size():
		if str(out[i].kind) != "copper" or (i >= hatch_from and i < hatch_from + BY_HATCH.size()): continue
		if nth % 2 == 1:
			out[i].kind = "salvage"
			out[i].model = SCRAP_MODELS[(nth / 2) % SCRAP_MODELS.size()]
		nth += 1
	# ...then patches round the landing and some round every robot stop.
	_scrap_from = out.size()
	var scrap_rng := RandomNumberGenerator.new()
	scrap_rng.seed = hash(Vector2i(roundi(home.x), roundi(home.z))) + 77
	for n in int(SCRAP_PATCHES[0]):
		for piece in _patch(scrap_rng, home, "salvage", "", scrap_rng.randi_range(int(SCRAP_PATCHES[1]), int(SCRAP_PATCHES[2])), float(SCRAP_PATCHES[3]), float(SCRAP_PATCHES[4]), float(SCRAP_PATCHES[5])):
			piece.model = SCRAP_MODELS[scrap_rng.randi() % SCRAP_MODELS.size()]
			out.append(piece)
	for stop in _stops():
		var at: Array = stop.get("at", [])
		if at.size() < 2: continue
		var c := Vector2(float(at[0]), float(at[1])) - origin
		for i in scrap_rng.randi_range(SCRAP_AT_STOPS.x, SCRAP_AT_STOPS.y):
			var off := Vector2.from_angle(scrap_rng.randf() * TAU) * scrap_rng.randf_range(SCRAP_STOP_RING.x, SCRAP_STOP_RING.y)
			var p := Vector3(c.x + off.x, 0, c.y + off.y)
			p.y = MHSiteTerrain.height(p.x, p.z)
			out.append({"kind": "salvage", "model": SCRAP_MODELS[scrap_rng.randi() % SCRAP_MODELS.size()], "at": p, "yaw": scrap_rng.randf() * TAU})
	return out

## The robot stops (data/outposts.json), for the scrap round them.
static func _stops() -> Array:
	var file := FileAccess.open("res://data/outposts.json", FileAccess.READ)
	if file == null: return []
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary: return []
	return ((data as Dictionary).get("stops", {}) as Dictionary).get("list", [])

## One patch of a kind: a middle somewhere in the ring, the pieces round it.
## Salt takes the lowest of a few middles, where water last stood.
func _patch(rng: RandomNumberGenerator, home: Vector3, kind: String, model: String, count: int, near: float, far: float, radius: float) -> Array:
	var centre := Vector3.ZERO
	var best := INF
	for t in (6 if kind == "salt" else 1):
		var a := rng.randf() * TAU
		var r := rng.randf_range(near, far)
		var p := Vector3(home.x + sin(a) * r, 0, home.z + cos(a) * r)
		var h := MHSiteTerrain.height(p.x, p.z)
		if kind != "salt" or h < best:
			best = h
			centre = p
	var out: Array = []
	for i in count:
		var off := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * radius
		var at := centre + Vector3(off.x, 0, off.y)
		at.y = MHSiteTerrain.height(at.x, at.z)
		out.append({"kind": kind, "model": model, "at": at, "yaw": rng.randf() * TAU})
	return out

## A dust storm has cleared or a quake has shaken the ground (weather.gd,
## site_weather.gd): a patch or two of fresh finds lie out on the plain.
func weather_uncovers(event: String) -> void:
	if spots.is_empty(): return
	var lying := 0
	for i in spots.size():
		if i >= spots.size() - uncovered.size() and not taken.has(i): lying += 1
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var total := 0.0
	for k in UNCOVER_KINDS: total += float(k[2])
	for n in int(UNCOVER_PATCHES.get(event, 1)):
		if lying >= UNCOVER_MAX_LYING: return
		var pick := rng.randf() * total
		var kind: Array = UNCOVER_KINDS[0]
		for k in UNCOVER_KINDS:
			pick -= float(k[2])
			if pick <= 0.0:
				kind = k
				break
		for piece in _patch(rng, _home(), str(kind[0]), str(kind[1]), rng.randi_range(4, 8), UNCOVER_NEAR, UNCOVER_FAR, 14.0):
			if str(kind[0]) == "salvage": piece.model = SCRAP_MODELS[rng.randi() % SCRAP_MODELS.size()]
			uncovered.append(piece)
			spots.append(piece)
			_nodes[spots.size() - 1] = _spawn(spots.size() - 1)
			lying += 1

## The landing zone's centre, region metres (the world is centred on it).
func _origin() -> Vector2:
	var known: Node = world.get("known") if world != null else null
	return known.origin as Vector2 if known != null else Vector2.ZERO

func _place() -> void:
	spots = make_spots(_home(), _origin())
	# 7 Dec: more fixed spots than the save had: what you'd taken of the storm
	# finds after them moves up with them.
	var was := _saved_fixed if _saved_fixed >= 0 else _scrap_from
	if not uncovered.is_empty() and was >= 0 and was < spots.size():
		var moved := {}
		for i in taken.keys(): moved[int(i) + (spots.size() - was) if int(i) >= was else int(i)] = true
		taken = moved
	spots.append_array(uncovered)   # 6 Dec: what storms and quakes turned up
	for i in spots.size():
		if taken.has(i): continue
		_nodes[i] = _spawn(i)
	for i in beacons.size(): _beacon_nodes.append(_spawn_beacon(beacons[i], i))
	for d in dropped: _dropped_nodes.append(_spawn_dropped(d))
	for i in relays.size(): _relay_nodes.append(_spawn_relay(relays[i]))
	for v in (get_tree().get_nodes_in_group("vehicle") if is_inside_tree() else []):
		if v.get("wrecked") == true: scrap_round("wreck:" + str(v.get("kind")), (v as Node3D).global_position)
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

## 7 Dec playtest: the round haematite "blueberries" read badly; iron pieces
## (spread, patches, storm finds, old saves, drops) are the outcrops' chunk.
const SWAPS := {"hematite_nodule": ["chunk_haematite", .75]}

func _model(id: String, parent: Node3D, scale_by := 1.0) -> void:
	if SWAPS.has(id):
		scale_by *= float(SWAPS[id][1])
		id = str(SWAPS[id][0])
	var path := id if id.begins_with("res://") else MODELS % id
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
	_model(str(spot.model), body, SCRAP_SCALE if str(spot.kind) == "salvage" else PICKUP_SCALE)
	return body

## E on a pickup: into the pack if there's room.
func pick_up(i: int) -> bool:
	if taken.has(i) or i >= spots.size(): return false
	if str(spots[i].kind) == "salvage": _scrap()
	elif not give(str(spots[i].kind), COPPER_PER_SCRAP if str(spots[i].kind) == "copper" else 1): return false
	taken[i] = true
	var node: Node = _nodes.get(i)
	if node != null and is_instance_valid(node): node.queue_free()
	_nodes.erase(i)
	return true

## Scrap lying round a wreck: the same each load from its key.
var _rounds := {}   # wreck keys already laid out this load
func scrap_round(key: String, centre: Vector3, count := WRECK_SCRAP) -> void:
	if _rounds.has(key): return
	_rounds[key] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for i in count:
		var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(WRECK_RING.x, WRECK_RING.y)
		var model: String = SCRAP_MODELS[rng.randi() % SCRAP_MODELS.size()]
		var yaw := rng.randf() * TAU
		var id := "%s:%d" % [key, i]
		if extra_taken.has(id): continue
		var body := Pickup.new()
		body.field = self
		body.index = -1
		body.extra = id
		body.kind = "salvage"
		world.add_child(body)
		body.global_position = Vector3(centre.x + off.x, MHSiteTerrain.height(centre.x + off.x, centre.z + off.y), centre.z + off.y)
		body.rotation.y = yaw
		_model(model, body, SCRAP_SCALE)

func pick_extra(id: String, node: Node) -> bool:
	if extra_taken.has(id): return false
	_scrap()
	extra_taken[id] = true
	node.queue_free()
	return true

## Earth-made scrap: straight into the salvage store (no pack room needed).
func _scrap() -> void:
	MHMaterials.add_salvage(SCRAP_KG)
	MHAudio.sfx("pick_up" if ResourceLoader.exists("res://assets/audio/sfx/pick_up.wav") else "place", -6.0)
	world.call("show_chapter_messages", [{"id": "picked", "title": "Salvage +%s" % MHStyle.kg(roundi(SCRAP_KG)), "text": "Earth-made scrap: brackets, panel, a board. Into the salvage store for the Print Shop (%s now)." % MHStyle.kg(roundi(MHMaterials.salvage_kg)), "tone": "valid"}])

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

# ---------- things you put down (pack step 3) ----------

## A thing out of the pack (MHPack.drop's "thing"), on the ground in front of you.
func leave(thing: Dictionary) -> void:
	var player: Node3D = world.get("player")
	if player == null: return
	var ahead := -player.global_transform.basis.z
	ahead.y = 0
	var at := player.global_position + ahead.normalized() * .8 + Vector3(randf_range(-.2, .2), 0, randf_range(-.2, .2))
	at.y = _floor_at(at, player)
	var d := {"source": str(thing.get("source", "item")), "kind": str(thing.get("kind", "")), "label": str(thing.get("label", "")), "ref": thing.get("ref", ""), "data": thing.get("data", {}), "at": [at.x, at.y, at.z]}
	dropped.append(d)
	_dropped_nodes.append(_spawn_dropped(d))

## The floor under a spot: a ray down (a cabin's or a hab's floor), else the ground.
func _floor_at(at: Vector3, near: Node3D) -> float:
	var ground := MHSiteTerrain.height(at.x, at.z)
	if near != null and near.is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.0, 0), at - Vector3(0, 3.0, 0))
		if near is CollisionObject3D: q.exclude = [(near as CollisionObject3D).get_rid()]
		var hit := near.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty(): return (hit.position as Vector3).y
	return ground

func _spawn_dropped(d: Dictionary) -> Node3D:
	var body := Dropped.new()
	body.field = self
	body.set_meta("thing_label", str(d.label))
	world.add_child(body)
	var p: Array = d.at
	body.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	body.rotation.y = randf() * TAU
	var model := str(DROP_MODELS.get(str(d.kind), ""))
	if not model.is_empty() and ResourceLoader.exists(MODELS % model): _model(model, body, PICKUP_SCALE)
	else: MHStandIn.box(body, Vector3(.24, .14, .18), Vector3(0, .07, 0), "graphite" if str(d.source) != "sample" else "white")
	return body

## E on something you put down: back into the pack, if there's room.
func pick_dropped(body: Node) -> bool:
	var i := _dropped_nodes.find(body)
	if i < 0: return false
	var d: Dictionary = dropped[i]
	var kind := str(d.kind)
	if not MHPack.room_for(kind):
		world.call("show_chapter_messages", [MHPack.full_message(str(d.label).to_lower())])
		return false
	match str(d.source):
		"sample": MHSamples.case_items.append((d.data as Dictionary).duplicate(true))
		"part": MHRepairKit.add_part(str(d.ref))
		"ore": MHMaterials.carried[str(d.ref)] = float(MHMaterials.carried.get(str(d.ref), 0.0)) + MHPack.ORE_LUMP_KG
		_: MHItems.carried.append(kind)
	MHPack.sync()
	dropped.remove_at(i)
	_dropped_nodes.remove_at(i)
	body.queue_free()
	MHAudio.sfx("pick_up" if ResourceLoader.exists("res://assets/audio/sfx/pick_up.wav") else "place", -6.0)
	world.call("show_chapter_messages", [{"id": "picked", "title": str(d.label), "text": MHPack.line(), "tone": "valid"}])
	return true

# ---------- relay stakes (6 Dec) ----------

func plant_relay() -> void:
	var player: Node3D = world.get("player")
	if player == null: return
	var ahead := -player.global_transform.basis.z
	ahead.y = 0
	var at := player.global_position + ahead.normalized() * .7
	at.y = player.global_position.y
	var cave_floor := MHCaves.floor_at(at + Vector3.UP * .5)
	at.y = cave_floor if not is_nan(cave_floor) else _floor_at(at, player)
	relays.append(at)
	_relay_nodes.append(_spawn_relay(at))
	_mark_relays()
	MHAudio.sfx("suit_clamp", -6.0)
	var linked := cave_linked(at + Vector3.UP)
	world.call("show_chapter_messages", [{"id": "relay", "title": "Relay stake planted", "text": ("Linked: the map works here. Each stake carries it about %d m: plant the next before you lose it." % roundi(RELAY_M)) if linked else "No link yet: it needs a chain back to open ground, a stake every %d m or so (a rope anchor's relay counts)." % roundi(RELAY_M), "tone": "valid" if linked else "info"}])

func pull_relay(body: Node) -> bool:
	var i := _relay_nodes.find(body)
	if i < 0: return false
	if not MHPack.room_for("relay_stake"):
		world.call("show_chapter_messages", [MHPack.full_message("the relay stake")])
		return false
	relays.remove_at(i)
	_relay_nodes.remove_at(i)
	body.queue_free()
	MHItems.carried.append("relay_stake")
	MHPack.sync()
	_mark_relays()
	MHAudio.sfx("suit_clamp", -8.0)
	return true

## Whether a position has the slate's link: anywhere outside a cave, or in
## one on a chain of relays (each hop at most RELAY_M) that reaches open ground.
func cave_linked(at: Vector3) -> bool:
	if MHCaves.cave_at(at).is_empty(): return true
	var points: Array = relays.duplicate()
	var ropes := get_tree().get_first_node_in_group("rope_routes") if is_inside_tree() else null
	if ropes != null: points.append_array(ropes.relays())
	var seen := {}
	var frontier: Array = []
	for i in points.size():
		if (points[i] as Vector3).distance_to(at) <= RELAY_M:
			frontier.append(i)
			seen[i] = true
	while not frontier.is_empty():
		var i: int = frontier.pop_back()
		var p: Vector3 = points[i]
		if MHCaves.cave_at(p + Vector3.UP * .5).is_empty() or MHCaves.darkness(p + Vector3.UP * .5) < .2: return true
		for j in points.size():
			if not seen.has(j) and (points[j] as Vector3).distance_to(p) <= RELAY_M:
				seen[j] = true
				frontier.append(j)
	return false

## Your relay chain on the slate's map (region_map.gd draws kind "relay").
func _mark_relays() -> void:
	var known: Node = world.get("known") if world != null else null
	if known == null: return
	for id in (known.things as Dictionary).keys():
		if str(id).begins_with("relay:"): known.things.erase(id)
	for i in relays.size():
		known.learn("relay:%d" % i, "relay", Vector2(relays[i].x, relays[i].z) + (known.origin as Vector2), "", "you", "you")
	if known.has_signal("changed"): known.emit_signal("changed")

func _spawn_relay(at: Vector3) -> Node3D:
	var body := Relay.new()
	body.field = self
	world.add_child(body)
	body.global_position = at
	MHStandIn.cylinder(body, .025, .9, Vector3(0, .45, 0), "frame")
	MHStandIn.box(body, Vector3(.12, .1, .08), Vector3(0, .82, 0), "graphite")
	MHStandIn.cylinder(body, .006, .35, Vector3(.03, 1.05, 0), "metal")
	var lamp := MHStandIn.lamp(body, Vector3(0, .9, -.045), .02)
	MHStandIn.set_lamp(lamp, "green")
	var glow := OmniLight3D.new()
	glow.light_color = Color(.35, .95, .5)
	glow.light_energy = .35
	glow.omni_range = 2.5
	glow.position = Vector3(0, .95, 0)
	body.add_child(glow)
	return body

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
	beacon_lit.append(0.0)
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
	var colour: Color = BEACON_COLOURS[beacon_colours[i]]
	var glow := body.get_node_or_null("Glow") as OmniLight3D
	if glow != null: glow.light_color = colour
	var strobe := body.get_node_or_null("Strobe") as OmniLight3D
	if strobe != null: strobe.light_color = colour
	var flare := body.get_node_or_null("Flare") as MeshInstance3D
	if flare != null: (flare.material_override as StandardMaterial3D).albedo_color = colour
	body.set_meta("beacon_name", str(beacon_names[i]))
	body.set_meta("beacon_lit", lit_hours(i))

func lit_hours(i: int) -> float:
	return float(beacon_lit[i]) if i >= 0 and i < beacon_lit.size() else 0.0

## G on a beacon: a charge from the jump pack, and it strobes for a sol.
func light_beacon(i: int) -> bool:
	if i < 0 or i >= beacons.size(): return false
	if not MHRepairKit.carried or not MHRepairKit.use_jump(LIT_CHARGES):
		world.call("show_chapter_messages", [{"id": "beacon_unlit", "title": "The jump pack's flat", "text": "Lighting a beacon takes a charge. Refill the pack at the lander or a base, or drain a wreck's cell into it.", "tone": "warn"}])
		return false
	while beacon_lit.size() < beacons.size(): beacon_lit.append(0.0)
	beacon_lit[i] = LIT_HOURS
	MHAudio.sfx("ui_confirm", -6.0)
	world.call("show_chapter_messages", [{"id": "beacon_lit", "title": "%s: lit" % str(beacon_names[i]), "text": "It strobes for a sol: you'll see it a long way off at night and through dust. %d of %d charges left." % [MHRepairKit.jump_charges, MHRepairKit.jump_capacity], "tone": "valid"}])
	if i < _beacon_nodes.size() and is_instance_valid(_beacon_nodes[i]): _dress_beacon(_beacon_nodes[i], i)
	return true

func _process(delta: float) -> void:
	if beacon_lit.is_empty(): return
	var hour := MHGame.sol_hour
	var hours := wrapf(hour - _last_hour, 0.0, 24.0) if _last_hour >= 0.0 else 0.0
	_last_hour = hour
	if hours > 6.0: hours = 0.0   # a load or a skip, not time passing
	_strobe_t = fmod(_strobe_t + delta, STROBE_EVERY)
	var flash := _strobe_t < STROBE_ON
	for i in beacon_lit.size():
		var left := float(beacon_lit[i])
		if left > 0.0:
			left = maxf(0.0, left - hours)
			beacon_lit[i] = left
		if i >= _beacon_nodes.size() or not is_instance_valid(_beacon_nodes[i]): continue
		var body: Node3D = _beacon_nodes[i]
		var on := left > 0.0 and flash
		var strobe := body.get_node_or_null("Strobe") as OmniLight3D
		if strobe != null: strobe.visible = on
		var flare := body.get_node_or_null("Flare") as Node3D
		if flare != null: flare.visible = on
		body.set_meta("beacon_lit", left)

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
	var strobe := OmniLight3D.new()
	strobe.name = "Strobe"
	strobe.light_energy = 6.0
	strobe.omni_range = 30.0
	strobe.position = Vector3(0, 1.45, 0)
	strobe.visible = false
	body.add_child(strobe)
	# The far flare: a few pixels on screen at any distance, hidden by the ground in front.
	var flare := MeshInstance3D.new()
	flare.name = "Flare"
	var quad := QuadMesh.new()
	quad.size = Vector2(.03, .03)
	flare.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.fixed_size = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	flare.material_override = mat
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flare.position = Vector3(0, 1.45, 0)
	flare.visible = false
	body.add_child(flare)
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
	if i < beacon_lit.size(): beacon_lit.remove_at(i)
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
	var extra := ""   # scrap round a wreck: its key, not a spot number

	func _ready() -> void:
		set_meta("interaction_target", self)
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = .35
		shape.shape = sphere
		shape.position = Vector3(0, .15, 0)
		add_child(shape)

	func interaction_prompt() -> Dictionary:
		var words: String = "Haematite (iron)" if kind == "ore" else ("Earth-made scrap (salvage)" if kind == "salvage" else MHItems.label(kind))
		if kind == "gypsum": words = "Gypsum vein"
		return {"label": words, "primary": "Pick up"}

	func interact(_player: Node = null) -> bool:
		return bool(field.pick_extra(extra, self)) if not extra.is_empty() else bool(field.pick_up(index))

class Relay extends StaticBody3D:
	var field: Node

	func _ready() -> void:
		set_meta("interaction_target", self)
		var shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = .1
		capsule.height = 1.0
		shape.shape = capsule
		shape.position = Vector3(0, .5, 0)
		add_child(shape)

	func interaction_prompt() -> Dictionary:
		return {"label": "Relay stake" + (" · linked" if bool(field.cave_linked(global_position + Vector3.UP)) else " · no link"), "primary": "Pull it up"}

	func interact(_player: Node = null) -> bool:
		return bool(field.pull_relay(self))

class Dropped extends StaticBody3D:
	var field: Node

	func _ready() -> void:
		set_meta("interaction_target", self)
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = .3
		shape.shape = sphere
		shape.position = Vector3(0, .12, 0)
		add_child(shape)

	func interaction_prompt() -> Dictionary:
		return {"label": str(get_meta("thing_label", "Something you put down")), "primary": "Pick up"}

	func interact(_player: Node = null) -> bool:
		return bool(field.pick_dropped(self))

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
		var left := float(get_meta("beacon_lit", 0.0))
		var out := {"label": "Beacon · " + str(get_meta("beacon_name", "")), "primary": "Rename it", "secondary": "Pull it up"}
		if left > 0.0: out["label"] += " · strobing, %d h left" % ceili(left)
		elif MHRepairKit.carried: out["tertiary"] = "Light it (%d charge: strobes for a sol)" % field.LIT_CHARGES
		return out

	func interact_tertiary(_actor: Node = null) -> bool:
		if float(get_meta("beacon_lit", 0.0)) > 0.0: return false
		return bool(field.light_beacon(int(field.beacon_index(self))))

	func interact(_player: Node = null) -> bool:
		var world: Node = field.world
		if world == null or not world.has_method("open_beacon_namer"): return bool(field.pull_up(self))
		world.call("open_beacon_namer", int(field.beacon_index(self)))
		return true

	func interact_secondary(_actor: Node = null) -> bool:
		return bool(field.pull_up(self))
