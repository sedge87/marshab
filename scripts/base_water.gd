extends RefCounted

## Drinking water at a base (6 Dec playtest, docs/archive/design-notes/water-loop.md, W2).
## Inside a base you drink from its clean tank (scripts/habitat_sim.gd
## water_l), not the lander's. What you drink goes into the grey tank: a
## Water Processor gets most of it back, and with none it's lost. The
## printed Water Dispenser is where you drink and fill the suit's bag, and
## its hopper melts ice you carry in. Walker 1 brings a jerrycan to start.

const SURVIVAL_CORE := preload("res://scripts/survival_core.gd")
const MHResources := preload("res://scripts/mh_resources.gd")
const DISPENSER := "potable_water_dispenser"
const STARTER_L := 20.0
const MELT_L_PER_KG := .9
## Hours you've been inside a base with its tank dry (thirst, scripts/body.gd).
static var dry_hours := 0.0

static func on() -> bool:
	return SURVIVAL_CORE.water_loop()

static func _sim(world: Node) -> Object:
	var builder: Node = world.get("builder") if world != null else null
	return builder.call("simulation") if builder != null and builder.has_method("simulation") else null

static func tank(world: Node) -> float:
	var sim := _sim(world)
	return float(sim.get("water_l")) if sim != null else 0.0

static func cap(world: Node) -> float:
	var sim := _sim(world)
	if sim == null: return 0.0
	return float((sim.call("inventory").capacity as Dictionary).get("water", 100.0))

## A placed dispenser at this base?
static func has_dispenser(world: Node) -> bool:
	var builder: Node = world.get("builder") if world != null else null
	if builder == null: return false
	for item in builder.get("placed_interior"):
		if str(item.get("id", "")) == DISPENSER: return true
	return false

## An hour or so of drinking inside the base: out of the tank, into grey.
static func drink(world: Node, hours: float) -> void:
	if not on() or hours <= 0.0: return
	var sim := _sim(world)
	if sim == null: return
	var want: float = MHResources.revamp("water_per_sol_l", 3.0) / 24.0 * hours
	var got := minf(want, float(sim.get("water_l")))
	sim.set("water_l", float(sim.get("water_l")) - got)
	var stores: Dictionary = sim.get("stores")
	var caps: Dictionary = sim.call("store_caps", sim.call("inventory").capacity)
	stores["grey_l"] = minf(float(caps.get("grey_l", 60.0)), float(stores.get("grey_l", 0.0)) + got)
	dry_hours = dry_hours + hours if got < want - .0001 else 0.0

static func thirsty() -> bool:
	return on() and dry_hours >= MHResources.revamp("thirst_after_h", 12.0)

## Fill the suit's drink bag from the base tank; the litres it took.
static func fill_bag(world: Node, suit: Node) -> float:
	if not on() or suit == null: return 0.0
	var sim := _sim(world)
	if sim == null: return 0.0
	var room := float(suit.DRINK_L) - float(suit.drink_l)
	var got := minf(room, float(sim.get("water_l")))
	if got <= 0.0: return 0.0
	sim.set("water_l", float(sim.get("water_l")) - got)
	suit.drink_l = float(suit.drink_l) + got
	suit.dry_hours = 0.0
	dry_hours = 0.0
	return got

## Ice into the tank (the dispenser's hopper); the litres it made.
static func melt(world: Node, kg: float) -> float:
	var sim := _sim(world)
	if sim == null: return 0.0
	var room := maxf(0.0, cap(world) - float(sim.get("water_l")))
	var got := minf(room, kg * MELT_L_PER_KG)
	sim.set("water_l", float(sim.get("water_l")) + got)
	return got

## A HabRover parked by the base pumps its water tank into the base tank
## (hauled from a far Rodwell, scripts/rodwell.gd); the litres it gave.
const ROVER_REACH := 60.0
static func unload_rover(world: Node, at: Vector3) -> float:
	var sim := _sim(world)
	if sim == null or world == null: return 0.0
	var given := 0.0
	for v in world.get_tree().get_nodes_in_group("vehicle"):
		if v.get("water_l") == null or (v as Node3D).global_position.distance_to(at) > ROVER_REACH: continue
		var keep := 2.0   # the cabin keeps a little for the drive
		var room := maxf(0.0, cap(world) - float(sim.get("water_l")))
		var give := minf(room, maxf(0.0, float(v.get("water_l")) - keep))
		if give <= .5: continue
		v.set("water_l", float(v.get("water_l")) - give)
		sim.set("water_l", float(sim.get("water_l")) + give)
		given += give
	return given

## Walker 1's jerrycan, once, when the kit's unpacked.
static func starter(world: Node) -> void:
	if not on(): return
	var sim := _sim(world)
	if sim != null and float(sim.get("water_l")) < STARTER_L: sim.set("water_l", STARTER_L)

## "Base tank 42 L · about 14 sols" (the dispenser, the slate).
static func line(world: Node) -> String:
	var l := tank(world)
	return "Base tank %d of %d L · about %s" % [roundi(l), roundi(cap(world)), ("%d sols" % floori(l / maxf(.01, MHResources.revamp("water_per_sol_l", 3.0)))) if l >= 3.0 else "under a sol"]
