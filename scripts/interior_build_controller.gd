class_name MHInteriorBuildController
extends Node
const MHPlacementGhost := preload("res://scripts/placement_ghost.gd")

## First-person construction is intentionally independent from BuildController's
## exterior plan camera.  It uses catalogue effects/costs, but records metres
## and yaw rather than a single exterior-grid cell.

const BUILD_RANGE := 4.8
const MHResources := preload("res://scripts/mh_resources.gd")
const ModelThumbnails := preload("res://scripts/model_thumbnails.gd")
const MODEL_PREVIEW := preload("res://scripts/model_preview.gd")
const BUILD_RULES := preload("res://scripts/build_rules.gd")   # step 3c: the fit-out kit first
## The build bar's last tab: doors, windows and removing things.
const STRUCTURE_TAB := "_structure"
## 6 Dec playtest: the builder wheel replaces the bar (scripts/build_wheel.gd).
const BUILD_WHEEL := preload("res://scripts/build_wheel.gd")
const FAB_SCREEN := preload("res://scripts/fabricator_screen.gd")
var _wheel: Control
const HERE_TAB := "_here"
## Chapter one: what's been unpacked or made and not placed yet.
const UNPACKED_TAB := "_unpacked"
const STRUCTURE_TOOLS := [
	{"id": "partition", "label": "Partition wall", "icon": "brick-wall", "text": "Divide a room into bedrooms or cubicles. Hold the mouse button and drag along the floor to draw 1.5 m panels; R switches to 45° panels. The room stays one space for air and heat."},
	{"id": "partition_glass", "label": "Glass partition", "icon": "panels-top-left", "text": "A glass panel in a metal frame: it divides the room but keeps it open and light. Drag to draw, or aim at a wall panel to glaze it."},
	{"id": "partition_half", "label": "Half-glass partition", "icon": "panels-top-left", "text": "Solid to waist height with glass above: private enough for a desk or a bunk, but the room still feels open. Drag to draw, or aim at a wall panel to change it."},
	{"id": "partition_door", "label": "Partition door", "icon": "door-open", "text": "A door in a partition wall: aim at a wall panel to turn it into a door, or at the floor to add one. Press E to open it: it swings away from you."},
	{"id": "partition_glass_door", "label": "Glass door", "icon": "door-open", "text": "A glass door in a metal frame, for a partition: light gets through but it still closes off the space. Aim at a wall panel, or at the floor to add one."},
	{"id": "interior_door", "label": "Room door", "icon": "door-closed", "text": "A doorway in a shared wall, so two sealed rooms connect, including a side doorway from a corridor into the room it runs past. For a corridor's end, aim at the floor right by the opening."},
	{"id": "open_wall", "label": "Open wall", "icon": "door-open", "text": "Takes out a shared wall bay, or the hatch in it, so the two spaces share one floor and one air: a corridor running straight into a room, or two rooms opened up. Aim at the wall or hatch; a Room door puts a door back."},
	{"id": "window", "label": "Window", "icon": "sun", "text": "Glazes one wall bay. On an outside wall, a view of Mars, but glass loses heat faster than the hull. On a wall between two rooms, a window into the next room that loses no heat."},
	{"id": "upgrade_regolith", "label": "Regolith shielding", "icon": "shield", "text": "Bags of Mars soil stacked against an outside wall, against radiation. Printed by the regolith printer, so it costs no cargo once you're printing. Aim at an outside wall."},
	{"id": "upgrade_water", "label": "Water wall", "icon": "droplets", "text": "A water tank panel on an outside wall. Water is one of the best radiation shields. Aim at an outside wall."},
	{"id": "upgrade_roof", "label": "Roof shielding", "icon": "house", "text": "Regolith piled on the whole roof of a room: most radiation comes from overhead. Aim at the ceiling."},
	{"id": "upgrade_acoustic", "label": "Sound insulation", "icon": "volume-x", "text": "Padded panels on a wall between two rooms, so a noisy neighbour (the Workshop, Life Support, a printer) doesn't keep anyone awake. Aim at a shared wall."},
	{"id": "remove", "label": "Remove", "icon": "trash-2", "text": "Aim at an item, door, window or wall upgrade and click to remove it. Cargo is refunded."},
]
# The selector starts with the validated Living Quarters batch, then keeps the
# existing vertical-slice equipment available for its own valid rooms.
const QUICK_ITEMS := ["crew_bunk", "locker", "common_table", "task_light", "privacy_divider", "exercise_station", "crew_chair", "crew_personal_desk", "grow_tray", "seedling_station", "nutrient_mixer", "harvest_cart", "hydroponics_sensor_panel", "greenhouse_planter", "greenhouse_shade_screen", "greenhouse_observation_seat", "pollination_tool_station", "air_recycler", "water_reclaimer", "oxygen_reserve_tank", "thermal_control_unit", "life_support_console", "science_workbench", "sample_analysis_station", "microscope_station", "planetary_data_console", "sample_storage_cabinet", "medical_cabinet", "medical_exam_cot", "cargo_rack", "spares_cabinet", "cold_storage_unit", "tool_bench", "equipment_bench", "survey_console", "galley_counter", "galley_sink", "food_warmer", "pantry_cabinet", "potable_water_dispenser", "hygiene_shower", "hygiene_toilet", "hygiene_washbasin", "waste_sorting_unit", "general_module_rack", "treadmill", "cycle_ergometer", "communications_station", "corridor_light_strip", "wayfinding_panel", "fire_safety_station", "utility_conduit", "airlock_control_panel", "suit_service_panel", "dust_grate", "emergency_supply_lockbox", "power_distribution_panel", "battery_bank", "inverter_cabinet", "reactor_monitor_console", "rover_charger", "docking_port", "eva_tool_station", "suit_rack", "decontamination_arch"]

var builder: BuildController
var player: CharacterBody3D
var active := false
var selected_id := "crew_bunk"
var rotation_offset := 0.0
## Hold R to keep turning (a tap still turns 15°); Shift+R turns the other way.
const HOLD_DELAY := .25
const HOLD_SPEED := deg_to_rad(120.0)
var _r_held := 0.0
var preview: Node3D
var _hit := {}
var _valid_reason := "Look at an interior floor, wall or ceiling"
var _hud: CanvasLayer
var _selector_open := false
var _preview_material_valid := true
var _selector_tabs: HBoxContainer
var _selector_cards: HBoxContainer
var _selector_context: Label
var _selector_zone_kind := ""
var _selector_group := ""
var _selector_items: Array[String] = []   # what fits the room the player is in
var _catalog_items: Array[String] = []    # everything unlocked, for the fixed tabs
var _blocked_note := ""
var _blocked_until := 0
var _remove_mode := false
var _selected_structure := ""
var _door_target := {}
var _window_target := {}
var _mode_switcher: Dictionary = {}
# Build bar (AAA layout): bottom tabs and picture cards, a turning 3D preview
# with real numbers on the right, and a placement tag under the crosshair.
var _bar: PanelContainer
var _details: PanelContainer
var _preview_3d: SubViewportContainer
var _preview_stage: Control
var _details_group: Label
var _details_title: Label
var _details_text: Label
var _details_chips: HFlowContainer
var _tag: PanelContainer
var _tag_label: Label
var _tag_icon: TextureRect
var _hints: Label
var _was_minimal := false
var _partition_target := {}
var _last_painted := ""
## A drag draws along the line it started on: the first panel, and the last
## step along that line painted (so a laggy frame fills the gap, and aiming
## at a panel just drawn can't start another line).
var _drag_start := {}
var _drag_step := 0
## Partition tools: R switches between straight and 45° panels.
var _partition_angled := false

## Every placeable interior item, in inventory-group order (outdoor props
## excluded): new catalogue items appear here without code changes.
func _catalogue_ids() -> Array:
	var ids: Array = []
	for group in EquipmentCatalog.groups():
		for id in EquipmentCatalog.ids_in_group(str(group.id)):
			if not ids.has(id): ids.append(id)
	return ids

func setup(target_player: CharacterBody3D, target_builder: BuildController) -> void:
	player = target_player
	builder = target_builder

