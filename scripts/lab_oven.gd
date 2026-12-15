extends "res://scripts/lab_instrument.gd"

## The bake-out oven: evolved gas analysis, as Phoenix's TEGA and Curiosity's
## SAM do it (docs/archive/design-notes/lab-minigames.md §2, §7; reworked after the 29 Nov playtest
## to follow real practice). Three parts:
## - Ramp: pick the heating rate. The real trade-off: slow gives sharp but
##   faint peaks (a faint trace can sink into the noise); fast gives tall but
##   broad peaks, shifted hotter by thermal lag, and close ones merge.
## - Bake: the oven runs on its own while a mass spectrometer watches three
##   gases: mass 18 (water), 32 (oxygen), 44 (carbon dioxide).
## - Read: run the cursor along the temperature and label each hump by its
##   trace and temperature: ice water below 150 °C, water from clay and salts
##   at 250–400 °C, oxygen from perchlorate 400–600 °C, CO2 from carbonate
##   700 °C and up, and a little CO2 with the oxygen: an organic burned by
##   the perchlorate (as SAM found).

const LOW := -60.0
const HIGH := 1000.0
const GRAPH := Rect2(60, 90, 620, 380)
## Phase 3, the water story (docs/archive/design-notes/minerals-and-finds.md §9): two more traces,
## SO2 (mass 64) from sulfates (gypsum, jarosite) and HCl (mass 36), which
## perchlorate gives off beside its oxygen. Oxygen with no HCl beside it is a
## manganese oxide's (a real SAM trick). Carbonates give CO2 at a heat that
## says which: siderite lowest, magnesium middle, calcium hottest.
const LABELS := {"water": "Water", "bound_water": "Water from clay and salts", "perchlorate": "Oxygen: perchlorate", "carbonate": "CO2: carbonate", "organic": "Organic trace", "sulfate": "SO2: sulfate", "mn_oxide": "Oxygen: manganese oxide"}
const ORDER := ["water", "bound_water", "perchlorate", "carbonate", "organic", "sulfate", "mn_oxide"]
const KEY_NAMES := {"water": "Water ice", "bound_water": "Water from clay/salts", "perchlorate": "Oxygen: perchlorate", "carbonate": "CO2: carbonate", "organic": "CO2 with oxygen: organic burned", "sulfate": "SO2: sulfate", "mn_oxide": "Oxygen, no HCl: Mn oxide"}
const TRACES := [{"mass": 18, "name": "water", "gases": ["water", "bound_water"]},
	{"mass": 32, "name": "oxygen", "gases": ["perchlorate", "mn_oxide"]},
	{"mass": 36, "name": "HCl", "gases": ["perchlorate"]},
	{"mass": 44, "name": "CO2", "gases": ["carbonate", "organic"]},
	{"mass": 64, "name": "SO2", "gases": ["sulfate"]}]
const RAMPS := [{"name": "slow", "rate": 10.0, "secs": 8.0}, {"name": "medium", "rate": 35.0, "secs": 5.0}, {"name": "fast", "rate": 120.0, "secs": 3.0}]

var phase := "ramp"              # "ramp", "bake", then "read"
var ramp := 1                    # index into RAMPS
var temperature := LOW
var traces: Array = [[], [], [], [], []] # per trace: [Vector2(T, signal)]
var labels := {}                 # gas -> the temperature you labelled it at
var wrong := 0
var cursor := 200.0
var heating := false             # kept for old callers: true starts the bake
var _bake_left := 0.0

