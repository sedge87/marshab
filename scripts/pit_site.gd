extends Node3D

## The Collapse pit (docs/archive/design-notes/pit-prototype.md §5): a lava-tube skylight about
## 26 x 20 m and 12 m deep, made by tools/generate_region.py (the bowl, the
## ledge 6 m down under the south wall and the rubble slope out to the north),
## with what a heightmap can't make built here:
## - the east lip's overhang: a slab of crust over the undercut, which warns
##   you (cracks, grit, a creak through your boots) and then breaks, sliding
##   you down to the floor (no blackout);
## - the pale ice-cemented band in the south wall over the ledge (cut it for
##   the Lab);
## - a pale dust skirt round the rim, so you see it coming without a marker.
## The tube off the floor is a cave (caves.natural pit_tube, scripts/caves.gd).
## It also answers what's here for the hammer (does the rock ring?) and for
## GAR-Y's sensors (facts, never meanings). Site metres; saved: the lip broken.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const MHPalette := preload("res://scripts/mh_palette.gd")
const PIT_WALLS := preload("res://scripts/pit_walls.gd")
const REGION_CENTRE := Vector2(-1050.0, 1340.0)
const SECTOR := .9            # radians either side of due east (and west) for the lips
const OVERHANG_IN := .80      # the slab reaches in to here (of the pit's radius)
# 29 Nov playtest: the crumbling lip is out; the edge holds. Set true to bring
# back the crust over the east end that warns and gives way.
const CRUMBLING_LIP := false
const WARN_E := 1.22          # within this you feel it going
const BREAK_E := .94          # on the slab this far in, it goes
const BAND := Vector2(.6, 2.0)    # the ice band: metres above the pit floor, on the south wall (28 Nov playtest: over the ledge it was out of reach)

var world: Node
var centre := Vector2.INF     # site metres
var radius := Vector2(13.0, 10.0)
var rim_y := 0.0
var floor_y := 0.0
var ledge_y := 0.0
var ledge_x := Vector2(-11.5, 5.0)
var ledge_from := 4.5
var broken := false           # the overhang has gone (saved)
# The small skylight further along the tube (data/region_layout.json
# tube_skylight, 28 Nov playtest): where GAR-Y's tube profile leads. A hole in
# the tube's roof, ringing rock all round its lip, with clean ice in its floor.
const SKY_REGION := Vector2(-1220.0, 1173.0)
var sky_centre := Vector2.INF
var sky_radius := Vector2(5.0, 4.0)
var sky_rim_y := 0.0
var sky_floor_y := 0.0
var _slab: Node3D
# The full pit (docs/archive/design-notes/pit-prototype.md §12, 29 Nov): the art handoff's model,
# placed by tools/generate_region.py (region.json home_ground.pit_model) over
# ground pressed just under it. Its baked surface (data/collapse_pit_model.json)
# answers the zones. Pit prototype only.
var model_mode := false
var has_ramp := false          # a way down on foot (the switchback): the rope is optional
var _bake := {}
var _m_origin := Vector3.ZERO  # site metres, the rim's height
var _m_yaw := 0.0
const M_MIDDLE := Vector2(22.75, -2.5)    # the bowl's middle, model space
const M_RADIUS := Vector2(23.0, 17.0)
const M_MOUTH := Vector3(27.0, -12.0, -15.0)   # GAR-Y's tube leaves the scarp here
const M_ANCHOR_X := Vector2(12.0, 26.0)  # the scarp's top over the column buttress: solid rock, a rope's place
const M_SLAB_X := Vector2(30.0, 36.0)    # the crust over the scarp's east end: it gives way
const M_BAND_X := Vector2(28.8, 33.5)    # the pale band low in the scarp, east of the tube's mouth
var _warned := 0.0
var _creak := 0.0
var _sliding := false

static func site(tree: SceneTree) -> Node3D:
	return tree.get_first_node_in_group("pit_site") as Node3D if tree != null else null

func setup(target_world: Node, saved: Dictionary) -> void:
	world = target_world
	name = "PitSite"
	add_to_group("pit_site")
	broken = bool(saved.get("broken", false))
	# The skylight tube (§9): whether you've reached its choke, whether the
	# night quake has opened it, and the caves' opened gates with it.
	_choke_told = bool(saved.get("choke_seen", false))
	quake_done = bool(saved.get("quake_done", false))
	MHCaves.open_gates = (saved.get("open_gates", []) as Array).duplicate()
	var caves := _caves_node()
	if caves != null:
		for id in MHCaves.open_gates: caves.open_gate(str(id))
	var zone: Dictionary = MHSiteTerrain.region_zone()
	if zone.is_empty(): return
	_read_layout()
	centre = REGION_CENTRE - Vector2(float(zone.centre[0]), float(zone.centre[1]))
	var placed: Dictionary = (MHSiteTerrain.RegionTerrain.meta().get("home_ground", {}) as Dictionary).get("pit_model", {})
	if not placed.is_empty() and _load_bake(str(placed.get("bake", ""))):
		model_mode = true
		has_ramp = true
		var o: Array = placed.origin
		_m_origin = Vector3(float(o[0]) - float(zone.centre[0]), float(o[1]) - float(zone.height), float(o[2]) - float(zone.centre[1]))
		_m_yaw = deg_to_rad(float(placed.get("yaw", 0.0)))
		radius = M_RADIUS
		rim_y = _m_origin.y
		floor_y = rim_y - 12.0
		ledge_y = floor_y
		centre = to_site(Vector2(24.0, -10.0))   # the floor's middle
	else:
		rim_y = 0.0
		for k in 8: rim_y += _rim_height(TAU * k / 8.0) / 8.0
		floor_y = MHSiteTerrain.height(centre.x, centre.y)
		ledge_y = MHSiteTerrain.height(centre.x - 2.0, centre.y + (ledge_from + radius.y) * .5)
	sky_centre = SKY_REGION - Vector2(float(zone.centre[0]), float(zone.centre[1]))
	sky_floor_y = MHSiteTerrain.height(sky_centre.x, sky_centre.y)
	sky_rim_y = 0.0
	for k in 8:
		var q := sky_centre + Vector2(cos(TAU * k / 8.0) * sky_radius.x, sin(TAU * k / 8.0) * sky_radius.y) * 1.4
		sky_rim_y += MHSiteTerrain.height(q.x, q.y) / 8.0
	if sky_rim_y - sky_floor_y < 3.0: sky_centre = Vector2.INF   # not cut in this terrain (an older region)

## Where the skylight tube (MHCaves "skylight_tube") leaves the skylight: the
## skylight's walls stay open there, round its portal.
## (29 Nov playtest: the pit's own little tube too, its mouth hidden behind the faces.)
func _tube_gaps(cave_id := "skylight_tube", around := Vector2.INF) -> Array:
	if is_inf(around.x): around = sky_centre
	for cave in MHCaves.caves():
		if str(cave.id) != cave_id: continue
		var points: PackedVector3Array = cave.points
		var mouth := Vector2(points[0].x, points[0].z)
		var a := atan2(mouth.y - around.y, mouth.x - around.x)
		var half := atan2(float(cave.half[0]) + .9, maxf(mouth.distance_to(around), 1.0))
		return [[a, half]]
	return []

