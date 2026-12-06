extends CanvasLayer

## The QA panel (6 Dec playtest): what the game thinks is happening, beside
## what you see. F6 cycles it: off → compact (live state and the next few
## checks, top right) → full (every check, scrollable, mouse freed) → off.
## Each check reads the live game state, shows the raw value, and ticks the
## first time it's true. Ticks are kept in user://qa_ticks.json across
## sessions and loads ("Clear ticks" starts again). A dev aid, not the
## game's voice: plain words, no styling beyond legibility.

const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const REPAIR := preload("res://scripts/repair_kit.gd")
const TIERS := preload("res://scripts/machine_tiers.gd")
const THERMAL := preload("res://scripts/thermal.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const TICKS_PATH := "user://qa_ticks.json"
const EVERY := .5

var world: Node
var mode := 0                    # 0 off, 1 compact, 2 full
var ticks: Dictionary = {}       # check id -> "sol N hh:mm" when first true
var checks: Array = []           # [{id, section, label, how, read: Callable -> [ok, value]}]
var only_open := false
var _left := 0.0
var _values: Dictionary = {}     # id -> [ok, value text]
var _mouse_before := Input.MOUSE_MODE_CAPTURED
var _compact: Label
var _full: PanelContainer
var _list: VBoxContainer
var _title: Label

func setup(target_world: Node) -> CanvasLayer:
	world = target_world
	name = "QAPanel"
	layer = 95
	_load_ticks()
	checks = _make_checks()
	return self

func _ready() -> void:
	_compact = Label.new()
	_compact.position = Vector2(-560, 70)
	_compact.anchor_left = 1.0
	_compact.anchor_right = 1.0
	_compact.custom_minimum_size = Vector2(540, 0)
	_compact.add_theme_font_size_override("font_size", 15)
	_compact.add_theme_color_override("font_color", Color("#dff5e6"))
	_compact.add_theme_color_override("font_outline_color", Color.BLACK)
	_compact.add_theme_constant_override("outline_size", 5)
	_compact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_compact.visible = false
	add_child(_compact)
	_full = PanelContainer.new()
	_full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_full.offset_left = 80; _full.offset_right = -80; _full.offset_top = 50; _full.offset_bottom = -50
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.02, .04, .035, .93)
	style.set_corner_radius_all(6)
	style.content_margin_left = 18; style.content_margin_right = 18; style.content_margin_top = 12; style.content_margin_bottom = 12
	_full.add_theme_stylebox_override("panel", style)
	_full.visible = false
	add_child(_full)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_full.add_child(column)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	column.add_child(bar)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_title)
	var open := Button.new()
	open.text = "Show: all"
	open.pressed.connect(func() -> void:
		only_open = not only_open
		open.text = "Show: not ticked" if only_open else "Show: all"
		_rebuild())
	bar.add_child(open)
	var copy := Button.new()
	copy.text = "Copy report"
	copy.tooltip_text = "Every check, ticked or not, with its live value: paste it back to Claude"
	copy.pressed.connect(func() -> void: DisplayServer.clipboard_set(report()))
	bar.add_child(copy)
	var clear := Button.new()
	clear.text = "Clear ticks"
	clear.pressed.connect(func() -> void:
		ticks.clear()
		_save_ticks()
		_rebuild())
	bar.add_child(clear)
	var close := Button.new()
	close.text = "Close (F6)"
	close.pressed.connect(func() -> void: set_mode(0))
	bar.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F6:
		set_mode((mode + 1) % 3)
		get_viewport().set_input_as_handled()

func set_mode(m: int) -> void:
	if mode == 2 and m != 2: Input.mouse_mode = _mouse_before
	if m == 2 and mode != 2:
		_mouse_before = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mode = m
	_compact.visible = mode == 1
	_full.visible = mode == 2
	_left = 0.0

func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0: return
	_left = EVERY
	refresh()
	if mode == 1: _compact.text = compact_text()
	elif mode == 2: _rebuild()

