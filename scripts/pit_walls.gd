extends RefCounted

## Rock walls for a pit or skylight (28 Nov playtest: "the pit looked
## horrendous"). The terrain is a heightmap on a 2 m grid, so a pit's "sheer"
## wall is a jagged staircase of stretched slopes. This stands a sheer rock
## face just in front of it and caps its top with a rock lip, so the jagged
## ground behind is never seen:
## - Each direction out from the middle, the ground's profile is read and its
##   cliffs found (where it climbs steeper than about 50°): floor to rim, or
##   floor to ledge and ledge to rim. A ramp has none, so it stays open.
## - Each cliff's foot is smoothed round the pit (never behind the ground) and
##   a vertical face stands there, from under the rubble to its top.
## - Bands: lava flows, each a massive dark core with a rusty, rubbly top and
##   a small lip where the next flow sat on it. Joints: vertical cracks.
## - The lip: a rock crust over the top, out past where the ground drops.
## - Talus: small fallen blocks round the foot.
## Faces and lip have collision. ground() is the height with them in, for the
## rope's drape (scripts/rope_routes.gd).

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const ROW := .3              # m between rows of the face
const SAMPLE := .1           # m between samples of the ground's profile
const STEEP := 1.2           # rise per metre that counts as cliff (about 50°)
const MIN_CLIFF := 1.2       # m: lower than this isn't a wall
const MARGIN := .3           # m the face stands in front of the ground's foot
const LIP_BACK := .6         # m past the top of the drop that a cliff's search runs on
const FRACS := 24            # heights each cliff's profile is read at, foot to top
const LIP := .7              # m the lip reaches back from the face's top
const ALBEDO := "res://assets/terrain/test_region/ground_bedrock_albedo_height.png"
const NORMAL := "res://assets/terrain/test_region/ground_bedrock_normal_roughness.png"
const LIP_ALBEDO := "res://assets/terrain/test_region/ground_gravel_albedo_height.png"
const LIP_NORMAL := "res://assets/terrain/test_region/ground_gravel_normal_roughness.png"
const BOULDERS := ["res://assets/models/mars_boulder_dark.glb", "res://assets/models/mars_boulder_round.glb", "res://assets/models/mars_boulder_flat.glb", "res://assets/models/mars_stone_debris.glb"]
const DARK := Color("#5a4438")
const RUST := Color("#86523a")
const RUBBLE := Color("#a07c62")
const DUST := Color("#b08c6c")

## The built walls, for ground(): {centre, radius, steps, cols: [[{r0, r1, top}]]}.
static var _shells: Array = []
# The full pit's model (scripts/pit_site.gd model_mode): its surface is the
# ground where it stands, so ropes lie on its rock, not the ground pressed under it.
static var model_pit: Node = null

static func clear() -> void:
	_shells.clear()

## The ground's height with the faces and lips in: on a lip it's the lip's top.
static func ground(x: float, z: float) -> float:
	var h := MHSiteTerrain.height(x, z)
	if model_pit != null and is_instance_valid(model_pit):
		var on: float = model_pit.model_h(model_pit.to_model(Vector2(x, z)))
		if not is_nan(on): h = maxf(h, float(model_pit.rim_y) + on)
	for shell in _shells:
		var d := Vector2(x, z) - (shell.centre as Vector2)
		var r: Vector2 = shell.radius
		if d.length() > maxf(r.x, r.y) * 1.8: continue
		var steps := int(shell.steps)
		var i := posmod(roundi(atan2(d.y / r.y, d.x / r.x) / TAU * steps), steps)
		var dist := d.length()
		for seg in shell.cols[i]:
			if dist >= float(seg.rt) - .1 and dist <= float(seg.r1): h = maxf(h, float(seg.top) + .1)
	return h

