extends "res://scripts/lab_instrument.gd"

## The thin-section microscope (docs/archive/design-notes/lab-minigames.md §2; reworked twice after
## the 29 Nov playtest to follow what petrographers really do). Two parts:
## - Grind: the rock slice, glued to a glass slide, is ground down on a
##   spinning lap (hold Space, or circle the mouse). You see it from the side,
##   thinning, with the slurry flying; beside it, a peek down the microscope
##   under crossed polars. A thin section is right at 0.03 mm, and geologists
##   judge that by colour, not a gauge: plagioclase comes down from bright
##   pinks and greens (too thick) to a soft grey-white (right). Too thin and
##   everything dims and grains pluck out. Enter when it looks right.
## - Identify: the stage steps from grain to grain. Switch the light (L)
##   between plain light and crossed polars, turn the stage (wheel or Q/E),
##   and name each grain from its clues, as petrographers do (1–5, 6 for a
##   hole). No swatches to copy: a clue card, and the grains themselves.
##   Plain light: colour, relief (how strongly its edge stands out), cracks
##   and cleavage. Crossed polars: interference colours and how they change.
## The calls add up to the rock's make-up in percentages.

const MINERALS := ["olivine", "plagioclase", "pyroxene", "glass", "clay"]
const NAMES := {"olivine": "Olivine", "plagioclase": "Plagioclase", "pyroxene": "Pyroxene", "glass": "Volcanic glass", "clay": "Clay", "hole": "Hole (plucked out)"}
## The clue card: [plain light, crossed polars].
const CLUES := {
	"olivine": ["clear, bold edge, rough cracks", "bright colours that shift as you turn"],
	"plagioclase": ["clear, faint edge, no cracks", "grey-white stripes that swap"],
	"pyroxene": ["pale green, two sets of lines", "dull colours, dark at some angles"],
	"glass": ["smooth brown, no texture", "black at every angle"],
	"clay": ["dusty brown, fine specks", "dull haze that never changes"]}
const CENTRE := Vector2(300, 330)
const FIELD := 215.0
const RIGHT_UM := 30.0        # a thin section's thickness, µm
const STOPS := 8              # grains named a try
const SLIDE_AT := Vector2(300, 400)   # the slice on the lap, side view

var phase := "grind"          # "grind", then "count"
var thickness := 120.0        # µm
var angle := 45.0             # the stage, degrees
var crossed := true           # crossed polars (true) or plain light
var grains: Array = []        # {poly, at, r, mineral, ext, hue, turn, pluck, cracks}
var targets: Array = []       # the stops: indexes into grains, in reading order
var named: Array = []         # [{grain, said, truly}]
var lap := 0.0                # the grinding lap's turn
var slurry: Array = []        # {p, v, life}
var _moved := 0.0
var _grinding := 0.0
var _turned_left := 0.0       # the stage knob shows lit a moment after a wheel turn

func _init() -> void:
	kind = "micro"
	title = "Microscope · thin section"
	goal = "What the rock is made of, and so where it came from (a lava flow, ash, or something laid down in water). Geologists grind a slice of rock until light passes through it, then name its minerals under a polarising microscope from their clues."
	how = ["Grind: hold Space (or circle the mouse) to grind the slice on the spinning lap. Watch the peek down the microscope beside it.",
		"Too thick, the grains blaze bright pinks and greens. Right (0.03 mm), the striped grains go a soft grey-white. Too thin, everything dims and grains pull out. Enter when it looks right.",
		"Identify: the crosshair stops on a grain. L (or right-click) switches plain light and crossed polars; the wheel (or Q/E) turns the stage.",
		"Check the clues on the card against the grain, in both lights, and name it with 1–5 (6 if it's plucked out, leaving a hole).",
		"Eight grains give the rock's make-up in percentages."]
	good = "A slide ground to grey-white and most grains named right: the rock's make-up, and where it came from."
	headline = "What the rock is made of, and where it came from."
	steps = ["Grind the slice until the striped grains turn grey-white.", "Look at each grain in plain light, then crossed polars.", "Match its clues on the card and press its number."]
	hint = "Hold Space (or circle the mouse) to grind · Enter when the striped grains look grey-white"

