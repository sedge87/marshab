extends "res://scripts/lab_instrument.gd"

## The rock saw and its light table (docs/archive/design-notes/lab-minigames.md §2; reworked after
## the 29 Nov playtest, where running a lamp and tapping on bands was boring
## and confusing). Two short parts:
## - Saw: push the blade along the core (hold D) and keep it on the cut line
##   (W/S or the mouse). The blade drifts, more the faster you push; wander
##   far off the line and the block cracks there.
## - Log, then match (29 Nov playtest: counting lines felt pointless). As
##   geologists log a core on a light table: run a hand lens along the lit
##   face and log each dark layer by type (1 dust band, 2 storm layer, 3 ash
##   or grit layer); under the lens a storm layer fines from coarse to fine
##   and an ash layer is black glassy shards, though both look alike by eye.
##   The logs build a coded strip log. Then, as ice-core teams tie cores
##   together by their marker layers, slide your log along the pit wall's
##   (logged by GAR-Y) until the storm and ash layers line up: that dates it.
## Each pair of dust bands is one climate cycle. Cracks are sharp black
## slanting lines, not layers.

const LEFT := 70.0
const RIGHT := 930.0
const TOP := 250.0
const BOTTOM := 370.0
const MATCH := .014          # how close a mark must be to a band
const CRACK_AT := .55        # how far off the line (of the block's half-height) cracks it

var phase := "saw"           # "saw", then "log", then "match"
# The saw.
var blade := 0.0             # how far along, 0–1
var off := 0.0               # how far off the line, -1..1 of the block's half-height
var drift := 0.0
var push := 0.0              # how fast you're pushing, smoothed
var wobble := 0.0            # off the line, averaged over the cut
var _wobble_n := 0
var saw_cracks: Array = []   # where the blade wandered too far
var _over := false
var kerf: Array = []         # the cut so far: Vector2(along 0–1, off -1..1)
var spin := 0.0              # the blade's turn, radians
var bits: Array = []         # spray and grit off the blade: {p, v, life}
var _steering := false       # steering the handle this frame (for its keycap)
# The count.
var cursor := 0.0
var logged := {}             # band index -> "dust", "storm" or "ash"
var types: Array = []        # each band's true type
var wrong := 0               # logs on clean ice or cracks
var slide := 0.0             # the match: where your log sits on the wall's (wall 0–1)
var wall: Array = []         # the pit wall's log: [{x, type}]
var wall_at := 0.0           # where this core truly sits on the wall
const WALL_SCALE := .55      # the core is a short stretch of the wall's record
const TYPES := ["dust", "storm", "ash"]
const TYPE_NAMES := {"dust": "dust band", "storm": "storm layer", "ash": "ash or grit layer"}
var marks: Array = []        # the logged layers' x positions (for older callers)
var _moved := Vector2.ZERO

func _init() -> void:
	kind = "core"
	title = "Rock saw · cut, log and match"
	goal = "How old this ice or rock is, and what it went through. Geologists cut a core, log every layer on a light table, then line it up with a core they already know by its marker layers: big dust storms and ash falls."
	how = ["Saw: hold D to push the blade along the core. Keep it on the dashed line with W/S (or the mouse). Push gently: the faster you go, the more it wanders, and straying far off the line cracks the block.",
		"Log: move the hand lens along the lit face with A/D (or the mouse). On each dark layer, look in the lens and log what it is: 1 dust band (fine, even brown), 2 storm layer (thick, coarse grains fining to dust), 3 ash or grit layer (black glassy shards). Log it again to change it.",
		"Storm and ash layers look alike by eye: the lens tells them apart. Black slanting lines are cracks, not layers. Enter when the log is done.",
		"Match: your strip log slides along the pit wall's, which GAR-Y logged. Move it with A/D (or the mouse) until your storm and ash layers sit on the wall's. Enter to tie them: that dates your core."]
	good = "A steady cut, every layer logged right, and the log tied to the pit wall: a firm age."
	headline = "How old this sample is, and what it went through."
	steps = ["Push the blade along the core. Keep it on the line.", "Look through the lens. Log each dark layer: dust, storm or ash.", "Slide your log until its marker layers sit on the pit wall's."]
	hint = "Hold D to saw · W/S or mouse: keep on the line"