## The faces, lips and talus, as one node to add under the pit.
## `tints`: [{"y": Vector2(from, to), "test": Callable(offset from centre) -> bool, "colour": Color}],
## layers painted into the face (the pit's ice band, the skylight's clean ice).
## gaps: [[angle, half-width]] (radians, as atan2(z, x)) left open, e.g. where a
## tube runs off the floor (the skylight tube, docs/archive/design-notes/pit-prototype.md §9).
static func build(centre: Vector2, radius: Vector2, rim_y: float, floor_y: float, seed_value: int, steps := 96, tints: Array = [], gaps: Array = []) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var root := Node3D.new()
	root.name = "RockWalls"
	# The flows: band edges from the rim down, 1.1 to 2.3 m thick.
	var bands: Array = []
	var y := rim_y + .5
	while y > floor_y - 1.5:
		var thick := rng.randf_range(1.1, 2.3)
		bands.append({"top": y, "bottom": y - thick, "inset": rng.randf_range(0.0, .2), "rust": rng.randf() < .45})
		y -= thick
	var joints := rng.randf_range(0.0, TAU)
	# The cliffs in each direction.
	var cols: Array = []
	var units: Array = []
	for i in steps:
		var a := TAU * i / steps
		var dir := Vector2(cos(a) * radius.x, sin(a) * radius.y)
		units.append(dir.normalized())
		if gaps.any(func(g): return absf(wrapf(atan2(dir.y, dir.x) - float(g[0]), -PI, PI)) < float(g[1])):
			cols.append([])
			continue
		# Not the mounds on the floor (the tube's mouth, fallen roof): walls only.
		var found := _cliffs(centre, dir.normalized())
		for seg in found: seg.rr = _profile(centre, dir.normalized(), seg)
		cols.append(found)
	# Link each cliff to the next direction's (the same wall going round).
	var links: Array = []   # links[i][k] = index in column i+1, or -1
	for i in steps:
		var here: Array = cols[i]
		var next: Array = cols[(i + 1) % steps]
		var row: Array = []
		for seg in here:
			row.append(_match(seg, next))
		links.append(row)
	# Smooth each cliff's profile round the pit, height by height: the
	# innermost of its neighbours, then averaged, so the face is a smooth
	# curve over the grid's staircase and never behind it.
	var innermost: Array = []
	for pass_n in 3:
		var smoothed: Array = []
		for i in steps:
			var row: Array = []
			for k in (cols[i] as Array).size():
				var seg: Dictionary = cols[i][k]
				var near: Array = [seg.rr]
				var nk := int(links[i][k])
				if nk >= 0: near.append(cols[(i + 1) % steps][nk].rr)
				var back := (i - 1 + steps) % steps
				var pk: int = (links[back] as Array).find(k)
				if pk >= 0: near.append(cols[back][pk].rr)
				var rr := PackedFloat32Array()
				for f in FRACS + 1:
					var values: Array = near.map(func(other): return float(other[f]))
					rr.append(values.min() if pass_n == 0 else values.reduce(func(s, v): return s + v, 0.0) / values.size())
				row.append(rr)
			smoothed.append(row)
		if pass_n == 0: innermost = smoothed
		for i in steps:
			for k in (cols[i] as Array).size():
				var seg: Dictionary = cols[i][k]
				seg.rr = smoothed[i][k]
	# Averaging can carry a face back behind a jag: never past the innermost.
	for i in steps:
		for k in (cols[i] as Array).size():
			var seg: Dictionary = cols[i][k]
			var rr: PackedFloat32Array = seg.rr
			for f in FRACS + 1: rr[f] = minf(rr[f], float(innermost[i][k][f]))
			seg.rr = rr
	for i in steps:
		for seg in cols[i]:
			seg.r0 = float(seg.rr[0])
			seg.rt = float(seg.rr[FRACS])
			seg.r1 = float(seg.rt) + LIP
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lip_st := SurfaceTool.new()
	lip_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre3 := Vector3(centre.x, 0, centre.y)
	var quads := [0]
	# Each cliff's vertices: the face's rows bottom to top, then the lip.
	var verts: Array = []
	for i in steps:
		var a := TAU * i / steps
		var unit: Vector2 = units[i]
		var row: Array = []
		for seg in cols[i]:
			var points: Array = []
			var rr: PackedFloat32Array = seg.rr
			for j in FRACS + 2:
				# A row under the rubble, then the profile foot to top.
				var f := 0.0 if j == 0 else float(j - 1) / FRACS
				var h := float(seg.bottom) - .4 if j == 0 else lerpf(float(seg.bottom), float(seg.top) + .05, f)
				var r_here := float(rr[0 if j == 0 else j - 1])
				var band: Dictionary = _band(bands, h)
				var bf := (float(band.top) - h) / maxf(.01, float(band.top) - float(band.bottom))
				var out := float(band.inset)
				out += .14 * (1.0 - smoothstep(0.0, .12, bf))     # the lip under the flow above
				out -= .1 * smoothstep(.75, 1.0, bf)               # its rubbly top crumbles back
				var crack := pow(absf(sin(a * radius.x * 1.1 + joints)), 14.0)
				out -= .14 * crack                                 # a joint
				out += .05 * sin(a * 23.0 + h * 3.1) + .04 * sin(a * 41.0 - h * 5.3)
				out = maxf(0.0, out + .1)                          # never behind the ground
				if f > .9: out *= (1.0 - f) * 10.0                 # the top edge meets the lip
				var at := centre + unit * (r_here - MARGIN - out)
				var colour: Color = (RUST if bool(band.rust) else DARK).lerp(RUBBLE, smoothstep(.7, 1.0, bf) * .8)
				colour = colour.darkened(.25 * crack)
				if h > float(seg.top) - .4: colour = colour.lerp(DUST, .5)
				if h < float(seg.bottom) + .3: colour = colour.lerp(RUBBLE, .5)
				for tint in tints:
					var span: Vector2 = tint.y
					if h >= span.x and h <= span.y and (tint.test as Callable).call(at - centre): colour = (tint.colour as Color).darkened(.12 * crack)
				points.append({"p": Vector3(at.x, h, at.y), "c": colour})
			# The lip: a crust from the face's top back over the drop and onto the ground.
			# Low and close to the ground, tucked under it at the back.
			var rt := float(seg.rt)
			var edge := centre + unit * (rt - MARGIN - .05)
			var over := centre + unit * (rt + LIP * .5)
			var far := centre + unit * (rt + LIP)
			var tuck := centre + unit * (rt + LIP + .4)
			var top_y := float(seg.top)
			points.append({"p": Vector3(edge.x, top_y + .1, edge.y), "c": DUST.darkened(.15)})
			points.append({"p": Vector3(over.x, maxf(top_y + .07, MHSiteTerrain.height(over.x, over.y) + .04), over.y), "c": DUST})
			points.append({"p": Vector3(far.x, MHSiteTerrain.height(far.x, far.y) + .03, far.y), "c": DUST})
			points.append({"p": Vector3(tuck.x, MHSiteTerrain.height(tuck.x, tuck.y) - .15, tuck.y), "c": DUST})
			row.append(points)
		verts.append(row)
	for i in steps:
		for k in (cols[i] as Array).size():
			var nk := int(links[i][k])
			if nk < 0: continue
			var a_pts: Array = verts[i][k]
			var b_pts: Array = verts[(i + 1) % steps][nk]
			var a_face := a_pts.size() - 4
			var b_face := b_pts.size() - 4
			# The faces: rows matched by height fraction (the two may differ in count).
			var rows := maxi(a_face, b_face) - 1
			for j in rows:
				var p0: Dictionary = a_pts[mini(roundi(float(j) / rows * (a_face - 1)), a_face - 1)]
				var p1: Dictionary = b_pts[mini(roundi(float(j) / rows * (b_face - 1)), b_face - 1)]
				var p2: Dictionary = b_pts[mini(roundi(float(j + 1) / rows * (b_face - 1)), b_face - 1)]
				var p3: Dictionary = a_pts[mini(roundi(float(j + 1) / rows * (a_face - 1)), a_face - 1)]
				_quad(st, [p0, p1, p2, p3], centre3, false, quads)
			# The lip: face top, edge, middle, back, tucked under.
			for j in 4:
				var q := [a_pts[a_face - 1 + j], b_pts[b_face - 1 + j], b_pts[b_face + j], a_pts[a_face + j]]
				_quad(lip_st if j > 0 else st, q, centre3, true, quads)
	if quads[0] > 0:
		st.generate_normals()
		var face := MeshInstance3D.new()
		face.name = "Face"
		face.mesh = st.commit()
		face.material_override = _material(ALBEDO, NORMAL)
		root.add_child(face)
		lip_st.generate_normals()
		var lip := MeshInstance3D.new()
		lip.name = "Lip"
		lip.mesh = lip_st.commit()
		lip.material_override = _material(LIP_ALBEDO, LIP_NORMAL)
		root.add_child(lip)
		# What you see is what you hit: the hammer, the rope's aim and your boots.
		var body := StaticBody3D.new()
		body.name = "FaceBody"
		var shape := CollisionShape3D.new()
		shape.shape = face.mesh.create_trimesh_shape()
		body.add_child(shape)
		var lip_shape := CollisionShape3D.new()
		lip_shape.shape = lip.mesh.create_trimesh_shape()
		body.add_child(lip_shape)
		root.add_child(body)
	_talus(root, cols, units, centre, rng)
	_shells.append({"centre": centre, "radius": radius, "steps": steps, "cols": cols})
	return root