func enter() -> void:
	if active or builder == null or player == null:
		return
	active = true
	preload("res://scripts/feature_hints.gd").first(get_tree(), "interior")
	# The kit drop's lesson, part 2 (docs/archive/design-notes/first-base-kit.md): Castle, once.
	var world_node: Node = builder.get("world")
	var opening: Node = world_node.get("outposts") if world_node != null else null
	if opening != null and opening.has_method("say_once") and bool(opening.get("home_down")): opening.say_once("oo_lesson_furnish")
	rotation_offset = 0.0
	player.set_meta("interior_build_active", true)
	var explore := get_tree().get_first_node_in_group("explore_hud")
	if explore != null:
		_was_minimal = bool(explore.get("_minimal"))
		explore.call("set_minimal", true)   # a clean screen while building
	_build_hud()
	_refresh_contextual_selector(true)
	# Choosing the part is the first step of interior construction, rather than
	# a hidden secondary menu. Selecting a tile returns to the aimed placement
	# view with the mouse captured.
	_set_selector_open(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	MHAudio.sfx("mode_build", -2.0, 0.0)
	MHAudio.build_layer(true)
	_refresh_preview(true)

func exit() -> void:
	if not active:
		return
	active = false
	player.set_meta("interior_build_active", false)
	_key_strip_state = ""
	get_tree().call_group("explore_hud", "set_key_strip", [])
	var explore := get_tree().get_first_node_in_group("explore_hud")
	if explore != null and not _was_minimal: explore.call("set_minimal", false)
	if preview != null:
		preview.queue_free()
		preview = null
	if _hud != null:
		_hud.queue_free()
		_hud = null
		_mode_switcher = {}
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	MHAudio.sfx("mode_explore", -2.0, 0.0)
	MHAudio.build_layer(false)

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_B and event.shift_pressed:
			_switch_to_site_plan()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_B and not _selector_open:
			_set_selector_open(true)   # B: the wheel; B again (wheel open) leaves
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_B or event.keycode == KEY_ESCAPE:
			exit()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_R and _selected_structure.begins_with("partition"):
			_partition_angled = not _partition_angled
			_refresh_preview(true)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_R:
			rotation_offset = wrapf(rotation_offset + (-PI if event.shift_pressed else PI) / 12.0, -PI, PI)
			_refresh_preview(true)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_TAB:
			_set_selector_open(not _selector_open)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_X or event.keycode == KEY_DELETE:
			if _remove_mode and event.keycode == KEY_X:
				_remove_mode = false
				_set_selector_open(true)
				_refresh_preview(true)
			else:
				_set_remove_mode(true)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_Z and event.ctrl_pressed:
			if builder.undo_last_structure(): _refresh_preview(true)
			get_viewport().set_input_as_handled()
			return
		if false and (event.keycode == KEY_Q or event.keycode == KEY_E):   # (the bar's tabs; the wheel has none)
			var tabs := _tab_ids()
			if not tabs.is_empty():
				var index := maxi(0, tabs.find(_selector_group))
				_select_selector_group(tabs[(index + (1 if event.keycode == KEY_E else -1) + tabs.size()) % tabs.size()])
				MHAudio.sfx("ui_click", -6.0)
			get_viewport().set_input_as_handled()
			return
		# Only the number keys 1-9 pick cards (letters are movement and tools).
		var number := int(event.keycode) - int(KEY_1)
		var visible_cards := _visible_ids()
		if false and event.keycode >= KEY_1 and event.keycode <= KEY_9 and not event.ctrl_pressed and number < visible_cards.size():
			_pick_card(visible_cards[number])
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			# The palette is a non-modal picker. A click on the scene beside it
			# commits the selected hologram immediately, then restores look input.
			if _selector_open:
				if not _pointer_over_selector():
					_set_selector_open(false)
					_place_preview()
					get_viewport().set_input_as_handled()
				return
			if _remove_mode:
				_remove_target()
			else:
				_place_preview()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT and not _selector_open:
			# Take back what you're aiming at: it goes back on the wheel.
			_remove_target()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rotation_offset = wrapf(rotation_offset + (PI / 24.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -PI / 24.0), -PI, PI)
			_refresh_preview(true)
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not active:
		return
	_hold_rotate(delta)
	_refresh_preview(false)

## While R is held past HOLD_DELAY the item turns smoothly.
func _hold_rotate(delta: float) -> bool:
	if not Input.is_physical_key_pressed(KEY_R):
		_r_held = 0.0
		return false
	_r_held += delta
	if _r_held < HOLD_DELAY: return false
	var direction := -1.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0
	rotation_offset = wrapf(rotation_offset + HOLD_SPEED * delta * direction, -PI, PI)
	return true

func _camera() -> Camera3D:
	return player.get_node_or_null("Head/Camera3D") as Camera3D

func _raycast() -> Dictionary:
	var camera := _camera()
	if camera == null or not camera.is_inside_tree():
		return {}
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin + -camera.global_transform.basis.z * BUILD_RANGE)
	query.exclude = [player.get_rid()]
	query.collision_mask = 1
	var space := camera.get_world_3d().direct_space_state
	var hit := space.intersect_ray(query)
	# Shielding, insulation and windows go on the walls and ceiling, so the aim
	# passes through furniture: a room is usually furnished by then.
	if not (_selected_structure.begins_with("upgrade_") or _selected_structure == "window") or _remove_mode: return hit
	for i in 8:
		var body := hit.get("collider") as Node
		if body == null or builder.furnishing == null or not builder.furnishing.is_ancestor_of(body): return hit
		query.exclude = query.exclude + [hit.rid]
		hit = space.intersect_ray(query)
	return hit

func _refresh_preview(force_rebuild: bool) -> void:
	_hit = _raycast()
	_refresh_contextual_selector()
	if _remove_mode:
		_valid_reason = "Removal tool · aim at an item, door or window"
		if preview != null:
			preview.visible = false
		_update_hud()
		return
	if _hit.is_empty():
		_valid_reason = "Look at a completed interior surface"
		if preview != null: preview.visible = false
		_update_hud()
		return
	var point: Vector3 = _hit.position
	var normal: Vector3 = _hit.normal.normalized()
	if _selected_structure == "window":
		_window_target = builder.window_target_at(point, true)
		_valid_reason = builder.window_invalid_reason(_window_target)
		if force_rebuild or preview == null:
			if preview != null: preview.queue_free()
			preview = _window_preview()
			preview.name = "WindowPreview"
			add_child(preview)
			_preview_material_valid = not _valid_reason.is_empty()
		if _preview_material_valid != _valid_reason.is_empty():
			_set_preview_material(preview, _valid_reason.is_empty())
			_preview_material_valid = _valid_reason.is_empty()
		preview.visible = not _window_target.is_empty()
		if not _window_target.is_empty():
			preview.transform = builder.window_target_transform(_window_target)
			preview.scale = Vector3(float(_window_target.length) / BuildController.CELL, 1, 1)
		_update_hud()
		return
	if _selected_structure.begins_with("upgrade_"):
		var upgrade := _selected_structure.trim_prefix("upgrade_")
		var target: Dictionary = builder.upgrade_target_at(upgrade, point, normal)
		_upgrade_target = target
		_valid_reason = builder.upgrade_invalid_reason(upgrade, target)
		var key := str(target.get("mid", target.get("cells", ""))) + str(snappedf(point.y, .5))
		if force_rebuild or preview == null or key != _upgrade_key:
			_upgrade_key = key
			if preview != null: preview.queue_free()
			preview = _upgrade_preview(upgrade, target, point.y)
			preview.name = "UpgradePreview"
			add_child(preview)
			_set_preview_material(preview, _valid_reason.is_empty())
			_preview_material_valid = _valid_reason.is_empty()
		elif _preview_material_valid != _valid_reason.is_empty():
			_set_preview_material(preview, _valid_reason.is_empty())
			_preview_material_valid = _valid_reason.is_empty()
		preview.visible = not target.is_empty()
		_update_hud()
		return
	if _selected_structure.begins_with("partition"):
		_partition_target = builder.partition_segment_at(point - normal * .05 if absf(normal.y) < .5 else point, _partition_angled and absf(normal.y) >= .5)
		# Aiming at a panel that's already there (straight or 45°): that panel.
		var existing := builder.partition_index_near(point) if absf(normal.y) < .5 else -1
		if existing >= 0: _partition_target = {"a": builder.partitions[existing].a, "b": builder.partitions[existing].b}
		var door := _selected_structure in ["partition_door", "partition_glass_door"]
		var glass := _selected_structure in ["partition_glass", "partition_glass_door"]
		var half := _selected_structure == "partition_half"
		_valid_reason = builder.partition_invalid_reason(_partition_target, door, glass, half)
		if force_rebuild or preview == null:
			if preview != null: preview.queue_free()
			preview = _partition_preview(door)
			preview.name = "PartitionPreview"
			add_child(preview)
			_preview_material_valid = not _valid_reason.is_empty()
		if _preview_material_valid != _valid_reason.is_empty():
			_set_preview_material(preview, _valid_reason.is_empty())
			_preview_material_valid = _valid_reason.is_empty()
		preview.visible = true
		preview.transform = builder.partition_transform(_partition_target)
		if not _partition_target.is_empty():
			preview.scale.x = (_partition_target.a as Vector2).distance_to(_partition_target.b) / BuildController.PARTITION_STEP
		# Hold the button and drag to keep drawing panels along the first one's line.
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _selector_open and not door and not _drag_start.is_empty() and absf(normal.y) >= .5:
			_drag_partitions(Vector2(point.x, point.z), glass, half)
		_update_hud()
		return
	if _selected_structure in ["interior_door", "open_wall"]:
		_door_target = builder.interior_door_from_world_point(point, normal)
		_valid_reason = builder.interior_door_target_invalid_reason(_door_target) if _selected_structure == "interior_door" else builder.open_wall_invalid_reason(_door_target)
		if force_rebuild or preview == null:
			if preview != null: preview.queue_free()
			preview = _interior_door_preview(_door_target, normal)
			preview.name = "InteriorDoorPreview"
			add_child(preview)
			_set_preview_material(preview, _valid_reason.is_empty())
			_preview_material_valid = _valid_reason.is_empty()
		elif _preview_material_valid != _valid_reason.is_empty():
			_set_preview_material(preview, _valid_reason.is_empty())
			_preview_material_valid = _valid_reason.is_empty()
		_position_interior_door_preview(preview, _door_target, normal)
		preview.visible = true
		_update_hud()
		return
	var on_top := _stack_point()
	if on_top != Vector3.INF:
		point = on_top
		normal = Vector3.UP
	_snap_yaw = NAN
	var beside := _side_by_side(point)
	if not beside.is_empty():
		point = beside.point
		_snap_yaw = float(beside.yaw)
	elif on_top == Vector3.INF and snapping():
		point = _grid_point(point, normal)
	_valid_reason = builder.free_interior_invalid_reason(selected_id, point, normal, _placement_yaw(normal))
	if force_rebuild or preview == null:
		if preview != null: preview.queue_free()
		preview = builder.free_interior_visual(selected_id, point, _placement_yaw(normal))
		preview.name = "InteriorBuildPreview"
		preview.set_meta("preview", true)
		_strip_behaviour(preview)
		add_child(preview)
		_disable_preview_collision(preview)
		_set_preview_material(preview, _valid_reason.is_empty())
		_preview_material_valid = _valid_reason.is_empty()
	else:
		preview.position = point + normal * .012
		preview.rotation.y = _placement_yaw(normal)
		if _preview_material_valid != _valid_reason.is_empty():
			_set_preview_material(preview, _valid_reason.is_empty())
			_preview_material_valid = _valid_reason.is_empty()
	preview.visible = true
	_update_hud()