func export_state() -> Dictionary:
	return {"broken": broken, "choke_seen": _choke_told, "quake_done": quake_done, "open_gates": MHCaves.open_gates.duplicate()}

func _ready() -> void:
	if is_inf(centre.x): return
	if model_mode:
		_build_model()
		if not broken and CRUMBLING_LIP: _build_slab()
		_build_band()
		if not is_inf(sky_centre.x):
			PIT_WALLS.clear()
			var ry := sky_radius.y
			var clean := {"y": Vector2(sky_floor_y + .2, sky_floor_y + 1.7), "test": func(o: Vector2) -> bool: return o.y < -ry * .2, "colour": Color("#dce8ec")}
			var sky_walls := PIT_WALLS.build(sky_centre, sky_radius, sky_rim_y, sky_floor_y, 11, 56, [clean], _tube_gaps())
			sky_walls.name = "SkylightWalls"
			add_child(sky_walls)
			_build_sky_scramble()
		return
	if not broken and CRUMBLING_LIP: _build_slab()
	# Rock faces over the heightmap's slopes (scripts/pit_walls.gd).
	# The ice band and the clean ice are painted into those faces.
	PIT_WALLS.clear()
	var lx := ledge_x
	var band := {"y": Vector2(floor_y + BAND.x, floor_y + BAND.y), "test": func(o: Vector2) -> bool: return o.y > 2.0 and o.x > lx.x and o.x < lx.y, "colour": Color("#e4dccd")}
	add_child(PIT_WALLS.build(centre, radius, rim_y, floor_y, 7, 96, [band], _tube_gaps("pit_tube", centre)))
	if not is_inf(sky_centre.x):
		var ry := sky_radius.y
		var clean := {"y": Vector2(sky_floor_y + .2, sky_floor_y + 1.7), "test": func(o: Vector2) -> bool: return o.y < -ry * .2, "colour": Color("#dce8ec")}
		var sky_walls := PIT_WALLS.build(sky_centre, sky_radius, sky_rim_y, sky_floor_y, 11, 56, [clean], _tube_gaps())
		sky_walls.name = "SkylightWalls"
		add_child(sky_walls)
		_build_sky_scramble()
	# (The pale dust skirt floated as see-through shards on the sloped rim,
	# 28 Nov playtest: the rock faces mark the holes now.)

# ---------- the skylight's scramble (7 Dec playtest) ----------

var _sky_down := 0.0

## Down in the skylight a few seconds: the thought, and Castle points out the
## scramble (data/notes.json sky_fallen, radio oo_sky_fallen). Out again: settled.
func _watch_skylight(delta: float) -> void:
	if is_inf(sky_centre.x) or world == null: return
	var player: Node3D = world.get("player")
	var notes: Node = world.get("notes")
	if player == null or notes == null: return
	var at := player.global_position
	var down := sky_e(Vector2(at.x, at.z)) < 1.1 and at.y < sky_rim_y - 2.5
	if down:
		_sky_down += delta
		if _sky_down > 3.0 and not notes.is_open("sky_fallen") and not notes.is_settled("sky_fallen"): notes.think("sky_fallen")
	else:
		_sky_down = 0.0
		if notes.is_open("sky_fallen") and at.y > sky_rim_y - 1.0: notes.answer("sky_fallen")

## A playtester fell into the skylight and couldn't get out: its walls are
## about 70 degrees all round. Part of its roof came down on the south side,
## clear of the tube's opening (north-west) and the clean ice (north): a
## ramp of fallen rock hugging the wall half-way round, floor to plain, about
## 30 degrees, boulders along its inside edge. You can always walk out.
const SCRAMBLE_FROM := deg_to_rad(12.0)    # where it starts on the floor (0 east, +z south)
const SCRAMBLE_TO := deg_to_rad(172.0)     # where it comes out on the plain
const SCRAMBLE_E := Vector2(.42, .64)      # how far out it runs (skylight radii), bottom to near the top:
										   # the cliff faces lean in at their foot (about .6 at 1 m up, .9 at 4 m)
const SCRAMBLE_OUT := 1.32                 # where it lands on the plain
const SCRAMBLE_WIDTH := 1.5
const SCRAMBLE_STEPS := 18

## A point on the scramble's centreline, t 0 (floor) to 1 (plain).
func scramble_point(t: float) -> Vector3:
	var a := lerpf(SCRAMBLE_FROM, SCRAMBLE_TO, t)
	var e := lerpf(SCRAMBLE_E.x, SCRAMBLE_E.y, clampf(t / .78, 0.0, 1.0)) if t < .78 else lerpf(SCRAMBLE_E.y, SCRAMBLE_OUT, smoothstep(.78, 1.0, t))
	var q := sky_centre + Vector2(cos(a) * sky_radius.x, sin(a) * sky_radius.y) * e
	if t < 0.0: return Vector3(q.x, sky_floor_y - .25, q.y)   # the toe, under the floor's dust: no lip to trip on
	var top := MHSiteTerrain.height(q.x, q.y) if t >= 1.0 else lerpf(sky_floor_y, sky_rim_y + .05, smoothstep(0.0, 1.0, t) * .35 + t * .65)
	return Vector3(q.x, maxf(top, sky_floor_y), q.y)

func _build_sky_scramble() -> void:
	if is_inf(sky_centre.x) or sky_rim_y - sky_floor_y < 3.0: return
	var root := Node3D.new()
	root.name = "SkylightScramble"
	add_child(root)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	root.add_child(body)
	var rock: Material = PIT_WALLS._material(PIT_WALLS.LIP_ALBEDO, PIT_WALLS.LIP_NORMAL)   # the lip's gravel: rubble
	var boulder_scene: PackedScene = load("res://assets/models/loop/chunk_basalt.glb") if ResourceLoader.exists("res://assets/models/loop/chunk_basalt.glb") else null
	var thick := .7
	for i in range(-1, SCRAMBLE_STEPS):
		var a := scramble_point(float(i) / SCRAMBLE_STEPS)
		var b := scramble_point(float(i + 1) / SCRAMBLE_STEPS)
		var along := b - a
		var length := along.length() + .35   # overlapping, so the joins don't catch a boot
		var forward := along.normalized()
		var side := forward.cross(Vector3.UP).normalized()
		var up := side.cross(forward).normalized()
		var basis := Basis(side, up, -forward)
		var centre := (a + b) * .5 - up * thick * .5
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(SCRAMBLE_WIDTH, thick, length)
		shape.shape = box
		shape.transform = Transform3D(basis, centre)
		body.add_child(shape)
		var mesh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(SCRAMBLE_WIDTH + .3, thick + .5, length)
		mesh.mesh = bm
		mesh.material_override = rock
		mesh.transform = Transform3D(basis, centre - up * .25)
		root.add_child(mesh)
		# Fallen roof blocks along the inside edge, and a few half-buried in the
		# ramp itself (only their tops show: nothing to trip on). Basalt chunks.
		if boulder_scene == null: continue
		var inward := _inward_sign(a, side)
		for k in 3:
			var block: Node3D = boulder_scene.instantiate()
			var h := float((i * 7 + k * 3) % 5) / 4.0
			var s := (4.0 + 4.0 * h) if k == 0 else (2.5 + 2.0 * h)
			var at := a.lerp(b, .25 + .35 * k)
			if k == 0: at += side * (SCRAMBLE_WIDTH * .5 + .25) * inward + Vector3(0, -.05, 0)   # the edge
			else: at += side * (float(k) - 1.5) * .6 - up * (.12 * s)                     # sunk in the ramp
			block.transform = Transform3D(Basis(Vector3.UP, float(i * 3 + k) * 1.7) * Basis(Vector3.RIGHT, .3 * h).scaled(Vector3.ONE * s), at)
			root.add_child(block)