func _begin() -> void:
	phase = "grind"
	thickness = rng.randf_range(95.0, 130.0)
	angle = 45.0
	crossed = true
	named = []
	grains = []
	slurry = []
	hint = "Hold Space (or circle the mouse) to grind · Enter when the striped grains look grey-white"
	var mix: Dictionary = truth.get("minerals", {"plagioclase": .5, "pyroxene": .5})
	var spots: Array = []
	var tries_left := 500
	while spots.size() < 14 and tries_left > 0:
		tries_left -= 1
		var p := CENTRE + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (FIELD - 42.0)
		if spots.any(func(s): return (s as Vector2).distance_to(p) < 64.0): continue
		spots.append(p)
	for p in spots:
		var r := rng.randf_range(26.0, 34.0)
		var poly := PackedVector2Array()
		var sides := rng.randi_range(5, 8)
		var turn := rng.randf() * TAU
		for k in sides: poly.append(p + Vector2.from_angle(turn + TAU * k / sides) * r * rng.randf_range(.75, 1.15))
		var cracks: Array = []
		for k in 4: cracks.append([Vector2.from_angle(rng.randf() * TAU) * r * .6, Vector2.from_angle(rng.randf() * TAU) * r * .6])
		grains.append({"poly": poly, "at": p, "r": r, "mineral": _pick(mix), "ext": rng.randf_range(0.0, 90.0), "hue": rng.randf(), "turn": turn, "pluck": rng.randf(), "cracks": cracks})
	# The stage steps across the slide in rows.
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
	return g.has("pluck") and float(g.pluck) < clampf((22.0 - thickness) / 14.0, 0.0, .8)

