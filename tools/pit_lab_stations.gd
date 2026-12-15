extends SceneTree

## Puts the Lab's four stations and the display case into the Pit prototype's
## start (data/pit_start.state), along the Lab's walls (docs/archive/design-notes/lab-minigames.md
## §6). Run again to move them: it replaces its own records.
##   godot --headless --path . --script res://tools/pit_lab_stations.gd

const FLOOR_Y := 0.439749
# The Lab is cells (32..33, -3..-2): x 94.5..100.5, z -10.5..-4.5. Models
# face -Z; yaw turns that front into the room.
const ITEMS := [
	{"id": "rock_saw", "at": Vector3(97.35, FLOOR_Y, -10.0), "yaw": PI, "cell": Vector2i(32, -3)},
	{"id": "microscope_station", "at": Vector3(99.3, FLOOR_Y, -10.0), "yaw": PI, "cell": Vector2i(33, -3)},
	{"id": "spectrometer", "at": Vector3(100.0, FLOOR_Y, -8.35), "yaw": PI * .5, "cell": Vector2i(33, -3)},
	{"id": "bake_oven", "at": Vector3(100.0, FLOOR_Y, -6.6), "yaw": PI * .5, "cell": Vector2i(33, -2)},
	{"id": "sample_display_case", "at": Vector3(94.9, FLOOR_Y, -6.9), "yaw": -PI * .5, "cell": Vector2i(32, -2)},
]

func _initialize() -> void:
	var path := ProjectSettings.globalize_path(MHGame.PIT_START)
	var file := FileAccess.open(path, FileAccess.READ)
	var state: Dictionary = file.get_var(false)
	file.close()
	var builder: Dictionary = state.builder
	var ids: Array = ITEMS.map(func(i): return str(i.id))
	var kept: Array = (builder.placed_interior as Array).filter(func(p): return not str(p.get("placement_id", "")).begins_with("interior_lab_"))
	for item in ITEMS:
		kept.append({"placement_id": "interior_lab_%s" % item.id, "id": item.id, "position": item.at, "rotation_y": item.yaw, "zone_cell": item.cell, "anchor_normal": Vector3.UP})
	builder.placed_interior = kept
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_var(state, false)
	out.close()
	print("Lab stations placed: ", ", ".join(ids))
	quit()
