extends "res://scripts/small_screen.gd"

## The Garage's vehicle bench (scripts/vehicle_bench.gd), E on the rover
## charger: build a vehicle from what's in your pack (loop slice 4).

const MHPack := preload("res://scripts/pack.gd")
const ICONS := {"trike": "package", "buggy": "truck"}

func _bench() -> Node: return world.get("vehicle_bench")

func _eyebrow() -> String: return "GARAGE · VEHICLE BENCH"
func _title() -> String: return "Build a vehicle"

func _signature() -> String:
	var bench := _bench()
	if bench == null: return ""
	return "%s|%s|%s|%d" % [MHPack.line(), str(bench.rows().map(func(r): return str(r.state))), str(bench.addon_rows().map(func(r): return str(r.state))), ceili(float(bench.left))]

func _fill(into: VBoxContainer) -> void:
	var bench := _bench()
	if bench == null: return
	into.add_child(MHStyle.mono(MHPack.line().to_upper(), 15, MHStyle.TEXT_SECONDARY, 600))
	if str(bench.building) != "":
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		bar.max_value = float(bench.BUILD_SECONDS)
		bar.value = float(bench.BUILD_SECONDS) - float(bench.left)
		into.add_child(MHStyle.mono("BUILDING %s · %ds" % [str(bench.NAMES[bench.building]).to_upper(), ceili(float(bench.left))], 14, MHStyle.accent, 600))
		into.add_child(bar)
	# The charger's own job (data/equipment_rigs.json recall_rover): your
	# vehicles left out in the land drive themselves home. Only once you have
	# one (6 Dec playtest: wrecks you've never seen aren't yours).
	if not yours(get_tree()).is_empty():
		into.add_child(row("map-pin", "Recall your vehicles", "Each one out in the land drives itself home to the Garage, if it isn't bogged or wrecked.", "", MHStyle.TEXT_MUTED, "Recall", _recall, false, true))
	for r in bench.rows():
		var kind := str(r.kind)
		var icon := str(ICONS.get(kind, "truck"))
		match str(r.state):
			"locked": into.add_child(row(icon, str(r.name), "Needs its plan. A buggy came down somewhere out there: scan its wreck.", "NO PLAN", MHStyle.TEXT_MUTED, "", Callable(), false, false))
			"building": into.add_child(row(icon, str(r.name), str(r.needs), "BUILDING", MHStyle.accent))
			"have": into.add_child(row(icon, str(r.name), "You have one. A wreck can be replaced.", "BUILT", MHStyle.TEXT_MUTED, "", Callable(), false, false))
			"short": into.add_child(row(icon, str(r.name), "%s. %s" % [str(r.needs), str(r.short)], "", MHStyle.TEXT_MUTED, "Build", Callable(), false, false))
			"busy": into.add_child(row(icon, str(r.name), str(r.needs), "", MHStyle.TEXT_MUTED, "Build", Callable(), false, false))
			_: into.add_child(row(icon, str(r.name), str(r.needs), "", MHStyle.TEXT_MUTED, "Build", func() -> void: bench.start(kind), true))

	# Slice 6: add-ons for what's parked in the Garage.
	var fits: Array = bench.addon_rows()
	into.add_child(MHStyle.mono("ADD-ONS", 14, MHStyle.TEXT_SECONDARY, 600))
	if fits.is_empty():
		into.add_child(row("wrench", "Park a vehicle in the Garage", "Its add-ons are fitted here: plans come from pieces lying by the robots' stalled units.", "", MHStyle.TEXT_MUTED, "", Callable(), false, false))
	for r in fits:
		var v: Node = r.vehicle
		var id := str(r.id)
		match str(r.state):
			"fitted": into.add_child(row("wrench", str(r.label), str(r.says), "FITTED", MHStyle.TEXT_MUTED, "", Callable(), false, false))
			"locked": into.add_child(row("wrench", str(r.label), "Needs its plan: scan its pieces by the robots' stalled units.", "NO PLAN", MHStyle.TEXT_MUTED, "", Callable(), false, false))
			"short": into.add_child(row("wrench", str(r.label), "%s. %s" % [str(r.needs), str(r.short)], "", MHStyle.TEXT_MUTED, "Fit", Callable(), false, false))
			_: into.add_child(row("wrench", str(r.label), "%s. %s" % [str(r.needs), str(r.says)], "", MHStyle.TEXT_MUTED, "Fit", func() -> void: v.call("fit_addon", id), true))

func _recall() -> void:
	get_tree().call_group("explore_hud", "show_equipment_note", "Vehicles", recall_note(get_tree()))

## The vehicles that are yours: built, or a wreck you've been to.
static func yours(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("vehicle").filter(func(v): return v.get("found") != false)

## What the recall says, one line per vehicle of yours.
static func recall_note(tree: SceneTree) -> String:
	var notes: Array = []
	for vehicle in yours(tree): notes.append(str(vehicle.label()) + ": " + str(vehicle.recall()))
	return "You've no vehicles yet. Build one here, or find a wreck out there and fix it." if notes.is_empty() else "\n".join(notes)
