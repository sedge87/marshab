extends Control
const MHFinds := preload("res://scripts/finds.gd")
const MHFinds_Locker := preload("res://scripts/locker.gd")

## The Print Shop's screen (E on the Print Shop; docs/archive/design-notes/start-and-chapter-one.md §4).
## "Needed now" at the top (the plans the chapter just unlocked, and spares
## kits when a machine is worn), then the known plans as cards in tabs by
## purpose, with a search box. Pick a card to see its feedstock,
## time and power, and print it. Each Print Shop runs its own job, with a
## queue of up to five (§13.5); this screen is the one you pressed E on. The first job makes the
## plan: the item goes onto the build bar's Unpacked tab for good, and later
## copies are paid for from the stores as they're placed. The game keeps
## running while this is open.

signal closed

## Tabs by purpose, in order. Items not listed here fall back on their
## catalogue group (GROUP_TABS), then "Work".
const TABS := ["All", "Water", "Air", "Food", "Power", "Outside", "Crew", "Safety", "Work", "Upkeep", "Decor"]
const TAB_ICONS := {"All": "layout-grid", "Water": "droplets", "Air": "wind", "Food": "sprout", "Power": "zap", "Outside": "mountain-snow", "Crew": "bed-double", "Safety": "heart-pulse", "Work": "flask-conical", "Upkeep": "wrench", "Decor": "sparkles"}
const ITEM_TABS := {
	"ice_drill": "Water", "water_reclaimer": "Water", "urine_processor": "Water",
	"oxygen_generator": "Air", "sabatier_reactor": "Air", "methane_tank": "Air", "atmosphere_processor": "Air",
	"solar_array": "Power", "surface_reactor": "Power",
	"airlock": "Outside", "regolith_intake": "Outside", "docking_port": "Outside", "eva_station": "Outside", "base_radio": "Outside",
	"storm_shelter_locker": "Safety", "hull_patch_kit": "Safety",
	"crew_bunk": "Crew", "locker": "Crew", "potable_water_dispenser": "Water", "galley_kitchenette": "Food", "algae_tank": "Food", "regolith_washer": "Food",
	"spares_kit": "Upkeep", "suit_locker": "Upkeep", "stores_locker": "Upkeep", "salvage_tub": "Upkeep", "site_plan_terminal": "Upkeep", "fabricator": "Upkeep",
	"tool_bench": "Upkeep", "equipment_bench": "Upkeep", "smelter": "Upkeep",
	"sample_storage_cabinet": "Work", "sample_display_case": "Work", "survey_console": "Work", "rover_charger": "Outside",
}
const GROUP_TABS := {
	"hydroponics": "Food", "galley": "Food", "life_support": "Air", "power": "Power",
	"exterior": "Outside", "vehicle_bay": "Outside", "airlock": "Outside", "corridor": "Outside",
	"living": "Crew", "recreation": "Crew", "hygiene": "Crew", "medical": "Safety",
	"science": "Work", "communications": "Work", "general": "Work",
	"waste_management": "Upkeep", "storage": "Upkeep", "odds_and_ends": "Decor",
}
const CARD_SIZE := Vector2(212, 154)
## 6 Dec playtest (mock-up B): a rail of a few categories, a grid of tiles,
## the picked one on the right. The old purpose tabs fold into these.
const RAIL := ["Life support", "Power", "Food", "Living", "Lab", "Outside", "Parts & upkeep", "Decor"]
const RAIL_ICONS := {"Life support": "wind", "Power": "zap", "Food": "sprout", "Living": "bed-double", "Lab": "flask-conical", "Outside": "mountain-snow", "Parts & upkeep": "wrench", "Decor": "sparkles"}
const RAIL_OF := {"Water": "Life support", "Air": "Life support", "Safety": "Life support", "Power": "Power", "Food": "Food", "Crew": "Living", "Decor": "Decor", "Work": "Lab", "Outside": "Outside", "Upkeep": "Parts & upkeep"}
const TILE := Vector2(132, 150)