## Aiming at a table, desk, counter, shelf or crate with a small item: the
## spot on its working top under the crosshair (not the top of its collision
## box). For shelving, the first shelf the line of sight lands on. Vector3.INF
## when that doesn't apply.
func _stack_point() -> Vector3:
	if not bool(EquipmentCatalog.get_entry(selected_id).get("stackable", false)):
		return Vector3.INF
	var node := _hit.get("collider") as Node
	while node != null and not node.has_meta("interior_placement_id"):
		node = node.get_parent()
	if node == null:
		return Vector3.INF
	for item in builder.placed_interior:
		if str(item.get("placement_id", "")) != str(node.get_meta("interior_placement_id")):
			continue
		var entry := EquipmentCatalog.get_entry(str(item.get("id", "")))
		var camera := _camera()
		var direction := -camera.global_transform.basis.z
		if direction.y > -.05:
			return Vector3.INF
		var at: Vector3 = item.get("position", Vector3.ZERO)
		var best := Vector3.INF
		var nearest := INF
		for top in builder.surface_tops(entry):
			var t := (at.y + float(top) - camera.global_position.y) / direction.y
			var spot := camera.global_position + direction * t
			if t > 0.0 and t < nearest and builder._rests_within(spot, Vector3(.02, 0, .02), 0.0, at, builder._surface_size(entry), float(item.get("rotation_y", 0.0))):
				nearest = t
				best = spot
		return best
	return Vector3.INF

## Units that line up (galley benches): aiming near the end of one already
## placed snaps the new one flush against it, facing the same way, as long as
## that spot is free. {} when there's nothing to snap to.
const SIDE_SNAP_REACH := .5
var _snap_yaw := NAN
func _side_by_side(point: Vector3) -> Dictionary:
	var entry := EquipmentCatalog.get_entry(selected_id)
	if not bool(entry.get("snaps_side_by_side", false)): return {}
	# The builder's own footprint, plus the 2 cm breathing gap it insists on.
	var width: float = builder._free_interior_size(entry).x + .025
	var best := {}
	var nearest := SIDE_SNAP_REACH
	for item in builder.placed_interior:
		if str(item.get("id", "")) != selected_id: continue
		var yaw := float(item.get("rotation_y", 0.0))
		var along := Basis(Vector3.UP, yaw).x
		for side: float in [-1.0, 1.0]:
			var spot: Vector3 = (item.get("position", Vector3.ZERO) as Vector3) + along * width * side
			spot.y = point.y
			var gap := Vector2(spot.x - point.x, spot.z - point.z).length()
			if gap < nearest and builder.free_interior_invalid_reason(selected_id, spot, Vector3.UP, yaw).is_empty():
				nearest = gap
				best = {"point": spot, "yaw": yaw}
	return best

## Hold Shift to snap (playtest request, 25 Oct): items sit on a 25 cm grid
## (wall items along the wall and up it) and floor items turn in right
## angles, square to the room, so rows and corners line up.
const SNAP_STEP := .25
func snapping() -> bool:
	return Input.is_key_pressed(KEY_SHIFT)

func _grid_point(point: Vector3, normal: Vector3) -> Vector3:
	var snapped := point
	if absf(normal.y) > .7:   # the floor: across it
		snapped.x = snappedf(point.x, SNAP_STEP)
		snapped.z = snappedf(point.z, SNAP_STEP)
	else:                      # a wall: along it and up it, not into it
		snapped.y = snappedf(point.y, SNAP_STEP)
		if absf(normal.x) > absf(normal.z): snapped.z = snappedf(point.z, SNAP_STEP)
		else: snapped.x = snappedf(point.x, SNAP_STEP)
	return snapped

func _placement_yaw(normal: Vector3) -> float:
	if not is_nan(_snap_yaw): return _snap_yaw
	# Floor equipment follows the viewer's heading. Future wall entries face out
	# from the hit surface without requiring an exterior-grid direction.
	var entry := EquipmentCatalog.get_entry(selected_id)
	if str(entry.get("placement", "floor")) == "wall":
		return atan2(-normal.x, -normal.z) + rotation_offset
	# Models face -Z; turn them half round so the front faces the player.
	var yaw := player.rotation.y + PI + float(entry.get("model_rotation_y", 0.0)) + rotation_offset
	return snappedf(yaw, PI * .5) if snapping() else yaw

## A hologram is only a shape: no interaction rig (its lamps, glow materials
## and cupboard interiors) and no inspect wrapper running on it.
func _strip_behaviour(node: Node) -> void:
	for child in node.find_children("*", "", true, false):
		if child.get_script() != null: child.set_script(null)

func _disable_preview_collision(node: Node) -> void:
	for body in node.find_children("*", "StaticBody3D", true, false):
		(body as StaticBody3D).collision_layer = 0
	for shape in node.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).disabled = true
	for light in node.find_children("*", "Light3D", true, false):
		(light as Light3D).visible = false

func _set_preview_material(node: Node, valid: bool) -> void:
	MHPlacementGhost.apply(node, valid)

func _interior_door_preview(target: Dictionary, hit_normal: Vector3) -> Node3D:
	var holder := Node3D.new()
	# A thin frame rides just proud of the face being aimed at. A solid door
	# preview was visually indistinguishable from clipping through the wall.
	# The holder's local X runs along the wall (grid or angled), so the frame
	# below is built once in that frame.
	_position_interior_door_preview(holder, target, hit_normal)
	var opening_width := 1.22
	var opening_height := 2.42
	var surface := MeshInstance3D.new()
	var surface_mesh := QuadMesh.new()
	surface_mesh.size = Vector2(opening_width, opening_height)
	surface.mesh = surface_mesh
	var surface_material := StandardMaterial3D.new()
	surface_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface_material.albedo_color = Color("#57F6B3", .1)
	surface_material.emission_enabled = true
	surface_material.emission = Color("#57F6B3")
	surface_material.emission_energy_multiplier = .6
	surface_material.no_depth_test = true
	surface.material_override = surface_material
	holder.add_child(surface)
	for offset in [-opening_width * .5, opening_width * .5]:
		var jamb := MeshInstance3D.new()
		var jamb_mesh := BoxMesh.new()
		jamb_mesh.size = Vector3(.10, opening_height, .055)
		jamb.mesh = jamb_mesh
		jamb.position.x = offset
		holder.add_child(jamb)
	var header := MeshInstance3D.new()
	var header_mesh := BoxMesh.new()
	header_mesh.size = Vector3(opening_width + .11, .075, .055)
	header.mesh = header_mesh
	header.position.y = opening_height * .5
	holder.add_child(header)
	return holder