## The cliffs going out from the middle along `unit`: each {r0 (m out to its
## foot), r1 (m out to the lip's back), bottom, top}.
static func _cliffs(centre: Vector2, unit: Vector2) -> Array:
	var out: Array = []
	var r := 1.0
	var reach := 40.0
	var last := MHSiteTerrain.height(centre.x + unit.x * r, centre.y + unit.y * r)
	var start := -1.0
	var start_h := 0.0
	var flat := 0
	var top_h := 0.0
	var top_r := 0.0
	while r < reach:
		var next := r + SAMPLE
		var q := centre + unit * next
		var h := MHSiteTerrain.height(q.x, q.y)
		var steep := (h - last) / SAMPLE > STEEP
		if steep:
			if start < 0.0:
				start = r
				start_h = last
			flat = 0
			top_h = h
			top_r = next
		elif start >= 0.0:
			flat += 1
			if flat > 9:   # a metre without climbing: the cliff's done
				if top_h - start_h >= MIN_CLIFF: out.append({"r0": start, "r1": top_r + LIP_BACK, "bottom": start_h, "top": top_h})
				start = -1.0
		last = h
		r = next
		# Past the last cliff and out onto the plain: stop.
		if start < 0.0 and not out.is_empty() and r > float(out[out.size() - 1].r1) + 6.0: break
	# The grid's staircase can break one wall into steps: a cliff that starts
	# within a metre and a half of the last one's top is the same wall (a
	# ledge is wider).
	var merged: Array = []
	for seg in out:
		if not merged.is_empty() and float(seg.r0) - (float(merged[merged.size() - 1].r1) - LIP_BACK) < 1.5:
			var last_seg: Dictionary = merged[merged.size() - 1]
			last_seg.r1 = seg.r1
			last_seg.top = seg.top
		else:
			merged.append(seg)
	# Not a mound on the floor (the tube's mouth, fallen roof): the ground
	# past a wall's top doesn't fall away again.
	merged = merged.filter(func(seg):
		var past := centre + unit * (float(seg.r1) - LIP_BACK + 1.5)
		return MHSiteTerrain.height(past.x, past.y) > float(seg.top) - 1.0)
	# The grid leaves some tops short of the rim: run on up a gentler last
	# rise if the ground levels off after it (a ramp doesn't).
	for seg in merged:
		var seg_top_r := float(seg.r1) - LIP_BACK
		var best := float(seg.top)
		var best_r := seg_top_r
		var rx := seg_top_r
		while rx < seg_top_r + 1.2:
			rx += SAMPLE
			var q := centre + unit * rx
			var hx := MHSiteTerrain.height(q.x, q.y)
			if hx > best:
				best = hx
				best_r = rx
		var beyond := centre + unit * (best_r + 1.5)
		if best - float(seg.top) > .15 and best - float(seg.top) < 3.0 and MHSiteTerrain.height(beyond.x, beyond.y) < best + .4:
			seg.top = best
			seg.r1 = best_r + LIP_BACK
	return merged