func handle(event: InputEvent) -> bool:
	if not running: return false
	if event is InputEventMouseMotion:
		_moved += (event as InputEventMouseMotion).relative.length()
		return true
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if phase == "grind" and key in [KEY_ENTER, KEY_KP_ENTER]:
			push_button("lever")
			_to_count()
			return true
		if phase == "count" and key == KEY_L:
			crossed = not crossed
			MHAudio.sfx("ui_click")
			queue_redraw()
			return true
		if phase == "count" and key >= KEY_1 and key <= KEY_6:
			_name(MINERALS[key - KEY_1] if key < KEY_6 else "hole")
			return true
	if phase == "count" and event is InputEventMouseButton and event.pressed:
		var b := (event as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_WHEEL_UP or b == MOUSE_BUTTON_WHEEL_DOWN:
			angle = fposmod(angle + (6.0 if b == MOUSE_BUTTON_WHEEL_UP else -6.0), 180.0)
			_turned_left = .3
			MHAudio.sfx("rotate", -12.0, .08)   # the stage's detent
			queue_redraw()
			return true
		if b == MOUSE_BUTTON_RIGHT:
			crossed = not crossed
			MHAudio.sfx("ui_click")
			queue_redraw()
			return true
	return false

func _to_count() -> void:
	phase = "count"
	angle = 0.0
	crossed = false   # start in plain light, as a petrographer does
	hint = "L (or right-click): plain light / crossed polars · wheel or Q/E: turn the stage · 1–5: name the grain (6: a hole)"
	var good_slide := absf(thickness - RIGHT_UM) <= 8.0
	note("Ground right: grey-white" if good_slide else ("Still thick: colours too bright" if thickness > RIGHT_UM else "Ground thin: grains plucking out"), good_slide)
	MHAudio.sfx("ui_confirm", -6.0)

func _name(said: String) -> void:
	var grain: int = targets[named.size()]
	var g: Dictionary = grains[grain]
	var truly := "hole" if _plucked(g) else str(g.mineral)
	named.append({"grain": grain, "said": said, "truly": truly})
	push_button(said)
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
		_grinding = lerpf(_grinding, clampf(grind / maxf(delta, .001), 0.0, 1.6), clampf(delta * 8.0, 0.0, 1.0))
		# The lap takes off a lot at first, less as it thins (you ease off near the end).
		thickness = maxf(6.0, thickness - grind * clampf(thickness * .16, 2.5, 18.0))
		lap += delta * (1.5 + 9.0 * _grinding)
		if _grinding > .1:
			for i in int(ceil(_grinding * 3.0)):
				slurry.append({"p": SLIDE_AT + Vector2(randf_range(-90, 90), -38), "v": Vector2(randf_range(-170, 170), randf_range(-170, -60)), "life": randf_range(.25, .6)})
		for s in slurry:
			s.v += Vector2(0, 600.0) * delta
			s.p += s.v * delta
			s.life -= delta
		slurry = slurry.filter(func(s): return float(s.life) > 0.0)
	else:
		_turned_left = maxf(0.0, _turned_left - delta)
		if Input.is_key_pressed(KEY_E): angle = fposmod(angle + delta * 50.0, 180.0)
		if Input.is_key_pressed(KEY_Q): angle = fposmod(angle - delta * 50.0, 180.0)
	queue_redraw()

## The lap's hum and grinding hiss while you grind.
func tone() -> Dictionary:
	if not running or phase != "grind": return {"hz": 90.0, "amp": 0.0, "noise": 0.0}
	return {"hz": 90.0 + 60.0 * _grinding, "amp": .02 + .05 * _grinding, "noise": .03 + .12 * _grinding}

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
	return "%d of %d named right (slide %d µm). Your count: %s. %s" % [int(result.right), int(result.of), roundi(float(result.get("thickness", RIGHT_UM))), ", ".join(bits) if not bits.is_empty() else "nothing", (str(result.origin).capitalize() + ".") if float(result.q) >= .6 else "Probably " + str(result.origin) + "."]

# ---------- how it looks ----------

## A grain under crossed polars at stage angle `deg`, at this thickness.
func _colour(g: Dictionary, deg: float) -> Color:
	if _plucked(g): return Color(.78, .8, .76)   # a hole: the light straight through
	var bright := absf(sin(deg_to_rad(2.0 * (deg - float(g.ext)))))
	var c := Color.GRAY
	match str(g.mineral):
		"olivine": c = Color.from_hsv(fposmod(float(g.hue) + deg / 90.0, 1.0), .75, .25 + .75 * bright)
		"pyroxene": c = Color.from_hsv(.08 + .2 * float(g.hue), .35, .12 + .5 * bright)
		"glass": return Color(.03, .03, .04)
		"clay": c = Color(.36, .29, .22)
		"plagioclase": c = Color(.1, .1, .1).lerp(Color(.85, .87, .9), bright)
	var k := thickness / RIGHT_UM
	if str(g.mineral) in ["plagioclase", "pyroxene"] and k > 1.15:
		c = c.lerp(Color.from_hsv(fposmod(k * .37 + float(g.hue) * .25, 1.0), .7, .25 + .75 * bright), smoothstep(1.15, 2.6, k))
	if str(g.mineral) == "olivine" and k > 1.4:
		c = c.lerp(Color(.95, .95, .92), smoothstep(1.4, 3.0, k) * .6)
	if k < .85: c = c.lerp(Color(.08, .08, .09), smoothstep(.85, .35, k) * .8)
	return c

## A grain in plain light: its own colour; no change as the stage turns.
func _plain(g: Dictionary) -> Color:
	if _plucked(g): return Color(.97, .97, .94)
	match str(g.mineral):
		"olivine", "plagioclase": return Color(.93, .94, .92)
		"pyroxene": return Color(.78, .86, .72)
		"glass": return Color(.55, .38, .22)
		"clay": return Color(.6, .48, .34)
	return Color.WHITE

## Plagioclase's twin stripes under crossed polars, at a scale.
func _stripes(g: Dictionary, at: Vector2, deg: float, scale: float, width: float) -> void:
	var other := absf(cos(deg_to_rad(2.0 * (deg - float(g.ext)))))
	var stripe := Color(.1, .1, .1).lerp(Color(.85, .87, .9), other)
	var k := thickness / RIGHT_UM
	if k > 1.15: stripe = stripe.lerp(Color.from_hsv(fposmod(k * .37 + .5, 1.0), .7, .3 + .7 * other), smoothstep(1.15, 2.6, k))
	if k < .85: stripe = stripe.lerp(Color(.08, .08, .09), smoothstep(.85, .35, k) * .8)
	var dir := Vector2.from_angle(float(g.turn))
	for j in range(-3, 4, 2):
		var mid: Vector2 = at + dir.orthogonal() * j * float(g.r) * .2 * scale
		draw_line(mid - dir * float(g.r) * .7 * scale, mid + dir * float(g.r) * .7 * scale, stripe, width)

## One grain, in whichever light: its fill, and the clues drawn on it.
func _grain(g: Dictionary, seed_i: int) -> void:
	var poly: PackedVector2Array = g.poly
	var mineral := str(g.mineral)
	var gone := _plucked(g)
	draw_colored_polygon(poly, _colour(g, angle) if crossed else _plain(g))
	if not gone:
		var at: Vector2 = g.at
		var r := float(g.r)
		if crossed and mineral == "plagioclase": _stripes(g, at, angle, 1.0, r * .18)
		if not crossed and mineral == "olivine":   # rough, uneven fractures
			for c in g.cracks: draw_line(at + (c[0] as Vector2), at + (c[1] as Vector2), Color(.25, .25, .25, .8), 1.4)
		if not crossed and mineral == "pyroxene":   # two cleavages at right angles
			var dir := Vector2.from_angle(float(g.turn))
			for j in range(-2, 3):
				draw_line(at + dir.orthogonal() * j * r * .22 - dir * r * .55, at + dir.orthogonal() * j * r * .22 + dir * r * .55, Color(.35, .45, .3, .7), 1.0)
				draw_line(at + dir * j * r * .22 - dir.orthogonal() * r * .55, at + dir * j * r * .22 + dir.orthogonal() * r * .55, Color(.35, .45, .3, .7), 1.0)
		if mineral == "clay":
			var speck := RandomNumberGenerator.new()
			speck.seed = seed_i * 31
			for j in 30: draw_circle(at + Vector2(speck.randf_range(-1, 1), speck.randf_range(-1, 1)) * r * .6, 1.5, Color(.42, .33, .24, .85) if not crossed else Color(.55, .45, .33, .8))
	# Relief: how boldly the edge stands out in plain light.
	var edge := 1.5
	if not crossed and not gone: edge = float({"olivine": 4.0, "pyroxene": 3.0, "plagioclase": 1.0, "glass": 1.5, "clay": 1.5}.get(mineral, 1.5))
	draw_polyline(poly + PackedVector2Array([poly[0]]), Color(0, 0, 0, .7 if crossed else .55), edge)

func _paint() -> void:
	if phase == "grind" and running:
		_paint_grind()
		return
	draw_circle(CENTRE, FIELD + 6.0, Color("#1d2a30"))
	draw_circle(CENTRE, FIELD, Color(.02, .02, .03) if crossed else Color(.96, .95, .9))
	for i in grains.size(): _grain(grains[i], i)
	if running and named.size() < targets.size():
		var g: Dictionary = grains[targets[named.size()]]
		var at: Vector2 = g.at
		var ink := CYAN if crossed else Color("#1b6b78")
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_line(at + d * 6.0, at + d * (float(g.r) + 22.0), ink, 2.0)
	draw_arc(CENTRE, FIELD, 0.0, TAU, 80, Color("#40545b"), 6.0)
	var x := 560.0
	text("%s · STAGE %3d°" % ["CROSSED POLARS" if crossed else "PLAIN LIGHT", roundi(angle)], Vector2(x, 105), 17, TEXT)
	text("Grain %d of %d" % [mini(named.size() + 1, targets.size()), targets.size()], Vector2(x, 130), 15, MUTED)
	text("PLAIN LIGHT", Vector2(x + 150, 165), 12, AMBER if not crossed else MUTED)
	text("CROSSED", Vector2(x + 300, 165), 12, AMBER if crossed else MUTED)
	for k in MINERALS.size():
		var y := 192.0 + k * 52.0
		var m: String = MINERALS[k]
		_id_button(str(k + 1), m, NAMES[m], Vector2(x, y))
		_wrapped(str(CLUES[m][0]), Vector2(x + 150, y), 13, TEXT if not crossed else MUTED, 140.0)
		_wrapped(str(CLUES[m][1]), Vector2(x + 300, y), 13, TEXT if crossed else MUTED, 135.0)
	_id_button("6", "hole", "Hole", Vector2(x, 192.0 + 5 * 52.0))
	text("plucked out: a bright gap", Vector2(x + 150, 192.0 + 5 * 52.0), 13, MUTED)
	# The microscope's own controls: the light switch and the stage knob.
	rocker(Vector2(24, 104), crossed, "plain", "crossed", "L · right-click")
	knob(Vector2(40, 470), angle / 180.0, "stage", "wheel · Q/E", Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_E) or _turned_left > 0.0)
	var tally := {}
	for n in named: tally[str(n.said)] = int(tally.get(str(n.said), 0)) + 1
	var line := "  ".join(tally.keys().map(func(k): return "%s %d" % [NAMES[k].split(" ")[0], int(tally[k])]))
	text("Count: " + (line if not line.is_empty() else "none yet"), Vector2(x, 500), 15, TEXT)