func _position_interior_door_preview(holder: Node3D, target: Dictionary, hit_normal: Vector3) -> void:
	var opening := builder.interior_door_target_transform(target)
	holder.transform = Transform3D(opening.basis, opening.origin + Vector3.UP * 1.45 + hit_normal * .065)

## Bay-sized ghost of the glazed band, shown on the wall bay being aimed at.
## Dragging: the panels along the first panel's line up to where the floor
## is aimed at, every one in between (a slow frame doesn't leave gaps), one
## step at a time from the last painted.
func _drag_partitions(aim: Vector2, glass: bool, half := false) -> void:
	var a: Vector2 = _drag_start.get("a", Vector2.ZERO)
	var b: Vector2 = _drag_start.get("b", Vector2.ZERO)
	var length := a.distance_to(b)
	if length < .1: return
	var along := (b - a) / length
	var step := roundi((aim - (a + b) * .5).dot(along) / length)
	if step == _drag_step: return
	var direction := signi(step - _drag_step)
	while _drag_step != step:
		_drag_step += direction
		var shift := along * length * _drag_step
		var segment := {"a": a + shift, "b": b + shift}
		if builder.partition_index(segment) >= 0: continue
		if not builder.partition_invalid_reason(segment, false, glass, half).is_empty(): continue
		if builder.place_partition(segment, false, glass, half): MHAudio.sfx("place", -4.0)

## Ghost of a partition panel (or door frame) for the aimed segment.
func _partition_preview(door: bool) -> Node3D:
	var holder := Node3D.new()
	var height := BuildController.ROOM_HEIGHT - .12
	var parts: Array = [[Vector3(BuildController.PARTITION_STEP, height, BuildController.PARTITION_THICKNESS), Vector3(0, height * .5, 0)]]
	if door:
		parts = [[Vector3(.1, height, .12), Vector3(-.7, height * .5, 0)], [Vector3(.1, height, .12), Vector3(.7, height * .5, 0)], [Vector3(1.3, height - 2.1, .1), Vector3(0, 2.1 + (height - 2.1) * .5, 0)]]
	for part in parts:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new(); box.size = part[0]; mesh.mesh = box
		mesh.position = part[1]
		holder.add_child(mesh)
	_set_preview_material(holder, true)
	return holder

var _upgrade_target := {}
var _upgrade_key := ""

## A ghost of the upgrade on the inside face you're looking at: a panel over
## the wall bay, or one under each ceiling square of the room. (The real
## shielding goes on the outside, where you can't see it from in here.)
func _upgrade_preview(upgrade: String, target: Dictionary, ceiling_y: float) -> Node3D:
	var holder := Node3D.new()
	if target.is_empty(): return holder
	var cell_size: float = BuildController.CELL
	var slabs: Array = []
	if upgrade == "roof":
		for cell in target.cells: slabs.append([Vector3(cell.x * cell_size, ceiling_y - .04, cell.y * cell_size), Vector3(cell_size - .1, .04, cell_size - .1), Basis.IDENTITY])
	else:
		var outward: Vector2 = target.outward
		var basis: Basis = builder._bay_basis(Vector2(-outward.y, outward.x), outward)
		var mid := Vector3(target.mid.x, builder.habitat_base_y + 1.45, target.mid.y)
		var thick := .14 if upgrade == "acoustic" else .04
		slabs.append([mid - Vector3(outward.x, 0, outward.y) * (0.0 if upgrade == "acoustic" else .16), Vector3(float(target.get("length", cell_size)) - .1, 2.8, thick), basis])
	for slab in slabs:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = slab[1]
		mesh.mesh = box
		mesh.transform = Transform3D(slab[2], slab[0])
		holder.add_child(mesh)
	return holder

func _window_preview() -> Node3D:
	var holder := Node3D.new()
	var band := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(BuildController.CELL - .5, BuildController.WINDOW_HEAD - BuildController.WINDOW_SILL, .34)
	band.mesh = mesh
	band.position.y = (BuildController.WINDOW_SILL + BuildController.WINDOW_HEAD) * .5 - BuildController.ROOM_HEIGHT * .5
	holder.add_child(band)
	var outline := MeshInstance3D.new()
	var outline_mesh := BoxMesh.new()
	outline_mesh.size = Vector3(BuildController.CELL, BuildController.ROOM_HEIGHT, .3)
	outline.mesh = outline_mesh
	outline.scale = Vector3(1, 1, .3)
	holder.add_child(outline)
	return holder

func _place_preview() -> void:
	if preview == null or not _valid_reason.is_empty() or _hit.is_empty():
		if not _valid_reason.is_empty(): MHAudio.sfx("invalid")
		return
	if _selected_structure == "window":
		if builder.place_window(_window_target):
			MHAudio.sfx("place")
			_refresh_preview(true)
		else:
			MHAudio.sfx("invalid")
		return
	if _selected_structure.begins_with("upgrade_"):
		if builder.place_upgrade(_selected_structure.trim_prefix("upgrade_"), _upgrade_target):
			MHAudio.sfx("place")
			_refresh_preview(true)
		else:
			MHAudio.sfx("invalid")
		return
	if _selected_structure.begins_with("partition"):
		_last_painted = str(_partition_target)
		_drag_start = _partition_target.duplicate()
		_drag_step = 0
		if builder.place_partition(_partition_target, _selected_structure in ["partition_door", "partition_glass_door"], _selected_structure in ["partition_glass", "partition_glass_door"], _selected_structure == "partition_half"):
			MHAudio.sfx("place")
			_refresh_preview(true)
		else:
			MHAudio.sfx("invalid")
		return
	if _selected_structure in ["interior_door", "open_wall"]:
		if (builder.place_interior_door_target(_door_target) if _selected_structure == "interior_door" else builder.place_open_wall(_door_target)):
			MHAudio.sfx("place")
			_refresh_preview(true)
		else:
			MHAudio.sfx("invalid")
		return
	var point: Vector3 = preview.global_position
	var cell := Vector2i(roundi(point.x / BuildController.CELL), roundi(point.z / BuildController.CELL))
	var final_visual := builder.free_interior_visual(selected_id, point, preview.rotation.y)
	var normal: Vector3 = _hit.get("normal", Vector3.UP) as Vector3
	if builder.place_free_interior_equipment(selected_id, point, preview.rotation.y, cell, final_visual, normal.normalized()):
		# Ctrl+Z takes it back, like rooms and walls.
		builder._history.append({"type": "interior", "placement_id": str(builder.placed_interior.back().get("placement_id", ""))})
		MHAudio.sfx("place")
		_refresh_preview(true)
	else:
		final_visual.queue_free()
		MHAudio.sfx("invalid")

func _remove_target() -> void:
	var hit := _raycast()
	if hit.is_empty():
		return
	var before := builder.resources_snapshot()   # for what it gave back
	var node := hit.get("collider") as Node
	if node != null and node.has_meta("partition_index"):
		builder.remove_partition(int(node.get_meta("partition_index")))
		MHAudio.sfx("remove")
		builder.removed_note("partition panel", before)
		return
	while node != null and not node.has_meta("interior_placement_id"):
		node = node.get_parent()
	if node != null:
		_removed_item(builder.remove_free_interior_equipment(str(node.get_meta("interior_placement_id"))), before)
		MHAudio.sfx("remove")
		return
	# Walk-over items (dust grates, mats) have no collision: aiming at the
	# floor inside one picks it.
	var flat := _walkover_at(hit.position)
	if not flat.is_empty():
		_removed_item(builder.remove_free_interior_equipment(flat), before)
		MHAudio.sfx("remove")
		return
	# Wall and roof upgrades (shielding, insulation).
	var upgrade_index := builder.upgrade_index_near(hit.position, (hit.get("normal", Vector3.UP) as Vector3).normalized())
	if upgrade_index >= 0:
		builder.remove_upgrade(upgrade_index)
		MHAudio.sfx("remove")
		builder.removed_note("wall upgrade", before)
		return
	# Thin wall-mounted items (a corridor light strip) are hard to hit: aiming
	# at the wall right where one is picks it.
	var mounted := _wall_item_at(hit.position)
	if not mounted.is_empty():
		_removed_item(builder.remove_free_interior_equipment(mounted), before)
		MHAudio.sfx("remove")
		return
	# Interior doors: aim at the hatch or the wall right beside it to seal
	# that wall again.
	var door_index := builder.interior_door_index_near(hit.position)
	if door_index >= 0:
		builder.remove_interior_door(door_index)
		MHAudio.sfx("remove")
		builder.removed_note("door", before)
		return
	var window_index := builder.window_index_near(hit.position)
	if window_index >= 0:
		builder.remove_window(window_index)
		MHAudio.sfx("remove")
		builder.removed_note("window", before)