## Read every check; tick the ones true for the first time.
func refresh() -> void:
	var fresh := false
	for c in checks:
		var got: Array = (c.read as Callable).call()
		_values[c.id] = got
		if bool(got[0]) and not ticks.has(c.id):
			ticks[c.id] = _stamp()
			fresh = true
	if fresh: _save_ticks()

# ---------- what it shows ----------

func live_lines() -> Array:
	var p := _you()
	var zone := MHSiteTerrain.region_zone()
	var region := Vector2(p.x + float(zone.get("centre", [0, 0])[0]), p.z + float(zone.get("centre", [0, 0])[1])) if not zone.is_empty() else Vector2(p.x, p.z)
	var cave := MHCaves.cave_at(p)
	var suit: Node = _n("suit")
	var ropes: Node = _n("rope_routes")
	var lens: Node = _n("slate_lens")
	var field: Node = _n("item_field")
	var out: Array = []
	out.append("Sol %d %s · region %d, %d · y %.0f · %s%s" % [_sol(), _clock(), roundi(region.x), roundi(region.y), p.y, MHSiteTerrain.geology_unit(p.x, p.z), (" · in cave " + str(cave.id)) if not cave.is_empty() else ""])
	if suit != null: out.append("Suit: %s · air %d%% · reserve %d%% · power %d%% · candles lit %d" % [str(suit.get("where")), roundi(float(suit.get("o2")) * 100.0), roundi(float(suit.get("reserve")) * 100.0), roundi(float(suit.get("power")) * 100.0), int(suit.get("candles_lit"))])
	out.append("Jump pack %d/%d · pack %dx%d · line kits %d (belt %d) · perchlorate %d · candles %d" % [REPAIR.jump_charges, REPAIR.jump_capacity, MHPack.size.x, MHPack.size.y, MHItems.count("line_kit"), int(ropes.get("ropes")) if ropes != null else 0, MHItems.count("perchlorate"), MHItems.count("o2_candle")])
	if ropes != null and field != null: out.append("Launcher %s · ropes rigged %d · relays planted %d · cave link %s" % [_yn(bool(ropes.get("launcher"))), (ropes.get("routes") as Array).size(), (field.get("relays") as Array).size(), ("-" if cave.is_empty() else _yn(bool(field.cave_linked(p))))])
	if lens != null:
		var bits := "Lens %s%s · demod %s · band %s · thermal %s" % [str(lens.get("lens")), " (up)" if bool(lens.get("up")) else "", _yn(bool(lens.get("demod"))), str(lens.get("band")), _yn((lens.get("unlocked") as Dictionary).has("thermal"))]
		if bool(lens.get("up")) and str(lens.get("lens")) == "thermal": bits += " · ground %d °C%s" % [roundi(float(lens.get("th_ref"))), " · FLAT" if THERMAL.flat(MHGame.sol_hour) else ""]
		out.append(bits)
	var bog := []
	for v in get_tree().get_nodes_in_group("vehicle"):
		bog.append("%s%s%s" % [str(v.name), " BOGGED" if bool(v.get("bogged")) else "", " +tyres" if (v.get("addons") as Array).has("sand_tyres") else ""])
	if not bog.is_empty(): out.append("Vehicles: " + ", ".join(bog))
	return out

func compact_text() -> String:
	var lines := live_lines()
	var open: Array = checks.filter(func(c): return not ticks.has(c.id))
	lines.append("QA %d / %d ticked · F6 again for the full list" % [checks.size() - open.size(), checks.size()])
	for c in open.slice(0, 6):
		var got: Array = _values.get(c.id, [false, ""])
		lines.append("  · %s  [%s]" % [str(c.label), str(got[1])])
	return "\n".join(lines)

