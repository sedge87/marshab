extends "res://scripts/lab_instrument.gd"

## The spectrometer (docs/archive/design-notes/lab-minigames.md §2). Two parts, in any order:
## - Sweep: move the mouse (or hold D/A) to run the detector across the
##   wavelengths. A quick sweep is noisy; going back over a stretch averages
##   it out.
## - Fit: pick a reference with 1–6 and set how much of it is in the mix
##   with the mouse wheel (or W/S), until your curve lies on the measured one.
## Enter keeps the fit. Real shapes, simplified: water ice dips deep at 1.5
## and 2.0 µm, salty ice a little shorter and broader, clay sharp at 1.4,
## 1.9 and 2.2, CO2 frost in narrow pairs, basalt dark with a broad dip
## near 1 µm, dust red and flat.

const COMPONENTS := ["ice", "salty_ice", "clay", "co2_frost", "basalt", "dust"]   # when a sample names none
const NAMES := {"ice": "Water ice", "salty_ice": "Salty ice", "clay": "Clay", "co2_frost": "CO2 frost", "basalt": "Basalt", "dust": "Red dust",
	"hematite": "Hematite", "olivine": "Olivine", "pyroxene": "Pyroxene", "gypsum": "Gypsum", "perchlorate": "Perchlorate salt",
	"carbonate": "Carbonate", "sulfur": "Sulfur", "magnetite": "Magnetite",
	"jarosite": "Jarosite", "fe_clay": "Fe/Mg clay", "siderite": "Siderite", "chloride": "Chloride salt", "mn_oxide": "Manganese oxide"}
# 29 Nov playtest: the same six every time. Each sample now brings its own
# six (lab_reads.gd truth "refs"): what's really in it and plausible others.
var refs: Array = COMPONENTS
const FROM := .4
const TO := 2.6
const BINS := 110
const GRAPH := Rect2(60, 90, 600, 380)

var detector := 0.0              # 0–1 across the band
var speed := 0.0
var sums := PackedFloat32Array()
var counts := PackedInt32Array()
var amounts := {}
var chosen := 0
var _moved := 0.0
var _last_bin := -1
var _turned_left := 0.0      # the amount knob shows lit a moment after a turn

func _init() -> void:
	kind = "spectrum"
	title = "Spectrometer · reflectance"
	goal = "What the sample is made of, from how it reflects light. Every mineral and ice has its own dips in the curve; the six references on the right are the likely ones for this sample, and not all of them are in it."
	how = ["Sweep: hold D (or move the mouse) to run the detector across the whole graph. Slow is clean; go back over a noisy stretch to smooth it. Aim for Swept over 85%.",
		"Fit: pick a reference with 1–6, then hold W/S (or roll the wheel) to add or take away how much of it is in your mix.",
		"Mix references until your blue line lies on the orange measured line. Match % shows how close you are.",
		"Press Enter to keep your fit."]
	good = "The whole range swept and a match over 75%: what's in the sample, and how much."
	headline = "What the sample is made of, from the light it reflects."
	steps = ["Sweep the detector across to measure the light.", "Pick references that have the same dips.", "Turn up each one's amount until your mix matches."]
	hint = "Move the mouse (or D/A) to sweep · 1–6 pick a reference · wheel or W/S: how much · Enter: keep the fit"

func _begin() -> void:
	detector = 0.0
	speed = 0.0
	sums.resize(BINS)
	counts.resize(BINS)
	sums.fill(0.0)
	counts.fill(0)
	refs = truth.get("refs", COMPONENTS)
	amounts = {}
	for c in refs: amounts[c] = 0.0
	chosen = 0
	_last_bin = -1

static func wavelength(i: int) -> float:
	return lerpf(FROM, TO, float(i) / (BINS - 1))

static func _dip(l: float, at: float, width: float, depth: float) -> float:
	return depth * exp(-pow((l - at) / width, 2.0))