func _removed_item(item: Dictionary, before: Dictionary) -> void:
	if item.is_empty(): return
	var id := str(item.get("id", ""))
	builder.removed_note(str(EquipmentCatalog.get_entry(id).get("label", id)), before, id)

## The wall-mounted item nearest this point on a wall (within half its
## length, plus a little), or "".
func _wall_item_at(point: Vector3) -> String:
	var best := ""
	var nearest := INF
	for item in builder.placed_interior:
		var entry := EquipmentCatalog.get_entry(str(item.get("id", "")))
		if str(entry.get("placement", "floor")) != "wall": continue
		var at: Vector3 = item.get("position", Vector3.ZERO)
		var reach := float((entry.get("size_m", [.6]) as Array)[0]) * .5 + .25
		var gap := at.distance_to(point)
		if gap < reach and gap < nearest:
			nearest = gap
			best = str(item.get("placement_id", ""))
	return best

## The walk-over item (no collision) whose footprint covers this floor point.
func _walkover_at(point: Vector3) -> String:
	for item in builder.placed_interior:
		var entry := EquipmentCatalog.get_entry(str(item.get("id", "")))
		if not bool(entry.get("walkthrough", false)): continue
		var at: Vector3 = item.get("position", Vector3.ZERO)
		var size: Vector3 = builder._free_interior_size(entry)
		if absf(point.y - at.y) < .3 and builder._rests_within(point, Vector3(.02, 0, .02), 0.0, at, Vector2(size.x, size.z), float(item.get("rotation_y", 0.0))):
			return str(item.get("placement_id", ""))
	return ""

func _build_hud() -> void:
	if _hud != null:
		return
	_hud = CanvasLayer.new()
	_hud.layer = 25
	add_child(_hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = MHStyle.theme()
	_hud.add_child(root)
	_mode_switcher = MHStyle.build_mode_switcher("interior", _purpose_text(), _switch_to_site_plan, func() -> void: pass, exit)
	(_mode_switcher.root as Control).offset_top = 40
	(_mode_switcher.root as Control).offset_bottom = 128
	root.add_child(_mode_switcher.root)
	root.add_child(_build_placement_tag())
	root.add_child(_build_details())
	root.add_child(_build_bar())
	_bar.visible = false   # the wheel (B) does its job now
	_refresh_contextual_selector(true)
	_update_hud()

## The bar along the bottom: category tabs, then a row of picture cards.
func _build_bar() -> PanelContainer:
	_bar = PanelContainer.new()
	# 23 Nov playtest: a fixed 1560 px bar grew to the right when its tab row
	# was wider, off-centre and off the screen. Now it spans the screen with
	# a margin each side, and grows both ways if it ever must.
	_bar.anchor_left = 0.0
	_bar.anchor_right = 1.0
	_bar.anchor_top = 1.0
	_bar.anchor_bottom = 1.0
	_bar.offset_left = 48
	_bar.offset_right = -48
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar.offset_top = -330
	_bar.offset_bottom = -92
	_bar.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.SURFACE_HUD_STRONG, MHStyle.BORDER_SUBTLE, 8, 1, Vector4(18, 16, 18, 16)))
	MHStyle.add_rail(_bar, 28)
	var column := MHStyle.vbox(12)
	_bar.add_child(column)
	var head := MHStyle.hbox(8)
	_selector_tabs = MHStyle.hbox(6)
	head.add_child(_selector_tabs)
	head.add_child(MHStyle.spacer())
	_selector_context = MHStyle.mono("", 12, MHStyle.TEXT_MUTED)
	_selector_context.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_selector_context)
	_hints = MHStyle.mono("", 12, MHStyle.TEXT_SECONDARY)
	_hints.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hints.visible = false   # the key strip under the bar shows the same keys
	head.add_child(_hints)
	column.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 180)
	MHStyle.chunky_hscroll(scroll)
	column.add_child(scroll)
	_selector_cards = HBoxContainer.new()
	_selector_cards.add_theme_constant_override("separation", 10)
	scroll.add_child(_selector_cards)
	return _bar

## Right-hand panel: the selected item turning in 3D, what it is, and its
## real numbers (from the balance spreadsheet).
func _build_details() -> PanelContainer:
	_details = PanelContainer.new()
	_details.anchor_left = 1.0
	_details.anchor_right = 1.0
	_details.anchor_top = .5
	_details.anchor_bottom = .5
	_details.offset_left = -470
	_details.offset_right = -48
	_details.offset_top = -380
	_details.offset_bottom = -380   # grows to fit its content
	_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_details.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.SURFACE_HUD, MHStyle.BORDER_SUBTLE, 8, 1, Vector4(18, 18, 18, 18)))
	MHStyle.add_rail(_details, 28)
	var column := MHStyle.vbox(8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_details.add_child(column)
	var stage := PanelContainer.new()
	stage.custom_minimum_size = Vector2(0, 230)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_theme_stylebox_override("panel", MHStyle.box(Color(1, 1, 1, .035), Color(0, 0, 0, 0), 6, 0))
	_preview_3d = MODEL_PREVIEW.new()
	stage.add_child(_preview_3d)
	column.add_child(stage)
	_preview_stage = stage
	_details_group = MHStyle.eyebrow("", MHStyle.accent, 12)
	column.add_child(_details_group)
	_details_title = MHStyle.title("", 26)
	column.add_child(_details_title)
	_details_text = MHStyle.body("", 15, MHStyle.TEXT_SECONDARY)
	_details_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details_text.max_lines_visible = 4
	column.add_child(_details_text)
	_details_chips = HFlowContainer.new()
	_details_chips.add_theme_constant_override("h_separation", 6)
	_details_chips.add_theme_constant_override("v_separation", 6)
	_details_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_details_chips)
	return _details

## Under the crosshair: does it fit here, or why not, and which keys to use.
func _build_placement_tag() -> Control:
	var band := CenterContainer.new()
	band.anchor_top = .5
	band.anchor_bottom = .5
	band.anchor_right = 1.0
	band.offset_top = 44
	band.offset_bottom = 92
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag = PanelContainer.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := MHStyle.hbox(8)
	_tag_icon = TextureRect.new()
	_tag_icon.custom_minimum_size = Vector2(18, 18)
	_tag_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tag_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_tag_icon)
	_tag_label = MHStyle.mono("", 13, MHStyle.TEXT_PRIMARY, 600)
	row.add_child(_tag_label)
	_tag.add_child(row)
	band.add_child(_tag)
	return band

func _select_item(id: String) -> void:
	selected_id = id
	_selected_structure = ""
	rotation_offset = 0.0
	_remove_mode = false
	_set_selector_open(false)
	_refresh_preview(true)

func _select_structure(structure_id: String) -> void:
	_selected_structure = structure_id
	_remove_mode = false
	_set_selector_open(false)
	_refresh_preview(true)

func _set_remove_mode(enabled: bool) -> void:
	_remove_mode = enabled
	if enabled:
		_set_selector_open(false)
		if preview != null:
			preview.visible = false
	_refresh_preview(true)

## The bar is always on screen; "open" frees the cursor to click its cards
## (Tab). Clicking the scene places the item and captures the mouse again.
func _set_selector_open(open: bool) -> void:
	_selector_open = open
	if _wheel != null:
		_wheel.queue_free()
		_wheel = null
	if open and active and _hud != null:
		_wheel = BUILD_WHEEL.new().setup(_wheel_groups(), _wheel_pick, func() -> void: _set_selector_open(false), "click a thing to place it   ·   click off the wheel to go back   ·   R turn   ·   RMB take back   ·   B / Esc leave building", _wheel_start()).removal(func() -> void: _set_remove_mode(true), _remove_mode)
		_hud.add_child(_wheel)
	if _details != null: _details.visible = not open
	if active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	_update_hud()


## The wheel's categories: the Print Shop's, holding what's printed and not
## placed (under the new rules; everything in the older ones), then the
## room's structure tools.
func _wheel_groups() -> Array:
	var by_rail := {}
	for raw in _catalog_items:
		var id := str(raw)
		if not _on_wheel(id): continue
		var r := FAB_SCREEN.rail_of(id)
		if not by_rail.has(r): by_rail[r] = []
		var why := ""
		if not _fits_here(id): why = _fits_in(id)
		elif not MHChapterOne.item_reason(id, builder).is_empty(): why = MHChapterOne.item_reason(id, builder)
		var entry := EquipmentCatalog.get_entry(id)
		(by_rail[r] as Array).append({"id": id, "label": str(entry.get("label", id)), "icon": str(entry.get("icon", "package")), "line": MHChapterOne.card_line(id, builder), "ok": why.is_empty(), "why": why, "picked": id == selected_id and _selected_structure.is_empty() and not _remove_mode})
	var out: Array = []
	for r in FAB_SCREEN.RAIL:
		var items: Array = by_rail.get(r, [])
		items.sort_custom(func(a, b): return bool(a.ok) and not bool(b.ok))
		out.append({"id": r, "label": r, "icon": str(FAB_SCREEN.RAIL_ICONS[r]), "items": items})
	var tools: Array = []
	for tool in STRUCTURE_TOOLS:
		if str(tool.id) == "remove": continue   # its own button under the box (build_wheel.gd removal())
		tools.append({"id": "structure:" + str(tool.id), "label": str(tool.label), "icon": str(tool.icon), "line": "", "ok": true, "picked": (str(tool.id) == "remove" and _remove_mode) or (not _remove_mode and _selected_structure == str(tool.id))})
	out.append({"id": "_structure", "label": "Walls & doors", "icon": "door-closed", "items": tools})
	return out

