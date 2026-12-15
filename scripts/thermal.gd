extends RefCounted

## The Thermal lens's rules (docs/archive/design-notes/thermal-lens.md, built 6 Dec): what the
## ground's temperature is here at this hour, worked out from rules rather
## than simulated. Real effects only:
## - thermal inertia: bare rock swings less through the sol and lags the sun,
##   loose dust swings hard, so rock glows after dusk and reads cooler at noon;
##   the two cross mid-morning and late afternoon and the picture goes flat;
## - ice under thin cover stays cold through the afternoon;
## - a cave barely changes through the sol: its mouths and skylights are warm
##   spots at night and cool ones by day (how THEMIS found the Arsia pits);
## - the buried heart's young magma pocket leaks a few degrees up through a
##   handful of cracks across the Reach (master-design §7): faint, close up,
##   at night; and the tube's warm floor past the choke.
## Temperatures in °C.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")

## Each ground class: [coldest, warmest the sun would make it, lag in hours].
## The ground warms towards what the sun gives it and cools towards the
## night floor with that lag (its thermal inertia): dust follows the sun
## within the hour, rock lags hours behind, so they cross about 08:30 and
## 17:00. Worked out once per class over a few sols (sun up 06:00-18:00).
const CURVES := {
	"dust": [-100.0, 0.0, 1.6],
	"mixed": [-92.0, -8.0, 3.0],
	"rock": [-75.0, -20.0, 6.0],
	"ice": [-100.0, -40.0, 3.0],
}
static var _tables := {}
const CLASS_OF := {
	"dune_sand": "dust", "yardang_ash": "dust",
	"plains_basalt": "mixed", "river_gravel_ridge": "mixed", "valley_conglomerate": "mixed", "crater_lakebed": "mixed", "mound_sulfates": "mixed", "delta_clays": "mixed",
	"mesa_caprock": "rock", "young_lava": "rock", "canyon_layers": "rock", "talus_debris": "rock", "ejecta_breccia": "rock",
	"ice_mantle": "ice", "glacier_ice": "ice",
}
const CAVE_T := -55.0            # a cave's air: the sol's mean, near enough the same all sol
const WARM_FLOOR := 40.0         # the tube's warm floor, on top of that
const CRACK_HEAT := 5.0          # the heart's cracks: a few degrees, no more
const CRACK_SEEN_M := 40.0
const FLAT_BELOW := 5.0          # rock and dust closer than this: the picture's flat

static func curve(kind: String, hour: float) -> float:
	if not CURVES.has(kind): kind = "mixed"
	if not _tables.has(kind): _tables[kind] = _table(CURVES[kind])
	var t: PackedFloat32Array = _tables[kind]
	var x := fposmod(hour, 24.0) * 4.0
	var i := floori(x)
	return lerpf(t[i % 96], t[(i + 1) % 96], x - i)

## A sol's temperatures every quarter hour, settled over five sols.
static func _table(c: Array) -> PackedFloat32Array:
	var cold := float(c[0])
	var warm := float(c[1])
	var lag := float(c[2])
	var out := PackedFloat32Array()
	out.resize(96)
	var t := cold
	for sol in 5:
		for i in 384:
			var h := i / 16.0
			var sun := maxf(0.0, sin(PI * (h - 6.0) / 12.0))
			t += (cold + (warm - cold) * sun - t) * (1.0 / 16.0) / lag
			if sol == 4 and i % 4 == 0: out[i / 4] = t
	return out

static func ground_class(x: float, z: float) -> String:
	return str(CLASS_OF.get(MHSiteTerrain.geology_unit(x, z), "mixed"))

## The open ground at a point (site metres).
static func ground(p: Vector3, hour: float) -> float:
	return curve(ground_class(p.x, p.z), hour) + crack_heat(p)

## A cave's air, and the warm floor's push past the choke.
static func cave_air(p: Vector3) -> float:
	return CAVE_T + WARM_FLOOR * MHCaves.warmth(p)

