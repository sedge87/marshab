extends "res://scripts/lab_instrument.gd"

## The rock saw and its light table (docs/lab-minigames.md §2; reworked after
## the 29 Nov playtest, where running a lamp and tapping on bands was boring
## and confusing). Two short parts:
## - Saw: push the blade along the core (hold D) and keep it on the cut line
##   (W/S or the mouse). The blade drifts, more the faster you push; wander
##   far off the line and the block cracks there.
## - Count: the polished face shows every band at once. Move the marker (A/D
##   or the mouse) and press Space on each dark band; Space on a mark takes it
##   off. Enter when you're done.
## Each pair of dark bands is one climate cycle; a thick band is a big dust
## storm. Cracks are sharp black slanting lines, not bands.

const LEFT := 70.0
const RIGHT := 930.0
const TOP := 250.0
const BOTTOM := 370.0
const MATCH := .014          # how close a mark must be to a band
const CRACK_AT := .55        # how far off the line (of the block's half-height) cracks it

var phase := "saw"           # "saw", then "count"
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
# The count.
var cursor := 0.0
var marks: Array = []
var _moved := Vector2.ZERO

func _init() -> void:
	kind = "core"
	title = "Rock saw · cut and count"
	goal = "How many climate cycles this ice or rock laid down. Every dark band is a dusty season; each pair of them is one cycle, and a thick band is a big dust storm."
	how = ["Saw: hold D to push the blade along the core. It drifts up and down: keep it on the dashed line with W/S (or the mouse). Push gently: the faster you go, the more it wanders.",
		"If the blade strays far off the line the block cracks there. Cracks show as black slanting lines and make the face harder to read.",
		"Count: the cut face shows every band. Move the marker with A/D (or the mouse) and press Space on each dark band. Space on a mark takes it off again.",
		"Faint bands are easy to miss: look along the whole face. Thin black slanting lines are cracks, not bands.",
		"Press Enter when you've marked them all."]
	good = "A steady cut and every band marked, with no marks on nothing. Afterwards, ticks under the face show where the bands really were."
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
	hint = "Hold D to saw · W/S or mouse: keep on the line"

func handle(event: InputEvent) -> bool:
	if not running: return false
	if event is InputEventMouseMotion:
		_moved += (event as InputEventMouseMotion).relative
		return true
	if phase != "count": return false
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if (key and (event as InputEventKey).keycode == KEY_SPACE) or (event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		_mark()
		return true
	if key and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_score()
		return true
	return false

func _mark() -> void:
	# Space on a mark takes it off.
	for i in marks.size():
		if absf(float(marks[i]) - cursor) < .008:
			marks.remove_at(i)
			MHAudio.sfx("ui_click")
			note("Mark taken off", true)
			queue_redraw()
			return
	var on_band := false
	for band in truth.get("bands", []):
		if absf(float(band.x) - cursor) < MATCH + float(band.w) * .5: on_band = true
	var on_crack := false
	for c in _cracks():
		if absf(float(c) - cursor) < .01: on_crack = true
	marks.append(cursor)
	MHAudio.sfx("ui_click")
	if on_band: note("On a band", true)
	elif on_crack: note("That's a crack, not a band", false)
	else: note("No band there", false)
	queue_redraw()

func step(delta: float) -> void:
	if not running: return
	var moved := _moved
	_moved = Vector2.ZERO
	if phase == "saw": _saw(delta, moved)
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
		phase = "count"
		hint = "A/D or mouse: move the marker · Space: mark a dark band (again to take it off) · Enter: done"
		MHAudio.sfx("ui_confirm", -6.0)
		note("Cut. Now count the bands on the face", true)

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
	var used := {}
	var hits := 0
	var storms := 0
	var wrong := 0
	for m in marks:
		var hit := -1
		for i in bands.size():
			if used.has(i): continue
			if absf(float(bands[i].x) - float(m)) < MATCH + float(bands[i].w) * .5:
				hit = i
				break
		if hit < 0:
			wrong += 1
			continue
		used[hit] = true
		hits += 1
		if bool(bands[hit].storm): storms += 1
	var count_q := float(hits) / maxf(1.0, bands.size()) - .12 * wrong
	var cut := steadiness()
	var q := count_q * (.7 + .3 * cut) - .04 * saw_cracks.size()
	end_try(q, {"hits": hits, "of": bands.size(), "wrong": wrong, "bands": marks.size(), "storms": storms, "cut": cut, "spread": maxi(1, roundi((1.0 - clampf(q, 0.0, 1.0)) * bands.size() * .5))})

## The saw's whine, rising as you push.
func tone() -> Dictionary:
	if not running or phase != "saw": return {"hz": 110.0, "amp": 0.0, "noise": 0.0}
	return {"hz": 180.0 + 220.0 * push, "amp": .02 + .1 * push, "noise": .02 + .06 * absf(off)}

func summary(result: Dictionary) -> String:
	if result.is_empty(): return ""
	var cut := float(result.get("cut", 1.0))
	var line := "Cut %s. You caught %d of %d bands%s: about %d climate cycles (give or take %d bands)." % ["clean" if cut > .75 else ("a bit wobbly" if cut > .45 else "rough"), int(result.get("hits", 0)), int(result.get("of", 0)), (", %d mark%s on nothing" % [int(result.wrong), "" if int(result.wrong) == 1 else "s"]) if int(result.get("wrong", 0)) > 0 else "", roundi(float(result.bands) * .5), int(result.spread)]
	if int(result.storms) > 0: line += " A thick storm band."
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
		return
	text("The cut face. Each pair of dark bands is one climate cycle; mark every one.", Vector2(LEFT, 110), 16, MUTED)
	draw_rect(Rect2(LEFT, TOP, length, BOTTOM - TOP), Color("#c9d8dc"))
	for band in truth.get("bands", []):
		var dark := float(band.dark)
		var w := maxf(2.0, float(band.w) * length)
		var colour := Color("#6b5a4c").darkened(dark * .3)
		colour.a = .25 + .75 * dark
		draw_rect(Rect2(LEFT + float(band.x) * length - w * .5, TOP, w, BOTTOM - TOP), colour)
	for c in _cracks():
		var x := float(c)
		draw_line(Vector2(LEFT + x * length - 6, TOP), Vector2(LEFT + x * length + 6, BOTTOM), Color(0.05, .05, .06, .9), 2.0)
	if running:
		var lx := LEFT + cursor * length
		draw_line(Vector2(lx, TOP - 30), Vector2(lx, BOTTOM + 30), CYAN, 2.0)
	for m in marks:
		var mx := LEFT + float(m) * length
		draw_line(Vector2(mx, TOP - 18), Vector2(mx, TOP - 4), AMBER, 3.0)
	if not running:
		# After a try: where the bands really were.
		for band in truth.get("bands", []):
			var bx := LEFT + float(band.x) * length
			draw_line(Vector2(bx, BOTTOM + 6), Vector2(bx, BOTTOM + (22 if bool(band.storm) else 14)), CYAN_DIM, 2.0)
	text("Marks: %d" % marks.size(), Vector2(LEFT, 430), 18, TEXT)
	text("Enter when you've marked them all", Vector2(LEFT + 200, 430), 18, MUTED)