func _begin() -> void:
	phase = "saw"
	blade = 0.0
	off = 0.0
	drift = 0.0
	push = 0.0
	wobble = 0.0
	_wobble_n = 0
	saw_cracks = []
	_over = false
	kerf = [Vector2.ZERO]
	spin = 0.0
	bits = []
	cursor = 0.0
	marks = []
	logged = {}
	wrong = 0
	_make_types()
	_make_wall()
	hint = "Hold D to saw · W/S or mouse: keep on the line"

func handle(event: InputEvent) -> bool:
	if not running: return false
	if event is InputEventMouseMotion:
		_moved += (event as InputEventMouseMotion).relative
		return true
	if phase == "saw": return false
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if not key: return false
	var code := (event as InputEventKey).keycode
	if phase == "log":
		if code >= KEY_1 and code <= KEY_3:
			_log(TYPES[code - KEY_1])
			return true
		if code in [KEY_ENTER, KEY_KP_ENTER]:
			_to_match()
			return true
	elif phase == "match" and code in [KEY_ENTER, KEY_KP_ENTER]:
		_score()
		return true
	return false

## Each band's true type: storms from the sample; one other band is an ash
## or grit fall (a marker layer); the rest are dust.
func _make_types() -> void:
	var bands: Array = truth.get("bands", [])
	types = bands.map(func(b): return "storm" if bool(b.storm) else "dust")
	var pick := RandomNumberGenerator.new()
	pick.seed = hash("ash:%d" % int(record.get("id", 0)))
	var free: Array = range(1, maxi(1, bands.size() - 1)).filter(func(k): return types[k] == "dust")
	if not free.is_empty(): types[free[pick.randi() % free.size()]] = "ash"

## The pit wall's log: this core's layers somewhere along it, more layers
## either side, and one more storm among them (one marker alone isn't enough).
func _make_wall() -> void:
	var pick := RandomNumberGenerator.new()
	pick.seed = hash("wall:%d" % int(record.get("id", 0)))
	wall_at = pick.randf_range(.08, 1.0 - WALL_SCALE - .08)
	wall = []
	var bands: Array = truth.get("bands", [])
	for k in bands.size(): wall.append({"x": wall_at + float(bands[k].x) * WALL_SCALE, "type": types[k]})
	var x := .01
	while x < .99:
		if x < wall_at - .01 or x > wall_at + WALL_SCALE + .01: wall.append({"x": x, "type": "dust"})
		x += pick.randf_range(.035, .06)
	var outside := wall_at * .5 if wall_at > .2 else wall_at + WALL_SCALE + (1.0 - wall_at - WALL_SCALE) * .5
	wall.append({"x": outside, "type": "storm"})
	slide = 0.0 if wall_at > .2 else 1.0 - WALL_SCALE

func _band_at(x: float) -> int:
	var bands: Array = truth.get("bands", [])
	for k in bands.size():
		if absf(float(bands[k].x) - x) < MATCH + float(bands[k].w) * .5: return k
	return -1

func _log(kind_said: String) -> void:
	var k := _band_at(cursor)
	push_button(kind_said)
	if k < 0:
		var on_crack := _cracks().any(func(c): return absf(float(c) - cursor) < .01)
		wrong += 1
		note("That's a crack, not a layer" if on_crack else "Clean ice here: no layer", false)
		MHAudio.sfx("invalid", -8.0)
		return
	logged[k] = kind_said
	MHAudio.sfx("ui_click")
	if kind_said == types[k]: note("Logged: %s" % TYPE_NAMES[kind_said], true)
	else: note("Look again: that isn't a %s" % TYPE_NAMES[kind_said], false)
	queue_redraw()

func _to_match() -> void:
	push_button("lever")
	phase = "match"
	hint = "A/D or mouse: slide your log along the pit wall's · Enter: tie them here"
	note("Now line your log up with the pit wall's", true)
	MHAudio.sfx("ui_confirm", -6.0)

