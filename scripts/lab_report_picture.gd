extends Control

## A lab report row's picture (29 Nov playtest: the report was wordy). Each
## instrument's result drawn as itself:
## - saw: the core's strip log (dust bands, storm layers thick and amber);
## - spectrometer: what it's made of as one stacked bar, with shares;
## - oven: the gas traces with each named hump marked;
## - microscope: the mineral make-up as a pie.

const MHStyle := preload("res://scripts/mh_style.gd")
const LAB_READS := preload("res://scripts/lab_reads.gd")
const SHARE_COLOURS := {"ice": Color("#9fc4d6"), "salty_ice": Color("#c6d9df"), "clay": Color("#8a6a4a"), "co2_frost": Color("#e6eef0"), "basalt": Color("#4a4a4f"),
	"dust": Color("#a9603e"), "hematite": Color("#8a2f22"), "olivine": Color("#7c9a3a"), "pyroxene": Color("#5c6b4a"), "gypsum": Color("#efe6d2"),
	"perchlorate": Color("#e8e05a"), "carbonate": Color("#d9c7a3"), "sulfur": Color("#d8c434"), "magnetite": Color("#2a2a2e")}
const MINERAL_COLOURS := {"olivine": Color("#9fbf5a"), "plagioclase": Color("#e6eef0"), "pyroxene": Color("#7f9a6a"), "glass": Color("#6a4a30"), "clay": Color("#a9805a")}
const GAS_TRACE := {"water": 0, "bound_water": 0, "perchlorate": 1, "carbonate": 2, "organic": 2}
const GAS_WORDS := {"water": "ice", "bound_water": "clay/salt water", "perchlorate": "perchlorate", "carbonate": "carbonate", "organic": "organic"}

var id := ""
var record: Dictionary = {}
var read: Dictionary = {}

static func make(read_id: String, sample: Dictionary) -> Control:
	var node: Control = load("res://scripts/lab_report_picture.gd").new()
	node.id = read_id
	node.record = sample
	node.read = (sample.get("reads", {}) as Dictionary).get(read_id, {})
	node.custom_minimum_size = Vector2(0, {"micro": 64.0, "oven": 82.0}.get(read_id, 40.0))
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	if read.is_empty(): return
	var font := MHStyle.font(500)
	var w := size.x
	match id:
		"core":
			var t := LAB_READS.truth(record)
			draw_rect(Rect2(0, 0, w * .7, 26), Color("#1d3038"))
			for b in t.get("bands", []):
				var x := float(b.x) * w * .7
				if bool(b.storm): draw_rect(Rect2(x - 4, 0, 8, 26), Color("#f0a04b"))
				else: draw_rect(Rect2(x - 1, 0, 2, 26), Color("#9e7b5f"))
			draw_string(font, Vector2(w * .7 + 12, 18), "%d layers" % int(read.get("bands", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MHStyle.TEXT_SECONDARY)
		"spectrum":
			var shares: Dictionary = read.get("shares", {})
			if shares.is_empty(): return
			var keys: Array = shares.keys()
			keys.sort_custom(func(a, b): return float(shares[a]) > float(shares[b]))
			var x := 0.0
			for k in keys:
				var part := float(shares[k]) * w
				draw_rect(Rect2(x, 0, part, 18), SHARE_COLOURS.get(str(k), Color("#8aa1a8")))
				x += part
			var words: Array = keys.slice(0, 3).map(func(k): return "%s %d%%" % [str(LAB_READS.SPECTRUM.NAMES.get(str(k), k)).to_lower(), roundi(float(shares[k]) * 100.0)])
			draw_string(font, Vector2(0, 36), "   ".join(words), HORIZONTAL_ALIGNMENT_LEFT, w, 13, MHStyle.TEXT_SECONDARY)
		"oven":
			var t := LAB_READS.truth(record)
			var found: Array = read.get("gases", [])
			var colours := [Color("#6fd6e0"), Color("#7fd68a"), Color("#f0a04b")]
			var lane := 26.0
			var tw := w * .75
			for i in 3:
				var y := 6.0 + i * lane + lane - 6.0
				var line := PackedVector2Array()
				for s in 60:
					var temp := lerpf(-60.0, 1000.0, s / 59.0)
					var v := 0.0
					for p in t.get("peaks", []):
						if int(GAS_TRACE.get(str(p.gas), 0)) == i: v += float(p.h) * exp(-pow((temp - float(p.t)) / float(p.w), 2.0) * .5)
					line.append(Vector2(tw * s / 59.0, y - clampf(v, 0.0, 1.0) * (lane - 6.0)))
				draw_polyline(line, colours[i], 1.5)
			for p in t.get("peaks", []):
				if not found.has(str(p.gas)): continue
				var x := tw * (float(p.t) + 60.0) / 1060.0
				var y := 6.0 + int(GAS_TRACE.get(str(p.gas), 0)) * lane
				draw_string(font, Vector2(x + 4, y + 6), str(GAS_WORDS.get(str(p.gas), p.gas)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MHStyle.TEXT_PRIMARY)
		"micro":
			var modes: Dictionary = read.get("modes", {})
			if modes.is_empty(): return
			var total: float = modes.values().reduce(func(s, v): return s + float(v), 0.0)
			var centre := Vector2(30, 30)
			var a := -PI * .5
			var y := 12.0
			for k in modes:
				var part := float(modes[k]) / maxf(1.0, total) * TAU
				var fan := PackedVector2Array([centre])
				for s in 13: fan.append(centre + Vector2.from_angle(a + part * s / 12.0) * 28.0)
				draw_colored_polygon(fan, MINERAL_COLOURS.get(str(k), Color.GRAY))
				draw_rect(Rect2(76, y - 9, 10, 10), MINERAL_COLOURS.get(str(k), Color.GRAY))
				draw_string(font, Vector2(92, y), "%s %d%%" % [str(k), roundi(float(modes[k]) / maxf(1.0, total) * 100.0)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MHStyle.TEXT_SECONDARY)
				y += 15.0
				a += part