## A reference's reflectance at wavelength l (µm).
static func reference(id: String, l: float) -> float:
	match id:
		"ice": return .92 - .25 * smoothstep(.6, 1.3, l) - _dip(l, 1.04, .03, .06) - _dip(l, 1.25, .04, .1) - _dip(l, 1.5, .09, .42) - _dip(l, 2.02, .1, .5)
		"salty_ice": return .85 - .25 * smoothstep(.6, 1.3, l) - _dip(l, 1.45, .12, .38) - _dip(l, 1.75, .05, .08) - _dip(l, 1.95, .14, .45)
		"clay": return .55 + .1 * smoothstep(.5, 1.0, l) - _dip(l, 1.41, .025, .18) - _dip(l, 1.91, .035, .25) - _dip(l, 2.21, .03, .16)
		"co2_frost": return .9 - _dip(l, 1.435, .015, .45) - _dip(l, 2.07, .02, .5) - _dip(l, 2.28, .015, .35) - _dip(l, 1.58, .012, .2)
		"basalt": return .12 + .04 * smoothstep(.4, .7, l) - _dip(l, 1.0, .2, .05) + .02 * smoothstep(1.4, 2.6, l)
		"dust": return .1 + .22 * smoothstep(.45, .75, l) + .01 * l
		# Simplified real shapes: hematite's steep red edge and dip near 0.86;
		# olivine's broad dip near 1.05; pyroxene's pair near 0.95 and 2.0;
		# gypsum's water triplet at 1.45–1.54 with 1.75, 1.94 and 2.22; hydrated
		# perchlorate at 1.43, 1.92 and 2.14; carbonate at 2.33 and 2.52;
		# sulfur bright from yellow on; magnetite dark and flat.
		"hematite": return .08 + .28 * smoothstep(.5, .75, l) - _dip(l, .86, .08, .08)
		"olivine": return .3 - _dip(l, 1.05, .22, .18) + .05 * smoothstep(1.4, 2.6, l)
		"pyroxene": return .25 - _dip(l, .95, .09, .1) - _dip(l, 2.0, .25, .1)
		"gypsum": return .85 - _dip(l, 1.45, .025, .2) - _dip(l, 1.49, .02, .15) - _dip(l, 1.54, .02, .12) - _dip(l, 1.75, .02, .12) - _dip(l, 1.94, .04, .35) - _dip(l, 2.22, .03, .12)
		"perchlorate": return .7 - _dip(l, 1.43, .03, .15) - _dip(l, 1.92, .05, .35) - _dip(l, 2.14, .03, .12)
		"carbonate": return .6 - _dip(l, 2.33, .04, .3) - _dip(l, 2.52, .04, .3)
		"sulfur": return .15 + .65 * smoothstep(.42, .52, l) - .02 * l
		"magnetite": return .06 + .01 * l
		# Phase 3, the water story (docs/archive/design-notes/minerals-and-finds.md): jarosite's sharp
		# 2.27 dip with iron at 0.92; Fe/Mg smectite at 2.29 (the Al clay above
		# is at 2.21); siderite's iron dip near 1 µm with the carbonate pair;
		# chloride almost featureless in the near infrared (found from orbit in
		# thermal infrared, really); manganese oxide dark and flat.
		"jarosite": return .3 + .25 * smoothstep(.45, .75, l) - _dip(l, .92, .08, .08) - _dip(l, 1.47, .03, .1) - _dip(l, 1.85, .03, .12) - _dip(l, 2.27, .025, .25)
		"fe_clay": return .5 + .08 * smoothstep(.5, 1.0, l) - _dip(l, 1.41, .025, .15) - _dip(l, 1.91, .035, .22) - _dip(l, 2.29, .03, .16)
		"siderite": return .4 - _dip(l, 1.05, .25, .12) - _dip(l, 2.33, .04, .25) - _dip(l, 2.53, .04, .25)
		"chloride": return .62 + .04 * smoothstep(.5, 1.5, l)
		"mn_oxide": return .07 + .01 * l
	return 0.0

