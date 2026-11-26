extends SceneTree

# Run with: godot --headless --path . --script res://tests/crew_bunk_test.gd
# Crew Bunk 01 (26 Nov): the new bunk model loads through the equipment rig,
# faces the front (-Z) like other equipment, its curtain closes on the
# modelled "Closed" blend shape, its drawers slide out towards you, and the
# berth lights and sleep work.

func _initialize() -> void:
	var path := str(EquipmentCatalog.get_entry("crew_bunk").get("asset_scene", ""))
	assert(path.contains("crew_bunk_01"), "The catalogue points at Crew Bunk 01 (%s)." % path)
	var bunk: Node3D = load(path).instantiate()
	root.add_child(bunk)
	for i in 3: await process_frame
	var model: Node3D = bunk.get_node("Model")
	var sleep_spot := model.find_child("Sleep_Interact", true, false) as Node3D
	assert(sleep_spot != null and sleep_spot.global_position.z < 0.0, "The open side faces -Z, like the other equipment.")
	var curtain := model.find_child("Curtain_Fabric", true, false) as MeshInstance3D
	var shape := curtain.find_blend_shape_by_name("Closed")
	assert(shape >= 0 and is_zero_approx(curtain.get_blend_shape_value(shape)), "The curtain starts open.")
	assert(str(bunk.interaction_prompt().get("primary", "")) == "Draw curtain", "E draws the curtain: %s" % str(bunk.interaction_prompt()))
	bunk.interact()
	await create_timer(.6).timeout
	assert(is_equal_approx(curtain.get_blend_shape_value(shape), 1.0), "E closes it on the modelled shape.")
	var drawer := model.find_child("Drawer_01_Visual", true, false) as Node3D
	var before := drawer.global_position
	bunk.interact_tertiary()
	await create_timer(.6).timeout
	var moved := drawer.global_position - before
	assert(moved.z < -.4 and absf(moved.x) < .01, "Drawer 1 slides out to the front (moved %s)." % str(moved))
	var light := bunk.find_child("RigLight", true, false) as Light3D
	assert(light != null and not light.visible, "The berth light starts off.")
	bunk.interact_secondary()
	assert(light.visible, "F turns the berth lights on.")
	assert(str(bunk.interaction_prompt().get("sleep", "")) != "" or bunk.has_method("interact_sleep"), "Z sleeps here.")
	var box := AABB()
	var first := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mesh as MeshInstance3D).global_transform * (mesh as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	print("Crew bunk test passed: Crew Bunk 01 loads, faces -Z, curtain on its blend shape, drawers slide out the front, lights and sleep. Bounds %s + %s" % [str(box.position.snapped(Vector3.ONE * .01)), str(box.size.snapped(Vector3.ONE * .01))])
	quit()