## How far out the cliff's ground rises through each of FRACS + 1 heights,
## foot to top.
static func _profile(centre: Vector2, unit: Vector2, seg: Dictionary) -> PackedFloat32Array:
	var rr := PackedFloat32Array()
	var r := float(seg.r0)
	var last := MHSiteTerrain.height(centre.x + unit.x * r, centre.y + unit.y * r)
	var end := float(seg.r1)
	for f in FRACS + 1:
		var target := lerpf(float(seg.bottom), float(seg.top), float(f) / FRACS)
		while last < target and r < end:
			var q := centre + unit * (r + SAMPLE * .5)
			var h := MHSiteTerrain.height(q.x, q.y)
			if h >= target:
				r += SAMPLE * .5 * clampf((target - last) / maxf(.001, h - last), 0.0, 1.0)
				last = target
				break
			r += SAMPLE * .5
			last = h
		rr.append(r)
	return rr

## The cliff in the next direction that's the same wall, or -1.
static func _match(seg: Dictionary, next: Array) -> int:
	var best := -1
	var best_d := INF
	for k in next.size():
		var o: Dictionary = next[k]
		var d := absf(float(o.top) - float(seg.top)) + absf(float(o.bottom) - float(seg.bottom)) * .5 + absf(float(o.r0) - float(seg.r0))
		if absf(float(o.top) - float(seg.top)) < 2.0 and absf(float(o.r0) - float(seg.r0)) < 2.5 and d < best_d:
			best = k
			best_d = d
	return best

