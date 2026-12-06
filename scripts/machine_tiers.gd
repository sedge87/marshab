extends Node
const MHItems := preload("res://scripts/items.gd")
const MHPack := preload("res://scripts/pack.gd")
const MHFinds := preload("res://scripts/finds.gd")

## 6 Dec: basic and better machines (Mk II). The robots ran better versions of
## seven machines far out (the far sides and the deep: data/outposts.json
## kit_finds kit_mk2_*). Scan one and you know its Mk II. Then, with the extra
## parts in your pack (or a locker nearby), E on one of yours upgrades it where
## it stands: you only pay for what's new. Upgraded machines keep state "mk2"
## (build_controller.set_interior_state), read by:
##   - habitat_sim.gd: oxygen generator, water processor, grow tray x2 output;
##     ice extractor x2 water; solar array x1.6;
##   - chapter_one.gd fabricator_speed: the Print Shop prints x2 as fast;
##   - suit.gd: an airlock's suit fill x3, and a reserve of 1.5 (45 min).
## The claim (E) shows only when you know it, it isn't Mk II yet, and the parts
## are on hand, so a machine's own E isn't in the way the rest of the time.

const MK2 := {
	"ice_extractor": {"name": "Ice extractor", "says": "twice the ice from the same drill power", "items": {"magnetite": 2, "copper": 2}, "zone": true},
	"water_reclaimer": {"name": "Water processor", "says": "cleans twice the water a sol", "items": {"silica": 2, "clay": 1}},
	"oxygen_generator": {"name": "Oxygen generator", "says": "twice the oxygen", "items": {"clay": 2, "copper": 2}},
	"grow_tray": {"name": "Grow tray", "says": "twice the food", "items": {"gypsum": 2, "silica": 1}},
	"solar": {"name": "Solar array", "says": "60% more power from tracking cells", "items": {"silica": 3, "copper": 2}, "zone": true},
	"fabricator": {"name": "Print Shop", "says": "prints twice as fast", "items": {"magnetite": 1, "copper": 3}},
	"airlock": {"name": "Airlock suit fill", "says": "fills a suit three times as fast, and tops up a 45-minute reserve", "items": {"copper": 2, "clay": 1}, "zone": true},
}
const OUTPUT := 2.0        # Mk II output, x
const SOLAR := 1.6
const FILL := 3.0
const RESERVE := 1.5

static var known: Dictionary = {}   # machine -> true (saved)

var world: Node

static func reset() -> void:
	known = {}

static func export_state() -> Dictionary:
	return {"known": known.keys()}

static func load_state(state: Dictionary) -> void:
	known = {}
	for k in state.get("known", []): known[str(k)] = true

## Whether a saved placement or zone is Mk II.
static func is_mk2(item: Dictionary) -> bool:
	return bool((item.get("state", {}) as Dictionary).get("mk2", false))

func setup(target_world: Node) -> Node:
	world = target_world
	name = "MachineTiers"
	return self

func _ready() -> void:
	add_to_group("interaction_claims")
	add_to_group("machine_tiers")

## A Mk II scanned far out (scripts/slate_lens.gd).
func learn(machine: String) -> void:
	if not MK2.has(machine) or known.has(machine): return
	known[machine] = true
	MHNotices.post("valid", "%s Mk II" % str(MK2[machine].name), "It %s. E on one of yours with %s in your pack upgrades it where it stands." % [str(MK2[machine].says), MHFinds.line(MK2[machine].items)], "log")

## What a looked-at thing is: {machine, pid, at} or {}.
func target_of(target: Node) -> Dictionary:
	var builder: Node = world.get("builder") if world != null else null
	if builder == null: return {}
	var node := target
	while node != null:
		if node.has_meta("interior_placement_id"):
			var id := str(node.get_meta("equipment_id", ""))
			if MK2.has(id) and not bool(MK2[id].get("zone", false)): return {"machine": id, "pid": str(node.get_meta("interior_placement_id")), "at": (node as Node3D).global_position}
			return {}
		var zone_pid := str(node.get_meta("mk2_zone", node.get_meta("zone_placement_id", "")))
		if not zone_pid.is_empty():
			for zone in builder.zones:
				if str(zone.get("placement_id", "")) == zone_pid and MK2.has(str(zone.kind)): return {"machine": str(zone.kind), "pid": zone_pid, "at": (node as Node3D).global_position}
			return {}
		if node.is_in_group("airlock_door"):
			var at := (node as Node3D).global_position
			var cell := Vector2i(roundi(at.x / BuildController.CELL), roundi(at.z / BuildController.CELL))
			for zone in builder.zones:
				if str(zone.get("kind", "")) != "airlock": continue
				for c in zone.cells:
					if (c as Vector2i).distance_to(cell) <= 1.5: return {"machine": "airlock", "pid": str(zone.get("placement_id", "")), "at": at}
			return {}
		node = node.get_parent()
	return {}

func _upgraded(pid: String) -> bool:
	var builder: Node = world.get("builder")
	return bool(builder.interior_state(pid).get("mk2", false)) if builder != null else false

## Upgradable now: known, not Mk II yet, the parts on hand.
func can_upgrade(t: Dictionary) -> bool:
	if t.is_empty() or str(t.pid).is_empty() or not known.has(str(t.machine)) or _upgraded(str(t.pid)): return false
	return MHFinds.short_of(MK2[str(t.machine)].items, world.get("builder"), t.at).is_empty()

func claim_label(target: Node) -> String:
	var t := target_of(target)
	if not can_upgrade(t): return ""
	return "Upgrade to Mk II (%s)" % MHFinds.line(MK2[str(t.machine)].items)

func claim(target: Node, method_name: String) -> bool:
	if method_name != "interact": return false
	var t := target_of(target)
	if not can_upgrade(t): return false
	return upgrade(t)

func upgrade(t: Dictionary) -> bool:
	var builder: Node = world.get("builder")
	if builder == null or not MHFinds.take(MK2[str(t.machine)].items, builder, t.at): return false
	builder.set_interior_state(str(t.pid), "mk2", true)
	MHPack.sync()
	MHAudio.sfx("all_clear", -8.0)
	MHNotices.post("valid", "Upgraded: %s Mk II" % str(MK2[str(t.machine)].name).to_lower(), "It %s now." % str(MK2[str(t.machine)].says), "log")
	return true
