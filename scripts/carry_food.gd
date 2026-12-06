extends RefCounted

## Food and water you carry (6 Dec playtest, docs/water-loop.md W5b:
## "closer to Subnautica where it suits our game"). Water pouches (1 L) and
## ration packs ride in the pack.
## - A pouch is filled at a dispenser (the lander's, or a base's). Outside,
##   E on it in the pack clips it to the suit's fill port and tops up the
##   drink bag (a game stretch: NASA fills the bag only inside). Inside, you
##   just drink it.
## - A ration is packed at the lander's ration crate, and eaten only inside
##   (lander, base, a vehicle's cabin): outside, the helmet stays on.

const MHItems := preload("res://scripts/items.gd")
const MHPack := preload("res://scripts/pack.gd")
const BASE_WATER := preload("res://scripts/base_water.gd")
const POUCH := "water_pouch"
const RATION := "ration"
const POUCH_L := 1.0
const LOW_RATIONS := 5   # F1: this few left (shelf + pack) and the note and Castle come

## After any ration's eaten or packed: the low note (and Castle's call), or
## let it go once there's food again.
static func check_rations(world: Node) -> void:
	var notes: Node = world.get("notes") if world != null else null
	if notes == null or not MHGame.needs_food_water(): return
	var low := rations_total(world) <= (LOW_RATIONS if on() else 2)
	if low: notes.think("rations_low")
	elif notes.is_open("rations_low"): notes.let_go("rations_low")

static func on() -> bool:
	return BASE_WATER.on()

## One pouch filled from a tank ("cabin": the lander's core; "base": the
## base tank). The words to show.
static func fill_pouch(world: Node, from: String) -> String:
	if not MHPack.room_for(POUCH): return "No room in the pack for a pouch"
	if from == "cabin":
		var cabin: Node = world.get("cabin_life")
		if cabin == null or float(cabin.core.water_l) < POUCH_L: return "Not a litre left in the tank"
		cabin.core.water_l = float(cabin.core.water_l) - POUCH_L
	else:
		var sim: Object = world.builder.simulation() if world.get("builder") != null else null
		if sim == null or float(sim.get("water_l")) < POUCH_L: return "Not a litre left in the base tank"
		sim.set("water_l", float(sim.get("water_l")) - POUCH_L)
	MHItems.carried.append(POUCH)
	MHPack.sync()
	MHAudio.sfx("suit_fill", -8.0)
	return "Water pouch filled · %d in the pack" % MHItems.count(POUCH)

static func pack_ration(world: Node) -> String:
	var pod: Node = world.get("lifepod")
	if pod == null or int(pod.rations) <= 0: return "The crate's empty"
	if not MHPack.room_for(RATION): return "No room in the pack"
	pod.rations = int(pod.rations) - 1
	MHItems.carried.append(RATION)
	MHPack.sync()
	return "Ration packed · %d in the pack" % MHItems.count(RATION)

## Up to `count` ration packs into the pack, as many as fit (a found locker
## or wreck, F1). How many went in.
static func take_packs(count: int) -> int:
	var got := 0
	while got < count and MHPack.room_for(RATION):
		MHItems.carried.append(RATION)
		got += 1
	if got > 0:
		MHPack.sync()
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null: check_rations(tree.get_first_node_in_group("habitat_world"))
	return got

## Every ration pack you have: the lander's shelf and the pack (F1).
static func rations_total(world: Node) -> int:
	var pod: Node = world.get("lifepod") if world != null else null
	return (int(pod.rations) if pod != null else 0) + MHItems.count(RATION)

## E on one in the pack. "" when it isn't food or water; else the words.
static func use(world: Node, kind: String) -> String:
	var suit: Node = world.get("suit")
	var outside := suit != null and str(suit.get("where")) == "outside"
	match kind:
		POUCH:
			if outside:
				if float(suit.drink_l) > float(suit.DRINK_L) - .05: return "The drink bag's full"
				suit.drink_l = minf(float(suit.DRINK_L), float(suit.drink_l) + POUCH_L)
				suit.dry_hours = 0.0
				MHItems.take(POUCH); MHPack.sync()
				MHAudio.sfx("suit_fill", -6.0)
				return "Pouch clipped to the fill port: bag topped up"
			MHItems.take(POUCH); MHPack.sync()
			BASE_WATER.dry_hours = 0.0
			return "You drink the pouch"
		RATION:
			if outside: return "Eat inside: the helmet stays on"
			var body: Node = world.get("body")
			if body != null: body.eat()
			MHItems.take(RATION); MHPack.sync()
			MHAudio.sfx("ration_eat", -4.0, .06)
			check_rations(world)
			return "Ate a ration"
	return ""
