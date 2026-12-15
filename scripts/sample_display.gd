extends Node3D

## The Lab's display case (docs/archive/design-notes/lab-minigames.md §6): every analysed sample
## stands on a small lit plinth, the ones that proved a discovery on the top
## shelf. The shelves fill as you play. E at the case opens a close look
## (scripts/sample_display_view.gd); the slate's Samples log lists the same.
## Slots match the model (asset_packs/outpost_lab_stations_v1): 3 shelves of
## 4, model space, front -Z.

const SHELVES := [1.04, 1.36, 1.68]
const SLOTS_X := [-.42, -.14, .14, .42]
const PER_SHELF := 4
const ROCK_COLOURS := {
	"basalt": "#4D423F", "dusty": "#7A5444", "vesicular": "#5A4B47", "olivine": "#5E6B3A", "hematite": "#5A3A33",
	"clay": "#9C6B4E", "mudstone": "#7D5D48", "sandstone": "#B07E58", "conglomerate": "#8A6A55", "gypsum": "#E6DFD0",
	"sulfur": "#D8C24A", "perchlorate_crust": "#E9E3D3", "meteorite": "#6B6B70", "mineral_crust": "#C9B79A", "magnetic_vein": "#2A2628",
}

var shown: Array = []      # [{record, discovery, shelf, slot}], as laid out now
var _key := ""
var _wait := 0.0

func _ready() -> void:
	_refresh()

func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0: return
	_wait = 1.0
	_refresh()

## Sample id -> the discovery it proved (the first one, if several).
static func proved() -> Dictionary:
	var out := {}
	for id in MHSamples.found:
		var sample := int((MHSamples.found[id] as Dictionary).get("sample", -1))
		if sample >= 0 and not out.has(sample): out[sample] = str(id)
	return out

## The analysed samples in the order the case shows them: discoveries on the
## top shelf (oldest first), the rest newest first below. Up to 12.
static func layout() -> Array:
	var by := proved()
	var top: Array = []
	var rest: Array = []
	for record in MHSamples.store:
		if not bool(record.get("analysed", false)): continue
		var entry := {"record": record, "discovery": str(by.get(int(record.id), ""))}
		if not str(entry.discovery).is_empty() and top.size() < PER_SHELF: top.append(entry)
		else: rest.append(entry)
	rest.reverse()
	var out: Array = []
	for i in top.size():
		out.append(top[i].merged({"shelf": SHELVES.size() - 1, "slot": i}))
	for i in mini(rest.size(), PER_SHELF * (SHELVES.size() - 1)):
		out.append(rest[i].merged({"shelf": SHELVES.size() - 2 - i / PER_SHELF, "slot": i % PER_SHELF}))
	return out

## Where a laid-out entry stands, in this node's space.
static func slot_position(entry: Dictionary) -> Vector3:
	return Vector3(float(SLOTS_X[int(entry.slot)]), float(SHELVES[int(entry.shelf)]) + .024, 0.0)

func _refresh() -> void:
	var now := layout()
	var key := ",".join(now.map(func(e): return "%d:%s:%d:%d" % [int(e.record.id), e.discovery, int(e.shelf), int(e.slot)]))
	if key == _key: return
	_key = key
	shown = now
	for child in get_children():
		if child.name.begins_with("Specimen"): child.queue_free()
	for entry in shown:
		var node := specimen(entry.record)
		node.name = "Specimen_%d" % int(entry.record.id)
		add_child(node)
		node.position = slot_position(entry)

