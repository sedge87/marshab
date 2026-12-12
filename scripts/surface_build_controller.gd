class_name MHSurfaceBuildController
extends Node
const MHPlacementGhost := preload("res://scripts/placement_ghost.gd")
const ModelThumbnails := preload("res://scripts/model_thumbnails.gd")
const MODEL_PREVIEW := preload("res://scripts/model_preview.gd")

## First-person free placement for non-structural outdoor props.  This does
## not alter the plan-grid reactor, ice extractor, habitat shell or airlocks.
## 24 Nov playtest: the same build bar as inside (scripts/interior_build_
## controller.gd): picture cards in tabs along the bottom, Q / E for tabs,
## 1-9 to pick, Tab frees the cursor, a turning preview on the right and the
## fit-or-not tag under the crosshair. (It was Q / E cycling one prop at a time.)

const BUILD_RANGE := 7.5
## 6 Dec playtest: the builder wheel, as inside (scripts/build_wheel.gd).
const BUILD_WHEEL := preload("res://scripts/build_wheel.gd")
const FAB_SCREEN := preload("res://scripts/fabricator_screen.gd")
var _wheel: Control
## The bar's tabs. Props not listed here go on the first tab.
const TABS := [
	{"id": "cargo", "label": "Cargo", "icon": "package", "ids": ["cargo_crate_small", "cargo_crate_large", "equipment_pallet", "exterior_workbench"]},
	{"id": "lights", "label": "Lights", "icon": "lightbulb", "ids": ["high_light_post", "portable_work_light", "solar_floodlight", "path_beacon"]},
	{"id": "masts", "label": "Masts", "icon": "satellite", "ids": ["comms_antenna", "camera_mast", "survey_mast"]},
	{"id": "safety", "label": "Safety", "icon": "shield", "ids": ["safety_barrier", "hazard_bollard"]},
]

var builder: BuildController
var player: CharacterBody3D
var active := false
var selected_id := ""
## 6 Dec playtest: a machine picked on the wheel (its site kind: "solar",
## "regolith_intake"...), placed here in first person like the props; "" for a prop.
var _machine := ""
## 6 Dec playtest: the roof ladder picked: aim at an outside wall.
var _ladder := false
var _ladder_target := {}
var rotation_offset := 0.0
## Hold R to keep turning (a tap still turns 15°); Shift+R turns the other way.
const HOLD_DELAY := .25
const HOLD_SPEED := deg_to_rad(120.0)
var _r_held := 0.0
var preview: Node3D
var _hit := {}
var _valid_reason := "Look at outdoor ground"
var _hud: CanvasLayer
var _valid_visual := true
var _tab := "cargo"
var _selector_open := false
var _remove_mode := false
var _bar: PanelContainer
var _tabs_row: HBoxContainer
var _cards: HBoxContainer
var _details: PanelContainer
var _preview_3d: SubViewportContainer
var _details_group: Label
var _details_title: Label
var _details_text: Label
var _tag: PanelContainer
var _tag_label: Label
var _tag_icon: TextureRect
var _was_minimal := false
var _key_state := ""

func setup(target_player: CharacterBody3D, target_builder: BuildController) -> void:
	player = target_player
	builder = target_builder

func enter(id: String) -> void:
	if active or builder == null or player == null or builder.surface_entry(id).is_empty():
		return
	active = true
	selected_id = id
	_tab = _tab_of(id)
	rotation_offset = 0.0
	_remove_mode = false
	player.set_meta("surface_build_active", true)
	var explore := get_tree().get_first_node_in_group("explore_hud")
	if explore != null:
		_was_minimal = bool(explore.get("_minimal"))
		explore.call("set_minimal", true)   # a clean screen while building, as inside
	_build_hud()
	_set_selector_open(true)   # choosing comes first, as inside
	MHAudio.sfx("mode_build", -2.0, 0.0)
	MHAudio.build_layer(true)
	_refresh_preview(true)

