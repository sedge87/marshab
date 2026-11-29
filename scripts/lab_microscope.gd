extends "res://scripts/lab_instrument.gd"

## The thin-section microscope (docs/lab-minigames.md §2; reworked after the
## 29 Nov playtest to follow what geologists really do). Two parts:
## - Grind: the chip, glued to glass, is ground down on the lap (hold Space,
##   or circle the mouse). A thin section is right at 0.03 mm, and geologists
##   judge that by colour, not a gauge: under crossed polars plagioclase goes
##   from bright pinks and greens (too thick) to a first-order grey-white
##   (right). Too thin and everything greys out and grains pluck out. Enter
##   when it looks right.
## - Point count: the stage steps a crosshair from grain to grain across the
##   slide; at each stop, turn the polariser (wheel or Q/E) and name the
##   mineral under it (1–5, or 6 for a hole). The calls add up to the rock's
##   make-up in percentages: a modal analysis.
## How each behaves under crossed polars as the stage turns:
## - olivine: bright colours that shift as you turn;
## - plagioclase: grey-white, in stripes that swap light and dark (twinning);
## - pyroxene: dull browns and greens, dark at some angles;
## - volcanic glass: black at every angle (isotropic);
## - clay: a fine dull haze that doesn't change.

const MINERALS := ["olivine", "plagioclase", "pyroxene", "glass", "clay"]
const NAMES := {"olivine": "Olivine", "plagioclase": "Plagioclase", "pyroxene": "Pyroxene", "glass": "Volcanic glass", "clay": "Clay", "hole": "Hole (plucked out)"}
const CENTRE := Vector2(330, 330)
const FIELD := 225.0
const RIGHT_UM := 30.0        # a thin section's thickness, µm
const STOPS := 12             # points counted a try

var phase := "grind"          # "grind", then "count"
var thickness := 120.0        # µm
var angle := 45.0             # the stage, degrees
var grains: Array = []        # {poly, at, r, mineral, ext (degrees), hue, turn, plucked}
var targets: Array = []       # the count's stops: indexes into grains, in reading order
var named: Array = []         # [{grain, said}]
var _moved := 0.0

func _init() -> void:
	kind = "micro"
	title = "Microscope · thin section"
	goal = "What the rock is made of, in percentages, and so where it came from (a lava flow, ash, or something laid down in water). Geologists grind a slice of rock thin enough for light to pass through, then count the minerals under a polarising microscope."
	how = ["Grind: hold Space (or circle the mouse) to grind the slice thinner. Watch the colours, as geologists do.",
		"Too thick, the grains blaze bright pinks and greens. Just right (0.03 mm), plagioclase, the striped grains, is a soft grey-white. Too thin, everything goes dark and grains pull out. Press Enter when it looks right.",
		"Count: the crosshair stops on one grain at a time. Turn the stage with the mouse wheel (or Q/E) and watch how the grain changes.",
		"Name it with 1–5 by finding the swatch on the right that behaves the same way (6 if the grain has plucked out and left a hole).",
		"Twelve stops give the rock's make-up in percentages."]
	good = "A slide ground to grey-white and most stops named right: the read then gives the rock's make-up and what it means."
	hint = "Hold Space (or circle the mouse) to grind · Enter when plagioclase looks grey-white"

func _begin() -> void:
	phase = "grind"
	thickness = rng.randf_range(95.0, 130.0)
	angle = 45.0
	named = []
	grains = []
	hint = "Hold Space (or circle the mouse) to grind · Enter when plagioclase looks grey-white"
	var mix: Dictionary = truth.get("minerals", {"plagioclase": .5, "pyroxene": .5})
	var spots: Array = []
	var tries_left := 500
	while spots.size() < 16 and tries_left > 0:
		tries_left -= 1
		var p := CENTRE + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (FIELD - 40.0)
		if spots.any(func(s): return (s as Vector2).distance_to(p) < 58.0): continue
		spots.append(p)
	for p in spots:
		var r := rng.randf_range(24.0, 32.0)
		var poly := PackedVector2Array()
		var sides := rng.randi_range(5, 8)
		var turn := rng.randf() * TAU
		for k in sides: poly.append(p + Vector2.from_angle(turn + TAU * k / sides) * r * rng.randf_range(.75, 1.15))
		grains.append({"poly": poly, "at": p, "r": r, "mineral": _pick(mix), "ext": rng.randf_range(0.0, 90.0), "hue": rng.randf(), "turn": turn, "pluck": rng.randf()})
	# The stage steps across the slide in rows, like a point-counting stage.
	var order: Array = range(grains.size())
	order.sort_custom(func(a, b):
		var ra := roundi((grains[a].at as Vector2).y / 80.0)
		var rb := roundi((grains[b].at as Vector2).y / 80.0)
		if ra != rb: return ra < rb
		return (grains[a].at as Vector2).x < (grains[b].at as Vector2).x if ra % 2 == 0 else (grains[a].at as Vector2).x > (grains[b].at as Vector2).x)
	targets = order.slice(0, STOPS)