func step(delta: float) -> void:
	if not running: return
	var moved := _moved
	_moved = Vector2.ZERO
	if phase == "saw": _saw(delta, moved)
	elif phase == "match":
		var shift := moved.x / 3000.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): shift += delta * .12
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): shift -= delta * .12
		slide = clampf(slide + shift, 0.0, 1.0 - WALL_SCALE)
	else:
		var move := moved.x / 3000.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move += delta * .18
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move -= delta * .18
		cursor = clampf(cursor + move, 0.0, 1.0)
	queue_redraw()

func _saw(delta: float, moved: Vector2) -> void:
	var pushing := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	push = lerpf(push, (1.6 if Input.is_key_pressed(KEY_SHIFT) else 1.0) if pushing else 0.0, clampf(delta * 5.0, 0.0, 1.0))
	spin += delta * (6.0 + 40.0 * push)   # it runs on, slower, while you ease off
	_spray(delta)
	if push < .02: return
	blade = minf(blade + delta * .09 * push, 1.0)
	# The blade drifts, a random walk that grows the faster you push.
	drift = clampf(drift + rng.randfn(0.0, 1.0) * delta * 2.2 * push, -1.2, 1.2)
	var steer := moved.y / 260.0
	_steering = absf(moved.y) > .5 or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_DOWN)
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): steer -= delta * 1.4
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): steer += delta * 1.4
	off = clampf(off + drift * delta * .9 * push + steer, -1.0, 1.0)
	wobble += absf(off)
	_wobble_n += 1
	if kerf.is_empty() or blade - (kerf[kerf.size() - 1] as Vector2).x > .003: kerf.append(Vector2(blade, off))
	var over := absf(off) > CRACK_AT
	if over and not _over:
		saw_cracks.append(blade)
		MHAudio.sfx("invalid", -6.0)
		note("It cracked: steady the blade", false)
	_over = over
	if blade >= 1.0:
		phase = "log"
		hint = "A/D or mouse: move the lens · 1 dust band · 2 storm layer · 3 ash/grit layer · Enter: done logging"
		MHAudio.sfx("ui_confirm", -6.0)
		note("Cut. Now log the layers on the face", true)

## The wet saw's coolant spray and rock grit, flung back off the blade where
## it bites (29 Nov playtest: make it look like a real cut).
func _spray(delta: float) -> void:
	var length := RIGHT - LEFT
	var half := (BOTTOM - TOP) * .5
	var at := Vector2(LEFT + blade * length, TOP + half + off * half)
	if push > .05:
		for i in int(ceil(push * 3.0)):
			var a := randf_range(PI * .95, PI * 1.35)   # back and up, off the leading teeth
			bits.append({"p": at + Vector2(-4, -26), "v": Vector2.from_angle(a) * randf_range(120.0, 320.0) * push, "life": randf_range(.3, .7), "grit": randf() < .4})
	for b in bits:
		b.v += Vector2(0, 520.0) * delta
		b.p += b.v * delta
		b.life -= delta
	bits = bits.filter(func(b): return float(b.life) > 0.0)

## How steady the cut was, 0–1.
func steadiness() -> float:
	var mean := wobble / maxf(1.0, _wobble_n)
	return clampf(1.0 - mean / .45, 0.0, 1.0)

func _cracks() -> Array:
	var out: Array = saw_cracks.duplicate()
	if cracked: out.append_array(truth.get("cracks", []))
	return out

func _score() -> void:
	var bands: Array = truth.get("bands", [])
	var right := 0
	var storms := 0
	for k in logged:
		if logged[k] == types[k]: right += 1
		if logged[k] == "storm" and types[k] == "storm": storms += 1
	var log_q := float(right) / maxf(1.0, bands.size()) - .1 * wrong
	var off_by := absf(slide - wall_at)
	var tied := off_by < .02
	var match_q := clampf(1.0 - off_by / .06, 0.0, 1.0)
	var cut := steadiness()
	var q := (log_q * .65 + match_q * .35) * (.7 + .3 * cut) - .04 * saw_cracks.size()
	marks = logged.keys().map(func(k): return float(bands[k].x))
	end_try(q, {"hits": right, "of": bands.size(), "wrong": wrong, "bands": logged.size(), "storms": storms, "cut": cut, "tied": tied, "spread": maxi(1, roundi((1.0 - clampf(q, 0.0, 1.0)) * bands.size() * (.3 if tied else .6)))})