func exit() -> void:
	if not active:
		return
	active = false
	player.set_meta("surface_build_active", false)
	_key_state = ""
	get_tree().call_group("explore_hud", "set_key_strip", [])
	var explore := get_tree().get_first_node_in_group("explore_hud")
	if explore != null and not _was_minimal: explore.call("set_minimal", false)
	if preview != null:
		preview.queue_free()
		preview = null
	if _hud != null:
		_hud.queue_free()
		_hud = null
		_tag = null
		_tabs_row = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	MHAudio.sfx("mode_explore", -2.0, 0.0)
	MHAudio.build_layer(false)

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_B and not _selector_open:
			_set_selector_open(true)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_B or event.keycode == KEY_ESCAPE:
			exit()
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
			_remove_mode = not _remove_mode
			if _remove_mode: _set_selector_open(false)
			_render_bar()
			_refresh_preview(true)
			get_viewport().set_input_as_handled()
			return
		if false and (event.keycode == KEY_Q or event.keycode == KEY_E):   # (the bar's tabs)
			var tabs := _tab_ids()
			var index := maxi(0, tabs.find(_tab))
			_select_tab(str(tabs[wrapi(index + (1 if event.keycode == KEY_E else -1), 0, tabs.size())]))
			get_viewport().set_input_as_handled()
			return
		# Only the number keys 1-9 pick cards, as inside.
		var number := int(event.keycode) - int(KEY_1)
		var shown := _ids_in(_tab)
		if false and event.keycode >= KEY_1 and event.keycode <= KEY_9 and not event.ctrl_pressed and number < shown.size():
			_pick(str(shown[number]))
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if _selector_open:
				if _pointer_over_bar(): return   # the cards take their own clicks
				_set_selector_open(false)
			if _remove_mode: _remove_target()
			else: _place_preview()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT and not _selector_open:
			_remove_target()   # take it back
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rotation_offset = wrapf(rotation_offset + (PI / 24.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -PI / 24.0), -PI, PI)
			_refresh_preview(true)

# ---------- the wheel ----------

## Site machines you've printed (solar arrays, the reactor...), placed with
## the site plan's own ghost; then the outdoor props, by the bar's old tabs.
const MACHINE_KINDS := {"solar_array": "solar", "surface_reactor": "reactor", "ice_drill": "ice_extractor", "regolith_intake": "regolith_intake", "atmosphere_processor": "atmosphere_processor"}
func _wheel_groups() -> Array:
	var machines: Array = []
	var ready: Array = MHChapterOne.on_build_bar(builder) if MHChapterOne.on() else MACHINE_KINDS.keys()
	for id in MACHINE_KINDS:
		if not ready.has(id): continue
		var why := MHChapterOne.item_reason(id, builder)
		machines.append({"id": "machine:" + id, "label": str(MHChapterOne.ZONE_STOCK_LABELS.get(id, id)), "icon": "sun" if id == "solar_array" else ("atom" if id == "surface_reactor" else "zap"), "line": MHChapterOne.card_line(id, builder), "ok": why.is_empty(), "why": why, "picked": _machine == str(MACHINE_KINDS[id]) and not _remove_mode})
	var out: Array = [{"id": "Outside", "label": "Machines", "icon": "zap", "items": machines, "empty": "No machines printed yet. Solar arrays and the rest come from the Print Shop, then they're here."}]
	# The roof ladder, up an outside wall: climb it to put solar on the roof.
	var hab: Array = []
	if builder.zone_offered("ladder") and builder.BUILD_RULES.offered(builder, "ladder"):
		hab.append({"id": "ladder", "label": "Roof ladder", "icon": "arrow-up", "line": builder.ladder_cost_line(), "ok": true, "why": "", "picked": _ladder and not _remove_mode})
	out.append({"id": "hab", "label": "On the hab", "icon": "arrow-up", "items": hab, "empty": "Build a room first: a ladder goes up its outside wall."})
	for tab in TABS:
		var items: Array = []
		for id in _ids_in(str(tab.id)):
			var entry := builder.surface_entry(str(id))
			var cost := builder.surface_cost(str(id))
			var why := MHMaterials.short_of(cost)
			var cost_line := MHMaterials.cost_line(cost)
			if bool(entry.get("print_stock", false)):
				why = MHChapterOne.item_reason(str(id), builder)
				cost_line = MHChapterOne.card_line(str(id), builder)
			items.append({"id": str(id), "label": str(entry.get("label", id)), "icon": str(entry.get("icon", "package")), "line": cost_line, "ok": why.is_empty(), "why": why, "picked": str(id) == selected_id and not _remove_mode})
		out.append({"id": str(tab.id), "label": str(tab.label), "icon": str(tab.icon), "items": items})
	return out