## Which way along `side` points into the hole, from point a.
func _inward_sign(a: Vector3, side: Vector3) -> float:
	var to_middle := Vector3(sky_centre.x - a.x, 0.0, sky_centre.y - a.z)
	return 1.0 if side.dot(to_middle) > 0.0 else -1.0

func _read_layout() -> void:
	var file := FileAccess.open("res://data/region_layout.json", FileAccess.READ)
	if file == null: return
	var layout: Variant = JSON.parse_string(file.get_as_text())
	if not (layout is Dictionary): return
	for form in (layout as Dictionary).get("landforms", []):
		if str(form.get("id", "")) == "tube_skylight":
			sky_radius = Vector2(float(form.get("radius", 5.0)), float(form.get("radius_z", form.get("radius", 4.0))))
			continue
		if str(form.get("id", "")) != "collapse_pit": continue
		radius = Vector2(float(form.get("radius", 13.0)), float(form.get("radius_z", form.get("radius", 10.0))))
		var ledge: Dictionary = form.get("ledge", {})
		if not ledge.is_empty():
			ledge_x = Vector2(float(ledge.x[0]), float(ledge.x[1]))
			ledge_from = float(ledge.from_z)

# ---------- where things are ----------

## How far out from the middle a point is, in pit radii (1 at the rim).
func e_at(p: Vector2) -> float:
	if model_mode:
		var m := to_model(p) - M_MIDDLE
		return sqrt(pow(m.x / M_RADIUS.x, 2.0) + pow(m.y / M_RADIUS.y, 2.0))
	var d := p - centre
	return sqrt(pow(d.x / radius.x, 2.0) + pow(d.y / radius.y, 2.0))

## The same for the skylight (1 at its rim).
func sky_e(p: Vector2) -> float:
	if is_inf(sky_centre.x): return INF
	var d := p - sky_centre
	return sqrt(pow(d.x / sky_radius.x, 2.0) + pow(d.y / sky_radius.y, 2.0))

## Which hole a point belongs to: {centre, rim_y, e} for the skylight when
## you're at it, else the Collapse pit's.
func hole_at(p: Vector2) -> Dictionary:
	if sky_e(p) < 2.0: return {"centre": sky_centre, "rim_y": sky_rim_y, "e": sky_e(p)}
	return {"centre": centre, "rim_y": rim_y, "e": e_at(p)}

## Whether you're down in either hole (below its rim, inside it).
func below_rim(at: Vector3) -> bool:
	var hole := hole_at(Vector2(at.x, at.z))
	return not is_inf((hole.centre as Vector2).x) and at.y < float(hole.rim_y) - 2.5 and float(hole.e) < 1.7

func _angle(p: Vector2) -> float:
	var d := p - centre
	return atan2(d.y, d.x)

## A point on the rim at angle a (radians, 0 east), pushed out by `out` pit radii.
func rim_point(a: float, out := 1.0) -> Vector2:
	return centre + Vector2(cos(a) * radius.x, sin(a) * radius.y) * out

func _rim_height(a: float) -> float:
	var p := rim_point(a, 1.25)
	return MHSiteTerrain.height(p.x, p.y)

func in_east(p: Vector2) -> bool:
	return absf(_angle(p)) < SECTOR

func in_west(p: Vector2) -> bool:
	return absf(wrapf(_angle(p) - PI, -PI, PI)) < SECTOR

## What a point is: "overhang", "east_lip", "west_lip", "rim", "ledge",
## "slope", "floor", "tube" or "" (away from the pit).
func zone_at(p: Vector2, y := NAN) -> String:
	if is_inf(centre.x): return ""
	if not is_inf(sky_centre.x):
		var se := sky_e(p)
		if se < 1.0: return "sky_floor"
		if se < 1.5: return "sky_lip"
		if se < 1.7: return "sky_rim"
	var d := p - centre
	var e := e_at(p)
	var mouth := tube_mouth()
	if mouth != Vector3.INF and Vector2(mouth.x, mouth.z).distance_to(p) < 3.0 and (is_nan(y) or y < floor_y + 2.0): return "tube"
	if model_mode: return _model_zone(p, y)
	if absf(d.x) < 4.8 and d.y < -radius.y * .3 and e < 2.1 and (is_nan(y) or y < rim_y - .8): return "slope"
	if e < 1.0:
		if in_east(p) and e >= OVERHANG_IN and _slab != null and (is_nan(y) or y > rim_y - 1.5): return "overhang"
		if d.y > ledge_from and d.x > ledge_x.x and d.x < ledge_x.y and (is_nan(y) or absf(y - ledge_y) < 1.5): return "ledge"
		return "floor"
	if e < 1.45 and in_east(p) and CRUMBLING_LIP: return "east_lip"
	if e < 1.45 and in_west(p): return "west_lip"
	if e < 1.6: return "rim"
	return ""

## What the hammer finds here: "solid" (it rings: an anchor holds), "loose"
## (it thuds), "dust" (no rock to strike) or "" (away from the pit).
func rock_at(p: Vector2, y := NAN) -> String:
	match zone_at(p, y):
		"west_lip", "ledge", "sky_lip": return "solid"
		"ramp": return "loose"
		"overhang", "east_lip", "rim", "slope", "floor", "tube", "sky_floor", "sky_rim": return "loose"
	return ""

## The tube's mouth (site metres, its floor), or INF.
func tube_mouth() -> Vector3:
	for cave in MHCaves.caves():
		if str(cave.id) == "pit_tube" and (cave.points as PackedVector3Array).size() > 0: return (cave.points as PackedVector3Array)[0]
	return Vector3.INF

func tube() -> Dictionary:
	for cave in MHCaves.caves():
		if str(cave.id) == "pit_tube": return cave
	return {}

