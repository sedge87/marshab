extends RefCounted

## The Rodwell (6 Dec playtest, docs/water-loop.md, W4). In the water loop it
## takes the ice extractor's place on the site (same zone kind,
## "ice_extractor", and stock id "ice_drill", so saves and the site plan's
## ghost carry over). Real Rodwells (NASA's M-WIP study, the South Pole's
## wells) melt a pool down in buried ice and pump it up.
## - It goes within REACH of a good core you took: the ice you found.
## - It pumps LITRES a sol times that core's purity, on its own small panel.
## - Within HOSE_M of the base's rooms a heated hose is laid to it, and the
##   water runs into the base tank through the Rodwell's own filter.
## - Further out it fills its own TANK_L tank: bring the HabRover and fill up.

const BASE_WATER := preload("res://scripts/base_water.gd")
const REACH := 5.0
const LITRES := 40.0
const TANK_L := 200.0
const HOSE_M := 150.0
const KIND := "ice_extractor"

static func on() -> bool:
	return BASE_WATER.on()

## The best good core's purity within REACH of a point (0 if none).
static func purity_at(at: Vector2) -> float:
	var best := 0.0
	for c in MHChapterOne.cores:
		if bool(c.get("dry", false)) or not bool(c.get("good", false)): continue
		if Vector2(float(c.x), float(c.z)).distance_to(at) <= REACH: best = maxf(best, float(c.get("purity", 0.0)))
	return best

static func reason(at: Vector2) -> String:
	if purity_at(at) <= 0.0: return "A Rodwell goes on ice you've cored: within %d m of a good core" % roundi(REACH)
	return ""

static func litres_a_sol(at: Vector2) -> float:
	return LITRES * purity_at(at)

## Where the hose meets the base (the nearest room cell within HOSE_M), or INF.
static func hose_end(builder: Node, zone: Dictionary) -> Vector3:
	var at: Vector2 = builder.call("site_point", zone)
	var best := Vector3.INF
	var best_d := HOSE_M
	var cell_m: float = BuildController.CELL
	for z in builder.get("zones"):
		if not builder.call("_is_habitat_zone", z) or z.has("arriving"): continue
		for cell in z.cells:
			var p := Vector2(cell.x * cell_m, cell.y * cell_m)
			var d := p.distance_to(at)
			if d < best_d:
				best_d = d
				best = Vector3(p.x, 0.0, p.y)
	return best

static func hosed(builder: Node, zone: Dictionary) -> bool:
	return not is_inf(hose_end(builder, zone).x)

static func tank_l(zone: Dictionary) -> float:
	return float((zone.get("state", {}) as Dictionary).get("tank_l", 0.0))

## Game hours of pumping, for every Rodwell on the site.
static func tick(builder: Node, sim: Object, hours: float) -> void:
	if not on() or builder == null or hours <= 0.0: return
	for zone in builder.get("zones"):
		if str(zone.kind) != KIND: continue
		var mk2 := bool((zone.get("state", {}) as Dictionary).get("mk2", false))   # the Ice Mine's Mk II: twice the flow
		var made := litres_a_sol(builder.call("site_point", zone)) * hours / 24.0 * (2.0 if mk2 else 1.0)
		if made <= 0.0: continue
		if hosed(builder, zone):
			var room := maxf(0.0, BASE_WATER.cap(builder.get("world")) - float(sim.get("water_l")))
			sim.set("water_l", float(sim.get("water_l")) + minf(room, made))
		else:
			if not zone.has("state"): zone["state"] = {}
			zone.state["tank_l"] = minf(TANK_L, tank_l(zone) + made)

## The HabRover takes what's in the tank; the litres it took.
static func fill_rover(zone: Dictionary, rover: Node) -> float:
	var room := maxf(0.0, float(rover.get_script().WATER_L) - float(rover.get("water_l")))
	var got := minf(room, tank_l(zone))
	if got <= 0.0: return 0.0
	rover.set("water_l", float(rover.get("water_l")) + got)
	zone.state["tank_l"] = tank_l(zone) - got
	return got