func _wheel_pick(id: String) -> void:
	if id == "ladder":
		_ladder = true
		_machine = ""
		_remove_mode = false
		MHAudio.sfx("ui_click", -6.0)
		_set_selector_open(false)
		_refresh_preview(true)
		return
	if id.begins_with("machine:"):
		var stock_id := id.trim_prefix("machine:")
		var why := MHChapterOne.item_reason(stock_id, builder)
		if not why.is_empty():
			MHAudio.sfx("invalid")
			builder._flash_notice("info", str(MHChapterOne.ZONE_STOCK_LABELS.get(stock_id, stock_id)), why)
			return
		# 6 Dec playtest: placed here like the props, anywhere at any angle.
		_machine = str(MACHINE_KINDS[stock_id])
		_ladder = false
		_remove_mode = false
		rotation_offset = 0.0
		MHAudio.sfx("ui_click", -6.0)
		_set_selector_open(false)
		_refresh_preview(true)
		return
	_pick(id)

# ---------- what's on the bar ----------

func _ids() -> Array:
	return builder.SURFACE_EQUIPMENT.keys()

func _tab_ids() -> Array:
	return TABS.map(func(t): return str(t.id))

func _tab_of(id: String) -> String:
	for tab in TABS:
		if (tab.ids as Array).has(id): return str(tab.id)
	return str(TABS[0].id)

## The props on a tab (unlisted ones go on the first).
func _ids_in(tab_id: String) -> Array:
	return _ids().filter(func(id): return _tab_of(str(id)) == tab_id)

func _select_tab(tab_id: String) -> void:
	_tab = tab_id
	_machine = ""
	_ladder = false
	var ids := _ids_in(tab_id)
	if not ids.is_empty() and not ids.has(selected_id): selected_id = str(ids[0])
	_remove_mode = false
	rotation_offset = 0.0
	MHAudio.sfx("ui_click", -6.0)
	_render_bar()
	_refresh_preview(true)

func _pick(id: String) -> void:
	selected_id = id
	_machine = ""
	_ladder = false
	_tab = _tab_of(id)
	_remove_mode = false
	rotation_offset = 0.0
	MHAudio.sfx("ui_click", -6.0)
	_set_selector_open(false)
	_render_bar()
	_refresh_preview(true)

## The bar's always on screen; open frees the cursor to click its cards (Tab).
## Clicking the scene places the prop and captures the mouse again.
func _set_selector_open(open: bool) -> void:
	_selector_open = open
	if _wheel != null:
		_wheel.queue_free()
		_wheel = null
	if open and active and _hud != null:
		_wheel = BUILD_WHEEL.new().setup(_wheel_groups(), _wheel_pick, func() -> void: _set_selector_open(false), "click a thing to place it   ·   click off the wheel to go back   ·   R turn   ·   RMB take back   ·   B / Esc leave building", "Outside").removal(_start_removing, _remove_mode)
		_hud.add_child(_wheel)
	if _details != null: _details.visible = not open
	if active: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	_update_hud()

## The wheel's Remove button: the same as X.
func _start_removing() -> void:
	_remove_mode = true
	_set_selector_open(false)
	_render_bar()
	_refresh_preview(true)

## The cards need a free cursor (back from the pause screen).
func wants_cursor() -> bool:
	return active and _selector_open

func _pointer_over_bar() -> bool:
	return _bar != null and _bar.visible and _bar.get_global_rect().has_point(get_viewport().get_mouse_position())

# ---------- placing ----------

func _process(delta: float) -> void:
	if active:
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

