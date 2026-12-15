extends Node
const MHItems := preload("res://scripts/items.gd")
const MHPack := preload("res://scripts/pack.gd")
const MHFinds := preload("res://scripts/finds.gd")

## Loop slice 4 (docs/archive/design-notes/subnautica-loop-gap.md, 5 Dec): the Garage's vehicle
## bench. E on the rover charger in a Garage (room_types.gd vehicle_bay)
## opens a small screen (scripts/vehicle_bench_screen.gd): build a cargo
## trike, or, once you've stripped the buggy wreck's motors for magnetite,
## a scout buggy (its plan from scanning the buggy wreck, far out). Parts come from your pack. The build runs about a minute
## by the charger, then the vehicle rolls out beside it, charged.
##
## The Garage itself is learned by scanning the buggy wreck (scan:buggy_wreck
## in data/plans.json). One of each kind: a built buggy takes the wreck's place.

const CHARGER := "rover_charger"
const BUILD_SECONDS := 60.0
const RECIPES := {
	"trike": {"ore": 3, "basalt": 3, "copper": 4, "salt": 1},
}
## The buggy isn't built here (5 Dec, the user's call): it's found parked in
## the Vehicle Yard's hangar. Kept for an older save's stripped wreck.
const LATER := {"buggy": {"ore": 4, "copper": 4, "magnetite": 2, "silica": 2, "basalt": 2}}
const NAMES := {"trike": "Cargo trike", "buggy": "Scout buggy"}
const OUT_M := 4.0   # m out from the charger, where it rolls out

var world: Node
var building := ""         # the kind on the bench now
var left := 0.0            # s still to go
var _at := Transform3D()   # the charger it's building at

func setup(target_world: Node) -> Node:
	world = target_world
	return self

func _ready() -> void:
	add_to_group("interaction_claims")

func _charger(target: Node) -> Node3D:
	var node := target
	while node != null:
		if node.has_meta("interior_placement_id"):
			return node as Node3D if str(node.get_meta("equipment_id", "")) == CHARGER else null
		node = node.get_parent()
	return null

func claim_label(target: Node) -> String:
	if target == null or _charger(target) == null: return ""
	return "Vehicle bench · building %s (%ds)" % [str(NAMES[building]).to_lower(), ceili(left)] if building != "" else "Vehicle bench · build a vehicle"

func claim(target: Node, method_name: String) -> bool:
	if method_name != "interact": return false
	var charger := _charger(target)
	if charger == null: return false
	_at = charger.global_transform
	world.call("open_vehicle_bench")
	return true

## The vehicle of this kind you already have (null if none, or only a wreck).
func have(kind: String) -> Node:
	var v: Node = world.get(kind)
	if v == null or not is_instance_valid(v) or v.get("wrecked") == true: return null
	return v

## The screen's rows: {kind, name, needs, short, state: ready/short/have/building/busy}.
func rows() -> Array:
	var out: Array = []
	for kind in RECIPES:
		var short := MHItems.short_of(RECIPES[kind])
		var state := "ready"
		if building == kind: state = "building"
		elif kind == "buggy" and not buggy_known(): state = "locked"
		elif have(kind) != null: state = "have"
		elif building != "": state = "busy"
		elif not short.is_empty(): state = "short"
		var short_bits: Array = []
		for k in short: short_bits.append("%d %s" % [int(short[k]), "iron-rich rock" if k == "ore" else MHItems.label(str(k)).to_lower()])
		out.append({"kind": kind, "name": NAMES[kind], "needs": MHItems.recipe_line(RECIPES[kind]), "short": ("Short: " + ", ".join(short_bits)) if not short_bits.is_empty() else "", "state": state})
	return out

## The buggy's plan: scan the buggy wreck out past the trike's first runs.
func buggy_known() -> bool:
	var lens: Node = world.get("slate_lens")
	return lens != null and (lens.scanned as Dictionary).has("buggy_wreck")

## Slice 6: add-ons for the vehicles parked in the Garage (scripts/crew_rover.gd
## ADDONS), their plans from fragments by the robots' stalled units.
## [{vehicle, id, label, needs, says, state: fitted/locked/short/ready, short}]
func addon_rows() -> Array:
	var out: Array = []
	for v in get_tree().get_nodes_in_group("vehicle"):
		if v.get("wrecked") == true or not v.has_method("fit_addon") or not bool(v.call("_in_bay")): continue
		var kind := str(v.get("kind"))
		for id in v.ADDONS:
			var spec: Dictionary = v.ADDONS[id]
			if not (spec.get("kinds", ["rover"]) as Array).has(kind) or str(id) == "traction_mats": continue
			var items: Dictionary = spec.get("items", {})
			var needs := MHMaterials.cost_line(spec.cost)
			if not items.is_empty(): needs += " · " + MHFinds.line(items)
			var short := ""
			if MHGame.simulation_on(): short = MHMaterials.short_of(spec.cost)
			if short.is_empty(): short = MHFinds.short_line(items, v.get("builder"), (v as Node3D).global_position)
			var state := "ready"
			if bool(v.call("has_addon", id)): state = "fitted"
			elif not MHChapterOne.known.has(id) and str(MHGame.rule("plans")) != "all": state = "locked"
			elif not short.is_empty(): state = "short"
			out.append({"vehicle": v, "id": str(id), "label": "%s · %s" % [str(spec.label), str(v.call("label"))], "needs": needs, "says": str(spec.says), "state": state, "short": short})
	return out

func start(kind: String) -> bool:
	if building != "" or not RECIPES.has(kind) or have(kind) != null: return false
	if kind == "buggy" and not buggy_known(): return false
	if not MHItems.short_of(RECIPES[kind]).is_empty(): return false
	for k in RECIPES[kind]: MHItems.take(str(k), int(RECIPES[kind][k]))
	MHPack.sync()
	building = kind
	left = BUILD_SECONDS
	MHAudio.sfx("mode_build", -8.0)
	return true

func _process(delta: float) -> void:
	if building == "": return
	left -= delta
	if left <= 0.0: finish()

func finish() -> void:
	var kind := building
	building = ""
	left = 0.0
	var out := _at.origin + _at.basis.z.normalized() * OUT_M
	var vehicle: Node = world.call("build_vehicle", kind, out, _at.basis.get_euler().y)
	MHAudio.sfx("all_clear", -6.0)
	if vehicle == null: return
	MHNotices.post("valid", "Built: %s" % str(NAMES[kind]).to_lower(), "It's rolled out beside the Garage's charger, charged. E on it to drive.", "log")
	var opening: Node = world.get("outposts")
	if opening != null and opening.has_method("first_vehicle"): opening.first_vehicle(kind)

func export_state() -> Dictionary:
	return {"building": building, "left": left, "at": [_at.origin.x, _at.origin.y, _at.origin.z, _at.basis.get_euler().y]}

func load_state(state: Dictionary) -> void:
	building = str(state.get("building", ""))
	left = float(state.get("left", 0.0))
	var a: Array = state.get("at", [0, 0, 0, 0])
	if a.size() >= 4: _at = Transform3D(Basis(Vector3.UP, float(a[3])), Vector3(float(a[0]), float(a[1]), float(a[2])))