static func mix(shares: Dictionary, l: float) -> float:
	var total := 0.0
	var sum := 0.0
	for id in shares:
		total += float(shares[id])
		sum += float(shares[id]) * reference(str(id), l)
	return sum / total if total > .001 else 0.0

func handle(event: InputEvent) -> bool:
	if not running: return false
	if event is InputEventMouseMotion:
		_moved += (event as InputEventMouseMotion).relative.x / 1100.0
		return true
	if event is InputEventMouseButton and event.pressed:
		var b := (event as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_WHEEL_UP or b == MOUSE_BUTTON_WHEEL_DOWN:
			_nudge(.04 if b == MOUSE_BUTTON_WHEEL_UP else -.04)
			_turned_left = .3
			return true
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key >= KEY_1 and key <= KEY_6:
			chosen = key - KEY_1
			push_button(str(chosen))
			return true
		if key == KEY_ENTER or key == KEY_KP_ENTER:
			push_button("lever")
			_score()
			return true
	return false

func _nudge(by: float) -> void:
	var id := str(refs[chosen])
	amounts[id] = clampf(float(amounts[id]) + by, 0.0, 1.0)
	queue_redraw()

func step(delta: float) -> void:
	if not running: return
	_turned_left = maxf(0.0, _turned_left - delta)
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_S): _turned_left = .1
	var move := _moved
	_moved = 0.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move += delta * .25
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move -= delta * .25
	if Input.is_key_pressed(KEY_W): _nudge(delta * .3)
	if Input.is_key_pressed(KEY_S): _nudge(-delta * .3)
	detector = clampf(detector + move, 0.0, 1.0)
	speed = lerpf(speed, absf(move) / maxf(delta, .001), clampf(delta * 6.0, 0.0, 1.0))
	# The detector reads each bin it passes; a quick pass is noisy.
	var bin := clampi(roundi(detector * (BINS - 1)), 0, BINS - 1)
	if bin != _last_bin:
		var from := bin if _last_bin < 0 else _last_bin
		for b in range(mini(from, bin), maxi(from, bin) + 1):
			var noise := .008 + .07 * clampf(speed / .8, 0.0, 1.0) + (.03 if cracked else 0.0)
			sums[b] += mix(truth.get("mix", {}), wavelength(b)) + rng.randfn(0.0, noise)
			counts[b] += 1
		_last_bin = bin
	queue_redraw()

## The detector's tone follows the wavelength; a quick sweep crackles.
func tone() -> Dictionary:
	if not running: return {"hz": 260.0, "amp": 0.0, "noise": 0.0}
	var busy := clampf(speed / .6, 0.0, 1.0)
	return {"hz": 260.0 + detector * 700.0, "amp": .02 + .1 * busy, "noise": .01 + .08 * busy}

func measured(b: int) -> float:
	return sums[b] / counts[b] if counts[b] > 0 else -1.0

## How far your mix lies from what was measured (over the bins you read).
func misfit() -> Dictionary:
	var err := 0.0
	var n := 0
	for b in BINS:
		if counts[b] == 0: continue
		err += pow(measured(b) - mix(amounts, wavelength(b)), 2.0)
		n += 1
	return {"rms": sqrt(err / n) if n > 0 else 1.0, "covered": float(n) / BINS}

func shares() -> Dictionary:
	var total: float = amounts.values().reduce(func(s, v): return s + float(v), 0.0)
	var out := {}
	for id in amounts:
		if float(amounts[id]) > 0.0: out[id] = float(amounts[id]) / total
	return out

func _score() -> void:
	var fit := misfit()
	var q := clampf(1.0 - (float(fit.rms) - .012) / .06, 0.0, 1.0) * clampf(float(fit.covered) / .85, 0.0, 1.0)
	var s := shares()
	var ice := float(s.get("ice", 0.0)) + float(s.get("salty_ice", 0.0))
	end_try(q, {"shares": s, "ice": ice, "salty": float(s.get("salty_ice", 0.0)) > .02, "spread": .04 + (1.0 - q) * .3})

func summary(result: Dictionary) -> String:
	return describe(result)