## Whether a point on the south wall is in the pale band (for the corer and
## GAR-Y's lamp).
func in_band(at: Vector3) -> bool:
	var p := Vector2(at.x, at.z)
	if model_mode:
		var m := to_model(p)
		return m.x > M_BAND_X.x - .4 and m.x < M_BAND_X.y + .4 and m.y > -18.0 and m.y < -12.0 and at.y > floor_y + BAND.x - .4 and at.y < floor_y + BAND.y + .4
	var d := p - centre
	return not is_inf(centre.x) and d.y > 2.0 and d.x > ledge_x.x and d.x < ledge_x.y and e_at(p) < 1.3 and at.y > floor_y + BAND.x - .4 and at.y < floor_y + BAND.y + .4

## The clean ice in the skylight's floor (its north side, where the tube runs on).
func in_sky_ice(at: Vector3) -> bool:
	var p := Vector2(at.x, at.z)
	return not is_inf(sky_centre.x) and sky_e(p) < 1.25 and (p - sky_centre).y < -sky_radius.y * .2 and at.y < sky_floor_y + 1.9

func sky_depth() -> float:
	return sky_rim_y - sky_floor_y

## How far below the rim the band is (the Lab's depth for its sample).
func band_depth() -> float:
	return rim_y - (floor_y + (BAND.x + BAND.y) * .5)

## Sensor facts about a point (GAR-Y's investigate, pit-prototype §2): what
## his lamp, mast and radar show, never what it means.
func observe(at: Vector3) -> Array:
	var p := Vector2(at.x, at.z)
	match zone_at(p, at.y):
		"overhang", "east_lip": return ["Rim overhangs about %.0f m." % ((1.0 - OVERHANG_IN) * radius.x), "Fine cracks along the edge. Grit trickling."]
		"west_lip": return ["Bare layered rock to the edge."] if not model_mode else ["Bare layered rock to the edge. A stepped drop of about %.0f m to the floor." % (rim_y - floor_y)]
		"ramp": return ["A ramp of broken crust, winding down to the floor.", "Firm enough for wheels."]
		"sky_lip", "sky_rim": return ["A small hole in the plain, about %.0f m across." % (sky_radius.x * 2.0), "Thin roof rock at the edge, about %.0f m down to the floor." % sky_depth()]
		"sky_floor": return ["Floor about %.0f m down. A bright, glassy layer low in its north side." % sky_depth(), "Radar: open void running on both ways under the floor's edge."]
		"ledge": return ["Shelf, about %.0f m down. Rock floor." % (rim_y - ledge_y), "Pale band in the wall below it, just above the pit floor."]
		"slope": return ["Loose rubble. Slope about 35°."] if not model_mode else ["Loose bank, too steep to drive."]
		"tube": return ["Opening at the floor. About 1 m high.", "Runs on north-west."]
		"floor": return ["Rubble floor. Walls sheer all round." + (" Opening low in the north-west wall." if tube_mouth() != Vector3.INF else "")] if not model_mode else ["Rubble floor under a stepped scarp." + (" Opening low in the scarp, running north-west." if tube_mouth() != Vector3.INF else ""), "A ramp winds up the far side."]
		"rim": return ["Crumbly crust near the edge."]
	return []

# ---------- the overhang ----------

func _process(delta: float) -> void:
	_watch_tube(delta)
	_watch_skylight(delta)
	if is_inf(centre.x) or broken or _sliding or world == null or _slab == null: return
	var player: Node3D = world.get("player")
	if player == null or bool(player.get_meta("driving", false)) or bool(player.get_meta("riding", false)): return
	var p := Vector2(player.global_position.x, player.global_position.z)
	if player.global_position.y < rim_y - 2.0: return
	var e := 0.0
	if model_mode:
		# Past the scarp's edge (model metres, + over the drop): warned from 2 m back, it goes 0.4 m out.
		var out := _slab_out(p)
		if out < -2.0:
			_warned = 0.0
			return
		e = remap(out, -2.0, .4, WARN_E, BREAK_E)
	else:
		if not in_east(p): return
		e = e_at(p)
		if e > WARN_E:
			_warned = 0.0
			return
	# Within about 3 m: it tells you first (pit-prototype §5).
	player.set_meta("unsteady_until", Time.get_ticks_msec() + 400)
	player.set_meta("unsteady", clampf((WARN_E - e) / (WARN_E - BREAK_E), .3, 1.0))
	if _warned == 0.0:
		_say("The ground's creaking under me. Cracks opening at the edge.")
	_warned += delta
	_creak -= delta
	if _creak <= 0.0:
		_creak = randf_range(.7, 1.4)
		MHAudio.sfx_at("land", player, -12.0, randf_range(.4, .55))
		_grit(player)
	if e <= BREAK_E: _give_way(player)

# ---------- the skylight tube (docs/archive/design-notes/pit-prototype.md §9) ----------

const CHOKE_NEAR := 9.0
const SUIT := preload("res://scripts/suit.gd")
var _tube_wait := 0.0
var _choke_told := false
var _tube_deep := false
var quake_done := false   # the night quake has opened the choke

## The built caves (scripts/caves.gd, built with the terrain), if they're up yet.
func _caves_node() -> Node:
	var tree := world.get_tree() if world != null and world.is_inside_tree() else null
	if tree == null: return null
	return tree.root.find_child("Caves", true, false)

## The night quake (§9, decided 29 Nov): once you've reached the choke and
## chipped the vein, the first time it's dark and you're out of every cave the
## ground shakes, and the choke slumps open. It wakes you if you're asleep;
## you find it open in the morning.
func quake_armed() -> bool:
	return _choke_told and not quake_done and MHSamples.has_sample("rock", "magnetic_vein")

func night_quake() -> void:
	quake_done = true
	var weather: Node = world.get("site_weather")
	if weather != null and weather.has_method("marsquake"): weather.marsquake()
	var caves := _caves_node()
	if caves != null: caves.open_gate("tube_choke")
	elif not MHCaves.open_gates.has("tube_choke"): MHCaves.open_gates.append("tube_choke")
	var notes: Node = world.get("notes")
	if notes != null: notes.think("tube_quake")
	var sleep: Node = world.get("sleep")
	if sleep != null and bool(sleep.get("asleep")): sleep.wake("quake")

