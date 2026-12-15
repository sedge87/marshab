extends Node
const MHLocker := preload("res://scripts/locker.gd")
const PACK_PAGE := preload("res://scripts/pack_page.gd")

## E on a suit locker or a stores locker (docs/archive/design-notes/inventory.md, step 2): its door
## swings open and the slate comes up two-sided, the pack beside the locker.

var world: Node

func setup(target_world: Node) -> Node:
	world = target_world
	return self

func _ready() -> void:
	add_to_group("interaction_claims")

## [equipment id, placement id] of a placed thing, from any node of it.
func _equipment(target: Node) -> Array:
	var node := target
	while node != null:
		if node.has_meta("interior_placement_id"): return [str(node.get_meta("equipment_id", "")), str(node.get_meta("interior_placement_id"))]
		node = node.get_parent()
	return ["", ""]

func claim_label(target: Node) -> String:
	if target == null: return ""
	var found := _equipment(target)
	return "Open the locker" if str(found[0]) in MHLocker.IDS and not str(found[1]).is_empty() else ""

func claim(target: Node, method_name: String) -> bool:
	if method_name != "interact" or claim_label(target).is_empty(): return false
	var found := _equipment(target)
	open_locker(str(found[1]), str(found[0]), target)
	return true

func open_locker(pid: String, equipment_id: String, target: Node = null) -> bool:
	var pda: Node = world.get("pda")
	if pda == null: return false
	MHLocker.ensure(pid, equipment_id)
	# The door swings open as you reach in (the rig's own hinge, data/equipment_rigs.json).
	var rig := target
	while rig != null and not rig.has_method("set_state_key"): rig = rig.get_parent()
	if rig != null: rig.call("set_state_key", "door", true)
	PACK_PAGE.at_locker = pid
	if bool(pda.get("is_open")): pda.call("close")
	PACK_PAGE.at_locker = pid
	pda.call("open", "pack")
	MHAudio.sfx("door_open", -10.0)
	return true
