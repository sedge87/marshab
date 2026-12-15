extends StaticBody3D

## The hab's grow cabinet (docs/archive/design-notes/silent-outposts.md §15, round 8): a small
## closed grower, like NASA's Veggie on the ISS, built into the module. Slow
## greens under a pink-white lamp, forever: a meal about every 20 hours, up
## to two waiting. It's the survival floor's food (never tied to an outpost);
## the Greenhouse outpost is where abundance comes from. Its shelf also holds
## the ration packs you've carried home from the last drop (scripts/lifepod.gd
## rations). Stand-in shape until the real-look model.

const HOURS_PER_MEAL := 20.0
const MAX_READY := 2
const MHItems := preload("res://scripts/items.gd")
const MHPack := preload("res://scripts/pack.gd")
const FERTILISED_H := 72.0       # loop slice 2: gypsum fertiliser, three sols of growing twice as fast

var world: Node
var grown := 0.0      # hours towards the next meal
var meals := 0        # meals of greens to pick
var fertilised := 0.0 # hours of fast growing left (saved)
var _last_hour := -1.0
var _leaves: Array = []

func setup(target_world: Node, saved: Dictionary) -> Node3D:
	world = target_world
	name = "GrowCabinet"
	add_to_group("grow_cabinet")
	set_meta("interaction_target", self)
	grown = float(saved.get("grown", HOURS_PER_MEAL * .6))   # its first greens are just sprouting
	meals = int(saved.get("ready", 0))
	fertilised = float(saved.get("fertilised", 0.0))
	MHStandIn.box(self, Vector3(.9, 1.8, .6), Vector3(0, .9, 0), "white")
	MHStandIn.box(self, Vector3(.78, 1.0, .02), Vector3(0, 1.1, -.31), "glass")
	var lamp := MHStandIn.box(self, Vector3(.7, .03, .4), Vector3(0, 1.58, 0), "white")
	lamp.material_override = MHStandIn.glow(Color(1.0, .78, .9), 1.4)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, .8, .92)
	light.light_energy = .6
	light.omni_range = 2.5
	light.position = Vector3(0, 1.4, -.2)
	add_child(light)
	for shelf in 2:
		for i in 4:
			var leaf := MHStandIn.box(self, Vector3(.12, .12, .12), Vector3(-.27 + i * .18, .72 + shelf * .42, -.05), "white")
			leaf.material_override = MHStandIn.glow(Color(.35, .75, .3), .15)
			_leaves.append(leaf)
	MHStandIn.collider(self, Vector3(.9, 1.8, .6), Vector3(0, .9, 0))
	_show_growth()
	return self

func export_state() -> Dictionary:
	return {"grown": grown, "ready": meals, "fertilised": fertilised}

func _process(_delta: float) -> void:
	var hour := MHGame.sol_hour
	if _last_hour >= 0.0:
		var hours := fposmod(hour - _last_hour, 24.0)
		if hours < 6.0: grow(hours)   # a long jump (a load) isn't growing time
	_last_hour = hour

func grow(hours: float) -> void:
	if meals >= MAX_READY: return
	var fast := minf(hours, fertilised)
	fertilised = maxf(0.0, fertilised - hours)
	grown += hours + fast
	while grown >= HOURS_PER_MEAL and meals < MAX_READY:
		grown -= HOURS_PER_MEAL
		meals += 1
	_show_growth()

func _show_growth() -> void:
	var k := 1.0 if meals > 0 else clampf(grown / HOURS_PER_MEAL, .15, 1.0)
	for leaf in _leaves: (leaf as Node3D).scale = Vector3.ONE * k

func _pod() -> Node:
	return world.get("lifepod") if world != null else null

func interaction_prompt() -> Dictionary:
	var pod := _pod()
	var packs := int(pod.rations) if pod != null else 0
	var label := "Grow cabinet · " + ("greens ready to pick" if meals > 0 else "greens growing (%d%%)" % roundi(grown / HOURS_PER_MEAL * 100.0))
	if packs > 0: label += " · %d ration pack%s on the shelf" % [packs, "" if packs == 1 else "s"]
	if fertilised > 0.0: label += " · fertilised (%d h)" % roundi(fertilised)
	var out := {"label": label}
	if MHItems.count("fertiliser") > 0 and fertilised <= 0.0: out["secondary"] = "Feed it fertiliser"
	if not MHGame.needs_food_water(): return out
	if meals > 0 and packs > 0:
		out["primary"] = "Cook a hot meal (greens + a ration)"
		if not out.has("secondary"): out["secondary"] = "Just eat the greens"
	elif meals > 0: out["primary"] = "Pick and eat the greens"
	elif packs > 0: out["primary"] = "Eat a ration"
	return out

func interact(_actor: Node = null) -> bool:
	if not MHGame.needs_food_water(): return false
	var pod := _pod()
	if meals > 0 and pod != null and int(pod.rations) > 0: return cook()
	if meals > 0:
		meals -= 1
		_show_growth()
		var body: Node = world.get("body")
		if body != null: body.eat()
		MHAudio.sfx("ration_eat", -4.0, .06)
		MHNotices.post("valid", "Fresh greens", "Not much, but fresh. The next lot's growing.", "log")
		return true
	return pod != null and pod.eat_ration()

func interact_secondary(_actor: Node = null) -> bool:
	if MHItems.count("fertiliser") > 0 and fertilised <= 0.0: return feed()
	if meals <= 0 or not MHGame.needs_food_water(): return false
	meals -= 1
	_show_growth()
	var body: Node = world.get("body")
	if body != null: body.eat()
	MHAudio.sfx("ration_eat", -4.0, .06)
	MHNotices.post("valid", "Fresh greens", "Not much, but fresh. The next lot's growing.", "log")
	return true

## Loop slice 2: greens and a ration warmed together. Well fed: it keeps
## you going half as long again (scripts/body.gd).
func cook() -> bool:
	var pod := _pod()
	if meals <= 0 or pod == null or int(pod.rations) <= 0: return false
	meals -= 1
	pod.rations = int(pod.rations) - 1
	_show_growth()
	var body: Node = world.get("body")
	if body != null: body.eat(true)
	MHAudio.sfx("ration_eat", -2.0, .06)
	MHNotices.post("valid", "A hot meal", "Well fed: it keeps you going half as long again.", "log")
	var notes: Node = world.get("notes")
	if notes != null:
		notes.answer("first_meal")
		notes.think("well_fed")
	preload("res://scripts/carry_food.gd").check_rations(world)
	return true

## Gypsum fertiliser from the pack: twice as fast for three sols.
func feed() -> bool:
	if not MHItems.take("fertiliser"): return false
	MHPack.sync()
	fertilised = FERTILISED_H
	MHAudio.sfx("place", -6.0)
	MHNotices.post("valid", "Fertilised", "The greens grow twice as fast for three sols.", "log")
	return true