## Twice a second while you're in the skylight tube: the dark, the swinging
## compass, the warm vein and the choke each raise a thought; walking back
## out into the light settles what you saw.
func _watch_tube(delta: float) -> void:
	_tube_wait -= delta
	if _tube_wait > 0.0 or world == null: return
	_tube_wait = .5
	var player: Node3D = world.get("player")
	var notes: Node = world.get("notes")
	if player == null or notes == null: return
	var at := player.global_position
	var cave := MHCaves.cave_at(at)
	if cave.is_empty() and quake_armed() and MHGame.sunlight_fraction < SUIT.COLD_SUN: night_quake()
	if str(cave.get("id", "")) != "skylight_tube":
		if _tube_deep and cave.is_empty():
			_tube_deep = false
			for id in ["tube_dark", "tube_open", "tube_deep"]: if notes.is_open(id): notes.answer(id)
			if _choke_told and notes.is_open("tube_choke"): notes.answer("tube_choke")
			if quake_done and notes.is_open("tube_quake") and notes.is_settled("tube_open"): notes.answer("tube_quake")
		return
	var dark := MHCaves.darkness(at)
	if dark > .6 and not notes.is_settled("tube_dark"):
		if not notes.is_open("tube_dark"): notes.think("tube_dark")
		if dark > .95 and MHCaves._locate(cave, Vector2(at.x, at.z)).along > 40.0:
			notes.think("tube_dark", "deep")
			_tube_deep = true
	var pull := MHCaves.magnetism(at)
	if pull > .3 and not notes.is_settled("tube_compass"):
		if not notes.is_open("tube_compass"): notes.think("tube_compass")
		if pull > .8: notes.think("tube_compass", "vein")
	if notes.is_open("tube_compass") and MHSamples.has_sample("rock", "magnetic_vein"):
		notes.answer("tube_compass")
	if not _choke_told:
		for gate in cave.get("gates", []):
			if MHCaves.open_gates.has(gate.id): continue
			var line: PackedVector2Array = gate.points
			if line[line.size() / 2].distance_to(Vector2(at.x, at.z)) < CHOKE_NEAR:
				_choke_told = true
				_tube_deep = true
				_say("Cold air is moving through the gaps in the rubble. The tube goes on past this.")
				if not notes.is_settled("tube_choke"): notes.think("tube_choke")
	# The choke after the quake, and the warm floor past it.
	for gate in cave.get("gates", []):
		if not MHCaves.open_gates.has(gate.id) or notes.is_settled("tube_open") or notes.is_open("tube_open"): continue
		var line: PackedVector2Array = gate.points
		if line[line.size() / 2].distance_to(Vector2(at.x, at.z)) < CHOKE_NEAR:
			_tube_deep = true
			notes.think("tube_open")
	if MHCaves.warmth(at) > .7 and not notes.is_settled("tube_deep") and not notes.is_open("tube_deep"):
		_tube_deep = true
		notes.think("tube_deep")

func _say(text: String) -> void:
	var hud: Node = world.get("explore_hud")
	if hud != null and hud.has_method("show_equipment_note"): hud.show_equipment_note("Suit: ground", text)

## A trickle of grit over the edge where you stand.
func _grit(player: Node3D) -> void:
	var at := Vector2(player.global_position.x, player.global_position.z)
	var out := (at - centre).normalized()
	if model_mode: out = (at - to_site(Vector2(to_model(at).x, -10.0))).normalized()
	for i in 3:
		var stone := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3.ONE * randf_range(.04, .09)
		stone.mesh = box
		stone.material_override = MHPalette.ground_rock_material()
		add_child(stone)
		var from := at - out * randf_range(.3, 1.4) + Vector2(-out.y, out.x) * randf_range(-1.0, 1.0)
		stone.global_position = Vector3(from.x, rim_y, from.y)
		var t := create_tween()
		t.tween_property(stone, "global_position", Vector3(from.x - out.x * .8, floor_y + .1, from.y - out.y * .8), randf_range(.8, 1.2)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(stone.queue_free)

## The lip goes: you slide down the rubble to the floor, shaken, the suit
## scuffed. No blackout; you can scramble out or rope out.
func _give_way(player: Node3D) -> void:
	broken = true
	_sliding = true
	MHAudio.sfx_at("rockfall", player, -2.0, 1.0)
	if _slab != null:
		var t := create_tween()
		t.tween_property(_slab, "position:y", _slab.position.y - (rim_y - floor_y), .9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(_slab.queue_free)
		_slab = null
	player.set_meta("ui_freeze", true)
	var at := Vector2(player.global_position.x, player.global_position.z)
	var down := centre + (at - centre).normalized() * radius.x * .55
	var land := Vector3(down.x, MHSiteTerrain.height(down.x, down.y) + 1.0, down.y)
	if model_mode:
		down = to_site(Vector2(clampf(to_model(at).x, 30.0, 33.0), -12.5))
		land = Vector3(down.x, floor_y + 1.0, down.y)
	var slide := create_tween()
	slide.tween_property(player, "global_position", land, 1.4).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await slide.finished
	if is_instance_valid(player):
		if player is CharacterBody3D: (player as CharacterBody3D).velocity = Vector3.ZERO
		player.set_meta("ui_freeze", false)
	_sliding = false
	var suit: Node = world.get("suit")
	if suit != null and suit.has_method("scuff"): suit.scuff()
	var weather: Node = world.get("weather")
	if weather != null: weather.toast("The lip gave way", "You slid down the rubble to the pit floor. Shaken, the suit scuffed but holding. " + ("The ramp up the far side is a way out, or a rope." if model_mode else "The slope to the north is a way out, or a rope."), MHStyle.WARN)
	get_tree().call_group("pit_listeners", "pit_lip_broke")

## The slab over the undercut: crust at the rim's height, reaching in over
## the hole, solid to walk on (until it isn't).
func _build_slab() -> void:
	if model_mode:
		_build_model_slab()
		return
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 18
	var rings := [OVERHANG_IN, .88, .97, 1.1]
	var top: Array = []
	for i in steps + 1:
		var a := -SECTOR + 2.0 * SECTOR * i / steps
		var row: Array = []
		var h := _rim_height(a)
		for k in rings.size():
			var q := rim_point(a, rings[k])
			var y := h - .05 - (.08 if k == 0 else 0.0)
			row.append(Vector3(q.x, y, q.y))
		top.append(row)
	var thick := .7
	for i in steps:
		for k in rings.size() - 1:
			var a: Vector3 = top[i][k]; var b: Vector3 = top[i + 1][k]; var c: Vector3 = top[i + 1][k + 1]; var d: Vector3 = top[i][k + 1]
			for tri in [[a, b, c], [a, c, d]]:
				for v in tri: st.add_vertex(v)
			for tri in [[a + Vector3.DOWN * thick, c + Vector3.DOWN * thick, b + Vector3.DOWN * thick], [a + Vector3.DOWN * thick, d + Vector3.DOWN * thick, c + Vector3.DOWN * thick]]:
				for v in tri: st.add_vertex(v)
		# The broken front edge, facing into the pit.
		var e0: Vector3 = top[i][0]; var e1: Vector3 = top[i + 1][0]
		for tri in [[e0, e0 + Vector3.DOWN * thick, e1 + Vector3.DOWN * thick], [e0, e1 + Vector3.DOWN * thick, e1]]:
			for v in tri: st.add_vertex(v)
	st.generate_normals()
	st.commit(mesh)
	var body := StaticBody3D.new()
	body.name = "Overhang"
	var view := MeshInstance3D.new()
	view.mesh = mesh
	# The same rock as the pit's faces (scripts/pit_walls.gd) when they're built.
	view.material_override = PIT_WALLS._material(PIT_WALLS.LIP_ALBEDO, PIT_WALLS.LIP_NORMAL)
	body.add_child(view)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)
	_slab = body

# ---------- the band, the skirt ----------

## The pale band: a strip along the south wall over the ledge.
func _build_band() -> void:
	if model_mode:
		_build_model_band()
		return
	# Painted on the south wall where it rises through the band's heights:
	# the wall's a steep slope (a heightmap), not a sheer face, so each edge
	# of the strip sits where the ground reaches that height.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 32
	var rows := 4
	var grid: Array = []
	for i in steps + 1:
		var x := lerpf(ledge_x.x + .5, ledge_x.y - .5, float(i) / steps)
		var column: Array = []
		for j in rows + 1:
			var y := floor_y + lerpf(BAND.x, BAND.y, float(j) / rows) + .12 * sin(i * 1.3 + j)
			column.append(_wall_at(x, y))
		grid.append(column)
	for i in steps:
		for j in rows:
			var a: Vector3 = grid[i][j]; var b: Vector3 = grid[i + 1][j]; var c: Vector3 = grid[i + 1][j + 1]; var d: Vector3 = grid[i][j + 1]
			if a == Vector3.INF or b == Vector3.INF or c == Vector3.INF or d == Vector3.INF: continue
			for tri in [[a, c, b], [a, d, c]]:
				for v in tri: st.add_vertex(v)
	st.generate_normals()
	var view := MeshInstance3D.new()
	view.name = "IceBand"
	view.mesh = st.commit()
	var material := _ice_band_material()
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)

