extends StaticBody3D

## One crate of the hab's stores (docs/archive/design-notes/silent-outposts.md §18, 3 Dec), packed
## on Earth for the first crew and riding in the hab on Walker 1's back. Once
## the hab's down they stand along its wall. E opens its equipment list
## (scripts/crate_list_card.gd); take it all and the crate's gone. What's in
## each is scripts/outposts_opening.gd (crate_items, crate_taken).

const BODY := preload("res://assets/models/storm_cargo/pallet.glb")
const LID := preload("res://assets/models/storm_cargo/pallet_lid.glb")
const MHPalette := preload("res://scripts/mh_palette.gd")
const CARD := preload("res://scripts/crate_list_card.gd")
const SIZE := Vector3(1.6, .95, 1.2)   # the cargo crate model, full size
const SCALE := .62                     # a hab crate: about a metre long

var opening: Node
var id := ""
var title := ""

func setup(target_opening: Node, crate_id: String, crate_title: String) -> void:
	opening = target_opening
	id = crate_id
	title = crate_title
	name = "Crate_" + crate_id
	add_to_group("hab_crate")
	set_meta("interaction_target", self)
	var look := Node3D.new()
	look.scale = Vector3.ONE * SCALE
	add_child(look)
	var body: Node3D = BODY.instantiate()
	look.add_child(body)
	MHPalette.apply(body)
	var hinge := Node3D.new()
	hinge.position = Vector3(0, SIZE.y, -SIZE.z * .5)
	look.add_child(hinge)
	var lid: Node3D = LID.instantiate()
	lid.rotation.y = PI
	hinge.add_child(lid)
	MHPalette.apply(lid)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SIZE * SCALE
	shape.shape = box
	shape.position = Vector3(0, SIZE.y * SCALE * .5, 0)
	add_child(shape)

func interaction_prompt() -> Dictionary:
	return {"label": "%s · sealed" % title, "primary": "Open it"}

func interact(_actor: Node = null) -> bool:
	CARD.open(get_tree(), title, opening.crate_items(id), func() -> void: opening.crate_taken(id))
	return true