static func describe(result: Dictionary) -> String:
	if result.is_empty() or (result.shares as Dictionary).is_empty(): return "No fit set yet."
	var main: Array = (result.shares as Dictionary).keys()
	main.sort_custom(func(a, b): return float(result.shares[a]) > float(result.shares[b]))
	var bits: Array = []
	for id in main.slice(0, 3): bits.append("%s %d%%" % [NAMES[id], roundi(float(result.shares[id]) * 100.0)])
	return ", ".join(bits) + "."

func _paint() -> void:
	draw_rect(GRAPH, Color("#0f1b20"))
	for k in 5:
		var y := GRAPH.position.y + GRAPH.size.y * k / 4.0
		draw_line(Vector2(GRAPH.position.x, y), Vector2(GRAPH.end.x, y), Color("#1d2e35"), 1.0)
	for l in [.5, 1.0, 1.5, 2.0, 2.5]:
		var x: float = GRAPH.position.x + (l - FROM) / (TO - FROM) * GRAPH.size.x
		draw_line(Vector2(x, GRAPH.position.y), Vector2(x, GRAPH.end.y), Color("#1d2e35"), 1.0)
		centred("%.1f µm" % l, Vector2(x, GRAPH.end.y + 22), 14, MUTED)
	# What's been measured.
	var points := PackedVector2Array()
	for b in BINS:
		if counts[b] == 0:
			if points.size() > 1: draw_polyline(points, AMBER, 2.0)
			points = PackedVector2Array()
			continue
		points.append(_point(b, measured(b)))
	if points.size() > 1: draw_polyline(points, AMBER, 2.0)
	# Your fit.
	var fit := PackedVector2Array()
	for b in BINS: fit.append(_point(b, mix(amounts, wavelength(b))))
	if shares().size() > 0: draw_polyline(fit, CYAN, 2.0)
	# The detector.
	var dx := GRAPH.position.x + detector * GRAPH.size.x
	draw_line(Vector2(dx, GRAPH.position.y - 6), Vector2(dx, GRAPH.end.y + 6), Color(1, 1, 1, .5), 1.0)
	# The detector head you sweep, its keys beside it.
	var sweeping := absf(speed) > .01
	draw_rect(Rect2(dx - 10, GRAPH.position.y - 16, 20, 12), GOOD if sweeping else Color("#8aa1a8"))
	handle_tag(Vector2(clampf(dx + 14, GRAPH.position.x, GRAPH.end.x - 80), GRAPH.position.y - 22), "mouse · A/D", sweeping)
	text("measured", Vector2(GRAPH.position.x, 80), 14, AMBER)
	text("your mix", Vector2(GRAPH.position.x + 90, 80), 14, CYAN)
	# The references and how much of each.
	var x := 700.0
	text("REFERENCES", Vector2(x, 100), 16, MUTED)
	for k in refs.size():
		var id := str(refs[k])
		var y := 130.0 + k * 58.0
		if k == chosen: draw_rect(Rect2(x - 10, y - 6, 290, 52), Color("#1c3038"))
		var down := _pushed == str(k) and _pushed_left > 0.0
		keycap(str(k + 1), Vector2(x - 4, y), down)
		text(NAMES[id], Vector2(x + 26, y + 16), 17, CYAN if k == chosen else TEXT)
		if k == chosen:   # the chosen reference's amount knob, on its row
			var kc := Vector2(x + 278, y + 14)
			draw_circle(kc, 11.0, Color("#2c3438"))
			draw_arc(kc, 11.0, 0.0, TAU, 20, GOOD if _turned_left > 0.0 else Color("#56636a"), 2.0)
			draw_line(kc, kc + Vector2.from_angle(PI * .75 + float(amounts[id]) * PI * 1.5) * 9.0, AMBER, 2.5)
		# A small picture of its curve.
		var spark := PackedVector2Array()
		for s in 24:
			var l := lerpf(FROM, TO, s / 23.0)
			spark.append(Vector2(x + 170 + s * 4.0, y + 36 - reference(id, l) * 30.0))
		draw_polyline(spark, MUTED, 1.0)
		draw_rect(Rect2(x, y + 26, 150, 8), Color("#22343b"))
		draw_rect(Rect2(x, y + 26, 150 * float(amounts[id]), 8), CYAN if k == chosen else CYAN_DIM)
	text("amount: wheel · W/S", Vector2(x + 150, 100), 13, MUTED)
	if running: lever(Vector2(760, 468), "Enter", "keep the fit")
	var fit_now := misfit()
	var covered := float(fit_now.covered)
	text("Swept: %d%%" % roundi(covered * 100.0), Vector2(GRAPH.position.x, GRAPH.end.y + 50), 16, GOOD if covered > .85 else TEXT)
	if shares().size() > 0:
		var match_q := clampf(1.0 - (float(fit_now.rms) - .012) / .06, 0.0, 1.0)
		text("Match: %d%%" % roundi(match_q * 100.0), Vector2(GRAPH.position.x + 160, GRAPH.end.y + 50), 16, GOOD if match_q > .75 else TEXT)