## Rock and dust nearly the same: the picture goes flat (the crossover).
static func flat(hour: float) -> bool:
	return absf(curve("rock", hour) - curve("dust", hour)) < FLAT_BELOW

static func flat_words(hour: float) -> String:
	return "FLAT · CLEARER BY MIDDAY" if hour < 12.0 else "FLAT · WAIT FOR DUSK"

# ---------- the heart's cracks ----------

static var _cracks: Array = []
static var _cracks_key := ""

## Six cracks laid outward round the heart (each a line of points, site
## metres, ground height), from 250 m to about 1.2 km out, each running
## roughly back towards it. Empty with no deep.
static func cracks() -> Array:
	var zone := MHSiteTerrain.region_zone()
	var key := str(zone.get("centre", ""))
	if key == _cracks_key: return _cracks
	_cracks_key = key
	_cracks = []
	var heart := heart_at()
	if is_inf(heart.x): return _cracks
	var rng := RandomNumberGenerator.new()
	rng.seed = 4207
	for i in 6:
		var bearing := deg_to_rad(i * 60.0 + rng.randf_range(-20.0, 20.0))
		var out := Vector2(sin(bearing), -cos(bearing))
		var side := Vector2(-out.y, out.x)
		var r0 := 250.0 + i * 180.0
		var line := PackedVector3Array()
		var wander := 0.0
		for k in 21:
			wander += rng.randf_range(-1.2, 1.2)
			var p := Vector2(heart.x, heart.z) + out * (r0 + k * 8.0) + side * wander
			line.append(Vector3(p.x, MHSiteTerrain.height(p.x, p.y), p.y))
		_cracks.append(line)
	return _cracks

## Where the heart lies under (the deep's heart point), or INF.
static func heart_at() -> Vector3:
	for cave in MHCaves.caves():
		var k := int(cave.get("heart_point", -1))
		var points: PackedVector3Array = cave.points
		if k >= 0 and k < points.size(): return points[k]
	return Vector3.INF

## How much warmer the ground is here from a crack (0 to CRACK_HEAT).
static func crack_heat(p: Vector3) -> float:
	var best := INF
	for line in cracks():
		var pts: PackedVector3Array = line
		if Vector2(pts[10].x - p.x, pts[10].z - p.z).length() > 120.0: continue
		for k in pts.size() - 1:
			var a := Vector2(pts[k].x, pts[k].z)
			var b := Vector2(pts[k + 1].x, pts[k + 1].z)
			best = minf(best, Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b).distance_to(Vector2(p.x, p.z)))
	return 0.0 if is_inf(best) else CRACK_HEAT * (1.0 - smoothstep(.6, 2.5, best))

# ---------- what stands out ----------

## The caves' mouths and skylights in reach: [{id, at, kind}].
static func cave_openings(you: Vector3, reach: float) -> Array:
	var out: Array = []
	for cave in MHCaves.caves():
		var points: PackedVector3Array = cave.points
		if points.is_empty(): continue
		var mouth: Vector3 = points[0]
		mouth.y = MHSiteTerrain.height(mouth.x, mouth.z)
		if Vector2(mouth.x - you.x, mouth.z - you.z).length() <= reach:
			out.append({"id": "cave:%s:mouth" % cave.id, "at": mouth, "kind": "mouth", "radius": float(cave.half[0]) if (cave.half as PackedFloat32Array).size() > 0 else 6.0})
		for k in (cave.skylights as Array).size():
			var sky: Dictionary = cave.skylights[k]
			var c: Vector2 = sky.centre
			var at := Vector3(c.x, MHSiteTerrain.height(c.x, c.y), c.y)
			if Vector2(at.x - you.x, at.z - you.z).length() <= reach:
				out.append({"id": "cave:%s:sky%d" % [cave.id, k], "at": at, "kind": "skylight", "radius": float(sky.radius)})
	return out

## A cave opening against the ground round it, this hour (+ warmer).
static func opening_contrast(at: Vector3, hour: float) -> float:
	return CAVE_T - curve(ground_class(at.x, at.z), hour)