func _rebuild() -> void:
	if _list == null: return
	for child in _list.get_children(): child.queue_free()
	_title.text = "QA · %d of %d ticked · F6 closes" % [ticks.size(), checks.size()]
	_add_line("LIVE", Color("#ffb34d"), 17)
	for line in live_lines(): _add_line("   " + str(line), Color("#dff5e6"), 15)
	var section := ""
	for c in checks:
		if only_open and ticks.has(c.id): continue
		if str(c.section) != section:
			section = str(c.section)
			_add_line("", Color.WHITE, 6)
			_add_line(section.to_upper(), Color("#ffb34d"), 17)
		var got: Array = _values.get(c.id, [false, ""])
		var done := ticks.has(c.id)
		var head := "%s  %s   [now: %s]%s" % ["✔" if done else "·", str(c.label), str(got[1]), ("   ticked " + str(ticks[c.id])) if done else ""]
		_add_line(head, Color("#73f2a6") if done else Color("#efe3cc"), 15)
		_add_line("        " + str(c.how), Color(.62, .7, .66), 13)

func _add_line(words: String, colour: Color, px: int) -> void:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", colour)
	_list.add_child(label)

## Everything as plain text, for pasting back.
func report() -> String:
	var lines: Array = ["QA report · " + _stamp()]
	lines.append_array(live_lines())
	for c in checks:
		var got: Array = _values.get(c.id, [false, ""])
		lines.append("[%s] %s · %s · now: %s%s" % ["x" if ticks.has(c.id) else " ", str(c.section), str(c.label), str(got[1]), (" · ticked " + str(ticks[c.id])) if ticks.has(c.id) else ""])
	return "\n".join(lines)

# ---------- the checks ----------