var world: Node
var _selected := ""
## The tile under the mouse: the detail shows it while you hover, like
## Subnautica's tooltips; leave and it goes back to the picked one.
var _hover := ""
## The search box (6 Dec): it lives outside everything _render rebuilds, so it
## keeps focus while you type; the tiles only refilter once you pause.
var _search: LineEdit
var _search_wait: Timer
var _query := ""
var _tab := ""
var _rail: VBoxContainer
var _grid_box: VBoxContainer
var _detail: VBoxContainer
var _stock: Label
var _job: Label
var _job_bar: ProgressBar
var _refresh := 0.0
var _shown_state := ""
var printer := ""   # this Print Shop's placement id

func setup(target_world: Node, which := "") -> Control:
	world = target_world
	printer = which
	return self

## What this printer is doing: {current, queue}.
func _work() -> Dictionary:
	return MHChapterOne.printer_work(printer)

## "8 min", "1 h 15 min".
static func duration(hours: float) -> String:
	# 6 Dec: prints take seconds; say them in real seconds.
	var secs := hours * MHChapterOne.real_seconds_per_hour()
	if secs < 120.0: return "%d s" % maxi(1, ceili(secs))
	var minutes := maxi(1, ceili(hours * 60.0))
	if minutes < 60: return "%d min" % minutes
	return "%d h" % (minutes / 60) if minutes % 60 == 0 else "%d h %d min" % [minutes / 60, minutes % 60]

func _signature() -> String:
	var work := _work()
	return "%s|%s|%d|%d|%d" % [str((work.current as Dictionary).get("id", "")), str(work.queue), roundi(MHChapterOne.feedstock_kg), roundi(MHMaterials.metal_kg * 1000.0 + MHMaterials.salvage_kg), MHChapterOne.made.size()]

func _builder() -> BuildController:
	return world.builder

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = MHStyle.theme()
	printer = MHChapterOne._printer(_builder(), printer)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Its own layer, above the checklist, notices, captions and build HUD (6-25),
	# so nothing covers the cards or the Print button.
	var layer := CanvasLayer.new()
	layer.layer = 28
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = theme
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)
	var back := ColorRect.new()
	back.color = Color(.03, .05, .06, .98)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(back)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 64)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 32)
	root.add_child(margin)
	var column := MHStyle.vbox(16)
	margin.add_child(column)
	# Head: the name, the stock, the job, close.
	var head := MHStyle.hbox(24)
	var titles := MHStyle.vbox(4)
	titles.add_child(MHStyle.eyebrow("PRINT SHOP", MHStyle.accent))
	titles.add_child(MHStyle.title("Print equipment from plans", 30))
	head.add_child(titles)
	var status := MHStyle.vbox(6)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stock = MHStyle.mono("", 15, MHStyle.TEXT_SECONDARY, 600)
	status.add_child(_stock)
	_job = MHStyle.mono("", 14, MHStyle.accent, 600)
	_job.clip_text = true
	status.add_child(_job)
	_job_bar = ProgressBar.new()
	_job_bar.show_percentage = false
	_job_bar.custom_minimum_size = Vector2(360, 6)
	_job_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	status.add_child(_job_bar)
	head.add_child(status)
	var close := MHStyle.button("Close  Esc", "secondary", "x", 44)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(_close)
	head.add_child(close)
	column.add_child(head)
	# The rail, the tiles, the picked one.
	var body := MHStyle.hbox(24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var left := MHStyle.vbox(12)
	left.custom_minimum_size.x = 230
	body.add_child(left)
	_search = LineEdit.new()
	_search.placeholder_text = "Search plans…"
	_search.clear_button_enabled = true
	_search.custom_minimum_size.y = 44
	_search.right_icon = MHIcons.texture("search", 18) if MHIcons.SVG.has("search") else null
	_search.add_theme_font_size_override("font_size", 16)
	left.add_child(_search)
	_search_wait = Timer.new()
	_search_wait.one_shot = true
	_search_wait.wait_time = .25
	add_child(_search_wait)
	_search.text_changed.connect(func(_text: String) -> void: _search_wait.start())
	_search_wait.timeout.connect(_apply_search)
	_search.text_submitted.connect(func(_text: String) -> void:
		_apply_search()
		_search.release_focus())
	_rail = MHStyle.vbox(6)
	left.add_child(_rail)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.6
	body.add_child(scroll)
	_grid_box = MHStyle.vbox(12)
	_grid_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid_box)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(detail_scroll)
	var detail_panel := MHStyle.hud_panel(24, false, true)
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	detail_scroll.add_child(detail_panel)
	_detail = MHStyle.vbox(12)
	detail_panel.add_child(_detail)
	_render()

