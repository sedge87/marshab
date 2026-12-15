extends Node

## The equipment list a hab crate shows when you open it (docs/archive/design-notes/silent-outposts.md
## §18, 3 Dec): every item in it with a line on what it does, so you know what
## you've picked up. "Take it all" (Enter or E) takes the lot and the crate's
## gone; "Leave it for now" (Esc) shuts the lid. The game pauses while it's up.

## Show the list. `items`: [{name, text}]. `on_take` runs on "Take it all".
static func open(tree: SceneTree, title: String, items: Array, on_take: Callable) -> void:
	if tree == null or not tree.get_nodes_in_group("crate_card").is_empty(): return
	var card: Node = load("res://scripts/crate_list_card.gd").new()
	card.title = title
	card.items = items
	card.on_take = on_take
	tree.root.add_child(card)

var title := ""
var items: Array = []
var on_take: Callable
var _was_paused := false
var _mouse := Input.MOUSE_MODE_VISIBLE

func _ready() -> void:
	add_to_group("crate_card")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	_mouse = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.layer = 46
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = MHStyle.theme()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)
	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, .55)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(scrim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(centre)
	var panel := MHStyle.hud_panel(22, false, true)
	centre.add_child(panel)
	var column := MHStyle.vbox(12)
	column.custom_minimum_size.x = 620
	panel.add_child(column)
	column.add_child(MHStyle.eyebrow("Hab stores · opened", MHStyle.accent, 12))
	column.add_child(MHStyle.title(title, 26))
	for item in items:
		var row := MHStyle.vbox(2)
		row.add_child(MHStyle.body(str(item.get("name", "")), 18, MHStyle.TEXT_PRIMARY))
		var what := MHStyle.body(str(item.get("text", "")), 15)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.custom_minimum_size.x = 620
		row.add_child(what)
		column.add_child(row)
	var foot := MHStyle.hbox(12)
	foot.add_child(MHStyle.spacer())
	var leave := MHStyle.button("Leave it for now", "ghost")
	leave.pressed.connect(_close)
	foot.add_child(leave)
	var take := MHStyle.button("Take it all", "primary", "check")
	take.pressed.connect(_take)
	foot.add_child(take)
	column.add_child(foot)
	MHAudio.sfx("ui_open", -6.0)

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo): return
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
		_take()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ESCAPE:
		_close()
		get_viewport().set_input_as_handled()

func _take() -> void:
	if is_queued_for_deletion(): return
	_close()
	if on_take.is_valid(): on_take.call()

func _close() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	get_tree().paused = _was_paused
	Input.mouse_mode = _mouse
	MHAudio.sfx("ui_close", -6.0)
