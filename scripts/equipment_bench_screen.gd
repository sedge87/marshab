extends "res://scripts/small_screen.gd"

## The Workshop's equipment bench (scripts/equipment_bench.gd), E on it: make
## suit upgrades from what's in your pack (slice 8, 6 Dec).

const MHPack := preload("res://scripts/pack.gd")
const ICONS := {"lamp": "lamp", "visor": "eye", "tank": "wind", "back": "wind", "layer": "package", "belt": "zap", "pack": "layout-grid"}

func _bench() -> Node: return world.get("equipment_bench")

func _eyebrow() -> String: return "WORKSHOP · EQUIPMENT BENCH"
func _title() -> String: return "Suit gear and kit"

func _signature() -> String:
	var bench := _bench()
	if bench == null: return ""
	return "%s|%s|%s|%d" % [MHPack.line(), str(bench.rows().map(func(r): return str(r.state))), str(bench.part_rows().map(func(r): return str(r.state) + str(r.have))) + str(bench.kit_rows().map(func(r): return str(r.state) + str(r.have))), ceili(float(bench.left))]

func _fill(into: VBoxContainer) -> void:
	var bench := _bench()
	if bench == null: return
	into.add_child(MHStyle.mono(MHPack.line().to_upper(), 15, MHStyle.TEXT_SECONDARY, 600))
	if str(bench.making) != "":
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		bar.max_value = float(bench.MAKE_SECONDS)
		bar.value = float(bench.MAKE_SECONDS) - float(bench.left)
		into.add_child(MHStyle.mono("MAKING %s · %ds" % [str(bench.label(bench.making)).to_upper(), ceili(float(bench.left))], 14, MHStyle.accent, 600))
		into.add_child(bar)
	var rows: Array = bench.rows()
	if rows.is_empty():
		into.add_child(row("wrench", "Nothing to make yet", "Each upgrade shows here once you've carried every material it takes.", "", MHStyle.TEXT_MUTED, "", Callable(), false, false))
	for r in rows:
		var id := str(r.id)
		var icon := str(ICONS.get(str(r.slot), "wrench"))
		var said := "%s. %s" % [str(r.needs), str(r.what)]
		match str(r.state):
			"making": into.add_child(row(icon, str(r.name), str(r.needs), "MAKING", MHStyle.accent))
			"have": into.add_child(row(icon, str(r.name), "Done: it's yours now." if bool(r.get("self", false)) else "You have one: worn, in your pack, or on the rack.", "HAVE", MHStyle.TEXT_MUTED, "", Callable(), false, false))
			"short": into.add_child(row(icon, str(r.name), "%s. %s" % [str(r.needs), str(r.short)], "", MHStyle.TEXT_MUTED, "Make", Callable(), false, false))
			"busy": into.add_child(row(icon, str(r.name), str(r.needs), "", MHStyle.TEXT_MUTED, "Make", Callable(), false, false))
			_: into.add_child(row(icon, str(r.name), said, "", MHStyle.TEXT_MUTED, "Make", func() -> void: bench.start(id), true))
	var kit: Array = bench.kit_rows()
	if not kit.is_empty():
		into.add_child(MHStyle.mono("FIELD KIT", 14, MHStyle.TEXT_SECONDARY, 600))
	for r in kit:
		var id := str(r.id)
		var count := "%d IN PACK" % int(r.have)
		match str(r.state):
			"making": into.add_child(row("package", str(r.name), str(r.needs), "MAKING", MHStyle.accent))
			"short": into.add_child(row("package", str(r.name), "%s. %s" % [str(r.needs), str(r.short)], count, MHStyle.TEXT_MUTED, "Make", Callable(), false, false))
			"busy": into.add_child(row("package", str(r.name), str(r.needs), count, MHStyle.TEXT_MUTED, "Make", Callable(), false, false))
			_: into.add_child(row("package", str(r.name), "%s. %s" % [str(r.needs), str(r.what)], count, MHStyle.TEXT_MUTED, "Make", func() -> void: bench.start(id), true))
	var parts: Array = bench.part_rows()
	if not parts.is_empty():
		into.add_child(MHStyle.mono("HABROVER PARTS", 14, MHStyle.TEXT_SECONDARY, 600))
	for r in parts:
		var id := str(r.id)
		var count := "%d OF %d" % [int(r.have), int(r.want)]
		match str(r.state):
			"making": into.add_child(row("truck", str(r.name), str(r.needs), "MAKING", MHStyle.accent))
			"short": into.add_child(row("truck", str(r.name), "%s. %s" % [str(r.needs), str(r.short)], count, MHStyle.TEXT_MUTED, "Make", Callable(), false, false))
			"busy": into.add_child(row("truck", str(r.name), str(r.needs), count, MHStyle.TEXT_MUTED, "Make", Callable(), false, false))
			_: into.add_child(row("truck", str(r.name), "%s. %s" % [str(r.needs), str(r.what)], count, MHStyle.TEXT_MUTED, "Make", func() -> void: bench.start(id), true))
	var more := int(bench.still_out_there())
	if more > 0:
		into.add_child(MHStyle.mono("%d MORE PRINT FILE%s OUT THERE · DATA DRIVES AT THE ROBOTS' STOPPED UNITS" % [more, "" if more == 1 else "S"], 13, MHStyle.TEXT_MUTED, 500))
