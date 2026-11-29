extends "res://scripts/lab_instrument.gd"

## The thin-section microscope (docs/lab-minigames.md §2): focus with W/S,
## turn the polariser with the mouse wheel (or Q/E), and name each ringed
## grain by how it behaves as the light turns:
## - olivine: bright colours that shift as you turn;
## - plagioclase: stripes that swap light and dark;
## - pyroxene: dull browns and greens, dark at some angles;
## - volcanic glass: black at every angle;
## - clay: a fine dull haze that doesn't change.
## Three grains a try; the rock's story comes from what's in it.

const MINERALS := ["olivine", "plagioclase", "pyroxene", "glass", "clay"]
const NAMES := {"olivine": "Olivine", "plagioclase": "Plagioclase", "pyroxene": "Pyroxene", "glass": "Volcanic glass", "clay": "Clay"}
const CENTRE := Vector2(330, 330)
const FIELD := 225.0

var angle := 0.0             # the polariser, degrees
var focus := .5
var focus_at := .5           # where it's sharp, this try
var grains: Array = []       # {poly: PackedVector2Array, at, mineral, ext (degrees), hue}
var targets: Array = []      # indexes into grains, to name in turn
var named: Array = []        # [{grain, said}]

func _init() -> void:
	kind = "micro"
	title = "Microscope · thin section"
	goal = "What the rock is made of, grain by grain, and so where it came from (a lava flow, ash, or something laid down in water)."
	how = ["Hold W or S to focus until the grains are sharp.",
		"Turn the polariser with the mouse wheel (or hold Q/E) and watch the ringed grain as the light turns.",
		"Name it with a number key: 1 olivine (bright colours that change as you turn), 2 plagioclase (stripes that swap light and dark), 3 pyroxene (dull browns and greens, dark at some angles), 4 volcanic glass (black at every angle), 5 clay (a dull haze that never changes).",
		"Easiest: turn the polariser and find the swatch on the right that behaves like the ringed grain.",
		"Three grains a try; the ring moves on after each."]
	good = "All three grains named right: the read then says plainly what the rock is."
	hint = "W/S: focus · mouse wheel (or Q/E): turn the polariser · 1–5: name the ringed grain"

func _begin() -> void:
	angle = 0.0
	focus = rng.randf_range(.1, .9)
	focus_at = rng.randf_range(.25, .75)
	named = []
	grains = []
	var mix: Dictionary = truth.get("minerals", {"plagioclase": .5, "pyroxene": .5})
	var spots: Array = []
	var tries_left := 400
	while spots.size() < 15 and tries_left > 0:
		tries_left -= 1
		var p := CENTRE + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (FIELD - 40.0)
		if spots.any(func(s): return (s as Vector2).distance_to(p) < 62.0): continue
		spots.append(p)
	for p in spots:
		var r := rng.randf_range(24.0, 34.0)
		var poly := PackedVector2Array()
		var sides := rng.randi_range(5, 8)
		var turn := rng.randf() * TAU
		for k in sides: poly.append(p + Vector2.from_angle(turn + TAU * k / sides) * r * rng.randf_range(.75, 1.15))
		grains.append({"poly": poly, "at": p, "r": r, "mineral": _pick(mix), "ext": rng.randf_range(0.0, 90.0), "hue": rng.randf(), "turn": turn})
	# Three to name: different minerals where the rock has them.
	targets = []
	var seen := {}
	for i in grains.size():
		if targets.size() >= 3: break
		if not seen.has(grains[i].mineral):
			seen[grains[i].mineral] = true
			targets.append(i)
	for i in grains.size():
		if targets.size() >= 3: break
		if not targets.has(i): targets.append(i)

func _pick(mix: Dictionary) -> String:
	var roll: float = rng.randf() * mix.values().reduce(func(s, v): return s + float(v), 0.0)
	for m in mix:
		roll -= float(mix[m])
		if roll <= 0.0: return str(m)
	return str(mix.keys()[0])