func _raycast() -> Dictionary:
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null or not camera.is_inside_tree():
		return {}
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + -camera.global_transform.basis.z * BUILD_RANGE)
	query.exclude = [player.get_rid()]
	query.collision_mask = 1
	return camera.get_world_3d().direct_space_state.intersect_ray(query)

func _refresh_preview(force_rebuild: bool) -> void:
	_hit = _raycast()
	if _remove_mode:
		if preview != null: preview.visible = false
		_valid_reason = ""
		_update_hud()
		return
	if _ladder:
		_ladder_preview(force_rebuild)
		return
	if _hit.is_empty() or float((_hit.get("normal", Vector3.UP) as Vector3).y) < .72:
		_valid_reason = "Look at level outdoor ground"
		if preview != null: preview.visible = false
		_update_hud()
		return
	var point: Vector3 = _hit.position
	var on_top := _stack_point()
	if on_top != Vector3.INF: point = on_top
	elif Input.is_key_pressed(KEY_SHIFT):
		# Hold Shift: a 25 cm grid and right angles, so rows line up.
		point.x = snappedf(point.x, .25)
		point.z = snappedf(point.z, .25)
	if not _machine.is_empty():
		_machine_preview(point, force_rebuild)
		return
	_valid_reason = builder.surface_invalid_reason(selected_id, point)
	if force_rebuild or preview == null:
		if preview != null: preview.queue_free()
		preview = builder.surface_visual(selected_id, point, _yaw())
		preview.name = "SurfaceBuildPreview"
		# A hologram is only a shape: no interaction rig running on it.
		for child in preview.find_children("*", "", true, false):
			if child.get_script() != null: child.set_script(null)
		add_child(preview)
		for body in preview.find_children("*", "StaticBody3D", true, false):
			(body as StaticBody3D).collision_layer = 0
		for shape in preview.find_children("*", "CollisionShape3D", true, false):
			(shape as CollisionShape3D).disabled = true
		_set_preview(preview, _valid_reason.is_empty())
		_valid_visual = _valid_reason.is_empty()
	else:
		preview.global_position = point + Vector3.UP * .01
		preview.rotation.y = _yaw()
		if _valid_visual != _valid_reason.is_empty():
			_set_preview(preview, _valid_reason.is_empty())
			_valid_visual = _valid_reason.is_empty()
	preview.visible = true
	_update_hud()

## A machine's ghost at the crosshair, turned with you (R turns it, Shift
## snaps to right angles), with the site plan's checks and its readout.
var _readout := ""
var _on_roof := false
func _machine_preview(point: Vector3, force_rebuild: bool) -> void:
	var at := Vector2(point.x, point.z)
	_on_roof = _machine == "solar" and builder.roof_at(point)   # up the ladder, aiming at the roof
	_valid_reason = builder.machine_reason(_machine, at, _yaw(), _on_roof)
	_readout = builder.machine_readout(_machine, at, _yaw(), _on_roof)
	if force_rebuild or preview == null or str(preview.get_meta("machine", "")) != _machine:
		if preview != null: preview.queue_free()
		preview = builder.machine_visual(_machine, _yaw())
		preview.name = "SurfaceBuildPreview"
		preview.set_meta("machine", _machine)
		add_child(preview)
		_set_preview(preview, _valid_reason.is_empty())
		_valid_visual = _valid_reason.is_empty()
	elif _valid_visual != _valid_reason.is_empty():
		_set_preview(preview, _valid_reason.is_empty())
		_valid_visual = _valid_reason.is_empty()
	preview.global_position = point + Vector3.UP * .01
	preview.rotation.y = _yaw()
	preview.visible = true
	_update_hud()

## The roof ladder's ghost on the outside wall you're aiming at.
func _ladder_preview(force_rebuild: bool) -> void:
	_ladder_target = builder.ladder_target_at(_hit.position) if not _hit.is_empty() else {}
	_valid_reason = builder.ladder_reason(_ladder_target)
	_readout = ""
	var key := str(_ladder_target.get("mid", ""))
	if _ladder_target.is_empty():
		if preview != null: preview.visible = false
		_update_hud()
		return
	if force_rebuild or preview == null or str(preview.get_meta("ladder", "")) != key:
		if preview != null: preview.queue_free()
		preview = builder.ladder_visual(_ladder_target)
		preview.name = "SurfaceBuildPreview"
		preview.set_meta("ladder", key)
		add_child(preview)
		_set_preview(preview, _valid_reason.is_empty())
		_valid_visual = _valid_reason.is_empty()
	elif _valid_visual != _valid_reason.is_empty():
		_set_preview(preview, _valid_reason.is_empty())
		_valid_visual = _valid_reason.is_empty()
	preview.visible = true
	_update_hud()

