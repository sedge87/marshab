extends RefCounted

## GAR-Y's "look there" (docs/archive/design-notes/pit-prototype.md §2): you aim and tap G, he
## drives to somewhere safe to look from, swings his lamp and mast at it and
## drops an observation pin on your map with what his sensors saw: an edge, a
## drop, a slope, loose ground, an opening, a pale layer, a radar return.
## Facts, never meanings: the reading of them is yours.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const PIT_SITE := preload("res://scripts/pit_site.gd")
const EDGE := .75             # a 1 m step that drops more than this is an edge (37°)
const STAND_OFF := 2.5        # he stops this far short of an edge
const LOOK_REACH := 40.0      # the furthest he can see detail from

## Where he looks from: along the line from him to the point, the last ground
## before an edge or a drop, a little back from it; or a few metres short of
## the point itself on open ground.
static func look_from(from: Vector3, point: Vector3) -> Vector3:
	var a := Vector2(from.x, from.z)
	var b := Vector2(point.x, point.z)
	var d := a.distance_to(b)
	if d < 1.0: return from
	var dir := (b - a) / d
	var last := MHSiteTerrain.height(a.x, a.y)
	var stand := 0.0
	var s := 0.0
	var edge := false
	while s < d - 1.0:
		s += 1.0
		var q := a + dir * s
		var h := MHSiteTerrain.height(q.x, q.y)
		if absf(h - last) > EDGE:
			edge = true
			break
		stand = s
		last = h
	var at := stand - (STAND_OFF if edge else 0.0)
	at = minf(at, d - 3.0)
	at = maxf(at, 0.0)
	var spot := a + dir * at
	return Vector3(spot.x, MHSiteTerrain.height(spot.x, spot.y), spot.y)

## What he saw at `point` from `from`: {"label": short map name, "facts":
## [lines], "important": bool}.
static func observe(tree: SceneTree, point: Vector3, from: Vector3) -> Dictionary:
	var facts: Array = []
	var label := ""
	var important := false
	var p := Vector2(point.x, point.z)
	var ground := MHSiteTerrain.height(p.x, p.y)
	var here := MHSiteTerrain.height(from.x, from.z)
	if Vector2(from.x, from.z).distance_to(p) > LOOK_REACH:
		return {"label": "Too far to see", "facts": ["Too far off for detail (over %d m)." % roundi(LOOK_REACH)], "important": false}
	# The pit's own features (scripts/pit_site.gd).
	var pit: Node = tree.get_first_node_in_group("pit_site") if tree != null else null
	if pit != null:
		var zone: String = pit.zone_at(p, point.y)
		if not zone.is_empty():
			facts.append_array(pit.observe(Vector3(p.x, ground, p.y)))
			label = {"overhang": "Overhang", "east_lip": "Cracked lip", "west_lip": "Bare rock lip", "ledge": "Shelf",
				"slope": "Rubble slope", "floor": "Pit floor", "tube": "Opening", "rim": "Crumbly rim",
				"sky_lip": "Small skylight", "sky_rim": "Small skylight", "sky_floor": "Skylight floor"}.get(zone, "")
			important = zone in ["overhang", "east_lip", "tube", "ledge", "sky_lip", "sky_floor"]
	# A drop from where he stands.
	var drop := here - ground
	if drop > 2.0:
		facts.push_front("Drop about %.0f m below where he stood." % drop)
		if label.is_empty(): label = "Drop ~%.0f m" % drop
		important = important or drop > 4.0
	# The slope there.
	var slope := _slope(p)
	if slope > 15.0 and label.is_empty():
		facts.append("Slope about %.0f°." % slope)
		if label.is_empty(): label = "Slope %.0f°" % slope
	# An opening (a cave mouth) right there.
	var cave := MHCaves.cave_at(Vector3(p.x, ground + .5, p.y))
	if not cave.is_empty() and not facts.any(func(f): return str(f).contains("Opening")):
		facts.append("Opening in the ground. About %.0f m high." % maxf(1.0, float((cave.height as PackedFloat32Array)[0]) if cave.has("height") else 1.0))
		if label.is_empty(): label = "Opening"
		important = true
	# The mast radar: a hollow under the ground.
	var hollow := _hollow_below(p, ground)
	if hollow > 0.0:
		facts.append("Radar: a void about %.0f m down." % hollow)
		if label.is_empty(): label = "Void below"
		important = true
	# A boulder.
	var field := tree.get_first_node_in_group("region_rocks") if tree != null else null
	if field != null and field.has_method("rocks_in"):
		for rock in field.rocks_in(Rect2(p - Vector2(3, 3), Vector2(6, 6))):
			var r := rock as Vector4
			if Vector2(r.x, r.z).distance_to(p) < r.w + 1.0:
				facts.append("Boulder, about %.0f m across." % (r.w * 2.0))
				if label.is_empty(): label = "Boulder"
				break
	if facts.is_empty():
		facts.append("Level, firm ground. Nothing unusual.")
		label = "Firm ground"
	return {"label": label, "facts": facts, "important": important}

static func _slope(p: Vector2) -> float:
	var dx := MHSiteTerrain.height(p.x + 1.0, p.y) - MHSiteTerrain.height(p.x - 1.0, p.y)
	var dz := MHSiteTerrain.height(p.x, p.y + 1.0) - MHSiteTerrain.height(p.x, p.y - 1.0)
	return rad_to_deg(atan(Vector2(dx, dz).length() / 2.0))

## How far down a cave runs under this point (its floor), or 0.
static func _hollow_below(p: Vector2, ground: float) -> float:
	var y := ground - 2.0
	while y > ground - 30.0:
		if not MHCaves.cave_at(Vector3(p.x, y, p.y)).is_empty(): return ground - y
		y -= 2.0
	return 0.0