## The saw's whine, rising as you push.
func tone() -> Dictionary:
	if not running or phase != "saw": return {"hz": 110.0, "amp": 0.0, "noise": 0.0}
	return {"hz": 180.0 + 220.0 * push, "amp": .02 + .1 * push, "noise": .02 + .06 * absf(off)}

func summary(result: Dictionary) -> String:
	if result.is_empty(): return ""
	var cut := float(result.get("cut", 1.0))
	var line := "Cut %s. %d of %d layers logged right%s: about %d climate cycles." % ["clean" if cut > .75 else ("a bit wobbly" if cut > .45 else "rough"), int(result.get("hits", 0)), int(result.get("of", 0)), (", %d log%s on clean ice or cracks" % [int(result.wrong), "" if int(result.wrong) == 1 else "s"]) if int(result.get("wrong", 0)) > 0 else "", roundi(float(result.bands) * .5)]
	line += " Tied to the pit wall by its marker layers: the date is firm." if bool(result.get("tied", false)) else " It didn't tie to the pit wall, so the date is rough."
	if int(result.storms) > 0: line += " A storm layer."
	return line

func _paint() -> void:
	var length := RIGHT - LEFT
	var half := (BOTTOM - TOP) * .5
	var mid := TOP + half
	if phase == "saw" and running:
		text("Saw along the dashed line. Hold D to push; W/S or the mouse to steer.", Vector2(LEFT, 110), 16, MUTED)
		# The core from the side: a cylinder clamped at both ends, its layers
		# faint through the rind; the kerf the blade has really cut behind it.
		var ice := str(record.get("kind", "")) == "ice_core"
		var body := Color("#a9bcc4") if ice else Color("#5d5148")
		draw_rect(Rect2(LEFT, TOP, length, BOTTOM - TOP), body)
		draw_rect(Rect2(LEFT, TOP, length, 12), body.lightened(.18))
		draw_rect(Rect2(LEFT, BOTTOM - 16, length, 16), body.darkened(.22))
		for band in truth.get("bands", []):
			var w := maxf(2.0, float(band.w) * length)
			draw_rect(Rect2(LEFT + float(band.x) * length - w * .5, TOP + 12, w, BOTTOM - TOP - 28), Color(body.darkened(.35), .18 + .2 * float(band.dark)))
		draw_rect(Rect2(LEFT - 8, TOP, 8, BOTTOM - TOP), body.darkened(.3))   # the end, sawn square
		for cx in [LEFT - 34.0, RIGHT + 2.0]:   # the clamps
			draw_rect(Rect2(cx, TOP - 22, 32, BOTTOM - TOP + 44), Color("#3a464c"))
			draw_rect(Rect2(cx + 6, TOP - 34, 20, 12), Color("#56636a"))
			draw_rect(Rect2(cx + 6, BOTTOM + 22, 20, 12), Color("#56636a"))
		var dash := LEFT
		while dash < RIGHT:
			draw_line(Vector2(dash, mid), Vector2(minf(dash + 14.0, RIGHT), mid), Color(CYAN, .7), 2.0)
			dash += 26.0
		var cut := PackedVector2Array()
		for k in kerf: cut.append(Vector2(LEFT + (k as Vector2).x * length, mid + (k as Vector2).y * half))
		cut.append(Vector2(LEFT + blade * length, mid + off * half))
		if cut.size() > 1:
			draw_polyline(cut, Color("#120e0c"), 5.0)
			var lip := PackedVector2Array()
			for p in cut: lip.append(p + Vector2(0, 3.5))
			draw_polyline(lip, body.lightened(.35), 1.2)   # the fresh face catching the light
		for c in saw_cracks:
			var cx2 := LEFT + float(c) * length
			draw_polyline(PackedVector2Array([Vector2(cx2 - 2, TOP), Vector2(cx2 + 5, TOP + 30), Vector2(cx2 - 3, mid), Vector2(cx2 + 6, BOTTOM - 25), Vector2(cx2, BOTTOM)]), Color(.05, .05, .06, .95), 2.5)
		# The blade: a toothed disc, spinning, half under its guard; it
		# shivers when you push hard.
		var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 1.4 * push
		var centre := Vector2(LEFT + blade * length, mid + off * half) + shake
		var teeth := PackedVector2Array()
		for t in 48:
			var a := spin + TAU * t / 48.0
			teeth.append(centre + Vector2.from_angle(a) * (44.0 if t % 2 == 0 else 39.0))
		draw_colored_polygon(teeth, Color("#b8c3c8"))
		draw_circle(centre, 34.0, Color("#9aa7ad"))
		for s2 in 3:   # slots in the disc, to show it turning
			var a2 := spin + TAU * s2 / 3.0
			draw_line(centre + Vector2.from_angle(a2) * 12.0, centre + Vector2.from_angle(a2) * 28.0, Color("#6c787e"), 4.0)
		draw_circle(centre, 8.0, Color("#2b3337"))
		draw_arc(centre, 50.0, PI * 1.05, PI * 1.95, 24, Color("#d7a84a"), 9.0)   # the guard
		# The saw's handle up from the guard, its keys beside the grip.
		var grip := centre + Vector2(0, -110)
		draw_line(centre + Vector2(0, -50), grip, Color("#56636a"), 7.0)
		draw_rect(Rect2(grip + Vector2(-26, -12), Vector2(52, 16)), Color("#3a464c"))
		handle_tag(grip + Vector2(32, -16), "W/S · mouse", _steering)
		if push > .05: draw_arc(centre, 54.0, PI * 1.05, PI * 1.95, 24, Color(GOOD, .55), 3.0)
		for b in bits:
			var colour := body.darkened(.2) if bool(b.grit) else Color(.75, .88, .95, .8)
			colour.a *= clampf(float(b.life) * 2.0, 0.0, 1.0)
			draw_circle(b.p, 2.2 if bool(b.grit) else 1.6, colour)
		# The safe band round the line.
		draw_line(Vector2(LEFT, mid - CRACK_AT * half), Vector2(RIGHT, mid - CRACK_AT * half), Color(AMBER, .35), 1.0)
		draw_line(Vector2(LEFT, mid + CRACK_AT * half), Vector2(RIGHT, mid + CRACK_AT * half), Color(AMBER, .35), 1.0)
		text("Cut: %d%%" % roundi(blade * 100.0), Vector2(LEFT, 430), 18, TEXT)
		var held := absf(off) < CRACK_AT * .5
		text("Blade: %s" % ("on the line" if held else ("drifting" if absf(off) < CRACK_AT else "too far: cracking")), Vector2(LEFT + 200, 430), 18, GOOD if held else AMBER)
		text("Pace: %s" % ("gentle" if push < 1.2 else "fast: it wanders more"), Vector2(LEFT + 480, 430), 18, GOOD if push < 1.2 else AMBER)
		motor(Vector2(LEFT + 20, 478), push > .05, "push the blade (hold)", "D")
		return
	if phase == "match" and running:
		_paint_match()
		return
	_paint_log()

