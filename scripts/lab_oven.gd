extends "res://scripts/lab_instrument.gd"

## The bake-out oven on the spectrometer bench (docs/lab-minigames.md §2),
## after Phoenix's TEGA: hold Space to turn up the heat (let go and it
## holds), and tap C as each gas comes off. Heat too fast and neighbouring
## peaks smear into one. Water first, then water locked in clay and salts,
## then oxygen from perchlorate, then CO2 from carbonate; rarely, a faint
## organic trace near the perchlorate. A cracked block lost some ice.

const LOW := -60.0
const HIGH := 1000.0
const GRAPH := Rect2(60, 90, 620, 380)
const LABELS := {"water": "Water", "bound_water": "Water from clay and salts", "perchlorate": "Oxygen: perchlorate", "carbonate": "CO2: carbonate", "organic": "Organic trace"}

var temperature := LOW
var rate := 0.0                  # °C a second
var trace: Array = []            # [Vector2(T, signal)]
var captured: Array = []         # gas ids
var wrong := 0
var smeared: Array = []       # gases lost in a neighbour's smear
var _flash := ""
var heating := false             # held from outside (tests); Space otherwise

func _init() -> void:
	kind = "oven"
	title = "Bake-out oven · evolved gas"
	goal = "What gases are locked in the sample: water ice, water held in clay and salts, oxygen from perchlorate salts, carbon dioxide from carbonates. Each comes off at its own temperature."
	how = ["Hold Space to turn the heat up; let go and the temperature keeps climbing slowly.",
		"Watch the trace: a gas coming off makes a hump (and a hiss).",
		"Press C (or click) at the top of each hump to catch that gas.",
		"Ease off near a hump: heat too fast and two gases smear into one and you lose one.",
		"The try ends at the top of the scale."]
	good = "Every hump caught once, none smeared, no catches on flat trace."
	hint = "Hold Space to heat (let go to hold) · C (or click) as each gas comes off · slow near a peak"

func _begin() -> void:
	temperature = LOW
	rate = 0.0
	trace = []
	captured = []
	wrong = 0
	smeared = []
	_flash = ""

func _width(peak: Dictionary) -> float:
	return float(peak.w) * (1.0 + rate / 35.0)

func signal_at(t: float) -> float:
	var total := 0.0
	for peak in truth.get("peaks", []):
		var w := _width(peak)
		total += float(peak.h) * float(peak.w) / w * exp(-pow((t - float(peak.t)) / w, 2.0) * .5)
	return total

func handle(event: InputEvent) -> bool:
	if not running: return false
	if (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_C) or (event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		_capture()
		return true
	return false

## The heater's hum rises with the ramp; gas coming off hisses.
func tone() -> Dictionary:
	if not running: return {"hz": 70.0, "amp": 0.0, "noise": 0.0}
	return {"hz": 70.0 + rate * .6, "amp": .03 + .1 * rate / 140.0, "noise": clampf(signal_at(temperature) * .25, 0.0, .3)}

func _capture() -> void:
	# The peak you're on, if it's not been taken; smeared neighbours go as one.
	var best_peak := {}
	var best_d := INF
	for peak in truth.get("peaks", []):
		var d := absf(temperature - float(peak.t))
		if d < _width(peak) * 1.2 and d < best_d and not captured.has(str(peak.gas)) and not smeared.has(str(peak.gas)):
			best_peak = peak
			best_d = d
	if best_peak.is_empty():
		wrong += 1
		_flash = "Nothing coming off here."
		MHAudio.sfx("invalid")
	else:
		captured.append(str(best_peak.gas))
		_flash = "Caught: %s" % LABELS.get(str(best_peak.gas), str(best_peak.gas))
		MHAudio.sfx("ui_confirm", -6.0)
		# A smeared neighbour is lost with it.
		for peak in truth.get("peaks", []):
			if captured.has(str(peak.gas)) or smeared.has(str(peak.gas)): continue
			if absf(float(peak.t) - float(best_peak.t)) < _width(best_peak) * 1.1:
				smeared.append(str(peak.gas))
				_flash += " (smeared: something else came off with it)"
	note(_flash, not best_peak.is_empty())
	queue_redraw()

func step(delta: float) -> void:
	if not running: return
	if heating or Input.is_key_pressed(KEY_SPACE): rate = minf(rate + delta * 45.0, 140.0)
	else: rate = maxf(rate - delta * 160.0, 0.0)
	temperature += rate * delta
	if trace.is_empty() or absf(temperature - (trace[trace.size() - 1] as Vector2).x) > 2.0:
		trace.append(Vector2(temperature, signal_at(temperature) + rng.randfn(0.0, .012 + (.02 if cracked else 0.0))))
	if temperature >= HIGH: _score()
	queue_redraw()

func _score() -> void:
	var peaks: Array = truth.get("peaks", [])
	var q := float(captured.size()) / maxf(1.0, peaks.size()) - .1 * wrong
	end_try(q, {"gases": captured.duplicate(), "of": peaks.size()})

func summary(result: Dictionary) -> String:
	if result.is_empty(): return ""
	if (result.gases as Array).is_empty(): return "Nothing caught."
	return "Caught %s." % ", ".join((result.gases as Array).map(func(g): return str(LABELS.get(str(g), g)).to_lower()))

func _paint() -> void:
	draw_rect(GRAPH, Color("#0f1b20"))
	for t in [0, 200, 400, 600, 800, 1000]:
		var x: float = GRAPH.position.x + (t - LOW) / (HIGH - LOW) * GRAPH.size.x
		draw_line(Vector2(x, GRAPH.position.y), Vector2(x, GRAPH.end.y), Color("#1d2e35"), 1.0)
		centred("%d °C" % t, Vector2(x, GRAPH.end.y + 22), 14, MUTED)
	var points := PackedVector2Array()
	for p in trace: points.append(_point(p.x, p.y))
	if points.size() > 1: draw_polyline(points, AMBER, 2.0)
	var tx := GRAPH.position.x + (clampf(temperature, LOW, HIGH) - LOW) / (HIGH - LOW) * GRAPH.size.x
	draw_line(Vector2(tx, GRAPH.position.y), Vector2(tx, GRAPH.end.y), Color(1, 1, 1, .5), 1.0)
	if not running:
		for peak in truth.get("peaks", []):
			var px := GRAPH.position.x + (float(peak.t) - LOW) / (HIGH - LOW) * GRAPH.size.x
			draw_line(Vector2(px, GRAPH.end.y - 6), Vector2(px, GRAPH.end.y), CYAN_DIM, 3.0)
	var x := 720.0
	text("OVEN  %d °C" % roundi(temperature), Vector2(x, 110), 22, TEXT)
	var pace := "holding" if rate < 1.0 else ("slow" if rate < 25.0 else ("steady" if rate < 60.0 else "fast: peaks smear"))
	text("Heating: %s" % pace, Vector2(x, 145), 17, GOOD if rate < 25.0 else (TEXT if rate < 60.0 else AMBER))
	text("CAUGHT", Vector2(x, 200), 16, MUTED)
	for k in captured.size(): text(str(LABELS.get(captured[k], captured[k])), Vector2(x, 230 + k * 28), 17, GOOD)
	if not _flash.is_empty(): text(_flash, Vector2(GRAPH.position.x, GRAPH.end.y + 52), 16, TEXT)

func _point(t: float, value: float) -> Vector2:
	return Vector2(GRAPH.position.x + (clampf(t, LOW, HIGH) - LOW) / (HIGH - LOW) * GRAPH.size.x, GRAPH.end.y - clampf(value / 1.1, 0.0, 1.0) * GRAPH.size.y)