func _init() -> void:
	kind = "oven"
	title = "Bake-out oven · evolved gas"
	goal = "What's locked in the sample: water ice, water held in clay and salts, oxygen from perchlorate salts, carbon dioxide from carbonates, maybe a burnt organic. The oven heats it while a mass spectrometer watches each gas; each source gives off its gas at its own temperature."
	how = ["Pick the heating rate (1/2/3 or W/S, Enter). Slow: sharp humps but faint ones can vanish in the noise. Fast: tall humps, but broad, shifted hotter, and close ones merge.",
		"The bake runs on its own (Space skips to the end). Five traces: mass 18 is water, 32 oxygen, 36 hydrogen chloride, 44 carbon dioxide, 64 sulfur dioxide.",
		"Move the cursor along the temperature (mouse or A/D) to a hump and say what made it with 1–7. Use the card on the right: which trace it's on, and how hot.",
		"Enter when you've labelled every hump. Labelling flat trace counts against you."]
	good = "Every hump named right and nothing invented. A medium rate reads most samples cleanly."
	headline = "What gases are locked in the sample, and so what's in it."
	steps = ["Pick a heating rate: slow is sharp but faint, fast is loud but blurred.", "Bake it. Each gas comes off at its own temperature.", "Put the cursor on each hump and name what made it."]
	hint = "1/2/3 or W/S: pick the heating rate · Enter: start the bake"

func _begin() -> void:
	phase = "ramp"
	temperature = LOW
	traces = [[], [], [], [], []]
	labels = {}
	wrong = 0
	cursor = 200.0
	hint = "1/2/3 or W/S: pick the heating rate · Enter: start the bake"

func _rate() -> float:
	return float(RAMPS[ramp].rate)

## A peak as this ramp shows it: wider, taller or fainter, and shifted hotter.
func shown(peak: Dictionary) -> Dictionary:
	var r := _rate()
	return {"t": float(peak.t) + r * .5, "w": float(peak.w) * (1.0 + r / 60.0), "h": float(peak.h) * sqrt(r / 35.0)}

func _trace_of(gas: String) -> int:
	for i in TRACES.size():
		if gas in TRACES[i].gases: return i
	return 0

func signal_at(i: int, t: float) -> float:
	var total := 0.0
	for peak in truth.get("peaks", []):
		var gas := str(peak.gas)
		var on: bool = gas in TRACES[i].gases
		if not on: continue
		var s := shown(peak)
		var share := .6 if gas == "perchlorate" and int(TRACES[i].mass) == 36 else 1.0   # its HCl, beside the oxygen
		total += share * float(s.h) * exp(-pow((t - float(s.t)) / float(s.w), 2.0) * .5)
	return total

func start_bake() -> void:
	phase = "bake"
	temperature = LOW
	_bake_left = float(RAMPS[ramp].secs)
	hint = "Baking at %s · Space: skip to the end" % RAMPS[ramp].name
	MHAudio.sfx("ui_confirm", -6.0)

func _finish_bake() -> void:
	while temperature < HIGH: _sample(minf(temperature + 4.0, HIGH))
	phase = "read"
	cursor = 200.0
	hint = "Mouse or A/D: move along the temperature · 1–7: what made the hump here · Enter: done"

func _sample(t: float) -> void:
	temperature = t
	var noise := .03 + (.025 if cracked else 0.0)
	for i in TRACES.size(): (traces[i] as Array).append(Vector2(t, signal_at(i, t) + rng.randfn(0.0, noise)))

func handle(event: InputEvent) -> bool:
	if not running: return false
	if phase == "read" and event is InputEventMouseMotion:
		# Relative, like the other instruments (the mouse may be captured).
		cursor = clampf(cursor + (event as InputEventMouseMotion).relative.x * (HIGH - LOW) / GRAPH.size.x, LOW, HIGH)
		queue_redraw()
		return true
	if phase == "ramp" and event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# The heat-rate knob turns with the wheel.
		ramp = clampi(ramp + (1 if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP else -1), 0, 2)
		MHAudio.sfx("rotate", -12.0, .08)
		queue_redraw()
		return true
	if not (event is InputEventKey and event.pressed and not event.echo): return false
	var key := (event as InputEventKey).keycode
	match phase:
		"ramp":
			if key >= KEY_1 and key <= KEY_3: ramp = key - KEY_1
			elif key == KEY_W: ramp = maxi(ramp - 1, 0)
			elif key == KEY_S: ramp = mini(ramp + 1, 2)
			elif key in [KEY_ENTER, KEY_KP_ENTER]:
				push_button("lever")
				start_bake()
			else: return false
			MHAudio.sfx("ui_click")
		"bake":
			if key == KEY_SPACE: _finish_bake()
			else: return false
		"read":
			if key >= KEY_1 and key < KEY_1 + ORDER.size():
				push_button(ORDER[key - KEY_1])
				_label(ORDER[key - KEY_1])
			elif key in [KEY_ENTER, KEY_KP_ENTER]:
				push_button("lever")
				_score()
			else: return false
	queue_redraw()
	return true