## On the wheel: printed (or unpacked) and not all placed. Free copies and
## the older rules' unlimited kit included; nothing free under the new rules.
func _on_wheel(id: String) -> bool:
	if not MHChapterOne.on(): return true
	var kit := BUILD_RULES.kit_left(builder)
	if kit.has(id): return BUILD_RULES.unpacked_kit(builder).has(id)
	return MHChapterOne.on_build_bar(builder).has(id)

## The category to open on: the selected thing's, else the room's own.
func _wheel_start() -> String:
	if not _selected_structure.is_empty() or _remove_mode: return "_structure"
	if not selected_id.is_empty() and _on_wheel(selected_id): return FAB_SCREEN.rail_of(selected_id)
	return ""

func _wheel_pick(id: String) -> void:
	if id.begins_with("structure:"):
		var tool := id.trim_prefix("structure:")
		MHAudio.sfx("ui_click", -6.0)
		if tool == "remove": _set_remove_mode(true)
		else: _select_structure(tool)
		return
	var why := _fits_in(id) if not _fits_here(id) else MHChapterOne.item_reason(id, builder)
	if not why.is_empty():
		MHAudio.sfx("invalid")
		_blocked_note = "%s · %s" % [str(EquipmentCatalog.get_entry(id).get("label", id)), why]
		_blocked_until = Time.get_ticks_msec() + 2500
		_update_hud()
		return
	MHAudio.sfx("ui_click", -6.0)
	_select_item(id)

## Interior → Site plan, e.g. to add an airlock or rooms from inside.
func _switch_to_site_plan() -> void:
	exit()
	if not builder.build_mode: builder._toggle()

func _purpose_text() -> String:
	return "Interior · furnishing %s" % builder.player_room_label() if builder != null and builder.player_can_furnish() else "Interior · walk into a room to furnish it"

## True while the kit selector is open and needs a free cursor (used when
## returning from the pause screen or Mission Control).
func wants_cursor() -> bool:
	return active and _selector_open

func _pointer_over_selector() -> bool:
	return _bar != null and _bar.visible and _bar.get_global_rect().has_point(get_viewport().get_mouse_position())

func _context_zone() -> Dictionary:
	if builder == null:
		return {}
	# The construction palette describes the room the player is currently in.
	# The reticle is intentionally reserved for the precise surface being built
	# on; aiming at a doorway or adjacent wall must not reshuffle the inventory.
	# By position, so angled (free-form) rooms list their equipment too.
	return builder._zone_at_point(Vector2(player.global_position.x, player.global_position.z))

## The bar keeps the same tabs and card positions in every room, so Q / E and
## the number keys always land in the same place. "This room" comes first and
## lists only what fits here; the other tabs list everything they hold, with
## the items that don't fit this room greyed out.
func _refresh_contextual_selector(force := false) -> void:
	if _bar == null:
		return
	var zone := _context_zone()
	var zone_kind := str(zone.get("kind", ""))
	if not force and zone_kind == _selector_zone_kind:
		return
	var room_changed := force or zone_kind != _selector_zone_kind
	_selector_zone_kind = zone_kind
	if not _mode_switcher.is_empty():
		(_mode_switcher.purpose as Label).text = _purpose_text()
	_catalog_items.clear()
	for raw_id in _catalogue_ids():
		var id := str(raw_id)
		if not EquipmentCatalog.get_entry(id).is_empty() and builder.interior_asset_available(id):
			_catalog_items.append(id)
	# This room: its own kit first, then shared things in tab order.
	_selector_items.clear()
	var order: Array[String] = [_room_group(zone_kind)]
	for group in EquipmentCatalog.groups():
		if not order.has(str(group.id)): order.append(str(group.id))
	for group_id in order:
		for id in _catalog_items:
			if str(EquipmentCatalog.get_entry(id).get("group", "")) == group_id and _fits_here(id):
				_selector_items.append(id)
	if room_changed and _selector_group != STRUCTURE_TAB and not zone_kind.is_empty():
		_selector_group = HERE_TAB
	if not _tab_ids().has(_selector_group):
		_selector_group = str(_tab_ids()[0])
	if _selector_group == UNPACKED_TAB and not _unpacked_ids().has(selected_id) and not _unpacked_ids().is_empty():
		selected_id = str(_unpacked_ids()[0])
	if not _selector_items.has(selected_id) and not _selector_items.is_empty():
		selected_id = _selector_items[0]
		rotation_offset = 0.0
	_render_selector_tabs()
	_render_selector_cards()
	if _selector_context != null:
		if zone_kind.is_empty(): _selector_context.text = "WALK INTO A ROOM TO FURNISH IT   "
		else: _selector_context.text = "%s · %d FIT HERE   " % [str(BuildController.ZONE_TYPES.get(zone_kind, {}).get("label", "room")).to_upper(), _selector_items.size()]

## The equipment tab named after a room type (the Workshop uses Power).
func _room_group(zone_kind: String) -> String:
	return "power" if zone_kind == "engineering" else zone_kind

func _fits_here(id: String) -> bool:
	return not _selector_zone_kind.is_empty() and (EquipmentCatalog.get_entry(id).get("valid_zones", []) as Array).has(_selector_zone_kind)

## "Fits in Galley, Storage" for a greyed-out card.
func _fits_in(id: String) -> String:
	if _selector_zone_kind.is_empty(): return "Walk into a room to furnish it"
	var zones := EquipmentCatalog.get_entry(id).get("valid_zones", []) as Array
	var labels: Array = []
	for kind in BuildController.ZONE_TYPES:
		if zones.has(kind) and not BuildController.SITE_MACHINES.has(kind) and kind != "regolith_intake":
			labels.append(str(BuildController.ZONE_TYPES[kind].label))
	return ("Fits in " + ", ".join(labels)) if not labels.is_empty() else "Doesn't fit indoors"

## Fixed tabs: This room, every equipment tab with something unlocked, Structure.
func _tab_ids() -> Array:
	# The fit-out kit is the Interior view's first lesson: only it, till it's out.
	# Not in the slice (22 Nov): the kit's on the list with everything else.
	if not BUILD_RULES.kit_left(builder).is_empty() and not BUILD_RULES.slice(builder): return [UNPACKED_TAB]
	var tabs: Array = [HERE_TAB]
	if MHChapterOne.on(): tabs.append(UNPACKED_TAB)
	for group in EquipmentCatalog.groups():
		var group_id := str(group.id)
		for id in _catalog_items:
			if str(EquipmentCatalog.get_entry(id).get("group", "")) == group_id:
				tabs.append(group_id)
				break
	tabs.append(STRUCTURE_TAB)
	return tabs

