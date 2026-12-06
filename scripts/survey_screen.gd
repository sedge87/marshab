extends "res://scripts/small_screen.gd"

## The Survey room's console (scripts/survey_console.gd), E on it: pick a
## material, and the sweep puts every outcrop of it in range on your map.

func _survey() -> Node: return world.get("survey")

func _eyebrow() -> String: return "SURVEY ROOM · CONSOLE"
func _title() -> String: return "Survey for a material"

func _signature() -> String:
	var s := _survey()
	return "" if s == null else "%s|%d|%s" % [str(s.sweeping), ceili(float(s.left)), str(s.last)]

func _fill(into: VBoxContainer) -> void:
	var s := _survey()
	if s == null: return
	var far := roundi(float(s.reach(s._at)))
	into.add_child(MHStyle.mono("RANGE %d M%s" % [far, "" if far > 600 else " · A SURVEY MAST OUTSIDE TAKES IT TO 1.5 KM"], 14, MHStyle.TEXT_SECONDARY, 600))
	if str(s.sweeping) != "":
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		bar.max_value = float(s.SWEEP_SECONDS)
		bar.value = float(s.SWEEP_SECONDS) - float(s.left)
		into.add_child(MHStyle.mono("SWEEPING · %ds" % ceili(float(s.left)), 14, MHStyle.accent, 600))
		into.add_child(bar)
	elif not (s.last as Dictionary).is_empty():
		into.add_child(MHStyle.body("Last sweep: %d found. They're on your map (M)." % int(s.last.found), 15, MHStyle.TEXT_MUTED))
	for k in s.kinds():
		var kind := str(k.kind)
		var busy := str(s.sweeping) != ""
		into.add_child(row("map-pin", str(k.name), "Every one within %d m goes on your map." % far, "", MHStyle.TEXT_MUTED, "Survey", (func() -> void: s.start(kind)) if not busy else Callable(), not busy, not busy))