## What's really at the cursor, if anything: the nearest true peak in reach.
func _at_cursor() -> Dictionary:
	var best_peak := {}
	var best_d := INF
	for peak in truth.get("peaks", []):
		var s := shown(peak)
		var d := absf(cursor - float(s.t))
		if d <= maxf(40.0, float(s.w)) and d < best_d:
			best_peak = peak
			best_d = d
	return best_peak

func _label(gas: String) -> void:
	var near := {}
	for peak in truth.get("peaks", []):
		var s := shown(peak)
		if str(peak.gas) == gas and absf(cursor - float(s.t)) <= maxf(40.0, float(s.w)): near = peak
	if not near.is_empty():
		labels[gas] = cursor
		note("Right: %s" % KEY_NAMES[gas].to_lower(), true)
		MHAudio.sfx("ui_confirm", -6.0)
		return
	wrong += 1
	var there := _at_cursor()
	note("Not %s: %s" % [KEY_NAMES[gas].to_lower(), ("that was " + KEY_NAMES[str(there.gas)].to_lower()) if not there.is_empty() else "nothing comes off here"], false)
	MHAudio.sfx("invalid")

func step(delta: float) -> void:
	if not running: return
	if phase == "ramp" and heating: start_bake()
	if phase == "bake":
		_bake_left -= delta
		var to := lerpf(LOW, HIGH, clampf(1.0 - _bake_left / float(RAMPS[ramp].secs), 0.0, 1.0))
		while temperature < to: _sample(minf(temperature + 4.0, to))
		if temperature >= HIGH: _finish_bake()
	elif phase == "read":
		if Input.is_key_pressed(KEY_A): cursor = maxf(LOW, cursor - delta * 220.0)
		if Input.is_key_pressed(KEY_D): cursor = minf(HIGH, cursor + delta * 220.0)
	queue_redraw()

## The heater hums while it bakes, higher for a faster ramp.
func tone() -> Dictionary:
	if not running or phase != "bake": return {"hz": 70.0, "amp": 0.0, "noise": 0.0}
	var gas := 0.0
	for i in TRACES.size(): gas += signal_at(i, temperature)
	return {"hz": 70.0 + _rate() * .6, "amp": .06 + .06 * _rate() / 120.0, "noise": clampf(gas * .2, 0.0, .3)}

func _score() -> void:
	var peaks: Array = truth.get("peaks", [])
	var found: Array = ORDER.filter(func(g): return labels.has(g))
	var q := (float(found.size()) / maxf(1.0, peaks.size()) if not peaks.is_empty() else 1.0) - .1 * wrong   # nothing to find: an empty read is right
	end_try(q, {"gases": found, "of": peaks.size(), "ramp": str(RAMPS[ramp].name), "wrong": wrong})