## Aiming at a pallet, workbench or crate with a crate: the spot on its top
## under the crosshair. Vector3.INF when that doesn't apply.
func _stack_point() -> Vector3:
	if not _machine.is_empty(): return Vector3.INF
	if not bool(builder.surface_entry(selected_id).get("stackable", false)):
		return Vector3.INF
	var node := _hit.get("collider") as Node
	while node != null and not node.has_meta("surface_placement_id"):
		node = node.get_parent()
	if node == null:
		return Vector3.INF
	for item in builder.placed_surface:
		if str(item.get("placement_id", "")) != str(node.get_meta("surface_placement_id")):
			continue
		var entry := builder.surface_entry(str(item.get("id", "")))
		var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
		var direction := -camera.global_transform.basis.z
		if not entry.has("top") or direction.y > -.05:
			return Vector3.INF
		var height := (item.get("position", Vector3.ZERO) as Vector3).y + float(entry.top)
		return camera.global_position + direction * ((height - camera.global_position.y) / direction.y)
	return Vector3.INF

func _yaw() -> float:
	var yaw := player.rotation.y + rotation_offset
	return snappedf(yaw, PI * .5) if Input.is_key_pressed(KEY_SHIFT) else yaw

func _set_preview(node: Node, valid: bool) -> void:
	MHPlacementGhost.apply(node, valid)

func _place_preview() -> void:
	if _ladder:
		if not _ladder_target.is_empty() and builder.place_ladder_at(_ladder_target):
			MHAudio.sfx("place")
			_refresh_preview(true)
		else: MHAudio.sfx("invalid")
		return
	if preview == null or not _valid_reason.is_empty() or _hit.is_empty():
		if not _valid_reason.is_empty(): MHAudio.sfx("invalid")
		return
	if not _machine.is_empty():
		var p := preview.global_position
		if builder.place_machine(_machine, Vector2(p.x, p.z), preview.rotation.y, _on_roof):
			MHAudio.sfx("place")
			_refresh_preview(true)
		else: MHAudio.sfx("invalid")
		return
	var final_visual := builder.surface_visual(selected_id, preview.global_position, preview.rotation.y)
	if builder.place_surface_equipment(selected_id, preview.global_position, preview.rotation.y, final_visual):
		MHAudio.sfx("place")
		_refresh_preview(true)
	else:
		final_visual.queue_free()
		MHAudio.sfx("invalid")

func _remove_target() -> void:
	var hit := _raycast()
	var node := hit.get("collider") as Node if not hit.is_empty() else null
	while node != null and not node.has_meta("surface_placement_id"):
		node = node.get_parent()
	var before := builder.resources_snapshot()   # for what it gave back
	var id := ""
	if node != null:
		for item in builder.placed_surface:
			if str(item.get("placement_id", "")) == str(node.get_meta("surface_placement_id")): id = str(item.get("id", ""))
	if node != null and builder.remove_surface_equipment(str(node.get_meta("surface_placement_id"))):
		MHAudio.sfx("remove")
		builder.removed_note(str(builder.surface_entry(id).get("label", id)), before, id)
		return
	# 6 Dec playtest: a roof ladder comes down here too, its iron back.
	var ladder := builder.ladder_index_at(hit.position) if not hit.is_empty() else -1
	if ladder >= 0:
		builder.remove_ladder(ladder)
		MHAudio.sfx("remove")
		builder.removed_note("Roof ladder", before)
		return
	# Machines too (their stock copy back on the wheel); a roof's solar from up there.
	var machine: Dictionary = builder.machine_at(Vector2((hit.position as Vector3).x, (hit.position as Vector3).z), builder.roof_at(hit.position)) if not hit.is_empty() else {}
	if not machine.is_empty() and str(machine.kind) == "landing_pad": machine = {}
	var stock_id := str(MHChapterOne.ZONE_STOCK.get(str(machine.get("kind", "")), ""))
	if not machine.is_empty() and builder.remove_machine(machine):
		MHAudio.sfx("remove")
		builder.removed_note(str(MHChapterOne.ZONE_STOCK_LABELS.get(stock_id, machine.kind)), before, stock_id)
	else:
		MHAudio.sfx("invalid")

