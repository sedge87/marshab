extends StaticBody3D

## The hab's grow cabinet (docs/silent-outposts.md §15, round 8): a small
## closed grower, like NASA's Veggie on the ISS, built into the module. Slow
## greens under a pink-white lamp, forever: a meal about every 20 hours, up
## to two waiting. It's the survival floor's food (never tied to an outpost);
## the Greenhouse outpost is where abundance comes from. Its shelf also holds
## the ration packs you've carried home from the last drop (scripts/lifepod.gd
## rations). Stand-in shape until the real-look model.

const HOURS_PER_MEAL := 20.0
const MAX_READY := 2

var world: Node
var grown := 0.0      # hours towards the next meal
var meals := 0        # meals of greens to pick
var _last_hour := -1.0
var _leaves: Array = []

func setup(target_world: Node, saved: Dictionary) -> Node3D:
	world = target_world
	name = "GrowCabinet"
	add_to_group("grow_cabinet")
	set_meta("interaction_target", self)
	grown = float(saved.get("grown", HOURS_PER_MEAL * .6))   # its first greens are just sprouting
	meals = int(saved.get("ready", 0))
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
	return {"grown": grown, "ready": meals}

func _process(_delta: float) -> void:
	var hour := MHGame.sol_hour
	if _last_hour >= 0.0:
		var hours := fposmod(hour - _last_hour, 24.0)
		if hours < 6.0: grow(hours)   # a long jump (a load) isn't growing time
	_last_hour = hour

func grow(hours: float) -> void:
	if meals >= MAX_READY: return
	grown += hours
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
	if not MHGame.needs_food_water(): return {"label": label}
	if meals > 0: return {"label": label, "primary": "Pick and eat the greens"}
	if packs > 0: return {"label": label, "primary": "Eat a ration"}
	return {"label": label}

func interact(_actor: Node = null) -> bool:
	if not MHGame.needs_food_water(): return false
	if meals > 0:
		meals -= 1
		_show_growth()
		var body: Node = world.get("body")
		if body != null: body.eat()
		MHAudio.sfx("ration_eat", -4.0, .06)
		MHNotices.post("valid", "Fresh greens", "Not much, but fresh. The next lot's growing.", "log")
		return true
	var pod := _pod()
	return pod != null and pod.eat_ration()