func _make_checks() -> Array:
	var out: Array = []
	var add := func(id: String, section: String, label: String, how: String, read: Callable) -> void:
		out.append({"id": id, "section": section, "label": label, "how": how, "read": read})
	# Signal lens
	add.call("sig_unlocked", "Signal lens", "The Signal lens is on the wheel", "Walk near a pinging robot stop; hold C and pick Signal.", func(): return _flag(_lens_has("signal")))
	add.call("sig_facing", "Signal lens", "Facing a peak shows ABOVE/BELOW", "Signal up, turn until a peak: the arrow and height words show.", func(): var f := _lens_call("sig_facing"); return [_lens_on("signal") and not f.is_empty(), str(f.get("height_words", "-"))])
	add.call("sig_demod", "Signal lens", "Demodulator made (file on s02's drive)", "Pull s02's drive, make the demodulator at the equipment bench.", func(): return _flag(bool(_lens_get("demod", false))))
	add.call("sig_steady", "Signal lens", "Learned STEADY (stood on a robot stop)", "Walk right up to a pinging stop.", func(): return _has(_lens_get("shapes_known", {}), "steady"))
	add.call("sig_blip", "Signal lens", "Learned BLIP (stood on a lost unit)", "Walk up to a drone pad, survey rover or the lost drone.", func(): return _has(_lens_get("shapes_known", {}), "blip"))
	add.call("sig_sort", "Signal lens", "Learned a sort (2 of the same)", "Stand on two robot stops: the lens names 'A ROBOT STOP'.", func(): var s: Dictionary = _lens_get("subs_found", {}); return [s.values().any(func(v): return int(v) >= 2), str(s)])
	add.call("sig_band", "Signal lens", "Tuned a band with the wheel", "With the demodulator and two shapes learned, scroll in the Signal lens.", func(): return [str(_lens_get("band", "all")) != "all", str(_lens_get("band", "all"))])
	add.call("sig_three", "Signal lens", "Never more than 3 peaks heard", "Anywhere with several stops in range: the trace shows at most 3.", func(): var n := (_lens_call_arr("heard_now")).size(); return [n > 0 and n <= 3, "%d heard" % n])
	# Thermal lens
	add.call("th_file", "Thermal lens", "Thermal core file (s05's drive)", "Pull s05's data drive.", func(): return _flag(_drive("s05")))
	add.call("th_made", "Thermal lens", "Thermal core made: fifth lens on the wheel", "Make the slate thermal core at the equipment bench.", func(): return _flag(_lens_has("thermal")))
	add.call("th_night", "Thermal lens", "Looked with Thermal at night", "Thermal up before 05:30 or after 18:30.", func(): var h: float = MHGame.sol_hour; return [_lens_on("thermal") and (h < 5.5 or h > 18.5), _clock()])
	add.call("th_warm", "Thermal lens", "Saw a cave opening as a WARM SPOT", "At night, look towards the lava tube's mouth or skylights from high ground.", func(): var f := _lens_call("th_facing"); return [_lens_on("thermal") and not f.is_empty() and float(f.get("d", 0.0)) > 0.0, str(f.get("id", "-"))])
	add.call("th_cool", "Thermal lens", "Saw a cave opening as a COOL SPOT", "By day, the same.", func(): var f := _lens_call("th_facing"); return [_lens_on("thermal") and not f.is_empty() and float(f.get("d", 0.0)) < 0.0, str(f.get("id", "-"))])
	add.call("th_flat", "Thermal lens", "Saw the FLAT warning", "Thermal up around 08:30 or 17:00.", func(): return [_lens_on("thermal") and THERMAL.flat(MHGame.sol_hour), _clock()])
	add.call("th_crack", "Thermal lens", "Found one of the Heart's warm cracks", "Out past the east lava at night, Thermal up: thin warm lines close by.", func(): var n := (_lens_get("th_cracks", []) as Array).size(); return [_lens_on("thermal") and n > 0, "%d points near" % n])
	add.call("th_mark", "Thermal lens", "Marked an IR heading", "E in the Thermal lens.", func(): return [float(_lens_get("thermal_mark", -1.0)) >= 0.0, str(roundi(float(_lens_get("thermal_mark", -1.0))))])
	# Spectrum
	add.call("spec_read", "Spectrum lens", "A spectrum read finished (ring filled)", "Hold E on a rock with the Spectrum lens until the ring's whole.", func(): return [(_lens_get("spec_reads", {}) as Dictionary).size() > 0, "%d reads" % (_lens_get("spec_reads", {}) as Dictionary).size()])
	# Ropes and the launcher
	add.call("rope_kit_file", "Ropes", "Line kit learned (scan the rig at s03)", "Scan the surveyors' rigged line kit by s03.", func(): return _has(_bench_get("kits", {}), "line_kit"))
	add.call("rope_kit_made", "Ropes", "Made a line kit at the bench", "Equipment bench, Field kit: line kit.", func(): return [MHItems.count("line_kit") > 0 or int(_read("rope_routes", "ropes", 0)) > 0, "%d in pack" % MHItems.count("line_kit")])
	add.call("rope_away", "Ropes", "Rigged a rope away from the pit", "Any rock edge: a scarp, a mesa, the deep.", func(): return [_rope_far_from_pit(), "%d routes" % (_read("rope_routes", "routes", []) as Array).size()])
	add.call("rope_s11", "Ropes", "Opened s11's hatch (2 charges)", "Jump pack on s11's service hatch.", func(): return _has(_get_stops("hatches"), "s11"))
	add.call("rope_launcher", "Ropes", "Line launcher made", "Equipment bench, after s11's file.", func(): return _flag(bool(_read("rope_routes", "launcher", false))))
	add.call("rope_mesa", "Ropes", "Stood on top of the Small mesa (by s14)", "Launcher up the Small mesa's face, climb the rope.", func(): var d := _near_stop("s14"); return [d < 15.0, "%.0f m from s14" % d])
	add.call("rope_s14", "Ropes", "Pulled the crashed drone's drive (s14)", "E on s14 on the mesa top.", func(): return _flag(_drive("s14")))
	# Relay stakes
	add.call("relay_file", "Relay stakes", "Relay stake file (s13 by the tube mouth)", "Pull s13's drive.", func(): return _flag(_drive("s13")))
	add.call("relay_planted", "Relay stakes", "Planted a relay stake", "In the pack, Q on a relay stake.", func(): return [(_read("item_field", "relays", []) as Array).size() > 0, "%d planted" % (_read("item_field", "relays", []) as Array).size()])
	add.call("relay_linked", "Relay stakes", "Linked from deep in a cave", "Stakes every ~25 m down the tube: the slate shows LINK.", func(): var p := _you(); var c := MHCaves.cave_at(p); var f: Node = _n("item_field"); var ok := not c.is_empty() and MHCaves.darkness(p) > .2 and f != null and bool(f.cave_linked(p)); return [ok, "dark %.2f" % (MHCaves.darkness(p) if not c.is_empty() else 0.0)])
	# Vehicles
	add.call("veh_bog", "Vehicles", "A buggy or trike bogged on dune sand", "Drive onto the dune sea without sand tyres.", func(): return [get_tree().get_nodes_in_group("vehicle").any(func(v): return bool(v.get("bogged"))), "-"])
	add.call("veh_tyre_file", "Vehicles", "Sand tyres file (s07's drive)", "Pull s07's drive.", func(): return _flag(_drive("s07")))
	add.call("veh_tyres", "Vehicles", "Sand tyres fitted", "Garage vehicle bench: Add-ons.", func(): return [get_tree().get_nodes_in_group("vehicle").any(func(v): return (v.get("addons") as Array).has("sand_tyres")), "-"])
	# Jump pack and pack
	add.call("jump_hatch", "Jump pack", "Woke a dead hatch", "Any stop with a service hatch: E with charges.", func(): return [_get_stops("hatches").size() > 0, "%d open" % _get_stops("hatches").size()])
	add.call("jump_beacon", "Jump pack", "Lit a beacon", "Tertiary on a planted beacon: Light it.", func(): var lit: Array = _read("item_field", "beacon_lit", []); return [lit.any(func(h): return float(h) > 0.0), "%d lit" % lit.filter(func(h): return float(h) > 0.0).size()])
	add.call("jump_big", "Jump pack", "Big jump pack (8 charges)", "s12's hatch file, then the bench.", func(): return [REPAIR.jump_capacity >= 8, "%d" % REPAIR.jump_capacity])
	add.call("pack_6", "Pack", "6 x 6 pack frame", "Equipment bench.", func(): return [MHPack.size.x >= 6, "%dx%d" % [MHPack.size.x, MHPack.size.y]])
	add.call("pack_8", "Pack", "8 x 6 pack frame", "s14's drive, then the bench.", func(): return [MHPack.size.x >= 8, "%dx%d" % [MHPack.size.x, MHPack.size.y]])
	# Far places
	add.call("far_olivine", "Far places", "Olivine confirmed (east lava's green sand)", "Chip a green patch on the young lava, read it in the Lab.", func(): return _found("olivine"))
	add.call("far_mn", "Far places", "Manganese oxide confirmed", "Black fills under the north canyon walls (or near home), Lab with the oven.", func(): return _found("mn_oxide"))
	add.call("far_sulfur", "Far places", "Pure sulfur confirmed (the deep)", "Yellow clusters on the tube's floor by the Heart's chamber.", func(): return _found("sulfur"))
	add.call("far_salt", "Far places", "Got perchlorate salt", "Core the ice fields, oven it in the Lab.", func(): return [MHItems.count("perchlorate") > 0 or _has(_bench_get("kits", {}), "o2_candle")[0], "%d" % MHItems.count("perchlorate")])
	add.call("far_candle", "Far places", "Lit an oxygen candle", "Make one at the bench; outside, open the pack and press E on it.", func(): return [int(_read("suit", "candles_lit", 0)) > 0, "%d" % int(_read("suit", "candles_lit", 0))])
	# Earlier today
	add.call("old_bench", "Base", "Equipment bench known", "Scan W-2's bench.", func(): var b: Node = _n("equipment_bench"); return _flag(b != null and bool(b.bench_known())))
	add.call("old_beacon", "Base", "Named a beacon", "Plant a beacon and name it.", func(): var names: Array = _read("item_field", "beacon_names", []); return [names.any(func(s): return not str(s).is_empty()), "%d named" % names.filter(func(s): return not str(s).is_empty()).size()])
	add.call("old_survey", "Base", "Ran a Survey room sweep", "Survey console in a Survey room.", func(): return [not (_read("survey", "last", {}) as Dictionary).is_empty(), str(_read("survey", "last", {}).get("kind", "-"))])
	add.call("old_mk2", "Base", "Found a Mk II machine", "Scan a Mk II machine at an outpost.", func(): return [TIERS.known.size() > 0, str(TIERS.known.keys())])
	return out

