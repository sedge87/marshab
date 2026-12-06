extends Node

## 6 Dec: the Survey room (Subnautica's scanner room). E on its survey console
## opens scripts/survey_screen.gd: pick a material and it sweeps the land, and
## every outcrop of it in range (scripts/outcrops.gd, unspent) goes on your
## slate's map as a find. A new sweep replaces the last one's marks. Range
## 500 m from the console, 1.5 km with a survey mast standing within 60 m of it
## (the mast's spectrometer head on its roof). The marks are map only: plant a
## beacon at the one you want on your compass.
## Learned by scanning the robots' console at the Relay Mast (kit_survey_console).

const CONSOLE := "survey_console"
const MAST := "survey_mast"
const RANGE := 500.0
const MAST_RANGE := 1500.0
const MAST_NEAR := 60.0
const SWEEP_SECONDS := 8.0
const PREFIX := "survey:"

var world: Node
var sweeping := ""        # the kind being swept now
var left := 0.0
var last := {}            # {kind, found} of the last sweep (saved)
var _at := Vector3.ZERO   # the console it's sweeping from

func setup(target_world: Node) -> Node:
	world = target_world
	name = "Survey"
	return self

func _ready() -> void:
	add_to_group("interaction_claims")

func _console(target: Node) -> Node3D:
	var node := target
	while node != null:
		if node.has_meta("interior_placement_id"):
			return node as Node3D if str(node.get_meta("equipment_id", "")) == CONSOLE else null
		node = node.get_parent()
	return null

func claim_label(target: Node) -> String:
	if target == null or _console(target) == null: return ""
	return "Survey console · sweeping (%ds)" % ceili(left) if sweeping != "" else "Survey console · survey for a material"

func claim(target: Node, method_name: String) -> bool:
	if method_name != "interact": return false
	var console := _console(target)
	if console == null: return false
	_at = console.global_position
	world.call("open_survey")
	return true

func _outcrops() -> Node:
	return get_tree().get_first_node_in_group("outcrops") if is_inside_tree() else null

## The materials it can sweep for: [{kind, name}].
func kinds() -> Array:
	var out: Array = []
	var oc := _outcrops()
	if oc == null: return out
	for kind in oc.KINDS: out.append({"kind": str(kind), "name": str(oc.label(str(kind)))})
	return out

## How far it reaches from `at`: further with a survey mast close by.
func reach(at: Vector3) -> float:
	var builder: Node = world.get("builder") if world != null else null
	if builder != null:
		for item in builder.placed_surface:
			if str(item.get("id", "")) == MAST and (item.position as Vector3).distance_to(at) <= MAST_NEAR: return MAST_RANGE
	return RANGE

func start(kind: String) -> bool:
	if sweeping != "": return false
	sweeping = kind
	left = SWEEP_SECONDS
	MHAudio.sfx("mode_build", -12.0)
	return true

func _process(delta: float) -> void:
	if sweeping == "": return
	left -= delta
	if left <= 0.0: finish()

## The sweep's end: the outcrops of that kind in range go on the map.
func finish() -> void:
	var kind := sweeping
	sweeping = ""
	left = 0.0
	var found := sweep(kind, _at)
	last = {"kind": kind, "found": found.size()}
	MHAudio.sfx("all_clear", -10.0)
	var oc := _outcrops()
	var name_is := str(oc.label(kind)).to_lower() if oc != null else kind
	var far := roundi(reach(_at))
	if found.is_empty(): MHNotices.post("info", "Survey: none in range", "No %s within %d m of the console." % [name_is, far], "log")
	else: MHNotices.post("valid", "Survey: %d found" % found.size(), "Every %s within %d m is on your map (M). Plant a beacon at the one you want on your compass." % [name_is, far], "log")

## Marks every unspent outcrop of `kind` within reach of `from` (and clears
## the last sweep's marks). Returns the spots marked.
func sweep(kind: String, from: Vector3) -> Array:
	var known: Node = world.get("known") if world != null else null
	var oc := _outcrops()
	var out: Array = []
	if known != null:
		for id in (known.things as Dictionary).keys():
			if str(id).begins_with(PREFIX): known.things.erase(id)
	if oc == null: return out
	var far := reach(from)
	for s in oc.spots:
		if str(s.kind) != kind or oc.spent(str(s.id)): continue
		if Vector2(s.at.x - from.x, s.at.z - from.z).length() > far: continue
		out.append(s)
		if known != null: known.learn(PREFIX + str(s.id), "find", Vector2(s.at.x, s.at.z) + (known.origin as Vector2), str(oc.label(kind)) + " · survey", "you", "survey")
	return out

func export_state() -> Dictionary:
	return {"last": last.duplicate()}

func load_state(state: Dictionary) -> void:
	last = (state.get("last", {}) as Dictionary).duplicate()