## A layer by eye on the lit face: dust brown and see-through; storm and ash
## both dark (the lens tells them apart).
func _layer_colour(t: String, dark: float) -> Color:
	match t:
		"storm": return Color("#4a3b31")
		"ash": return Color("#3d3a3a")
	var c := Color("#7a6250").darkened(dark * .25)
	c.a = .3 + .65 * dark
	return c

## The light table: the cut face lit from behind, bubbles in the ice, the
## layers; the hand lens above showing the grains under it; the strip log
## below.
func _paint_log() -> void:
	var length := RIGHT - LEFT
	var bands: Array = truth.get("bands", [])
	var ice := str(record.get("kind", "")) == "ice_core"
	var face := Color("#dfe9ec") if ice else Color("#cdbfb2")
	draw_rect(Rect2(LEFT - 14, TOP - 14, length + 28, BOTTOM - TOP + 28), Color("#f6f3e8"))   # the light table's glow
	draw_rect(Rect2(LEFT, TOP, length, BOTTOM - TOP), face)
	var speck := RandomNumberGenerator.new()
	speck.seed = int(record.get("id", 0)) * 13 + 5
	for k in 160:
		var p := Vector2(LEFT + speck.randf() * length, TOP + speck.randf() * (BOTTOM - TOP))
		if ice: draw_arc(p, speck.randf_range(1.0, 2.6), 0.0, TAU, 8, Color(1, 1, 1, .55), 1.0)   # bubbles
		else: draw_circle(p, speck.randf_range(.6, 1.4), Color(face.darkened(.25), .5))
	for k in bands.size():
		var b: Dictionary = bands[k]
		var w := maxf(3.0, float(b.w) * length * (1.6 if types[k] == "ash" else 1.0))
		draw_rect(Rect2(LEFT + float(b.x) * length - w * .5, TOP, w, BOTTOM - TOP), _layer_colour(str(types[k]), float(b.dark)))
	for c in _cracks():
		var cx := LEFT + float(c) * length
		draw_polyline(PackedVector2Array([Vector2(cx - 2, TOP), Vector2(cx + 5, TOP + 40), Vector2(cx - 3, BOTTOM - 40), Vector2(cx + 4, BOTTOM)]), Color(.05, .05, .06, .9), 2.0)
	var lx := LEFT + cursor * length
	if running:
		draw_rect(Rect2(lx - 14, TOP - 4, 28, BOTTOM - TOP + 8), CYAN, false, 2.0)
		_paint_lens(Vector2(clampf(lx, LEFT + 80, RIGHT - 160), 165), lx)
	# The strip log: what you've logged, in the usual codes.
	var y0 := BOTTOM + 34.0
	text("YOUR LOG", Vector2(LEFT, y0 - 8), 13, MUTED)
	draw_rect(Rect2(LEFT, y0, length, 26), Color("#13222a"))
	for k in logged:
		_log_symbol(str(logged[k]), LEFT + float(bands[k].x) * length, y0, 26.0)
	# The logging buttons on the table's edge, each with its symbol, and the done lever.
	if running:
		button_row(Vector2(LEFT, y0 + 44), TYPES, TYPES.map(func(t): return "      " + str(TYPE_NAMES[t])), ["1", "2", "3"], 220.0)
		for i in TYPES.size(): _log_symbol(str(TYPES[i]), LEFT + i * 228.0 + 40, y0 + 52, 18.0)
		lever(Vector2(RIGHT - 30, y0 + 40), "Enter", "log done")
	if not running:
		for k in bands.size():
			var bx := LEFT + float(bands[k].x) * length
			draw_line(Vector2(bx, y0 + 27), Vector2(bx, y0 + 33), CYAN_DIM, 2.0)