## A small model of a sample: an ice core, a rock, or a vial of soil.
static func specimen(record: Dictionary) -> Node3D:
	var root := Node3D.new()
	match str(record.get("kind", "")):
		"ice_core":
			var core := CylinderMesh.new()
			core.top_radius = .026
			core.bottom_radius = .026
			core.height = .13
			root.add_child(_mesh(core, Color("#CFE0E6"), .15, Vector3(0, .065, 0)))
			for k in 3:
				var band := CylinderMesh.new()
				band.top_radius = .0265
				band.bottom_radius = .0265
				band.height = .004 + .004 * (k % 2)
				root.add_child(_mesh(band, Color("#8A5A40"), .8, Vector3(0, .03 + .035 * k, 0)))
		"regolith":
			var glass := CylinderMesh.new()
			glass.top_radius = .024
			glass.bottom_radius = .024
			glass.height = .1
			var vial := _mesh(glass, Color(.85, .92, .95, .25), .05, Vector3(0, .05, 0))
			(vial.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			root.add_child(vial)
			var fill := CylinderMesh.new()
			fill.top_radius = .021
			fill.bottom_radius = .021
			fill.height = .06
			root.add_child(_mesh(fill, Color("#A4623E"), .9, Vector3(0, .032, 0)))
			var cap := CylinderMesh.new()
			cap.top_radius = .026
			cap.bottom_radius = .026
			cap.height = .014
			root.add_child(_mesh(cap, Color("#3B4349"), .5, Vector3(0, .105, 0)))
		_:
			var lump := SphereMesh.new()
			lump.radius = .045
			lump.height = .07
			var colour := Color(str(ROCK_COLOURS.get(str(record.get("rock", "basalt")), "#814835")))
			var rock := _mesh(lump, colour, .85, Vector3(0, .033, 0))
			rock.scale = Vector3(1.2, 1.0, .9)
			rock.rotation.y = float(int(record.get("id", 0)) % 7) * .9
			root.add_child(rock)
	return root

static func _mesh(mesh: Mesh, colour: Color, rough: float, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = rough
	node.material_override = mat
	node.position = at
	return node

# ---------- words (the case's close look and the slate's Samples log) ----------

const LAB_INSTRUMENT := preload("res://scripts/lab_instrument.gd")
const SPECTRUM := preload("res://scripts/lab_spectrometer.gd")
const OVEN := preload("res://scripts/lab_oven.gd")
const INSTRUMENT_NAMES := {"core": "Core reader", "micro": "Microscope", "spectrum": "Spectrometer", "oven": "Oven"}

static func title(record: Dictionary) -> String:
	var words := MHSamples.sample_label(record)
	return words.substr(0, 1).to_upper() + words.substr(1)

static func taken(record: Dictionary) -> String:
	var where := str(record.get("unit", "")).replace("_", " ")
	return "Taken on sol %d%s%s" % [int(record.get("sol", 1)), (", " + where) if not where.is_empty() else "", " (in a cave)" if bool(record.get("in_cave", false)) else ""]

## One line per read: "Spectrometer · sharp read: ice, 91% pure".
static func read_lines(record: Dictionary) -> Array:
	var out: Array = []
	var reads: Dictionary = record.get("reads", {})
	for id in ["core", "micro", "spectrum", "oven"]:
		if not reads.has(id): continue
		var r: Dictionary = reads[id]
		var what := ""
		match id:
			"core": what = "%d dust bands, about %d climate cycles%s" % [int(r.get("bands", 0)), roundi(float(r.get("bands", 0)) * .5), ", a storm band" if int(r.get("storms", 0)) > 0 else ""]
			"micro": what = str(r.get("origin", ""))
			"spectrum": what = ("ice, %d%% pure%s" % [roundi(float(r.get("ice", 0.0)) * 100.0), ", salty" if bool(r.get("salty", false)) else ""]) if str(record.get("kind", "")) == "ice_core" else SPECTRUM.describe(r)
			"oven":
				var gases: Array = (r.get("gases", []) as Array).map(func(g): return str(OVEN.LABELS.get(str(g), g)).to_lower())
				what = ", ".join(gases) if not gases.is_empty() else "nothing clear"
		out.append("%s · %s: %s" % [INSTRUMENT_NAMES[id], LAB_INSTRUMENT.certainty(float(r.get("q", 0.0))).to_lower(), what])
	if out.is_empty() and bool(record.get("analysed", false)): out.append("Analysed at the bench.")
	return out

static func discovery_line(discovery: String) -> String:
	if discovery.is_empty(): return ""
	return "Proved: %s" % str(MHSamples.discovery(discovery).get("label", discovery))