## A naming button on the card: its key, the name; pushed in when pressed.
func _id_button(key: String, id: String, words: String, at: Vector2) -> void:
	var down := _pushed == id and _pushed_left > 0.0
	var p := at + Vector2(-6, -19 + (2 if down else 0))
	draw_rect(Rect2(p, Vector2(144, 28)), Color("#36454c"))
	if down: draw_rect(Rect2(p, Vector2(144, 28)), GOOD, false, 2.0)
	keycap(key, p + Vector2(4, 4), down)
	text(words, p + Vector2(32, 19), 15, TEXT)

## The grind: the slide on the spinning lap from the side, thinning, with
## slurry flying; a peek down the microscope beside it.
func _paint_grind() -> void:
	text("GRINDING THE SLIDE", Vector2(60, 105), 18, TEXT)
	# The lap: a spinning iron plate seen at a slant, its grit streaks turning.
	var lap_c := SLIDE_AT + Vector2(0, 40)
	draw_rect(Rect2(lap_c.x - 200, lap_c.y, 400, 26), Color("#2c3438"))   # the plate's rim
	draw_set_transform(lap_c, 0.0, Vector2(1.0, .28))
	draw_circle(Vector2.ZERO, 200.0, Color("#4a5459"))
	for k in 14:
		var a := lap + TAU * k / 14.0
		draw_arc(Vector2.ZERO, 60.0 + 10.0 * (k % 12), a, a + .8, 8, Color("#6d787d"), 3.0)
	draw_arc(Vector2.ZERO, 200.0, 0.0, TAU, 64, Color("#2c3438"), 5.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# The slide, held face-down on the lap: the rock slice (its height is its
	# thickness, about 0.45 px a µm), the glue, the glass, your fingertips.
	var slice_h := thickness * .45
	var slice := Rect2(SLIDE_AT.x - 95, SLIDE_AT.y + 30 - slice_h, 190, slice_h)
	draw_rect(slice, Color("#6a5a4c"))
	for k in 12: draw_line(Vector2(slice.position.x + k * 16, slice.position.y), Vector2(slice.position.x + 5 + k * 16, slice.end.y), Color(.35, .28, .22, .6), 1.0)
	draw_rect(Rect2(slice.position.x, slice.position.y - 3, 190, 3), Color("#d8c88a"))   # the glue
	var glass := Rect2(SLIDE_AT.x - 120, slice.position.y - 29, 240, 26)
	draw_rect(glass, Color(.75, .88, .92, .55))
	draw_rect(glass, Color(.9, .97, 1.0, .9), false, 1.5)
	draw_rect(Rect2(glass.position.x + 20, glass.position.y - 22, 46, 24), Color("#c9a58c"))
	draw_rect(Rect2(glass.end.x - 66, glass.position.y - 22, 46, 24), Color("#c9a58c"))
	for s in slurry: draw_circle(s.p, 2.0, Color(.5, .42, .34, clampf(float(s.life) * 2.0, 0.0, 1.0)))
	text("Rock slice", Vector2(slice.end.x + 10, slice.position.y + slice_h * .5 + 5), 14, MUTED)
	text("Glass slide", Vector2(glass.end.x + 8, glass.position.y + 18), 14, MUTED)
	text("Spinning lap", Vector2(lap_c.x + 140, lap_c.y + 60), 14, MUTED)
	text("Hold Space or circle the mouse to grind" if _grinding < .1 else "Grinding…", Vector2(60, 140), 16, CYAN if _grinding < .1 else GOOD)
	motor(Vector2(84, 196), _grinding > .1, "grind (hold) · or circle the mouse", "Space")
	if running: lever(Vector2(560, 420), "Enter", "slide's done")
	# A peek down the microscope, crossed polars: judge the thickness by colour.
	var peek := Vector2(800, 230)
	var r := 105.0
	draw_circle(peek, r + 5.0, Color("#1d2a30"))
	draw_circle(peek, r, Color(.02, .02, .03))
	for i in grains.size():
		var g: Dictionary = grains[i]
		var off: Vector2 = ((g.at as Vector2) - CENTRE) * .45
		if off.length() > r - 18.0: continue
		var small := (g.poly as PackedVector2Array).duplicate()
		for p in small.size(): small[p] = peek + (small[p] - (g.at as Vector2)) * .45 + off
		draw_colored_polygon(small, _colour(g, 45.0))
		if str(g.mineral) == "plagioclase" and not _plucked(g): _stripes(g, peek + off, 45.0, .45, 2.5)
	draw_arc(peek, r, 0.0, TAU, 64, Color("#40545b"), 5.0)
	text("DOWN THE MICROSCOPE", Vector2(peek.x - r, peek.y - r - 14), 13, MUTED)
	_wrapped("The striped grains are plagioclase. Grind until they're a soft grey-white:", Vector2(peek.x - r - 20, peek.y + r + 30), 14, MUTED, 260.0)
	text("too thick: bright pinks, greens", Vector2(peek.x - r - 20, peek.y + r + 92), 13, MUTED)
	text("right: grey-white", Vector2(peek.x - r - 20, peek.y + r + 112), 13, GOOD)
	text("too thin: dim, grains pull out", Vector2(peek.x - r - 20, peek.y + r + 132), 13, MUTED)
	text("Enter when it looks right", Vector2(peek.x - r - 20, peek.y + r + 162), 16, CYAN)

## The briefing's three pictures: grind, two lights, name.
func _brief_picture(i: int, r: Rect2) -> void:
	var o := r.position
	match i:
		0:
			draw_set_transform(o + Vector2(80, 112), 0.0, Vector2(1.0, .32))
			draw_circle(Vector2.ZERO, 76.0, Color("#4a5459"))
			draw_arc(Vector2.ZERO, 50.0, 0.3, 2.2, 12, Color(1, 1, 1, .25), 3.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_rect(Rect2(o + Vector2(44, 94), Vector2(72, 14)), Color("#6a5a4c"))
			draw_rect(Rect2(o + Vector2(34, 82), Vector2(92, 12)), Color(.75, .88, .92, .6))
			var shades := [Color.from_hsv(.9, .6, .9), Color(.82, .84, .87), Color(.1, .1, .11)]
			for k in 3:
				var c := o + Vector2(186, 26 + k * 46)
				draw_circle(c, 15.0, shades[k])
				if k == 0:
					for s in 3: draw_line(c + Vector2(-10, -6 + s * 6), c + Vector2(10, -6 + s * 6), Color.from_hsv(.45 + s * .2, .6, .9), 2.0)
				if k == 1: draw_arc(c, 19.0, 0.0, TAU, 24, GOOD, 2.5)
			for k in 3: text(["thick", "right", "thin"][k], o + Vector2(208, 31 + k * 46), 13, GOOD if k == 1 else MUTED)
			keycap("Space", o + Vector2(0, 156), true)
			text("grind", o + Vector2(56, 171), 14, TEXT)
		1:
			var a := o + Vector2(62, 76)
			var b := o + Vector2(196, 76)
			var shape := [Vector2(-22, -14), Vector2(10, -24), Vector2(26, 6), Vector2(4, 24), Vector2(-20, 14)]
			draw_circle(a, 54.0, Color(.96, .95, .9))
			var g := PackedVector2Array()
			for p in shape: g.append(a + p)
			draw_colored_polygon(g, Color(.78, .86, .72))
			for k in range(-2, 3): draw_line(a + Vector2(-16, k * 7), a + Vector2(18, k * 7), Color(.35, .45, .3, .7), 1.0)
			g.append(g[0])
			draw_polyline(g, Color(0, 0, 0, .6), 3.0)
			draw_circle(b, 54.0, Color(.02, .02, .03))
			var h := PackedVector2Array()
			for p in shape: h.append(b + p)
			draw_colored_polygon(h, Color.from_hsv(.15, .35, .55))
			centred("plain", a + Vector2(0, 76), 13, TEXT)
			centred("crossed", b + Vector2(0, 76), 13, TEXT)
			keycap("L · right-click", o + Vector2(0, 166))
		2:
			var c := o + Vector2(48, 58)
			var shape := [Vector2(-24, -16), Vector2(8, -28), Vector2(28, 4), Vector2(6, 26), Vector2(-22, 16)]
			var g := PackedVector2Array()
			for p in shape: g.append(c + p)
			draw_colored_polygon(g, Color(.93, .94, .92))
			for k in 3: draw_line(c + Vector2(-14 + k * 8, -12), c + Vector2(-4 + k * 9, 14), Color(.25, .25, .25, .8), 1.2)
			g.append(g[0])
			draw_polyline(g, Color(0, 0, 0, .7), 4.0)
			draw_line(c + Vector2(-40, 0), c + Vector2(40, 0), Color("#1b6b78"), 1.5)
			draw_line(c + Vector2(0, -40), c + Vector2(0, 40), Color("#1b6b78"), 1.5)
			text("bold edge", o + Vector2(108, 40), 13, TEXT)
			text("rough cracks", o + Vector2(108, 60), 13, TEXT)
			text("→ which one?", o + Vector2(108, 84), 14, GOOD)
			for k in 5: keycap(str(k + 1), o + Vector2(k * 32.0, 124), k == 0)
			var w := keycap("wheel · Q/E", o + Vector2(0, 158))
			text("turn the stage", o + Vector2(w + 8, 173), 14, TEXT)