## The hand lens: about eight times closer, the grains of whatever's under it.
func _paint_lens(at: Vector2, lx: float) -> void:
	var r := 62.0
	draw_line(Vector2(lx, TOP - 4), at + Vector2(0, r), Color(CYAN, .5), 1.5)
	var ice := str(record.get("kind", "")) == "ice_core"
	draw_circle(at, r, Color("#e8eef0") if ice else Color("#d6c8bb"))
	var k := _band_at(cursor)
	var grain := RandomNumberGenerator.new()
	grain.seed = 1000 + k
	if k >= 0:
		var b: Dictionary = (truth.get("bands", []) as Array)[k]
		var off_px := (float(b.x) - cursor) * (RIGHT - LEFT) * 8.0
		var half_w := clampf(float(b.w) * (RIGHT - LEFT) * 8.0 * (1.6 if types[k] == "ash" else 1.0), 26.0, 70.0) * .5
		for n in 140:
			var p := at + Vector2(off_px + grain.randf_range(-half_w, half_w), grain.randf_range(-r, r))
			if p.distance_to(at) > r - 3: continue
			match str(types[k]):
				"dust": draw_circle(p, 1.3, Color(.48, .36, .27, .75))
				"storm":
					# Coarse grains at its base (left, the older side) fining to dust.
					var t := (p.x - (at.x + off_px - half_w)) / (half_w * 2.0)
					draw_circle(p, lerpf(3.6, 1.0, clampf(t, 0.0, 1.0)), Color(.36, .27, .2, .85))
				"ash":
					var a := grain.randf() * TAU
					var size := grain.randf_range(3.0, 6.0)
					draw_colored_polygon(PackedVector2Array([p + Vector2.from_angle(a) * size, p + Vector2.from_angle(a + 2.3) * size * .6, p + Vector2.from_angle(a + 4.1) * size * .8]), Color(.08, .08, .09, .9))
	else:
		for n in 18:
			var p := at + Vector2(grain.randf_range(-r, r), grain.randf_range(-r, r))
			if p.distance_to(at) < r - 6: draw_arc(p, grain.randf_range(2, 5), 0.0, TAU, 10, Color(1, 1, 1, .7), 1.0)
	draw_arc(at, r, 0.0, TAU, 48, Color("#40545b"), 6.0)
	text("HAND LENS", at + Vector2(r + 12, -r + 14), 13, MUTED)
	handle_tag(at + Vector2(r + 12, -r + 46), "A/D · mouse", Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D))
	text("a layer: what is it?" if k >= 0 else "clean: no layer", at + Vector2(r + 12, -r + 34), 15, TEXT if k >= 0 else MUTED)