static func _quad(st: SurfaceTool, q: Array, centre3: Vector3, up: bool, count: Array) -> void:
	var p0: Vector3 = q[0].p
	var n := ((q[1].p as Vector3) - p0).cross((q[2].p as Vector3) - p0)
	var facing := n.y > 0.0 if up else n.dot(Vector3(centre3.x, p0.y, centre3.z) - p0) > 0.0
	# Godot's front faces wind clockwise seen from the front, against the cross product.
	var order := [0, 2, 1, 0, 3, 2] if facing else [0, 1, 2, 0, 2, 3]
	for k in order:
		st.set_color(q[k].c)
		st.add_vertex(q[k].p)
	count[0] += 1

static func _band(bands: Array, h: float) -> Dictionary:
	for band in bands:
		if h <= float(band.top) and h > float(band.bottom): return band
	return bands[bands.size() - 1] if not bands.is_empty() else {"top": h + 1.0, "bottom": h - 1.0, "inset": 0.0, "rust": false}

static func _material(albedo: String, normal: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "pit_rock"
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.25, 1.2, 1.15)
	if ResourceLoader.exists(albedo): m.albedo_texture = load(albedo)
	if ResourceLoader.exists(normal):
		m.normal_enabled = true
		m.normal_texture = load(normal)
		m.normal_scale = 1.4
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * .45
	m.roughness = .95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## Small fallen blocks round the foot of each face.
static func _talus(root: Node3D, cols: Array, units: Array, centre: Vector2, rng: RandomNumberGenerator) -> void:
	var scenes: Array = []
	for path in BOULDERS:
		if ResourceLoader.exists(path): scenes.append(load(path))
	if scenes.is_empty(): return
	var steps := cols.size()
	for n in int(steps * .7):
		var i := rng.randi_range(0, steps - 1)
		var col: Array = cols[i]
		if col.is_empty(): continue
		var seg: Dictionary = col[rng.randi_range(0, col.size() - 1)]
		var size := rng.randf_range(.12, .45) * (1.7 if rng.randf() < .1 else 1.0)
		var spot: Vector2 = centre + (units[i] as Vector2) * (float(seg.r0) - MARGIN - rng.randf_range(.3, 1.6))
		if absf(MHSiteTerrain.height(spot.x, spot.y) - float(seg.bottom)) > .6: continue   # off the edge of a ledge
		var rock := (scenes[rng.randi_range(0, scenes.size() - 1)] as PackedScene).instantiate() as Node3D
		rock.position = Vector3(spot.x, MHSiteTerrain.height(spot.x, spot.y) - size * .25, spot.y)
		rock.rotation = Vector3(rng.randf_range(-.4, .4), rng.randf_range(0, TAU), rng.randf_range(-.4, .4))
		rock.scale = Vector3.ONE * size
		root.add_child(rock)
