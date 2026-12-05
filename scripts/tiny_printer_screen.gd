extends "res://scripts/small_screen.gd"

## The lander's suit printer (scripts/lifepod.gd), E on it: what it can make
## from what's in your pack, one at a time (loop slice 1: recipes by item).
## Plans you haven't found the cartridge for show greyed out.

const MHPack := preload("res://scripts/pack.gd")
const ICONS := {"hitch": "truck", "pick": "hammer", "bladder": "droplets", "seal": "wrench", "battery": "zap", "heater": "flame", "air_pack": "wind", "lamp": "lightbulb", "headlamp": "lightbulb", "boots": "footprints", "beacon": "map-pin", "big_bottle": "wind", "scrubber": "recycle", "cape": "layers", "fertiliser": "sprout", "filter": "droplets"}

func _pod() -> Node: return world.get("lifepod")

func _eyebrow() -> String: return "LANDER · SUIT PRINTER"
func _title() -> String: return "Print from your pack"

func _signature() -> String:
	var pod := _pod()
	if pod == null: return ""
	return "%s|%s|%s|%d" % [MHPack.line(), str(pod.printing), str(pod.printer_rows().map(func(r): return str(r.state))), roundi(float(pod._print_left) * 4.0) if str(pod.printing) != "" else 0]

func _fill(into: VBoxContainer) -> void:
	var pod := _pod()
	if pod == null: return
	var stock := MHStyle.mono(MHPack.line().to_upper(), 15, MHStyle.TEXT_SECONDARY, 600)
	into.add_child(stock)
	if str(pod.printing) != "":
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		bar.max_value = float(pod.PRINT_SECONDS)
		bar.value = float(pod.PRINT_SECONDS) - float(pod._print_left)
		into.add_child(MHStyle.mono("PRINTING %s" % pod._plan_name(str(pod.printing)).to_upper(), 14, MHStyle.accent, 600))
		into.add_child(bar)
	var rows: Array = pod.printer_rows()
	if rows.is_empty():
		into.add_child(MHStyle.body("Nothing left to print. Plan cartridges you find in the field add more.", 16, MHStyle.TEXT_MUTED))
		return
	var busy := str(pod.printing) != ""
	for r in rows:
		var id := str(r.id)
		var icon := str(ICONS.get(id, "box"))
		var title := str(r.name).capitalize() if str(r.name).begins_with("the ") == false else str(r.name).substr(4).capitalize()
		match str(r.state):
			"locked":
				into.add_child(row(icon, title, "Needs its plan cartridge: a data drive on one of the robots' stalled units.", "NO PLAN", MHStyle.TEXT_MUTED, "", Callable(), false, false))
			"printing":
				into.add_child(row(icon, title, str(r.needs), "PRINTING", MHStyle.accent))
			"short":
				into.add_child(row(icon, title, "%s. %s" % [str(r.needs), str(r.short)], "", MHStyle.TEXT_MUTED, "Print", Callable(), false, false))
			_:
				into.add_child(row(icon, title, str(r.needs), "", MHStyle.TEXT_MUTED, "Print", func() -> void: pod.print_plan(id), true, not busy))