func _process(delta: float) -> void:
	_refresh -= delta
	if _refresh > 0.0: return
	_refresh = .5
	_update_status()
	# Redraw when something the cards show changes (a job ends, stock arrives).
	if _signature() != _shown_state: _render()

func _apply_search() -> void:
	var q := _search.text.strip_edges().to_lower()
	if q == _query: return
	_query = q
	_hover = ""
	_render()

## Whether a plan matches the search: its name, what it does, or its rail.
func _matches(id: String) -> bool:
	if _query.is_empty(): return true
	var hay := ("%s %s %s" % [_label(id), MHChapterOne.shop_info(id).get("does", ""), rail_of(id)]).to_lower()
	for word in _query.split(" ", false):
		if not hay.contains(word): return false
	return true

func _unhandled_input(event: InputEvent) -> void:
	# Esc in the search box clears it first; a second Esc closes.
	if _search != null and _search.has_focus() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _search.text.is_empty(): _search.release_focus()
		else: _search.text = ""; _apply_search()
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_E and not get_viewport().gui_get_focus_owner() is LineEdit):
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	closed.emit()
	queue_free()

func _update_status() -> void:
	_stock.text = MHMaterials.store_line().to_upper()
	var work := _work()
	var job: Dictionary = work.current
	var waiting := (work.queue as Array).size()
	_job_bar.visible = not job.is_empty()
	if job.is_empty():
		_job.text = "Waiting for iron or salvage to start the next print" if waiting > 0 else "Idle. Pick a plan and print it; it runs on the habitat's power."
		return
	var done := 1.0 - float(job.hours_left) / maxf(.01, float(job.hours))
	var speed := MHChapterOne.fabricator_speed(_builder(), printer)
	_job.text = "PRINTING %s · %d%% · %s left%s%s" % [MHChapterOne.label(str(job.id)).to_upper(), roundi(done * 100.0), duration(float(job.hours_left) / maxf(.01, speed)).to_upper(), "  ·  %d QUEUED" % waiting if waiting > 0 else "", "  (Workshop: faster)" if speed > 1.0 else ""]
	_job_bar.value = done * 100.0

# ---------- what goes where ----------

static func tab_of(id: String) -> String:
	if ITEM_TABS.has(id): return str(ITEM_TABS[id])
	# Audit (6 Dec): decoration sits together under Living, never among machines.
	if str(MHChapterOne.shop_info(id).get("kind", "")) == "decor": return "Decor"
	return str(GROUP_TABS.get(str(EquipmentCatalog.get_entry(id).get("group", "")), "Work"))