# ---------- the build bar (as inside) ----------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 25
	add_child(_hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = MHStyle.theme()
	_hud.add_child(root)
	root.add_child(_build_tag())
	root.add_child(_build_details())
	root.add_child(_build_bar())
	_bar.visible = false   # the wheel (B) does its job now
	_render_bar()
	_update_hud()

## Under the crosshair: fits here, or why not.
func _build_tag() -> Control:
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

## Right: the selected prop turning in 3D, and what it is.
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
	_details_group = MHStyle.eyebrow("", MHStyle.accent, 12)
	column.add_child(_details_group)
	_details_title = MHStyle.title("", 26)
	column.add_child(_details_title)
	_details_text = MHStyle.body("", 15, MHStyle.TEXT_SECONDARY)
	_details_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details_text.max_lines_visible = 4
	column.add_child(_details_text)
	return _details

## Bottom: the tabs, then a row of picture cards.
func _build_bar() -> PanelContainer:
	_bar = PanelContainer.new()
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
	_tabs_row = MHStyle.hbox(6)
	head.add_child(_tabs_row)
	head.add_child(MHStyle.spacer())
	var context := MHStyle.mono("OUTSIDE · GEAR ON THE GROUND", 12, MHStyle.TEXT_MUTED)
	context.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(context)
	column.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 180)
	MHStyle.chunky_hscroll(scroll)
	column.add_child(scroll)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 10)
	scroll.add_child(_cards)
	return _bar

func _render_bar() -> void:
	if _tabs_row == null: return
	for child in _tabs_row.get_children(): child.queue_free()
	for tab in TABS:
		var selected: bool = str(tab.id) == _tab
		var b := Button.new()
		b.text = ("  " + str(tab.label)) if selected else ""
		b.tooltip_text = str(tab.label)
		b.icon = MHIcons.texture(str(tab.icon), 18)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0 if selected else 44, 40)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", MHStyle.TEXT_PRIMARY)
		var pad := Vector4(14, 6, 16, 6) if selected else Vector4(12, 6, 12, 6)
		b.add_theme_stylebox_override("normal", MHStyle.box(MHStyle.tint(MHStyle.accent, .22) if selected else MHStyle.SURFACE_CONTROL, MHStyle.accent if selected else MHStyle.BORDER_SUBTLE, 6, 1, pad))
		b.add_theme_stylebox_override("hover", MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER, MHStyle.BORDER_STRONG, 6, 1, pad))
		b.add_theme_stylebox_override("pressed", b.get_theme_stylebox("normal"))
		b.pressed.connect(_select_tab.bind(str(tab.id)))
		_tabs_row.add_child(b)
	for child in _cards.get_children(): child.queue_free()
	var index := 0
	for id in _ids_in(_tab):
		index += 1
		_cards.add_child(_card(str(id), index))

## One picture card: the model's thumbnail, its number key and name.
func _card(id: String, index: int) -> Button:
	var entry := builder.surface_entry(id)
	var selected := id == selected_id and not _remove_mode
	var card := Button.new()
	card.custom_minimum_size = Vector2(186, 164)
	card.focus_mode = Control.FOCUS_NONE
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
	picture.texture = MHIcons.texture(str(entry.get("icon", "package")), 48)
	picture.modulate = Color(1, 1, 1, .35)
	var picture_ref: WeakRef = weakref(picture)   # the card may be rebuilt before its picture is ready
	ModelThumbnails.request(get_tree(), id, func(texture: Texture2D) -> void:
		var shown := picture_ref.get_ref() as TextureRect
		if shown != null and texture != null:
			shown.texture = texture
			shown.modulate = Color.WHITE)
	column.add_child(picture)
	var title := MHStyle.label(str(entry.get("label", id)), 14, MHStyle.TEXT_PRIMARY, 600)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(title)
	column.add_child(MHStyle.mono("%d  ·  %s" % [index, "STACKS" if bool(entry.get("stackable", false)) else "ON THE GROUND"], 11, MHStyle.TEXT_MUTED))
	card.add_child(column)
	card.pressed.connect(_pick.bind(id))
	return card