func _pick(mix: Dictionary) -> String:
	var roll: float = rng.randf() * mix.values().reduce(func(s, v): return s + float(v), 0.0)
	for m in mix:
		roll -= float(mix[m])
		if roll <= 0.0: return str(m)
	return str(mix.keys()[0])

## Whether a grain has plucked out of a slide ground this thin.
func _plucked(g: Dictionary) -> bool:
	return float(g.pluck) < clampf((22.0 - thickness) / 14.0, 0.0, .8)

func handle(event: InputEvent) -> bool:
	if not running: return false
	if event is InputEventMouseMotion:
		_moved += (event as InputEventMouseMotion).relative.length()
		return true
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if phase == "grind" and key in [KEY_ENTER, KEY_KP_ENTER]:
			_to_count()
			return true
		if phase == "count" and key >= KEY_1 and key <= KEY_6:
			_name(MINERALS[key - KEY_1] if key < KEY_6 else "hole")
			return true
	if phase == "count" and event is InputEventMouseButton and event.pressed:
		var b := (event as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_WHEEL_UP or b == MOUSE_BUTTON_WHEEL_DOWN:
			angle = fposmod(angle + (6.0 if b == MOUSE_BUTTON_WHEEL_UP else -6.0), 180.0)
			MHAudio.sfx("rotate", -12.0, .08)   # the stage's detent
			queue_redraw()
			return true
	return false

func _to_count() -> void:
	phase = "count"
	angle = 0.0
	hint = "Wheel or Q/E: turn the stage · 1–5: name the grain under the crosshair (6: a hole)"
	var verdict := "Ground right: grey-white" if absf(thickness - RIGHT_UM) <= 8.0 else ("Still thick: colours too bright" if thickness > RIGHT_UM else "Ground thin: grains plucking out")
	note(verdict, absf(thickness - RIGHT_UM) <= 8.0)
	MHAudio.sfx("ui_confirm", -6.0)

func _name(said: String) -> void:
	var grain: int = targets[named.size()]
	var g: Dictionary = grains[grain]
	var truly := "hole" if _plucked(g) else str(g.mineral)
	named.append({"grain": grain, "said": said, "truly": truly})
	MHAudio.sfx("ui_click")
	if said == truly: note("Right: %s" % NAMES[truly].to_lower(), true)
	else: note("Not %s: that was %s" % [NAMES[said].to_lower(), NAMES[truly].to_lower()], false)
	if named.size() >= targets.size(): _score()
	queue_redraw()

func step(delta: float) -> void:
	if not running: return
	var moved := _moved
	_moved = 0.0
	if phase == "grind":
		var grind := moved / 900.0
		if Input.is_key_pressed(KEY_SPACE): grind += delta * (1.6 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
		# The lap takes off a lot at first, less as it thins (you ease off near the end).
		thickness = maxf(6.0, thickness - grind * clampf(thickness * .16, 2.5, 18.0))
	else:
		if Input.is_key_pressed(KEY_E): angle = fposmod(angle + delta * 50.0, 180.0)
		if Input.is_key_pressed(KEY_Q): angle = fposmod(angle - delta * 50.0, 180.0)
	queue_redraw()

func _score() -> void:
	var right := 0
	var said: Array = []
	var modes := {}
	for n in named:
		said.append(str(n.said))
		if str(n.said) == str(n.truly): right += 1
		if str(n.said) != "hole": modes[str(n.said)] = int(modes.get(str(n.said), 0)) + 1
	var prep := clampf(1.0 - maxf(0.0, absf(thickness - RIGHT_UM) - 6.0) / 40.0, .5, 1.0)
	var q := float(right) / maxf(1.0, named.size()) * prep
	end_try(q, {"right": right, "of": named.size(), "said": said, "modes": modes, "thickness": thickness, "origin": str(truth.get("origin", ""))})

func summary(result: Dictionary) -> String:
	if result.is_empty(): return ""
	var modes: Dictionary = result.get("modes", {})
	var total: int = modes.values().reduce(func(s, v): return s + int(v), 0)
	var keys: Array = modes.keys()
	keys.sort_custom(func(a, b): return int(modes[a]) > int(modes[b]))
	var bits: Array = keys.map(func(k): return "%s %d%%" % [NAMES[k].to_lower(), roundi(100.0 * int(modes[k]) / maxf(1.0, total))])
	var slide := "slide %d µm" % roundi(float(result.get("thickness", RIGHT_UM)))
	return "%d of %d called right (%s). Your count: %s. %s" % [int(result.right), int(result.of), slide, ", ".join(bits) if not bits.is_empty() else "nothing", (str(result.origin).capitalize() + ".") if float(result.q) >= .6 else "Probably " + str(result.origin) + "."]

## A grain's colour at stage angle `deg` under crossed polars, at this
## slide's thickness: how each mineral behaves.
func _colour(g: Dictionary, deg: float) -> Color:
	if g.has("pluck") and _plucked(g): return Color(.78, .8, .76)   # a hole: the light straight through
	var bright := absf(sin(deg_to_rad(2.0 * (deg - float(g.ext)))))
	var c := Color.GRAY
	match str(g.mineral):
		"olivine": c = Color.from_hsv(fposmod(float(g.hue) + deg / 90.0, 1.0), .75, .25 + .75 * bright)
		"pyroxene": c = Color.from_hsv(.08 + .2 * float(g.hue), .35, .12 + .5 * bright)
		"glass": return Color(.03, .03, .04)
		"clay": c = Color(.36, .29, .22)
		"plagioclase": c = Color(.1, .1, .1).lerp(Color(.85, .87, .9), bright)
	# Thickness: thick sections show higher-order colours (plagioclase and
	# pyroxene blaze like olivine); thin ones go dim.
	var k := thickness / RIGHT_UM
	if str(g.mineral) in ["plagioclase", "pyroxene"] and k > 1.15:
		c = c.lerp(Color.from_hsv(fposmod(k * .37 + float(g.hue) * .25, 1.0), .7, .25 + .75 * bright), smoothstep(1.15, 2.6, k))
	if str(g.mineral) == "olivine" and k > 1.4:
		c = c.lerp(Color(.95, .95, .92), smoothstep(1.4, 3.0, k) * .6)   # very high orders wash out
	if k < .85: c = c.lerp(Color(.08, .08, .09), smoothstep(.85, .35, k) * .8)
	return c

func _paint() -> void:
	draw_circle(CENTRE, FIELD + 6.0, Color("#1d2a30"))
	draw_circle(CENTRE, FIELD, Color(.02, .02, .03))
	for i in grains.size():
		var g: Dictionary = grains[i]
		var c := _colour(g, angle)
		var poly: PackedVector2Array = g.poly
		draw_colored_polygon(poly, c)
		var mineral := str(g.mineral)
		if not _plucked(g):
			if mineral == "plagioclase":
				# Twin stripes: the other set is bright when this one's dark.
				var other := absf(cos(deg_to_rad(2.0 * (angle - float(g.ext)))))
				var stripe := Color(.1, .1, .1).lerp(Color(.85, .87, .9), other)
				var k := thickness / RIGHT_UM
				if k > 1.15: stripe = stripe.lerp(Color.from_hsv(fposmod(k * .37 + .5, 1.0), .7, .3 + .7 * other), smoothstep(1.15, 2.6, k))
				var dir := Vector2.from_angle(float(g.turn))
				var across := dir.orthogonal()
				for j in range(-3, 4, 2):
					var mid: Vector2 = g.at + across * j * float(g.r) * .2
					draw_line(mid - dir * float(g.r) * .7, mid + dir * float(g.r) * .7, stripe, float(g.r) * .18)
			elif mineral == "clay":
				var speck := RandomNumberGenerator.new()
				speck.seed = i * 31
				for j in 26: draw_circle(g.at + Vector2(speck.randf_range(-1, 1), speck.randf_range(-1, 1)) * float(g.r) * .6, 1.6, Color(.55, .45, .33, .8))
		draw_polyline(poly + PackedVector2Array([poly[0]]), Color(0, 0, 0, .6), 1.5)
	# The count's crosshair on the grain at this stop.
	if running and phase == "count" and named.size() < targets.size():
		var g: Dictionary = grains[targets[named.size()]]
		var at: Vector2 = g.at
		draw_line(at - Vector2(float(g.r) + 22.0, 0), at - Vector2(6, 0), CYAN, 2.0)
		draw_line(at + Vector2(6, 0), at + Vector2(float(g.r) + 22.0, 0), CYAN, 2.0)
		draw_line(at - Vector2(0, float(g.r) + 22.0), at - Vector2(0, 6), CYAN, 2.0)
		draw_line(at + Vector2(0, 6), at + Vector2(0, float(g.r) + 22.0), CYAN, 2.0)
	draw_arc(CENTRE, FIELD, 0.0, TAU, 80, Color("#40545b"), 6.0)
	var x := 600.0
	if phase == "grind" and running:
		text("GRINDING THE SLIDE", Vector2(x, 110), 18, TEXT)
		_wrapped("Under crossed polars. Plagioclase (the striped grains) should come down to a soft grey-white:", Vector2(x, 145), 15, MUTED, 370.0)
		var ref := {"mineral": "plagioclase", "ext": 0.0, "hue": .3, "turn": .6, "r": 16.0}
		text("too thick", Vector2(x, 250), 14, MUTED)
		text("right", Vector2(x + 130, 250), 14, GOOD)
		text("too thin", Vector2(x + 240, 250), 14, MUTED)
		var keep := thickness
		for j in 3:
			thickness = [90.0, RIGHT_UM, 14.0][j]
			_swatch_with(ref, Vector2(x + 30 + j * 115, 290), 45.0)
		thickness = keep
		_wrapped("Thick: bright pinks and greens everywhere. Thin: everything dims and grains pull out, leaving pale holes.", Vector2(x, 345), 15, MUTED, 370.0)
		text("Hold Space to grind · Enter when it looks right", Vector2(x, 450), 16, CYAN)
		return
	text("STAGE  %3d°" % roundi(angle), Vector2(x, 110), 18, TEXT)
	text("Stop %d of %d" % [mini(named.size() + 1, targets.size()), targets.size()], Vector2(x + 200, 110), 18, MUTED)
	text("Which one acts like the grain under the crosshair as you turn?", Vector2(x, 150), 15, MUTED)
	var tips := ["colours shift as you turn", "grey-white stripes swap", "dull, dark at some angles", "black at every angle", "dull haze, never changes"]
	for k in MINERALS.size():
		text("%d  %s" % [k + 1, NAMES[MINERALS[k]]], Vector2(x, 185 + k * 50), 19, TEXT)
		text(tips[k], Vector2(x + 28, 205 + k * 50), 14, MUTED)
		_swatch(MINERALS[k], Vector2(x + 330, 190 + k * 50), k)
	text("6  Hole (plucked out)", Vector2(x, 185 + 5 * 50), 17, MUTED)
	# The tally so far.
	var tally := {}
	for n in named: tally[str(n.said)] = int(tally.get(str(n.said), 0)) + 1
	var line := "  ".join(tally.keys().map(func(k): return "%s %d" % [NAMES[k].split(" ")[0], int(tally[k])]))
	text("Count: " + (line if not line.is_empty() else "none yet"), Vector2(x, 500), 15, TEXT)

## A live sample of each mineral beside its name (29 Nov playtest: the words
## alone didn't help): it changes with the stage just as that mineral does,
## so naming a grain is finding the swatch that behaves the same.
func _swatch(mineral: String, at: Vector2, k: int) -> void:
	_swatch_with({"mineral": mineral, "ext": 20.0 + k * 17.0, "hue": .15 + k * .17, "turn": .6, "r": 16.0}, at, angle)

func _swatch_with(g: Dictionary, at: Vector2, deg: float) -> void:
	var mineral := str(g.mineral)
	var poly := PackedVector2Array()
	for i in 6: poly.append(at + Vector2.from_angle(TAU * i / 6.0 + .3) * 17.0 * (1.0 if i % 2 == 0 else .82))
	draw_colored_polygon(poly, _colour(g, deg))
	if mineral == "plagioclase":
		var other := absf(cos(deg_to_rad(2.0 * (deg - float(g.ext)))))
		var stripe := Color(.1, .1, .1).lerp(Color(.85, .87, .9), other)
		var kk := thickness / RIGHT_UM
		if kk > 1.15: stripe = stripe.lerp(Color.from_hsv(fposmod(kk * .37 + .5, 1.0), .7, .3 + .7 * other), smoothstep(1.15, 2.6, kk))
		if kk < .85: stripe = stripe.lerp(Color(.08, .08, .09), smoothstep(.85, .35, kk) * .8)
		var dir := Vector2.from_angle(.6)
		for j in range(-3, 4, 2):
			var mid: Vector2 = at + dir.orthogonal() * j * 3.2
			draw_line(mid - dir * 11.0, mid + dir * 11.0, stripe, 2.8)
	elif mineral == "clay":
		var speck := RandomNumberGenerator.new()
		speck.seed = 77
		for j in 10: draw_circle(at + Vector2(speck.randf_range(-1, 1), speck.randf_range(-1, 1)) * 9.0, 1.2, Color(.55, .45, .33, .8))
	draw_polyline(poly + PackedVector2Array([poly[0]]), Color(0, 0, 0, .6), 1.2)