## The plans to print next: ones the chapter's steps just unlocked and not
## made yet, then spares kits while a machine is worn, broken or there are none.
func needed_now(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		if MHChapterOne.made.has(id) or MHChapterOne.repeatable(id): continue
		if MHChapterOne.HAND.has(id): out.append(id); continue   # chunk 3: the story's parts
		if str(MHChapterOne.plan(str(id)).get("after", "")) in MHChapterOne.STEPS: out.append(id)
	var builder := _builder()
	if builder != null and builder.simulation() != null:
		var sim: RefCounted = builder.simulation()
		var due: Array = sim.wear.rounds(sim.inventory())
		if not due.is_empty() and int(sim.life.spares) < due.size(): out.append(MHChapterOne.SPARES_KIT)
	return out

func _label(id: String) -> String:
	return "Spares kit" if id == MHChapterOne.SPARES_KIT else MHChapterOne.label(id)

func _icon(id: String) -> String:
	if id == MHChapterOne.SPARES_KIT: return "package"
	if id == MHChapterOne.LINE_KIT: return "link" if MHIcons.SVG.has("link") else "package"
	var icon := str(EquipmentCatalog.get_entry(id).get("icon", ""))
	return icon if MHIcons.SVG.has(icon) else str(TAB_ICONS.get(tab_of(id), "package"))

# ---------- drawing ----------

static func rail_of(id: String) -> String:
	return str(RAIL_OF.get(tab_of(id), "Lab"))

func _render() -> void:
	_shown_state = _signature()
	var ids := MHChapterOne.fabricable()
	var needed := needed_now(ids)
	var by_rail := {}
	for id in ids:
		var r := rail_of(str(id))
		if not by_rail.has(r): by_rail[r] = []
		(by_rail[r] as Array).append(id)
	if _selected.is_empty() or not ids.has(_selected):
		_selected = str(needed[0]) if not needed.is_empty() else (str(ids[0]) if not ids.is_empty() else "")
	if _tab.is_empty() or not by_rail.has(_tab): _tab = rail_of(_selected) if not _selected.is_empty() else ""
	# The rail: only categories with something in them.
	for child in _rail.get_children(): child.queue_free()
	for r in RAIL:
		if not by_rail.has(r): continue
		var b := Button.new()
		b.text = "%s   %d" % [r, (by_rail[r] as Array).size()]
		b.icon = MHIcons.texture(str(RAIL_ICONS[r]), 18)
		b.add_theme_constant_override("icon_max_width", 18)
		b.add_theme_font_size_override("font_size", 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 44
		b.theme_type_variation = "SelectedButton" if r == _tab and _query.is_empty() else "Button"
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(func() -> void:
			_tab = r; _selected = str(by_rail[r][0])
			if not _query.is_empty(): _search.text = ""; _query = ""
			_render())
		_rail.add_child(b)
	# The tiles.
	for child in _grid_box.get_children(): child.queue_free()
	if by_rail.is_empty():
		_grid_box.add_child(MHStyle.body("Nothing to print yet. Scan machines at the outposts, and their plans come here.", 16, MHStyle.TEXT_MUTED))
	else:
		# Searching: matches from every rail; else the picked rail.
		var shown: Array = ids.filter(func(i): return _matches(str(i))) if not _query.is_empty() else by_rail[_tab]
		var heading := "SEARCH “%s” · %d" % [_search.text.strip_edges(), shown.size()] if not _query.is_empty() else "%s · %d" % [_tab.to_upper(), shown.size()]
		_grid_box.add_child(MHStyle.eyebrow(heading, MHStyle.TEXT_MUTED, 13))
		if shown.is_empty():
			_grid_box.add_child(MHStyle.body("No plan matches that. Plans you haven't found yet don't show here.", 15, MHStyle.TEXT_MUTED))
		elif not _query.is_empty() and not shown.has(_selected):
			_selected = str(shown[0])
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		for id in shown: flow.add_child(_tile(str(id), needed.has(id)))
		_grid_box.add_child(flow)
	_render_detail()
	_update_status()

## What a card says about a plan: [text, colour].
func _state(id: String) -> Array:
	var work := _work()
	if str((work.current as Dictionary).get("id", "")) == id: return ["Printing…", MHStyle.accent]
	if (work.queue as Array).has(id): return ["Queued", MHStyle.accent]
	if MHChapterOne.HAND.has(id) and MHChapterOne.made.has(id): return ["Printed · in the drawer", MHStyle.VALID]
	if MHChapterOne.made.has(id) and not MHChapterOne.repeatable(id): return ["Printed · on the build wheel (B)", MHStyle.VALID]
	var reason := MHChapterOne.job_reason(id, _builder(), printer)
	if reason.is_empty(): return ["Ready to print", MHStyle.TEXT_PRIMARY]
	if reason.begins_with("Not enough"): return [reason.replace("Not enough", "Short of"), MHStyle.WARN]
	return [reason, MHStyle.TEXT_MUTED]

## A square tile: the icon, the name, greyed when you're short of something.
func _tile(id: String, needed: bool) -> Control:
	var picked := id == _selected
	var ready := MHChapterOne.job_reason(id, _builder(), printer).is_empty() or str((_work().current as Dictionary).get("id", "")) == id
	var tile := Button.new()
	tile.focus_mode = Control.FOCUS_NONE
	tile.custom_minimum_size = TILE
	tile.tooltip_text = _label(id)
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var border := MHStyle.accent if picked or needed else MHStyle.BORDER_SUBTLE
	tile.add_theme_stylebox_override("normal", MHStyle.box(MHStyle.tint(MHStyle.accent, .18) if picked else MHStyle.SURFACE_CONTROL, border, 8, 2 if picked else 1, Vector4(8, 10, 8, 8)))
	tile.add_theme_stylebox_override("hover", MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER, MHStyle.accent if picked else MHStyle.BORDER_STRONG, 8, 2 if picked else 1, Vector4(8, 10, 8, 8)))
	tile.add_theme_stylebox_override("pressed", tile.get_theme_stylebox("hover"))
	tile.pressed.connect(func() -> void: _selected = id; _hover = ""; _render())
	tile.mouse_entered.connect(func() -> void:
		if _hover != id: _hover = id; _render_detail())
	tile.mouse_exited.connect(func() -> void:
		if _hover == id: _hover = ""; _render_detail())
	var col := MHStyle.vbox(5)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 6; col.offset_top = 10; col.offset_right = -6; col.offset_bottom = -8
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := MHStyle.icon(_icon(id), 40, MHStyle.accent if picked or needed else MHStyle.STRUCTURAL_WHITE)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(icon)
	var name_label := MHStyle.label(_label(id), 13, MHStyle.TEXT_PRIMARY, 600, false, 1)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.max_lines_visible = 2
	col.add_child(name_label)
	# What it costs, on the tile itself: red where you're short.
	var strip := MHStyle.hbox(8)
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	for part in _cost_parts(id):
		var bit := MHStyle.hbox(3)
		var colour: Color = MHStyle.WARN if bool(part.short) else MHStyle.TEXT_SECONDARY
		bit.add_child(MHStyle.icon(str(part.icon), 12, colour))
		bit.add_child(MHStyle.mono(str(part.amount), 12, colour, 600))
		strip.add_child(bit)
	col.add_child(strip)
	for child in col.get_children(): _ignore_mouse(child)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(col)
	if not ready and not picked: tile.modulate = Color(1, 1, 1, .45)
	return tile

## What a plan costs, one part per material or find:
## {icon, name, amount ("40"), unit ("kg"), have, short}.
func _cost_parts(id: String) -> Array:
	var cost := MHChapterOne.plan_cost(id)
	var out: Array = []
	if float(cost.get("feedstock_kg", 0.0)) > 0.0:
		out.append({"icon": "layers", "name": "Regolith", "amount": str(roundi(float(cost.feedstock_kg))), "unit": "kg", "have": floori(MHChapterOne.feedstock_kg), "short": MHChapterOne.feedstock_kg < float(cost.feedstock_kg)})
	if float(cost.get("metal_kg", 0.0)) > 0.0:
		out.append({"icon": "hammer", "name": "Iron", "amount": str(roundi(float(cost.metal_kg))), "unit": "kg", "have": floori(MHMaterials.metal_kg), "short": MHMaterials.metal_kg < float(cost.metal_kg) - .001})
	if float(cost.get("salvage_kg", 0.0)) > 0.0:
		out.append({"icon": "package", "name": "Salvage", "amount": str(roundi(float(cost.salvage_kg))), "unit": "kg", "have": floori(MHMaterials.salvage_kg), "short": MHMaterials.salvage_kg < float(cost.salvage_kg) - .001})
	var finds: Dictionary = cost.get("items", {})
	if not finds.is_empty():
		var at := MHChapterOne.printer_at(_builder(), printer)
		for k in finds:
			var have := MHFinds.have(str(k), _builder(), at)
			out.append({"icon": "gem", "name": MHFinds.label(str(k)).capitalize(), "amount": str(int(finds[k])), "unit": "", "have": have, "short": have < int(finds[k])})
	return out

## One Subnautica-style cost chip: the icon, how many, and what you have.
func _cost_chip(part: Dictionary) -> Control:
	var short := bool(part.short)
	var colour: Color = MHStyle.WARN if short else MHStyle.TEXT_PRIMARY
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.tint(MHStyle.WARN, .10) if short else MHStyle.SURFACE_CONTROL, MHStyle.WARN if short else MHStyle.BORDER_SUBTLE, 8, 1, Vector4(12, 10, 12, 10)))
	panel.custom_minimum_size = Vector2(112, 0)
	var col := MHStyle.vbox(3)
	var icon := MHStyle.icon(str(part.icon), 26, MHStyle.WARN if short else MHStyle.accent)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(icon)
	for line in [[str(part.name), 13, MHStyle.TEXT_SECONDARY, 600], ["%s %s" % [part.amount, part.unit] if not str(part.unit).is_empty() else "× %s" % part.amount, 17, colour, 700], ["you have %s" % part.have, 12, colour if short else MHStyle.TEXT_MUTED, 500]]:
		var label := MHStyle.mono(str(line[0]), int(line[1]), line[2], int(line[3]))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(label)
	panel.add_child(col)
	return panel