## A strip log's symbol for a layer type at x.
func _log_symbol(t: String, x: float, y: float, h: float) -> void:
	match t:
		"dust": draw_rect(Rect2(x - 2, y, 4, h), Color(.62, .47, .34))
		"storm":
			draw_rect(Rect2(x - 5, y, 10, h), AMBER)
			for n in 3: draw_line(Vector2(x - 5, y + h * (n + 1) / 4.0), Vector2(x + 5, y + h * (n + 1) / 4.0), Color(0, 0, 0, .5), 1.0)
		"ash":
			draw_rect(Rect2(x - 4, y, 8, h), Color(.1, .1, .11))
			for n in 3: draw_circle(Vector2(x, y + h * (n + 1) / 4.0), 1.6, Color(.9, .9, .9))

## The match: your strip log above the pit wall's; slide it until the marker
## layers sit on each other.
func _paint_match() -> void:
	var length := RIGHT - LEFT
	var bands: Array = truth.get("bands", [])
	_wrapped("Slide your log until its storm and ash layers sit on the pit wall's. The wall has more layers either side, and one more storm.", Vector2(LEFT, 110), 16, MUTED, length)
	var yw := 330.0
	text("PIT WALL · LOGGED BY GAR-Y", Vector2(LEFT, yw - 10), 13, MUTED)
	draw_rect(Rect2(LEFT, yw, length, 34), Color("#13222a"))
	for l in wall: _log_symbol(str(l.type), LEFT + float(l.x) * length, yw, 34.0)
	var yy := 230.0
	text("YOUR CORE", Vector2(LEFT + slide * length, yy - 10), 13, CYAN)
	handle_tag(Vector2(LEFT + slide * length + 90, yy - 26), "A/D · mouse", Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D))
	if running: lever(Vector2(RIGHT - 30, 440), "Enter", "tie them here")
	draw_rect(Rect2(LEFT + slide * length, yy, WALL_SCALE * length, 34), Color("#1d3038"))
	draw_rect(Rect2(LEFT + slide * length, yy, WALL_SCALE * length, 34), CYAN, false, 1.5)
	for k in logged:
		var x := LEFT + (slide + float(bands[k].x) * WALL_SCALE) * length
		_log_symbol(str(logged[k]), x, yy, 34.0)
		if str(logged[k]) != "dust": draw_line(Vector2(x, yy + 34), Vector2(x, yw), Color(TEXT, .25), 1.0)   # tie lines from the markers
	if logged.is_empty(): text("Nothing logged: R to try again and log the layers first.", Vector2(LEFT, 420), 16, AMBER)