func summary(result: Dictionary) -> String:
	if result.is_empty(): return ""
	var gases: Array = result.get("gases", [])
	var missed := int(result.of) - gases.size()
	var said := "Nothing labelled." if gases.is_empty() else "Found %s." % ", ".join(gases.map(func(g): return str(LABELS.get(str(g), g)).to_lower()))
	if missed > 0: said += " %d hump%s not labelled (the small ticks under the graph show where)." % [missed, "" if missed == 1 else "s"]
	if int(result.get("wrong", 0)) > 0: said += " %d wrong label%s." % [int(result.wrong), "" if int(result.wrong) == 1 else "s"]
	return said + " Ramp: %s." % str(result.get("ramp", "medium"))

func _x(t: float) -> float:
	return GRAPH.position.x + (clampf(t, LOW, HIGH) - LOW) / (HIGH - LOW) * GRAPH.size.x

func _paint() -> void:
	var band_h := GRAPH.size.y / float(TRACES.size())
	for t in [0, 200, 400, 600, 800, 1000]:
		draw_line(Vector2(_x(t), GRAPH.position.y), Vector2(_x(t), GRAPH.end.y), Color("#1d2e35"), 1.0)
		centred("%d °C" % t, Vector2(_x(t), GRAPH.end.y + 22), 14, MUTED)
	var colours := [CYAN, GOOD, Color("#c7a7ff"), AMBER, Color("#e8d26a")]
	for i in TRACES.size():
		var top := GRAPH.position.y + i * band_h
		draw_rect(Rect2(GRAPH.position.x, top + 2, GRAPH.size.x, band_h - 4), Color("#0f1b20"))
		text("%d  %s" % [TRACES[i].mass, TRACES[i].name], Vector2(GRAPH.position.x + 8, top + 20), 14, colours[i])
		var points := PackedVector2Array()
		for p: Vector2 in traces[i]: points.append(Vector2(_x(p.x), top + band_h - 6 - clampf(p.y / 1.4, 0.0, 1.0) * (band_h - 28)))
		if points.size() > 1: draw_polyline(points, colours[i], 2.0)
	if phase == "bake":
		draw_line(Vector2(_x(temperature), GRAPH.position.y), Vector2(_x(temperature), GRAPH.end.y), Color(1, 1, 1, .5), 1.0)
	if phase == "read" and running:
		draw_line(Vector2(_x(cursor), GRAPH.position.y), Vector2(_x(cursor), GRAPH.end.y), Color(1, 1, 1, .8), 2.0)
		centred("%d °C" % roundi(cursor), Vector2(_x(cursor), GRAPH.position.y - 6), 14, TEXT)
		handle_tag(Vector2(clampf(_x(cursor) + 34, GRAPH.position.x, GRAPH.end.x - 80), GRAPH.position.y - 24), "mouse · A/D", Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D))
	for gas in labels:
		draw_line(Vector2(_x(float(labels[gas])), GRAPH.position.y), Vector2(_x(float(labels[gas])), GRAPH.end.y), Color(GOOD, .45), 1.0)
		centred(str(ORDER.find(gas) + 1), Vector2(_x(float(labels[gas])), GRAPH.end.y - 8), 14, GOOD)
	if not running:
		for peak in truth.get("peaks", []):
			var px := _x(float(shown(peak).t))
			draw_line(Vector2(px, GRAPH.end.y - 6), Vector2(px, GRAPH.end.y), CYAN_DIM, 3.0)
	var x := 720.0
	if phase == "ramp" and running:
		text("HEATING RATE", Vector2(x, 110), 18, TEXT)
		var says := ["sharp humps, but faint ones vanish in the noise", "the usual choice: clear and readable", "tall humps, but broad, shifted hotter; close ones merge"]
		for k in 3:
			var y := 150.0 + k * 70.0
			if k == ramp: draw_rect(Rect2(x - 10, y - 22, 275, 62), Color(CYAN, .12))
			text("%d  %s · %d °C/min" % [k + 1, str(RAMPS[k].name).capitalize(), int(RAMPS[k].rate)], Vector2(x, y), 18, CYAN if k == ramp else TEXT)
			_wrapped(says[k], Vector2(x + 24, y + 20), 13, MUTED, 240.0)
		knob(Vector2(x + 20, 410), ramp / 2.0, "heating rate", "wheel · 1/2/3")
		lever(Vector2(x + 190, 400), "Enter", "bake")
		return
	text("OVEN  %d °C" % roundi(temperature) if phase == "bake" else "WHAT MADE IT", Vector2(x, 110), 18, TEXT)
	# Plain ranges, each on two lines (29 Nov playtest: "~300 °C" read as minus 300).
	var card := [[0, "Water ice", "water, below 100 °C"], [0, "Water from clay or salts", "water, 150–400 °C"], [1, "Perchlorate", "oxygen 400–600 °C, with HCl"], [3, "Carbonate", "CO2: iron 450–550, Mg 600+, Ca 750+"], [3, "Burnt organic", "CO2 at the same heat as oxygen"], [4, "Sulfate", "SO2, above 600 °C"], [1, "Manganese oxide", "oxygen near 500 °C, no HCl"]]
	for k in card.size():
		var y := 140.0 + k * 34.0
		var down: bool = _pushed == str(ORDER[k]) and _pushed_left > 0.0
		keycap(str(k + 1), Vector2(x - 4, y - 15), down)
		text(str(card[k][1]), Vector2(x + 26, y), 16, GOOD if labels.has(ORDER[k]) else TEXT)
		text(str(card[k][2]), Vector2(x + 24, y + 15), 12, colours[int(card[k][0])])
	text("Ramp: %s" % RAMPS[ramp].name, Vector2(x, 395), 15, MUTED)
	text("Labelled: %d" % labels.size(), Vector2(x, 420), 15, TEXT)
	if phase == "bake" and running: motor(Vector2(x + 150, 400), true, "skip", "Space")
	if phase == "read" and running: lever(Vector2(x + 190, 400), "Enter", "done")