## The selected tab shows its name; the others are icons with a tooltip, so
## the row stays one width. Tabs with nothing for this room are dimmed.
func _render_selector_tabs() -> void:
	for child in _selector_tabs.get_children():
		child.queue_free()
	var labels := {HERE_TAB: ["This room", "map-pin"], UNPACKED_TAB: ["Unpacked", "package"], STRUCTURE_TAB: ["Structure", "door-closed"]}
	for group in EquipmentCatalog.groups():
		labels[str(group.id)] = [str(group.get("label", "")), str(group.get("icon", "package"))]
	for tab_id in _tab_ids():
		var selected: bool = tab_id == _selector_group
		var useful := _tab_useful(str(tab_id))
		var tab := Button.new()
		tab.text = ("  " + str(labels[tab_id][0])) if selected else ""
		tab.tooltip_text = str(labels[tab_id][0]) + ("" if useful else " · nothing for this room")
		tab.icon = MHIcons.texture(str(labels[tab_id][1]), 18)
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size = Vector2(0 if selected else 44, 40)
		tab.add_theme_font_size_override("font_size", 15)
		tab.add_theme_color_override("font_color", MHStyle.TEXT_PRIMARY)
		tab.modulate.a = 1.0 if useful or selected else .4
		var pad := Vector4(14, 6, 16, 6) if selected else Vector4(12, 6, 12, 6)
		tab.add_theme_stylebox_override("normal", MHStyle.box(MHStyle.tint(MHStyle.accent, .22) if selected else MHStyle.SURFACE_CONTROL, MHStyle.accent if selected else MHStyle.BORDER_SUBTLE, 6, 1, pad))
		tab.add_theme_stylebox_override("hover", MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER, MHStyle.BORDER_STRONG, 6, 1, pad))
		tab.add_theme_stylebox_override("pressed", tab.get_theme_stylebox("normal"))
		tab.pressed.connect(_select_selector_group.bind(str(tab_id)))
		tab.set_meta("tutorial_target", "group:" + str(tab_id).trim_prefix("_"))
		tab.add_to_group("tutorial_target")
		_selector_tabs.add_child(tab)
	# 22 Nov playtest: "an easy to toggle filter to remove the things from the
	# list that you can't build". On by default; remembered for the session.
	var filter := Button.new()
	filter.text = "  Can build" if only_buildable else "  Everything"
	filter.tooltip_text = "Showing what you can build now · click for everything" if only_buildable else "Showing everything · click for only what you can build"
	filter.icon = MHIcons.texture("search" if only_buildable else "layers", 18)
	filter.focus_mode = Control.FOCUS_NONE
	filter.custom_minimum_size = Vector2(0, 40)
	filter.add_theme_font_size_override("font_size", 15)
	filter.add_theme_color_override("font_color", MHStyle.TEXT_PRIMARY)
	var fpad := Vector4(12, 6, 14, 6)
	filter.add_theme_stylebox_override("normal", MHStyle.box(MHStyle.tint(MHStyle.accent, .14) if only_buildable else MHStyle.SURFACE_CONTROL, MHStyle.BORDER_SUBTLE, 6, 1, fpad))
	filter.add_theme_stylebox_override("hover", MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER, MHStyle.BORDER_STRONG, 6, 1, fpad))
	filter.add_theme_stylebox_override("pressed", filter.get_theme_stylebox("normal"))
	filter.pressed.connect(func():
		only_buildable = not only_buildable
		_render_selector_tabs()
		_render_selector_cards())
	_selector_tabs.add_child(filter)

## Does this tab hold anything that fits the room the player is in?
func _tab_useful(tab_id: String) -> bool:
	if tab_id == STRUCTURE_TAB: return true
	if tab_id == HERE_TAB: return not _selector_items.is_empty()
	if tab_id == UNPACKED_TAB: return not _unpacked_ids().is_empty()
	return _selector_items.any(func(id): return str(EquipmentCatalog.get_entry(id).get("group", "")) == tab_id)

func _select_selector_group(group_id: String) -> void:
	_selector_group = group_id
	if group_id != STRUCTURE_TAB:
		for id in _visible_ids():
			if _fits_here(id):
				selected_id = id
				_selected_structure = ""
				_remove_mode = false
				rotation_offset = 0.0
				break
	_render_selector_tabs()
	_render_selector_cards()
	_refresh_preview(true)

func _render_selector_cards() -> void:
	for child in _selector_cards.get_children():
		child.queue_free()
	var index := 0
	for id in _visible_ids():
		index += 1
		_selector_cards.add_child(_card(id, index))
	if index == 0:
		var note := MHStyle.mono("WALK INTO A ROOM TO SEE WHAT FITS IT", 13, MHStyle.TEXT_MUTED)
		note.custom_minimum_size = Vector2(420, 160)
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_selector_cards.add_child(note)

## Card ids in the current tab (equipment ids, or structure tool ids).
func _visible_ids() -> Array:
	if _selector_group == STRUCTURE_TAB:
		return STRUCTURE_TOOLS.map(func(tool): return str(tool.id))
	var ids: Array
	if _selector_group == HERE_TAB: ids = _selector_items
	elif _selector_group == UNPACKED_TAB: ids = _unpacked_ids()
	else: ids = _catalog_items.filter(func(id): return str(EquipmentCatalog.get_entry(id).get("group", "")) == _selector_group)
	if only_buildable: ids = ids.filter(func(id): return _buildable(str(id)))
	return ids

## The filter's test: placeable now (stock or materials, plan known), and a
## kit piece only once its crate's unpacked.
static var only_buildable := true
func _buildable(id: String) -> bool:
	if not MHChapterOne.item_reason(id, builder).is_empty(): return false
	if BUILD_RULES.slice(builder) and BUILD_RULES.kit_left(builder).has(id) and not BUILD_RULES.unpacked_kit(builder).has(id): return false
	return true

## Interior items on the Unpacked tab (crate copies, or made at the fabricator), in catalogue order.
func _unpacked_ids() -> Array:
	var ready := MHChapterOne.on_build_bar(builder)
	var kit := BUILD_RULES.kit_left(builder)
	if not kit.is_empty(): ready = BUILD_RULES.unpacked_kit(builder)
	return _catalog_items.filter(func(id): return ready.has(id))

func _structure_tool(id: String) -> Dictionary:
	for tool in STRUCTURE_TOOLS:
		if str(tool.id) == id: return tool
	return {}

func _pick_card(id: String) -> void:
	if _selector_group != STRUCTURE_TAB and not _fits_here(id):
		# Greyed out: say where it goes instead of picking it.
		MHAudio.sfx("invalid")
		_blocked_note = "%s · %s" % [str(EquipmentCatalog.get_entry(id).get("label", id)), _fits_in(id)]
		_blocked_until = Time.get_ticks_msec() + 2500
		_update_hud()
		return
	MHAudio.sfx("ui_click", -6.0)
	if _selector_group == STRUCTURE_TAB:
		if id == "remove": _set_remove_mode(true)
		else: _select_structure(id)
	else:
		_select_item(id)
	_render_selector_cards()

func _is_selected(id: String) -> bool:
	if _selector_group == STRUCTURE_TAB:
		return (id == "remove" and _remove_mode) or (not _remove_mode and _selected_structure == id)
	return id == selected_id and _selected_structure.is_empty() and not _remove_mode

## One picture card: a rendered thumbnail of the real model, its number key,
## name and cargo mass. Items that don't fit this room are greyed out and say
## where they do fit.
func _card(id: String, index: int) -> Button:
	var structure := _structure_tool(id) if _selector_group == STRUCTURE_TAB else {}
	var entry := EquipmentCatalog.get_entry(id)
	var fits := not structure.is_empty() or _fits_here(id)
	var selected := _is_selected(id) and fits
	var card := Button.new()
	card.set_meta("tutorial_target", "item:" + id)
	card.add_to_group("tutorial_target")
	card.custom_minimum_size = Vector2(186, 164)
	card.focus_mode = Control.FOCUS_NONE
	if not fits:
		card.tooltip_text = _fits_in(id)
		card.modulate = Color(1, 1, 1, .42)
	card.add_theme_stylebox_override("normal", MHStyle.box(MHStyle.tint(MHStyle.accent, .16) if selected else MHStyle.SURFACE_CONTROL, MHStyle.accent if selected else MHStyle.BORDER_SUBTLE, 8, 2 if selected else 1, Vector4(8, 8, 8, 8)))
	card.add_theme_stylebox_override("hover", MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER, MHStyle.accent if selected else MHStyle.BORDER_STRONG, 8, 2 if selected else 1, Vector4(8, 8, 8, 8)))
	card.add_theme_stylebox_override("pressed", card.get_theme_stylebox("hover"))
	var column := MHStyle.vbox(4)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 8
	column.offset_top = 8
	column.offset_right = -8
	column.offset_bottom = -8
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(170, 104)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if structure.is_empty():
		picture.texture = MHIcons.texture(str(entry.get("icon", "package")), 48)
		picture.modulate = Color(1, 1, 1, .35)
		var picture_ref: WeakRef = weakref(picture)   # the card may be rebuilt before its picture is ready
		ModelThumbnails.request(get_tree(), id, func(texture: Texture2D) -> void:
			var shown := picture_ref.get_ref() as TextureRect
			if shown != null and texture != null:
				shown.texture = texture
				shown.modulate = Color.WHITE)
	else:
		picture.texture = MHIcons.texture(str(structure.icon), 56)
		picture.modulate = MHStyle.accent if selected else MHStyle.TEXT_SECONDARY
	column.add_child(picture)
	var name := MHStyle.label(str(structure.get("label", entry.get("label", id))), 14, MHStyle.TEXT_PRIMARY, 600)
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(name)
	# Chapter one: how many are ready, or what it needs, instead of its mass.
	var stock_line := MHChapterOne.card_line(id, builder) if structure.is_empty() else ""
	var cost_text := stock_line if not stock_line.is_empty() else MHStyle.kg(int(entry.get("cargo_cost", 0)))
	var sub := MHStyle.mono(("%d  ·  %s" % [index, (cost_text if fits else "NOT FOR THIS ROOM")]) if structure.is_empty() else "%d" % index, 11, MHStyle.TEXT_MUTED)
	if structure.is_empty() and fits and not MHChapterOne.item_reason(id, builder).is_empty():
		card.tooltip_text = MHChapterOne.item_reason(id, builder)
		card.modulate = Color(1, 1, 1, .55)
	column.add_child(sub)
	card.add_child(column)
	card.pressed.connect(_pick_card.bind(id))
	return card