## The point on the south wall at this x (from the centre) where the ground
## reaches height y, a few centimetres proud of it; INF if it never does.
func _wall_at(x: float, y: float) -> Vector3:
	var z := 1.0
	while z < radius.y * 1.4:
		var p := centre + Vector2(x, z)
		if MHSiteTerrain.height(p.x, p.y) >= y:
			return Vector3(p.x, y, p.y - .06)
		z += .05
	return Vector3.INF

## The clean ice: a glassy patch on the skylight's north wall, low down.
func _build_sky_ice() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 12
	var rows := 3
	var grid: Array = []
	for i in steps + 1:
		var x := lerpf(-sky_radius.x * .7, sky_radius.x * .7, float(i) / steps)
		var column: Array = []
		for j in rows + 1:
			var y := sky_floor_y + lerpf(.2, 1.6, float(j) / rows)
			var z := -.5
			var spot := Vector3.INF
			while z > -sky_radius.y * 1.4:
				var p := sky_centre + Vector2(x, z)
				if MHSiteTerrain.height(p.x, p.y) >= y:
					spot = Vector3(p.x, y, p.y + .06)
					break
				z -= .05
			column.append(spot)
		grid.append(column)
	for i in steps:
		for j in rows:
			var a: Vector3 = grid[i][j]; var b: Vector3 = grid[i + 1][j]; var c: Vector3 = grid[i + 1][j + 1]; var d: Vector3 = grid[i][j + 1]
			if a == Vector3.INF or b == Vector3.INF or c == Vector3.INF or d == Vector3.INF: continue
			for tri in [[a, b, c], [a, c, d]]:
				for v in tri: st.add_vertex(v)
	st.generate_normals()
	var view := MeshInstance3D.new()
	view.name = "SkylightIce"
	view.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.resource_name = "ice_clean"
	material.albedo_color = Color("#DCE8EC")
	material.roughness = .25
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)

# ---------- the full pit model (§12) ----------

func _load_bake(path: String) -> bool:
	var file := FileAccess.open("res://" + path.trim_prefix("res://"), FileAccess.READ)
	if file == null: return false
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not (data is Dictionary) or not ResourceLoader.exists(str((data as Dictionary).get("model", ""))): return false
	_bake = data
	return true

## Site metres (x, z) into model space (x, z), and back.
func to_model(p: Vector2) -> Vector2:
	var d := p - Vector2(_m_origin.x, _m_origin.z)
	var c := cos(_m_yaw)
	var s := sin(_m_yaw)
	return Vector2(d.x * c - d.y * s, d.x * s + d.y * c)

func to_site(m: Vector2) -> Vector2:
	var c := cos(_m_yaw)
	var s := sin(_m_yaw)
	return Vector2(_m_origin.x + m.x * c + m.y * s, _m_origin.z - m.x * s + m.y * c)

## The model's surface under a model-space point, from above (0 at the rim, -12
## on the floor), or NAN off the model. Bilinear where all four samples exist.
func model_h(m: Vector2) -> float:
	if _bake.is_empty(): return NAN
	var step := float(_bake.step)
	var fx := (m.x - float(_bake.origin[0])) / step
	var fz := (m.y - float(_bake.origin[1])) / step
	var i := floori(fx)
	var j := floori(fz)
	var size: Array = _bake.size
	if i < 0 or j < 0 or i >= int(size[0]) - 1 or j >= int(size[1]) - 1: return NAN
	var seen: Array = _bake.seen
	var a: Variant = seen[j][i]; var b: Variant = seen[j][i + 1]; var c: Variant = seen[j + 1][i]; var d: Variant = seen[j + 1][i + 1]
	if a == null or b == null or c == null or d == null:
		var near: Variant = seen[roundi(fz)][roundi(fx)]
		return NAN if near == null else float(near)
	var tx := fx - i
	var tz := fz - j
	return lerpf(lerpf(float(a), float(b), tx), lerpf(float(c), float(d), tx), tz)

## What a point is on the full pit: "overhang" / "east_lip" (the crust over the
## scarp's east end), "west_lip" (the scarp's bare top: a rope's place),
## "rim", "ramp" (gentle enough for wheels), "slope" (the steep banks), "floor".
func _model_zone(p: Vector2, y: float) -> String:
	var m := to_model(p)
	var h := model_h(m)
	var high := is_nan(y) or y > rim_y - 1.5
	if _slab != null and m.x > M_SLAB_X.x and m.x < M_SLAB_X.y and high:
		var out := m.y - _edge_z(m.x)
		if out > -.5 and out < 1.6: return "overhang"
		if out > -2.5 and out <= -.5: return "east_lip"
	# Behind the scarp's top over the buttress: solid rock, a rope's place (the
	# ground right at the edge is pressed under the model, too steep to rig on).
	if (is_nan(h) or h > -1.0) and m.x > M_ANCHOR_X.x and m.x < M_ANCHOR_X.y and m.y < -16.0 and m.y > -24.0: return "west_lip"
	if is_nan(h): return "rim" if e_at(p) < 1.6 else ""
	if h < -10.8: return "floor"
	if h > -1.0:
		if m.x > M_ANCHOR_X.x and m.x < M_ANCHOR_X.y and m.y < -16.0: return "west_lip"
		return "rim"
	var gx := model_h(m + Vector2(.6, 0)) - model_h(m - Vector2(.6, 0))
	var gz := model_h(m + Vector2(0, .6)) - model_h(m - Vector2(0, .6))
	if is_nan(gx) or is_nan(gz): return "slope"
	return "ramp" if Vector2(gx, gz).length() / 1.2 < .5 else "slope"