# ---------- readers ----------

func _n(prop: String) -> Node:
	return world.get(prop) if world != null else null

func _read(prop: String, field: String, fallback: Variant) -> Variant:
	var node := _n(prop)
	if node == null: return fallback
	var v: Variant = node.get(field)
	return fallback if v == null else v

func _lens_get(field: String, fallback: Variant) -> Variant:
	return _read("slate_lens", field, fallback)

func _lens_has(which: String) -> bool:
	var lens := _n("slate_lens")
	return lens != null and bool(lens.has_lens(which)) and (not MHChapterOne.on() or (lens.get("unlocked") as Dictionary).has(which))

func _lens_on(which: String) -> bool:
	var lens := _n("slate_lens")
	return lens != null and bool(lens.get("up")) and str(lens.get("lens")) == which

func _lens_call(fn: String) -> Dictionary:
	var lens := _n("slate_lens")
	if lens == null or world.get("player") == null: return {}
	return lens.call(fn)

func _lens_call_arr(fn: String) -> Array:
	var lens := _n("slate_lens")
	if lens == null or world.get("player") == null: return []
	return lens.call(fn)

func _bench_get(field: String, fallback: Variant) -> Variant:
	return _read("equipment_bench", field, fallback)

func _stops() -> Node:
	var o := _n("outposts")
	return o.get("stops") if o != null else null