func _card(id: String, needed: bool) -> Control:
	var picked := id == _selected
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = CARD_SIZE
	card.tooltip_text = _label(id)
	var border := MHStyle.accent if picked or needed else MHStyle.BORDER_SUBTLE
	card.add_theme_stylebox_override("normal", MHStyle.box(MHStyle.tint(MHStyle.accent, .18) if picked else MHStyle.SURFACE_CONTROL, border, 8, 2 if picked else 1, Vector4(14, 12, 14, 12)))
	card.add_theme_stylebox_override("hover", MHStyle.box(MHStyle.SURFACE_CONTROL_HOVER, MHStyle.BORDER_STRONG if not picked else MHStyle.accent, 8, 2 if picked else 1, Vector4(14, 12, 14, 12)))
	card.add_theme_stylebox_override("pressed", card.get_theme_stylebox("hover"))
	card.pressed.connect(func() -> void: _selected = id; _render())
	var col := MHStyle.vbox(6)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 14; col.offset_top = 12; col.offset_right = -14; col.offset_bottom = -12
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := MHStyle.hbox(10)
	top.add_child(MHStyle.icon(_icon(id), 26, MHStyle.accent if picked or needed else MHStyle.STRUCTURAL_WHITE))
	if needed:
		var flag := MHStyle.eyebrow("NEEDED", MHStyle.accent, 11)
		flag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top.add_child(flag)
	col.add_child(top)
	var name_label := MHStyle.label(_label(id), 17, MHStyle.TEXT_PRIMARY, 700, false, 1)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size.y = 44
	name_label.max_lines_visible = 2
	col.add_child(name_label)
	var cost := MHChapterOne.plan_cost(id)
	col.add_child(MHStyle.mono("%s · %s" % [MHMaterials.cost_line(cost), duration(float(cost.hours))], 12, MHStyle.TEXT_SECONDARY))
	var state := _state(id)
	var state_label := MHStyle.mono(str(state[0]), 12, state[1])
	state_label.clip_text = true
	col.add_child(state_label)
	for child in col.get_children(): _ignore_mouse(child)
	card.add_child(col)
	return card