## Where the scarp's top edge is at model x: the first point, coming from
## behind the rim, where the surface drops a metre and a half below it.
var _edges := {}
func _edge_z(x: float) -> float:
	var key := roundi(x * 2.0)
	if _edges.has(key): return float(_edges[key])
	var z := -23.0
	while z < -12.0:
		var h := model_h(Vector2(key * .5, z))
		if not is_nan(h) and h < -1.5: break
		z += .1
	_edges[key] = z
	return z

## How far past the scarp's edge a point is over the crust (model metres; + over the drop).
func _slab_out(p: Vector2) -> float:
	if _slab == null: return -INF
	var m := to_model(p)
	if m.x < M_SLAB_X.x or m.x > M_SLAB_X.y: return -INF
	return m.y - _edge_z(m.x)

func _build_model() -> void:
	var model := (load(str(_bake.model)) as PackedScene).instantiate() as Node3D
	model.name = "PitModel"
	model.position = _m_origin
	model.rotation.y = _m_yaw
	add_child(model)
	PIT_WALLS.model_pit = self
	_tint_model(model)
	_skin_from_ground.call_deferred(model, 0)
	_cut_mouth(model)
	_clear_lane(model)
	for body in model.find_children("*", "CollisionObject3D", true, false):
		(body as CollisionObject3D).collision_layer = 1
		(body as CollisionObject3D).collision_mask = 0
		for holder in body.find_children("*", "CollisionShape3D", true, false):
			var shape := (holder as CollisionShape3D).shape
			if shape is ConcavePolygonShape3D: (shape as ConcavePolygonShape3D).backface_collision = true

## GAR-Y's tube leaves the scarp: the scarp's faces in front of its mouth come
## out (meshes and collision), so the tube's portal and lining show through.
func _cut_mouth(model: Node3D) -> void:
	var box := AABB(M_MOUTH + Vector3(-1.5, .12, -3.5), Vector3(3.0, 1.6, 4.0))
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var instance := m as MeshInstance3D
		if instance.mesh == null: continue
		var xform := _model_space(instance, model)
		var cut := ArrayMesh.new()
		var changed := false
		for s in instance.mesh.get_surface_count():
			var arrays := instance.mesh.surface_get_arrays(s)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vertices.size()))
			var kept := PackedInt32Array()
			for t in range(0, index.size(), 3):
				var centre := xform * ((vertices[index[t]] + vertices[index[t + 1]] + vertices[index[t + 2]]) / 3.0)
				if box.has_point(centre):
					changed = true
					continue
				kept.append(index[t]); kept.append(index[t + 1]); kept.append(index[t + 2])
			arrays[Mesh.ARRAY_INDEX] = kept
			cut.add_surface_from_arrays(instance.mesh.surface_get_primitive_type(s), arrays)
			cut.surface_set_material(s, instance.mesh.surface_get_material(s))
		if changed: instance.mesh = cut
	for h in model.find_children("*", "CollisionShape3D", true, false):
		var holder := h as CollisionShape3D
		if not (holder.shape is ConcavePolygonShape3D): continue
		var xform := _model_space(holder, model)
		var faces := (holder.shape as ConcavePolygonShape3D).get_faces()
		var kept := PackedVector3Array()
		for t in range(0, faces.size(), 3):
			if box.has_point(xform * ((faces[t] + faces[t + 1] + faces[t + 2]) / 3.0)): continue
			kept.append(faces[t]); kept.append(faces[t + 1]); kept.append(faces[t + 2])
		(holder.shape as ConcavePolygonShape3D).set_faces(kept)

static func _model_space(node: Node, model: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	while node != null and node != model:
		if node is Node3D: xform = (node as Node3D).transform * xform
		node = node.get_parent()
	return xform

## The crust over the scarp's east end: from a metre behind the edge out 1.4 m
## over the drop, at the rim's height.
func _build_model_slab() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thick := .6
	var top: Array = []
	var steps := 12
	for i in steps + 1:
		var x := lerpf(M_SLAB_X.x, M_SLAB_X.y, float(i) / steps)
		var edge := _edge_z(x)
		var back := model_h(Vector2(x, edge - 1.0))
		var y := rim_y + maxf(0.0 if is_nan(back) else back, 0.0) + .06
		var row: Array = []
		for out: float in [-1.2, -.4, .6, 1.4]:
			var ragged := .25 * sin(x * 2.3) if out > 1.0 else 0.0
			var q := to_site(Vector2(x, edge + out + ragged))
			row.append(Vector3(q.x, y, q.y))
		top.append(row)
	for i in steps:
		for k in 3:
			var a: Vector3 = top[i][k]; var b: Vector3 = top[i + 1][k]; var c: Vector3 = top[i + 1][k + 1]; var d: Vector3 = top[i][k + 1]
			var dn := Vector3.DOWN * thick
			for tri in [[a, c, b], [a, d, c], [a + dn, b + dn, c + dn], [a + dn, c + dn, d + dn]]:
				for v in tri: st.add_vertex(v)
		# The broken front edge, facing into the pit.
		var e0: Vector3 = top[i][3]; var e1: Vector3 = top[i + 1][3]
		for tri in [[e0, e1 + Vector3.DOWN * thick, e0 + Vector3.DOWN * thick], [e0, e1, e1 + Vector3.DOWN * thick]]:
			for v in tri: st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var body := StaticBody3D.new()
	body.name = "Overhang"
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = PIT_WALLS._material(PIT_WALLS.LIP_ALBEDO, PIT_WALLS.LIP_NORMAL)
	body.add_child(view)
	var shape := CollisionShape3D.new()
	var tri := mesh.create_trimesh_shape()
	tri.backface_collision = true
	shape.shape = tri
	body.add_child(shape)
	add_child(body)
	_slab = body

## The pale ice-cemented band low in the scarp, east of the tube's mouth.
func _build_model_band() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 24
	var rows := 4
	var grid: Array = []
	for i in steps + 1:
		var x := lerpf(M_BAND_X.x, M_BAND_X.y, float(i) / steps)
		var column: Array = []
		for j in rows + 1:
			var y := floor_y + lerpf(BAND.x, BAND.y, float(j) / rows) + .12 * sin(i * 1.3 + j)
			column.append(_scarp_at(x, y))
		grid.append(column)
	for i in steps:
		for j in rows:
			var a: Vector3 = grid[i][j]; var b: Vector3 = grid[i + 1][j]; var c: Vector3 = grid[i + 1][j + 1]; var d: Vector3 = grid[i][j + 1]
			if a == Vector3.INF or b == Vector3.INF or c == Vector3.INF or d == Vector3.INF: continue
			for tri in [[a, c, b], [a, d, c]]:
				for v in tri: st.add_vertex(v)
	st.generate_normals()
	var view := MeshInstance3D.new()
	view.name = "IceBand"
	view.mesh = st.commit()
	var material := _ice_band_material()
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)