func handle(event: InputEvent) -> bool:
	if not running: return false
	if event is InputEventMouseButton and event.pressed:
		var b := (event as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_WHEEL_UP or b == MOUSE_BUTTON_WHEEL_DOWN:
			angle = fposmod(angle + (6.0 if b == MOUSE_BUTTON_WHEEL_UP else -6.0), 180.0)
			MHAudio.sfx("rotate", -12.0, .08)   # the polariser's detent
			queue_redraw()
			return true
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key >= KEY_1 and key <= KEY_5:
			var grain: int = targets[named.size()]
			named.append({"grain": grain, "said": MINERALS[key - KEY_1]})
			MHAudio.sfx("ui_click")
			var truly := str(grains[grain].mineral)
			if MINERALS[key - KEY_1] == truly: note("Right: %s" % truly, true)
			else: note("Not %s: that was %s" % [MINERALS[key - KEY_1], truly], false)
			if named.size() >= targets.size(): _score()
			queue_redraw()
			return true
	return false

func step(delta: float) -> void:
	if not running: return
	if Input.is_key_pressed(KEY_W): focus = clampf(focus + delta * .35, 0.0, 1.0)
	if Input.is_key_pressed(KEY_S): focus = clampf(focus - delta * .35, 0.0, 1.0)
	if Input.is_key_pressed(KEY_E): angle = fposmod(angle + delta * 50.0, 180.0)
	if Input.is_key_pressed(KEY_Q): angle = fposmod(angle - delta * 50.0, 180.0)
	queue_redraw()

func _score() -> void:
	var right := 0
	var said: Array = []
	for n in named:
		said.append(str(n.said))
		if str(n.said) == str(grains[int(n.grain)].mineral): right += 1
	end_try(float(right) / maxf(1.0, named.size()), {"right": right, "of": named.size(), "said": said, "origin": str(truth.get("origin", ""))})

func summary(result: Dictionary) -> String:
	if result.is_empty(): return ""
	return "%d of %d grains named right. %s" % [int(result.right), int(result.of), str(result.origin).capitalize() if float(result.q) >= .6 else "Probably " + str(result.origin) + "."]

## A grain's colour with the polariser at `deg`: how each mineral behaves.
func _colour(g: Dictionary, deg: float) -> Color:
	var bright := absf(sin(deg_to_rad(2.0 * (deg - float(g.ext)))))
	match str(g.mineral):
		"olivine": return Color.from_hsv(fposmod(float(g.hue) + deg / 90.0, 1.0), .75, .25 + .75 * bright)
		"pyroxene": return Color.from_hsv(.08 + .2 * float(g.hue), .35, .12 + .5 * bright)
		"glass": return Color(.03, .03, .04)
		"clay": return Color(.36, .29, .22)
		"plagioclase": return Color(.1, .1, .1).lerp(Color(.85, .87, .9), bright)
	return Color.GRAY

func _paint() -> void:
	var blur := clampf(absf(focus - focus_at) * 3.0, 0.0, 1.0)
	draw_circle(CENTRE, FIELD + 6.0, Color("#1d2a30"))
	draw_circle(CENTRE, FIELD, Color(.02, .02, .03))
	for i in grains.size():
		var g: Dictionary = grains[i]
		var c := _colour(g, angle).lerp(Color(.25, .25, .27), blur * .85)
		var poly: PackedVector2Array = g.poly
		if blur > .05:
			var grown := PackedVector2Array()
			for p in poly: grown.append(g.at + (p - (g.at as Vector2)) * (1.0 + blur * .25))
			var soft := c
			soft.a = .45
			draw_colored_polygon(grown, soft)
		draw_colored_polygon(poly, c)
		var mineral := str(g.mineral)
		if blur < .5:
			if mineral == "plagioclase":
				# Twin stripes: the other set is bright when this one's dark.
				var other := absf(cos(deg_to_rad(2.0 * (angle - float(g.ext)))))
				var stripe := Color(.1, .1, .1).lerp(Color(.85, .87, .9), other)
				var dir := Vector2.from_angle(float(g.turn))
				var across := dir.orthogonal()
				for k in range(-3, 4, 2):
					var mid: Vector2 = g.at + across * k * float(g.r) * .2
					draw_line(mid - dir * float(g.r) * .7, mid + dir * float(g.r) * .7, stripe, float(g.r) * .18)
			elif mineral == "clay":
				var speck := RandomNumberGenerator.new()
				speck.seed = i * 31
				for k in 26: draw_circle(g.at + Vector2(speck.randf_range(-1, 1), speck.randf_range(-1, 1)) * float(g.r) * .6, 1.6, Color(.55, .45, .33, .8))
		draw_polyline(poly + PackedVector2Array([poly[0]]), Color(0, 0, 0, .6), 1.5)
	# The grain to name now, ringed.
	if running and named.size() < targets.size():
		var g: Dictionary = grains[targets[named.size()]]
		draw_arc(g.at, float(g.r) + 14.0, 0.0, TAU, 40, CYAN, 3.0)
		centred(str(named.size() + 1), g.at + Vector2(0, -float(g.r) - 20.0), 18, CYAN)
	draw_arc(CENTRE, FIELD, 0.0, TAU, 80, Color("#40545b"), 6.0)
	# The side panel: the dials and the names.
	var x := 600.0
	text("POLARISER  %3d°" % roundi(angle), Vector2(x, 110), 18, TEXT)
	text("FOCUS  %s" % ("sharp" if blur < .15 else ("soft" if blur < .5 else "blurred")), Vector2(x, 140), 18, GOOD if blur < .15 else AMBER)
	text("Name the ringed grain: which one acts like it as you turn?", Vector2(x, 190), 15, MUTED)
	var tips := ["colours shift as you turn", "stripes swap light and dark", "dull, dark at some angles", "black at every angle", "dull haze, never changes"]
	for k in MINERALS.size():
		text("%d  %s" % [k + 1, NAMES[MINERALS[k]]], Vector2(x, 225 + k * 52), 19, TEXT)
		text(tips[k], Vector2(x + 28, 247 + k * 52), 14, MUTED)
		_swatch(MINERALS[k], Vector2(x + 330, 232 + k * 52), k)
	for k in named.size():
		var g: Dictionary = grains[int(named[k].grain)]
		var ok: bool = not running and str(named[k].said) == str(g.mineral)
		var colour := TEXT if running else (GOOD if ok else AMBER)
		text("Grain %d: %s" % [k + 1, NAMES[str(named[k].said)]] + ("" if running or ok else "  (was %s)" % NAMES[str(g.mineral)].to_lower()), Vector2(x, 488 + 22 * k), 15, colour)

## A live sample of each mineral beside its name (29 Nov playtest: the words
## alone didn't help): it changes with the polariser just as that mineral
## does, so naming a grain is finding the swatch that behaves the same.
func _swatch(mineral: String, at: Vector2, k: int) -> void:
	var g := {"mineral": mineral, "ext": 20.0 + k * 17.0, "hue": .15 + k * .17, "turn": .6, "r": 16.0, "at": at}
	var poly := PackedVector2Array()
	for i in 6: poly.append(at + Vector2.from_angle(TAU * i / 6.0 + .3) * 17.0 * (1.0 if i % 2 == 0 else .82))
	draw_colored_polygon(poly, _colour(g, angle))
	if mineral == "plagioclase":
		var other := absf(cos(deg_to_rad(2.0 * (angle - float(g.ext)))))
		var stripe := Color(.1, .1, .1).lerp(Color(.85, .87, .9), other)
		var dir := Vector2.from_angle(.6)
		for j in range(-3, 4, 2):
			var mid: Vector2 = at + dir.orthogonal() * j * 3.2
			draw_line(mid - dir * 11.0, mid + dir * 11.0, stripe, 2.8)
	elif mineral == "clay":
		var speck := RandomNumberGenerator.new()
		speck.seed = 77
		for j in 10: draw_circle(at + Vector2(speck.randf_range(-1, 1), speck.randf_range(-1, 1)) * 9.0, 1.2, Color(.55, .45, .33, .8))
	draw_polyline(poly + PackedVector2Array([poly[0]]), Color(0, 0, 0, .6), 1.2)