func _chip(id: String) -> Control:   # (unused since 6 Dec)
	var b := Button.new()
	b.text = _label(id)
	b.icon = MHIcons.texture(_icon(id), 16)
	b.add_theme_constant_override("icon_max_width", 16)
	b.add_theme_font_size_override("font_size", 15)
	b.custom_minimum_size.y = 36
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.theme_type_variation = "SelectedButton" if id == _selected else "Button"
	b.pressed.connect(func() -> void: _selected = id; _tab = ""; _render())
	return b

func _ignore_mouse(control: Node) -> void:
	if control is Control: (control as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in control.get_children(): _ignore_mouse(child)

func _render_detail() -> void:
	for child in _detail.get_children(): child.queue_free()
	# The hovered tile, else the picked one (Subnautica's hover tooltip).
	var id := _hover if not _hover.is_empty() else _selected
	if id.is_empty():
		_detail.add_child(MHStyle.body("No plans yet.", 16))
		return
	var entry := EquipmentCatalog.get_entry(id)
	var info := MHChapterOne.shop_info(id)
	var does := str(info.get("does", ""))
	var why := str(info.get("why", ""))
	if id == MHChapterOne.SPARES_KIT:
		var builder := _builder()
		var have := int(builder.simulation().life.spares) if builder != null else 0
		why += " You have %d." % have
	var hand := MHChapterOne.HAND.has(id)
	if hand and does.is_empty(): does = str(MHChapterOne.HAND[id].says)
	if does.is_empty(): does = str(entry.get("description", ""))
	var cost := MHChapterOne.plan_cost(id)
	_detail.add_child(MHStyle.eyebrow("PLAN · TAMSIN'S" if hand else {"brought": "PLAN · BROUGHT FROM EARTH", "found": "PLAN · FOUND OUT THERE", "discovered": "PLAN · FROM A DISCOVERY", "scanned": "PLAN · SCANNED BY HAND"}.get(MHChapterOne.plan_source(id), "PLAN") + "  ·  " + rail_of(id).to_upper()))
	var head := MHStyle.hbox(14)
	head.add_child(MHStyle.icon_tile(_icon(id), 52, 30, MHStyle.accent, MHStyle.TEXT_ON_ACCENT, MHStyle.RADIUS_MD))
	var name_label := MHStyle.title(_label(id), 26)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(name_label)
	_detail.add_child(head)
	# What it does, then why you'd want one: the two things to know first.
	var does_box := MHStyle.vbox(4)
	does_box.add_child(MHStyle.eyebrow("WHAT IT DOES", MHStyle.accent, 12))
	var does_label := MHStyle.label(does, 17, MHStyle.TEXT_PRIMARY, 600)
	does_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	does_box.add_child(does_label)
	_detail.add_child(does_box)
	if not why.strip_edges().is_empty():
		var why_box := MHStyle.vbox(4)
		why_box.add_child(MHStyle.eyebrow("WHY BUILD ONE", MHStyle.TEXT_MUTED, 12))
		var why_label := MHStyle.body(why.strip_edges(), 15)
		why_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why_box.add_child(why_label)
		_detail.add_child(why_box)
	if str(info.get("kind", "")) == "decor":
		_detail.add_child(MHStyle.mono("Decoration: it doesn't change power, air or water.", 13, MHStyle.TEXT_MUTED))
	# The cost, as chips: red where you're short.
	_detail.add_child(MHStyle.eyebrow("COSTS", MHStyle.TEXT_MUTED, 12))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	for part in _cost_parts(id): chips.add_child(_cost_chip(part))
	_detail.add_child(chips)
	_detail.add_child(MHStyle.mono("Prints in about %s  ·  1.5 kW from the base battery while it prints" % duration(float(cost.hours)), 13, MHStyle.TEXT_SECONDARY))
	# Chunk 3, scene 16: where each short material comes from (Tamsin's lesson).
	var sources := _sources(cost)
	var finds_where := MHChapterOne.finds_short(cost, _builder(), printer)
	if not finds_where.is_empty(): sources = (sources + "\n" if not sources.is_empty() else "") + finds_where + ". Your pack and the lockers within %d m of the Print Shop count." % roundi(MHFinds_Locker.NEAR_M)
	if not sources.is_empty():
		var where := MHStyle.body(sources, 14, MHStyle.WARN)
		where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(where)
	var on_bar := "On the build wheel (B): each extra one takes this iron and salvage as you place it" if MHChapterOne.made.has(id) else "Not printed yet: the first job puts it on the build wheel for good"
	if id == MHChapterOne.SPARES_KIT: on_bar = "Print them as you need them: worn machines lose output, then break"
	if id == MHChapterOne.LINE_KIT: on_bar = "One anchor holds you; two make a route rescue-rated"
	if hand: on_bar = "Hand-sized: it comes out in the output drawer, and E at the Print Shop takes it"
	var bar_note := MHStyle.body(on_bar, 14, MHStyle.TEXT_MUTED)
	bar_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(bar_note)
	var reason := MHChapterOne.job_reason(id, _builder(), printer)
	var busy := not (_work().current as Dictionary).is_empty()
	var verb := "Add to the queue" if busy else ("Print %d" % MHChapterOne.KITS_PER_JOB if id == MHChapterOne.SPARES_KIT else ("Print a line kit" if id == MHChapterOne.LINE_KIT else ("Print it" if hand else "Print the first one")))
	var start := MHStyle.button(verb if reason.is_empty() else reason, "primary" if reason.is_empty() else "secondary", "plus" if busy else "play", 48)
	start.disabled = not reason.is_empty()
	start.pressed.connect(func() -> void:
		if MHChapterOne.start_job(id, _builder(), printer).is_empty():
			MHAudio.sfx("ui_click")
			_render())
	_detail.add_child(start)
	if busy:
		var cancel := MHStyle.button("Cancel the print (stock returned)", "secondary", "x", 44)
		cancel.pressed.connect(func() -> void: MHChapterOne.cancel_job(_builder(), printer); _render())
		_detail.add_child(cancel)
	_detail.add_child(_queue_list())

## What's short and where it comes from: "" when nothing is.
static func _sources(cost: Dictionary) -> String:
	var bits: Array = []
	if MHMaterials.metal_kg < float(cost.get("metal_kg", 0.0)) - .001:
		bits.append("Iron: haematite, the dark iron-rich rock. Break chunks off an outcrop with the rock hammer (2) and bring them into a base: they're iron in the store at once.")
	if MHMaterials.salvage_kg < float(cost.get("salvage_kg", 0.0)) - .001:
		bits.append("Salvage: Earth-made scrap (bent panels, brackets) lies round the landing and round every robot outpost; pick it up and it's in the store. Stripping storm debris and robot stops gives more.")
	return "\n".join(bits)

## This printer's queue: each waiting plan with a button to take it off
## (nothing is paid until it starts).
func _queue_list() -> Control:
	var box := MHStyle.vbox(6)
	var queue: Array = _work().queue
	box.add_child(MHStyle.eyebrow("QUEUE  %d / %d" % [queue.size(), MHChapterOne.QUEUE_MAX], MHStyle.TEXT_MUTED, 12))
	if queue.is_empty():
		box.add_child(MHStyle.body("Nothing waiting. While it prints, add plans here and it works through them in order.", 14, MHStyle.TEXT_MUTED))
	for index in queue.size():
		var row := MHStyle.hbox(8)
		row.add_child(MHStyle.icon(_icon(str(queue[index])), 16, MHStyle.TEXT_SECONDARY))
		var name_label := MHStyle.label("%d. %s" % [index + 1, _label(str(queue[index]))], 15, MHStyle.TEXT_PRIMARY, 600)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		row.add_child(MHStyle.mono(duration(float(MHChapterOne.plan_cost(str(queue[index])).hours)), 13, MHStyle.TEXT_MUTED))
		var drop := MHStyle.button("", "ghost", "x", 32)
		drop.tooltip_text = "Take it off the queue"
		drop.pressed.connect(func() -> void: MHChapterOne.unqueue(printer, index); _render())
		row.add_child(drop)
		box.add_child(row)
	return box