func _update_hud() -> void:
	if _tag == null: return
	var ok := _valid_reason.is_empty()
	var tone := MHStyle.WARN if _remove_mode else (MHStyle.VALID if ok else MHStyle.DANGER)
	_tag_icon.texture = MHIcons.texture("trash-2" if _remove_mode else ("circle-check" if ok else "circle-x"), 18)
	_tag_icon.modulate = tone
	if _remove_mode: _tag_label.text = "AIM AT OUTDOOR GEAR OR A MACHINE   ·   LMB REMOVE   ·   X BACK TO PLACING"
	elif ok and not _machine.is_empty() and not _readout.is_empty(): _tag_label.text = _readout + "   ·   LMB PLACE   ·   R TURN"
	elif ok: _tag_label.text = "FITS HERE   ·   LMB PLACE   ·   R TURN   ·   " + ("SNAPPING" if Input.is_key_pressed(KEY_SHIFT) else "HOLD SHIFT TO SNAP")
	else: _tag_label.text = _valid_reason.to_upper()
	_tag_label.add_theme_color_override("font_color", tone if not ok or _remove_mode else MHStyle.TEXT_PRIMARY)
	_tag.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.SURFACE_HUD_STRONG, tone, 20, 1, Vector4(14, 6, 16, 6)))
	# The keys along the bottom, as inside.
	var state := "remove" if _remove_mode else "place"
	if state != _key_state:
		_key_state = state
		var rows: Array
		if _remove_mode: rows = [[["LMB"], "Remove", "danger"], [["X"], "Back to placing"], [["Tab"], "Cursor"], [["B"], "Done"]]
		else: rows = [[["LMB"], "Place", "accent"], [["R"], "Turn"], [["Shift"], "Hold: snap"], [["X"], "Remove"], [["Q", "E"], "Tabs"], [["1-9"], "Pick"], [["Tab"], "Cursor"], [["B"], "Done"]]
		get_tree().call_group("explore_hud", "set_key_strip", rows)
	# The details panel follows the selection.
	if _ladder:
		if _details_title.text != "Roof ladder":
			_details_group.text = "OUTDOOR · ON THE HAB"
			_details_title.text = "Roof ladder"
			_details_text.text = "A steel ladder up an outside wall. E climbs it; up on the roof, B puts solar arrays there."
		return
	if not _machine.is_empty():
		var stock_id := str(MHChapterOne.ZONE_STOCK.get(_machine, _machine))
		var machine_label := str(MHChapterOne.ZONE_STOCK_LABELS.get(stock_id, stock_id))
		if _details_title.text != machine_label:
			_preview_3d.show_item(stock_id)
			_details_group.text = "OUTDOOR · MACHINES"
			_details_title.text = machine_label
			_details_text.text = str(EquipmentCatalog.get_entry(stock_id).get("description", "A base machine: it stands on the ground near the hab."))
		return
	var entry := builder.surface_entry(selected_id)
	var label := str(entry.get("label", selected_id))
	if _details_title.text != label:
		_preview_3d.show_item(selected_id)
		for tab in TABS:
			if str(tab.id) == _tab_of(selected_id): _details_group.text = "OUTDOOR · " + str(tab.label).to_upper()
		_details_title.text = label
		var stacks := " Crates stack on a pallet, a workbench or another crate." if bool(entry.get("stackable", false)) else ""
		_details_text.text = str(EquipmentCatalog.get_entry(selected_id).get("description", "Outdoor gear: it stands on the ground round the base." + stacks))