func _point(b: int, value: float) -> Vector2:
	return Vector2(GRAPH.position.x + float(b) / (BINS - 1) * GRAPH.size.x, GRAPH.end.y - clampf(value, 0.0, 1.0) * GRAPH.size.y)

## The briefing's three pictures: sweep, pick, mix.
func _brief_curve(x: float, wobble: float) -> float:
	return 30.0 + 26.0 * exp(-pow((x - 110.0) / 18.0, 2.0)) + 34.0 * exp(-pow((x - 200.0) / 14.0, 2.0)) + wobble * sin(x * .9) * 3.0

func _brief_picture(i: int, r: Rect2) -> void:
	var o := r.position
	match i:
		0:
			draw_rect(Rect2(o + Vector2(0, 14), Vector2(r.size.x, 120)), Color("#0f1b20"))
			var line := PackedVector2Array()
			for x in range(4, 160, 3): line.append(o + Vector2(x, 24 + _brief_curve(float(x), 1.0)))
			draw_polyline(line, AMBER, 2.0)
			draw_line(o + Vector2(160, 14), o + Vector2(160, 134), Color(1, 1, 1, .6), 1.0)
			draw_rect(Rect2(o + Vector2(150, 2), Vector2(20, 12)), GOOD)
			keycap("mouse · A/D", o + Vector2(0, 156), true)
			text("sweep", o + Vector2(96, 171), 14, TEXT)
		1:
			var names := ["Water ice", "Salt", "Red dust"]
			for k in 3:
				var y := 20.0 + k * 50.0
				keycap(str(k + 1), o + Vector2(0, y), k == 0)
				text(names[k], o + Vector2(32, y + 15), 15, CYAN if k == 0 else TEXT)
				var spark := PackedVector2Array()
				for x in 24:
					var dip := 0.0
					if k == 0: dip = 12.0 * exp(-pow(x - 12.0, 2.0) / 6.0)
					elif k == 1: dip = 8.0 * exp(-pow(x - 19.0, 2.0) / 3.0)
					else: dip = -float(x) * .3
					spark.append(o + Vector2(160 + x * 4.0, y + 4 + dip))
				draw_polyline(spark, CYAN if k == 0 else MUTED, 1.5)
		2:
			draw_rect(Rect2(o + Vector2(0, 14), Vector2(r.size.x, 110)), Color("#0f1b20"))
			var a := PackedVector2Array()
			var b := PackedVector2Array()
			for x in range(4, int(r.size.x) - 4, 3):
				a.append(o + Vector2(x, 20 + _brief_curve(float(x), 1.0)))
				b.append(o + Vector2(x, 24 + _brief_curve(float(x), 0.0) * .9))
			draw_polyline(a, AMBER, 2.0)
			draw_polyline(b, CYAN, 2.0)
			knob(o + Vector2(16, 150), .6, "", "wheel · W/S", true, 11.0)
			keycap("Enter", o + Vector2(160, 160))
			text("keep", o + Vector2(214, 175), 14, TEXT)