## The point on the scarp at model x where its face reaches height y (site
## metres), a few centimetres proud of it towards the floor; INF if it doesn't.
func _scarp_at(x: float, y: float) -> Vector3:
	var z := -12.5
	while z > -20.0:
		var h := model_h(Vector2(x, z))
		if not is_nan(h) and rim_y + h >= y:
			var q := to_site(Vector2(x, z + .08))
			return Vector3(q.x, y, q.y)
		z -= .04
	return Vector3.INF

## A spot in the band (for tests and GAR-Y's lamp): the middle of it.
func band_spot() -> Vector3:
	if model_mode: return _scarp_at((M_BAND_X.x + M_BAND_X.y) * .5, floor_y + (BAND.x + BAND.y) * .5)
	return _wall_at(-3.0, floor_y + 1.3)

## The model's dust and talus came pale beside the plain's ground, a light ring
## round the pit (29 Nov): they're tinted towards it. Rock is left as authored.
const M_TINT := {"Regolith": Color(0.84, 0.69, 0.60), "Talus": Color(0.84, 0.70, 0.62)}
func _tint_model(model: Node3D) -> void:
	var done := {}
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var instance := m as MeshInstance3D
		if instance.mesh == null: continue
		for s in instance.mesh.get_surface_count():
			var material := instance.get_active_material(s) as BaseMaterial3D
			if material == null: continue
			for key: String in M_TINT:
				if not material.resource_name.ends_with(key): continue
				if not done.has(material): done[material] = _tinted(material, M_TINT[key])
				instance.set_surface_override_material(s, done[material])

static func _tinted(material: BaseMaterial3D, tint: Color) -> BaseMaterial3D:
	var copy := material.duplicate() as BaseMaterial3D
	copy.albedo_color = material.albedo_color * tint
	return copy

## Better than a tint (29 Nov playtest: the pit still didn't match the dirt
## round it): the model's dust and talus take the plain's own ground, the same
## texture, scale and colour-map tint Terrain3D draws just outside the rim,
## laid on in world space so its grain runs on across the join. Waits for the
## region's ground to be imported; the tint stays if it never is.
func _skin_from_ground(model: Node3D, tries: int) -> void:
	if not is_instance_valid(model): return
	var found := get_tree().root.find_children("*", "Terrain3D", true, false)
	var terrain: Terrain3D = found[0] if not found.is_empty() else null
	var ready := terrain != null and terrain.data != null and terrain.assets != null and not is_nan(terrain.data.get_height(Vector3(_m_origin.x, 0, _m_origin.z)))
	if not ready:
		if tries < 40: get_tree().create_timer(.25).timeout.connect(_skin_from_ground.bind(model, tries + 1))
		return
	# The ground on a ring just outside the rim: its commonest texture, its average tint.
	var counts := {}
	var tint := Color(0, 0, 0)
	var n := 0
	for k in 16:
		var a := TAU * k / 16.0
		var m := M_MIDDLE + Vector2(cos(a) * (M_RADIUS.x + 7.0), sin(a) * (M_RADIUS.y + 7.0))
		var q := to_site(m)
		var at := Vector3(q.x, 0, q.y)
		var id := terrain.data.get_control_base_id(at)
		counts[id] = int(counts.get(id, 0)) + 1
		tint += terrain.data.get_color(at)
		n += 1
	var best := -1
	for id in counts:
		if best < 0 or int(counts[id]) > int(counts[best]): best = id
	var asset: Terrain3DTextureAsset = terrain.assets.get_texture_asset(best)
	if asset == null or asset.albedo_texture == null: return
	tint = tint / float(n)
	var skin := StandardMaterial3D.new()
	skin.resource_name = "pit_ground_" + asset.name
	skin.albedo_texture = asset.albedo_texture
	skin.albedo_color = Color(tint.r, tint.g, tint.b) * asset.albedo_color
	if asset.normal_texture != null:
		skin.normal_enabled = true
		skin.normal_texture = asset.normal_texture
	skin.roughness = .95
	skin.uv1_triplanar = true
	skin.uv1_world_triplanar = true
	skin.uv1_scale = Vector3.ONE * asset.uv_scale
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var instance := mesh as MeshInstance3D
		if instance.mesh == null: continue
		for s in instance.mesh.get_surface_count():
			var material := instance.mesh.surface_get_material(s)
			if material == null: continue
			for key: String in M_TINT:
				if material.resource_name.ends_with(key): instance.set_surface_override_material(s, skin)
	print("pit model: dust and talus skinned with the plain's %s (tint %s)" % [asset.name, tint])

## The pale band's look. 29 Nov playtest: a flat pale colour read as a white
## sheet with no shape, and the ice cut's outline vanished on it. Dusty
## ice-cemented ground's texture and normals, in world space, a little warmer.
static func _ice_band_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = "ice_band"
	var folder := "res://assets/terrain/test_region/ground_pit_ice_"
	if ResourceLoader.exists(folder + "albedo_height.png"):
		material.albedo_texture = load(folder + "albedo_height.png")
		material.normal_enabled = true
		material.normal_texture = load(folder + "normal_roughness.png")
		material.normal_scale = 1.4
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * .55
		material.albedo_color = Color("#D8CDBE")
	else:
		material.albedo_color = Color("#C9BCAA")
	material.roughness = .6
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

## GAR-Y's lane to the tube (29 Nov playtest: he tipped on the model's spall
## rubble in front of the mouth): the loose rocks' collision comes out of a
## strip 6 m out from the mouth towards the floor's middle, 3.4 m wide. They
## still show; he rolls over them. The floor's own collision stays.
func _clear_lane(model: Node3D) -> void:
	var mouth := tube_mouth()
	if mouth == Vector3.INF: return
	var a := Vector2(mouth.x, mouth.z)
	var b := a + (centre - a).normalized() * 6.0
	for h in model.find_children("*", "CollisionShape3D", true, false):
		var holder := h as CollisionShape3D
		if not (holder.shape is ConcavePolygonShape3D): continue
		var body := holder.get_parent()
		if body == null or not str(body.name).contains("proxy"): continue
		var xform := holder.global_transform
		var faces := (holder.shape as ConcavePolygonShape3D).get_faces()
		var kept := PackedVector3Array()
		var dropped := 0
		for t in range(0, faces.size(), 3):
			var c := xform * ((faces[t] + faces[t + 1] + faces[t + 2]) / 3.0)
			var p := Vector2(c.x, c.z)
			var ab := b - a
			var k := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if p.distance_to(a + ab * k) < 1.7 and c.y < floor_y + 1.6:
				dropped += 1
				continue
			kept.append(faces[t]); kept.append(faces[t + 1]); kept.append(faces[t + 2])
		if dropped > 0: (holder.shape as ConcavePolygonShape3D).set_faces(kept)