func _get_stops(field: String) -> Dictionary:
	var s := _stops()
	return s.get(field) if s != null and s.get(field) is Dictionary else {}

func _drive(id: String) -> bool:
	return _get_stops("drives").has(id)

func _near_stop(id: String) -> float:
	var s := _stops()
	if s == null: return INF
	var node: Node3D = (s.get("nodes") as Dictionary).get(id)
	return node.global_position.distance_to(_you()) if node != null and is_instance_valid(node) else INF

func _rope_far_from_pit() -> bool:
	var pit: Node = _n("pit_site")
	var centre: Vector2 = pit.get("centre") if pit != null else Vector2.INF
	for r in _read("rope_routes", "routes", []):
		var top: Vector3 = r.get("top", Vector3.ZERO)
		if is_inf(centre.x) or Vector2(top.x, top.z).distance_to(centre) > 200.0: return true
	return false

func _found(id: String) -> Array:
	return [MHSamples.found.has(id), "found" if MHSamples.found.has(id) else ("lead" if MHSamples.leads.has(id) else "-")]

func _has(d: Variant, key: String) -> Array:
	var ok: bool = d is Dictionary and (d as Dictionary).has(key)
	return [ok, _yn(ok)]

func _flag(ok: bool) -> Array:
	return [ok, _yn(ok)]

static func _yn(ok: bool) -> String:
	return "yes" if ok else "no"

func _you() -> Vector3:
	return (world.player as Node3D).global_position if world != null and world.get("player") != null else Vector3.ZERO

func _sol() -> int:
	var b: Node = _n("builder")
	return floori(float(b.simulation().hours_run) / 24.0) + 1 if b != null and b.has_method("simulation") else 1

func _clock() -> String:
	var h: float = MHGame.sol_hour
	return "%02d:%02d" % [floori(h), floori(fmod(h, 1.0) * 60.0)]

func _stamp() -> String:
	return "sol %d %s" % [_sol(), _clock()]

# ---------- kept across sessions ----------

func _load_ticks() -> void:
	if not FileAccess.file_exists(TICKS_PATH): return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TICKS_PATH))
	if parsed is Dictionary: ticks = parsed

func _save_ticks() -> void:
	var file := FileAccess.open(TICKS_PATH, FileAccess.WRITE)
	if file != null: file.store_string(JSON.stringify(ticks))