## The briefing's three pictures: cut, log, tie.
func _brief_picture(i: int, r: Rect2) -> void:
	var o := r.position
	match i:
		0:
			draw_rect(Rect2(o + Vector2(0, 70), Vector2(r.size.x, 50)), Color("#5d5148"))
			draw_line(o + Vector2(0, 95), o + Vector2(120, 95), Color("#120e0c"), 4.0)
			var dash := 150.0
			while dash < r.size.x:
				draw_line(o + Vector2(dash, 95), o + Vector2(minf(dash + 8.0, r.size.x), 95), CYAN, 2.0)
				dash += 15.0
			draw_circle(o + Vector2(120, 95), 26.0, Color("#b8c3c8"))
			draw_circle(o + Vector2(120, 95), 5.0, Color("#2b3337"))
			draw_arc(o + Vector2(120, 95), 32.0, PI * 1.05, PI * 1.95, 16, Color("#d7a84a"), 6.0)
			draw_line(o + Vector2(120, 60), o + Vector2(120, 34), Color("#56636a"), 5.0)
			keycap("W/S · mouse", o + Vector2(134, 22))
			keycap("D", o + Vector2(0, 156), true)
			text("push the blade", o + Vector2(30, 171), 14, TEXT)
		1:
			draw_rect(Rect2(o + Vector2(0, 104), Vector2(r.size.x, 40)), Color("#dfe9ec"))
			for x in [30.0, 70.0, 180.0, 230.0]: draw_rect(Rect2(o + Vector2(x, 104), Vector2(3, 40)), Color(.48, .38, .3, .7))
			draw_rect(Rect2(o + Vector2(128, 104), Vector2(10, 40)), Color("#4a3b31"))
			draw_line(o + Vector2(133, 104), o + Vector2(133, 86), Color(CYAN, .6), 1.5)
			var lens := o + Vector2(133, 44)
			draw_circle(lens, 40.0, Color("#e8eef0"))
			draw_rect(Rect2(lens + Vector2(-12, -38), Vector2(24, 76)), Color(.45, .35, .26))
			for k in 30: draw_circle(lens + Vector2(fmod(k * 7.3, 22.0) - 11.0, fmod(k * 11.7, 70.0) - 35.0), 1.0 + fmod(k * 3.1, 2.4), Color(.28, .2, .14))
			draw_arc(lens, 40.0, 0.0, TAU, 32, Color("#40545b"), 4.0)
			var names := ["dust", "storm", "ash"]
			for k in 3:
				var w := keycap(str(k + 1), o + Vector2(k * 90.0, 158), k == 1)
				_log_symbol(str(TYPES[k]), o.x + k * 90.0 + w + 12.0, o.y + 156, 22.0)
				text(names[k], o + Vector2(k * 90.0 + w + 22.0, 173), 13, TEXT)
		2:
			draw_rect(Rect2(o + Vector2(50, 40), Vector2(160, 26)), Color("#1d3038"))
			draw_rect(Rect2(o + Vector2(50, 40), Vector2(160, 26)), CYAN, false, 1.5)
			for x in [62.0, 140.0, 196.0]: _log_symbol("dust", o.x + x, o.y + 40, 26.0)
			_log_symbol("storm", o.x + 100, o.y + 40, 26.0)
			_log_symbol("ash", o.x + 170, o.y + 40, 26.0)
			draw_rect(Rect2(o + Vector2(0, 112), Vector2(r.size.x, 26)), Color("#13222a"))
			for x in [12.0, 34.0, 62.0, 140.0, 196.0, 222.0, 258.0]: _log_symbol("dust", o.x + x, o.y + 112, 26.0)
			_log_symbol("storm", o.x + 100, o.y + 112, 26.0)
			_log_symbol("ash", o.x + 170, o.y + 112, 26.0)
			_log_symbol("storm", o.x + 240, o.y + 112, 26.0)
			for x in [100.0, 170.0]: draw_line(o + Vector2(x, 66), o + Vector2(x, 112), Color(GOOD, .8), 1.5)
			text("yours", o + Vector2(0, 58), 12, CYAN)
			text("pit wall", o + Vector2(0, 104), 12, MUTED)
			keycap("A/D · mouse", o + Vector2(70, 8))
			keycap("Enter", o + Vector2(0, 156))
			text("tie them", o + Vector2(54, 171), 14, TEXT)
