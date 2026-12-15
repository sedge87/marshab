extends RefCounted

## Food and water you carry (6 Dec playtest, docs/archive/design-notes/water-loop.md W5b:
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
const PACKED := "packed_meal"
const MEAL_KG := .5            # F2: fresh food a galley meal (or a packed one) takes
const PACKED_SOLS := 30.0      # a packed meal keeps this long in the pack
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

# ---------- F2: the galley ----------

## The base's fresh food store (habitat_food.gd batches), or null.
static func _crops(world: Node) -> RefCounted:
	var builder: Node = world.get("builder") if world != null else null
	var sim: Object = builder.simulation() if builder != null else null
	return sim.get("food") if sim != null else null

static func fresh_kg(world: Node) -> float:
	var crops := _crops(world)
	return float(crops.fresh_kg()) if crops != null else 0.0

## Galley, E: a hot meal from the fresh store. Well fed (body.gd). The words.
static func cook(world: Node) -> String:
	var crops := _crops(world)
	if crops == null or float(crops.fresh_kg()) < MEAL_KG - .001: return "Not enough fresh food in the store: %.1f kg of %.1f. Harvest a tray." % [fresh_kg(world), MEAL_KG]
	# F3: algae paste alone fills you like a ration; with greens or potatoes
	# in the pot it's a hot meal.
	var hot := float(crops.plant_kg()) >= MEAL_KG * .5 - .001
	crops.take_fresh(MEAL_KG)
	var body: Node = world.get("body")
	if body != null: body.eat(hot)
	MHAudio.sfx("ration_eat", -2.0, .06)
	var notes: Node = world.get("notes")
	if notes != null: notes.answer("first_meal")
	if not hot: return "Algae paste, warmed. It fills you, but it's no feast: greens or potatoes with it make a hot meal. %.1f kg fresh left." % fresh_kg(world)
	return "A hot meal from your own harvest. Well fed: it keeps you going half as long again. %.1f kg fresh left." % fresh_kg(world)

## Galley, F: seal a meal for the pack (keeps PACKED_SOLS). The words.
static func pack_meal(world: Node) -> String:
	var crops := _crops(world)
	if crops == null or float(crops.fresh_kg()) < MEAL_KG - .001: return "Not enough fresh food in the store: %.1f kg of %.1f." % [fresh_kg(world), MEAL_KG]
	if not MHPack.room_for(PACKED): return "No room in your pack for a packed meal"
	crops.take_fresh(MEAL_KG)
	MHItems.carried.append(PACKED)
	MHItems.packed_left.append(PACKED_SOLS * 24.0)
	MHItems.packed_left.sort()
	MHPack.sync()
	MHAudio.sfx("place", -6.0)
	return "Meal packed: %d in your pack, each keeps about %d sols. %.1f kg fresh left." % [MHItems.count(PACKED), roundi(PACKED_SOLS), fresh_kg(world)]

## Packed meals age in the pack; one that's gone off is thrown out. Timers
## follow the packed meals actually in the pack (one stored elsewhere and
## brought back starts fresh).
static func spoil(hours: float) -> void:
	var n := MHItems.count(PACKED)
	while MHItems.packed_left.size() > n: MHItems.packed_left.pop_front()
	while MHItems.packed_left.size() < n: MHItems.packed_left.append(PACKED_SOLS * 24.0)
	if n == 0: return
	var gone := 0
	for i in MHItems.packed_left.size(): MHItems.packed_left[i] = float(MHItems.packed_left[i]) - hours
	while not MHItems.packed_left.is_empty() and float(MHItems.packed_left[0]) <= 0.0:
		MHItems.packed_left.pop_front()
		MHItems.take(PACKED)
		gone += 1
	if gone > 0:
		MHPack.sync()
		MHNotices.post("warn", "A packed meal's gone off", "%d thrown out. Packed meals keep about %d sols." % [gone, roundi(PACKED_SOLS)], "log")

## Sols until the oldest packed meal goes off (-1: none carried).
static func packed_sols_left() -> float:
	if MHItems.packed_left.is_empty() or MHItems.count(PACKED) == 0: return -1.0
	return float(MHItems.packed_left[0]) / 24.0

## Up to `count` of `kind` into the pack, as many as fit. How many went in.
static func take_items(kind: String, count: int) -> int:
	var got := 0
	while got < count and MHPack.room_for(kind):
		MHItems.carried.append(kind)
		got += 1
	if got > 0: MHPack.sync()
	return got

## Up to `count` ration packs into the pack, as many as fit (a found locker
## or wreck, F1). How many went in.
static func take_packs(count: int) -> int:
	var got := take_items(RATION, count)
	if got > 0:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null: check_rations(tree.get_first_node_in_group("habitat_world"))
	return got

## Every ration pack you have: the lander's shelf and the pack (F1).
static func rations_total(world: Node) -> int:
	var pod: Node = world.get("lifepod") if world != null else null
	return (int(pod.rations) if pod != null else 0) + MHItems.count(RATION) + MHItems.count(PACKED)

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
		PACKED:
			if outside: return "Eat inside: the helmet stays on"
			var eater: Node = world.get("body")
			if eater != null: eater.eat()
			MHItems.take(PACKED)
			if not MHItems.packed_left.is_empty(): MHItems.packed_left.pop_front()
			MHPack.sync()
			MHAudio.sfx("ration_eat", -4.0, .06)
			check_rations(world)
			return "Ate a packed meal"
		RATION:
			if outside: return "Eat inside: the helmet stays on"
			var body: Node = world.get("body")
			if body != null: body.eat()
			MHItems.take(RATION); MHPack.sync()
			MHAudio.sfx("ration_eat", -4.0, .06)
			check_rations(world)
			return "Ate a ration"
	return ""
