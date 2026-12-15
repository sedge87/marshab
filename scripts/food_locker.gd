extends Node3D

## A crew food locker at a hab outpost (6 Dec, docs/archive/design-notes/food-loop-rundown.md F1):
## the robots stocked it for a crew that never came. E takes the ration packs
## that fit in your pack; what's left stays for next time. Finite, like
## Subnautica's supply crates. The outpost stores locker model stands in
## until its own (model brief: docs/archive/design-notes/food-loop-rundown.md).

const CARRY_FOOD := preload("res://scripts/carry_food.gd")
const MHItems := preload("res://scripts/items.gd")

var opening: Node
var id := ""
var packs := 0
var item := "ration"             # what it holds: ration packs, or (F2) seed tubers
var title := "Crew food locker"
var blurb := "stocked for a crew that never came"

func setup(owner: Node, locker_id: String, left: int, holds := "ration", label := "", about := "") -> void:
	opening = owner
	id = locker_id
	packs = left
	item = holds
	if not label.is_empty(): title = label
	if not about.is_empty(): blurb = about
	name = "FoodLocker_" + id
	var entry := EquipmentCatalog.get_entry("stores_locker")
	var path := str(entry.get("asset_scene", ""))
	# Their own models (docs/archive/design-notes/asset-brief-water-food.md), once they're in.
	var own := "res://assets/models/outposts/%s.glb" % ("crew_food_locker" if holds == "ration" else ("culture_bank" if holds == "algae_culture" else "seed_store"))
	if ResourceLoader.exists(own): path = own
	if not path.is_empty() and ResourceLoader.exists(path): add_child((load(path) as PackedScene).instantiate())
	else: MHStandIn.box(self, Vector3(1.0, 1.9, .6), Vector3(0, .95, 0), "white_painted")
	var size: Array = entry.get("size_m", [1.0, 1.9, .6])
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
	shape.shape = box
	shape.position = Vector3(0, float(size[1]) * .5, 0)
	body.add_child(shape)
	body.set_meta("interaction_target", self)
	add_child(body)

func interaction_prompt() -> Dictionary:
	if packs <= 0: return {"label": title + " · empty"}
	var out := {"label": "%s · %d %s, %s" % [title, packs, _things(packs), blurb]}
	if MHGame.needs_food_water(): out["primary"] = "Take what fits in your pack"
	return out

func interact(_actor: Node = null) -> bool:
	if packs <= 0 or not MHGame.needs_food_water(): return false
	var got := CARRY_FOOD.take_packs(packs) if item == CARRY_FOOD.RATION else CARRY_FOOD.take_items(item, packs)
	if got <= 0:
		MHNotices.post("info", title, "No room in your pack. Make room and come back: %d %s wait here." % [packs, _things(packs)], "log")
		return true
	packs -= got
	if opening != null: opening.food_left[id] = packs
	MHAudio.sfx("place", -6.0)
	var more := (" · %d left" % packs) if packs > 0 else " · it's empty now"
	if item == "seed_tubers": more += ". G on a grow tray picks potatoes; the first planting uses one"
	MHNotices.post("valid", MHItems.label(item), "%d into your pack%s." % [got, more], "log")
	return true

func _things(n: int) -> String:
	if item == CARRY_FOOD.RATION: return "ration pack" + ("" if n == 1 else "s")
	return MHItems.label(item).to_lower()