func _update_hud() -> void:
	if _tag == null:
		return
	var structure := _structure_tool("remove" if _remove_mode else _selected_structure)
	# Placement tag under the crosshair.
	var ok := _valid_reason.is_empty()
	var tone := MHStyle.WARN if _remove_mode else (MHStyle.VALID if ok else MHStyle.DANGER)
	_tag_icon.texture = MHIcons.texture("trash-2" if _remove_mode else ("circle-check" if ok else "circle-x"), 18)
	_tag_icon.modulate = tone
	if Time.get_ticks_msec() < _blocked_until:
		ok = false
		tone = MHStyle.WARN
		_tag_icon.texture = MHIcons.texture("map-pin", 18)
		_tag_icon.modulate = tone
		_tag_label.text = _blocked_note.to_upper()
	elif _remove_mode: _tag_label.text = "AIM AT AN ITEM, DOOR OR WINDOW   ·   LMB REMOVE   ·   X BACK TO PLACING"
	elif ok and _selected_structure in ["partition", "partition_glass", "partition_half"]: _tag_label.text = "FITS HERE   ·   HOLD LMB AND DRAG TO DRAW   ·   R %s" % ("STRAIGHT" if _partition_angled else "45°")
	elif ok and _selected_structure in ["partition_door", "partition_glass_door"]: _tag_label.text = "FITS HERE   ·   LMB PLACE DOOR   ·   R %s" % ("STRAIGHT" if _partition_angled else "45°")
	elif ok and _selected_structure == "upgrade_roof": _tag_label.text = "FITS HERE   ·   LMB SHIELD THE WHOLE ROOF (ON THE OUTSIDE)"
	elif ok and _selected_structure.begins_with("upgrade_"): _tag_label.text = "FITS HERE   ·   LMB ADD TO THIS WALL" + ("" if _selected_structure == "upgrade_acoustic" else " (ON THE OUTSIDE)")
	elif ok: _tag_label.text = "FITS HERE   ·   LMB PLACE   ·   R TURN   ·   " + ("SNAPPING" if snapping() else "HOLD SHIFT TO SNAP")
	else: _tag_label.text = _valid_reason.to_upper()
	_tag_label.add_theme_color_override("font_color", tone if not ok or _remove_mode else MHStyle.TEXT_PRIMARY)
	_tag.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.SURFACE_HUD_STRONG, tone, 20, 1, Vector4(14, 6, 16, 6)))
	if _hints != null:
		_hints.text = "Q / E  TABS    1-9  PICK    " + ("CLICK A CARD" if _selector_open else "TAB  CURSOR")
	_show_key_strip()
	# Details panel.
	if not structure.is_empty():
		_preview_stage.visible = false
		_details.reset_size()
		_details_group.text = "STRUCTURE"
		_details_title.text = str(structure.label)
		_details_text.text = str(structure.text)
		var structure_chips: Array = []
		if structure.id == "window": structure_chips = [[MHStyle.kg(BuildController.window_cargo()), MHStyle.TEXT_SECONDARY], ["Adds heat loss", MHStyle.WARN]]
		elif str(structure.id).begins_with("partition"): structure_chips = [["%s per 1.5 m panel" % MHStyle.kg(BuildController.partition_cargo()), MHStyle.TEXT_SECONDARY], ["Room stays one space for air and heat", MHStyle.INFO]]
		_set_chips(structure_chips)
		return
	var entry := EquipmentCatalog.get_entry(selected_id)
	_preview_stage.visible = true
	_preview_3d.show_item(selected_id)
	var group_label := ""
	for group in EquipmentCatalog.groups():
		if str(group.id) == str(entry.get("group", "")): group_label = str(group.get("label", ""))
	_details_group.text = group_label.to_upper()
	_details_title.text = str(entry.get("label", selected_id))
	_details_text.text = str(entry.get("description", entry.get("system_note", "")))
	_set_chips(_stat_chips(selected_id))

## The keys along the bottom of the screen for what you're doing now
## (placing, removing, drawing partitions), in place of the walking keys.
var _key_strip_state := ""
func _show_key_strip() -> void:
	var state := "remove" if _remove_mode else ("partition" if _selected_structure.begins_with("partition") else ("structure" if not _selected_structure.is_empty() else "place"))
	if state == _key_strip_state: return
	_key_strip_state = state
	var rows: Array
	match state:
		"remove": rows = [[["LMB"], "Remove · refund", "danger"], [["X"], "Back to placing"], [["Ctrl", "Z"], "Undo"], [["Tab"], "Cursor"], [["B"], "Done"], [["Shift", "B"], "Site plan"]]
		"partition": rows = [[["LMB"], "Hold and drag to draw", "accent"], [["R"], "Straight · 45°"], [["X"], "Remove"], [["Ctrl", "Z"], "Undo"], [["Q", "E"], "Tabs"], [["1-9"], "Pick"], [["B"], "Done"], [["Shift", "B"], "Site plan"]]
		"structure": rows = [[["LMB"], "Place", "accent"], [["X"], "Remove"], [["Ctrl", "Z"], "Undo"], [["Q", "E"], "Tabs"], [["1-9"], "Pick"], [["Tab"], "Cursor"], [["B"], "Done"], [["Shift", "B"], "Site plan"]]
		_: rows = [[["LMB"], "Place", "accent"], [["R"], "Turn"], [["Shift"], "Hold: snap"], [["X"], "Remove"], [["Ctrl", "Z"], "Undo"], [["Q", "E"], "Tabs"], [["1-9"], "Pick"], [["Tab"], "Cursor"], [["B"], "Done"], [["Shift", "B"], "Site plan"]]
	get_tree().call_group("explore_hud", "set_key_strip", rows)

func _set_chips(chips: Array) -> void:
	for child in _details_chips.get_children(): child.queue_free()
	for chip in chips:
		var pill := PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.tint(chip[1], .14), MHStyle.tint(chip[1], .45), 12, 1, Vector4(10, 3, 10, 3)))
		pill.add_child(MHStyle.mono(str(chip[0]), 12, chip[1], 600))
		_details_chips.add_child(pill)

## What the item costs and does, from the balance spreadsheet.
func _stat_chips(id: String) -> Array:
	var item := MHResources.item(id)
	var chips: Array = [[MHStyle.kg(int(EquipmentCatalog.get_entry(id).get("cargo_cost", 0))), MHStyle.TEXT_SECONDARY]]
	var power := float(item.get("power_kw", 0.0))
	if power > 0.0: chips.append(["-%s kW" % _num(power) + (" (%d h a sol)" % int(item.hours_per_sol) if float(item.get("hours_per_sol", 24.0)) < 24.0 and float(item.get("hours_per_sol", 0.0)) > 0.0 else ""), MHStyle.WARN])
	for spec in [["o2_kg", "+%s kg O2 a sol", 1.0], ["water_l", "+%s L water a sol", 1.0], ["food_kg", "+%s kg food a sol", 1.0]]:
		var value := float(item.get(spec[0], 0.0))
		if value > 0.0: chips.append([str(spec[1]) % _num(value), MHStyle.VALID])
		elif value < 0.0 and spec[0] == "water_l": chips.append(["uses %s L water a sol" % _num(-value), MHStyle.INFO])
	if float(item.get("co2_kg", 0.0)) < 0.0: chips.append(["removes %s kg CO2 a sol" % _num(-float(item.co2_kg)), MHStyle.VALID])
	for spec in [["stores_kwh", "stores %s kWh"], ["stores_water_l", "holds %s L water"], ["stores_food_kg", "holds %s kg food"], ["stores_o2_kg", "holds %s kg O2"]]:
		if float(item.get(spec[0], 0.0)) > 0.0: chips.append([str(spec[1]) % _num(float(item[spec[0]])), MHStyle.INFO])
	if int(item.get("berths", 0)) > 0: chips.append(["%d berth" % int(item.berths), MHStyle.VALID])
	if id == "thermal_control_unit": chips.append(["moves up to %s kW of heat" % _num(float(item.get("heat_kw", 12.0))), MHStyle.VALID])
	if EquipmentCatalog.levels(id).size() > 0: chips.append(["warms its room", MHStyle.VALID])
	if builder.item_printable(id): chips.append(["can be printed", MHStyle.VALID])
	if id == "regolith_printer": chips.append(["+%s kg Mars-made a sol" % _num(MHResources.setting("print_kg_per_sol", 2500.0)), MHStyle.VALID])
	return chips

func _num(value: float) -> String:
	return str(snappedf(value, .01)).trim_suffix(".0")

