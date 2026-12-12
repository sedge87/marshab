extends SceneTree

func _initialize() -> void:
	var controller := BuildController.new()
	# Since A4 (9bc6a9c, 14 Nov) anything built must be in a base's build area
	# (60 m of its core); the self-tests' rooms sit near the origin.
	controller.bases[controller.active_base] = {"centre": Vector2(3, 3), "y": 0.0}
	var passed := controller.run_outline_airlock_attachment_self_test() and controller.run_outline_grid_door_self_test() and controller.run_angled_outline_connector_self_test()
	controller.free()
	quit(0 if passed else 1)