## The briefing's three pictures: rate, bake, name.
func _brief_hump(x: float, at: float) -> float:
	return 24.0 * exp(-pow((x - at) / 14.0, 2.0))

func _brief_picture(i: int, r: Rect2) -> void:
	var o := r.position
	match i:
		0:
			knob(o + Vector2(r.size.x * .5, 80), .5, "", "wheel · 1/2/3", true, 32.0)
			text("slow", o + Vector2(r.size.x * .5 - 82, 64), 13, MUTED)
			centred("medium", o + Vector2(r.size.x * .5, 30), 13, TEXT)
			text("fast", o + Vector2(r.size.x * .5 + 52, 64), 13, MUTED)
		1:
			var colours := [CYAN, GOOD, AMBER]
			var at := [40.0, 130.0, 210.0]
			for k in 3:
				var y := 40.0 + k * 40.0
				var line := PackedVector2Array()
				for x in range(0, int(r.size.x), 3): line.append(o + Vector2(x, y - _brief_hump(float(x), at[k])))
				draw_polyline(line, colours[k], 2.0)
			text("cool", o + Vector2(0, 146), 12, MUTED)
			text("hot →", o + Vector2(r.size.x - 40, 146), 12, MUTED)
			keycap("Enter", o + Vector2(0, 160))
			text("bake", o + Vector2(54, 175), 14, TEXT)
		2:
			var line := PackedVector2Array()
			for x in range(0, int(r.size.x), 3): line.append(o + Vector2(x, 70 - _brief_hump(float(x), 130.0)))
			draw_polyline(line, GOOD, 2.0)
			draw_line(o + Vector2(130, 30), o + Vector2(130, 80), TEXT, 1.5)
			draw_rect(Rect2(o + Vector2(112, 36), Vector2(36, 40)), Color(TEXT, .5), false, 1.0)
			text("which gas, which source?", o + Vector2(0, 106), 13, MUTED)
			for k in 5: keycap(str(k + 1), o + Vector2(k * 32.0, 124), k == 2)
			keycap("mouse · A/D", o + Vector2(0, 160))
