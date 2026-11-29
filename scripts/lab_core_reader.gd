extends "res://scripts/lab_instrument.gd"

## The core reader on the rock saw's light table (docs/lab-minigames.md §2):
## run the lamp along the polished block (move the mouse, or hold D) and tap
## Space as each dark dust band crosses the line. Too fast and the faint
## bands go by unseen. A cracked block has sharp crack lines that aren't
## bands. Each pair of bands is one climate cycle; a thick band is a big
## dust storm.

const LEFT := 70.0
const RIGHT := 930.0
const TOP := 250.0
const BOTTOM := 370.0
const WINDOW := .07          # of the block lit by the lamp
const MATCH := .014          # how close a mark must be to a band

var lamp := 0.0
var speed := 0.0             # block lengths a second, smoothed
var marks: Array = []
var _moved := 0.0

func _init() -> void:
	kind = "core"
	title = "Core reader · light table"
	goal = "How many climate cycles this ice or rock laid down. Every dark band is a dusty season; each pair of them is one cycle, and a thick band is a big dust storm."
	how = ["Hold D (or move the mouse right) to run the lamp along the block, slowly. Only the patch under the lamp is lit.",
		"Watch for dark stripes crossing the blue line. Faint ones only show while the lamp is moving slowly (the pace says \"steady\").",
		"Press Space (or click) as each dark stripe sits on the blue line.",
		"Thin black slanting lines are cracks, not bands: leave them.",
		"The try ends when the lamp reaches the right-hand end."]
	good = "Most of the bands marked, few marks on nothing. Afterwards, ticks under the block show where the bands really were."
	hint = "Hold D to run the lamp slowly along the block (or move the mouse). Press Space when the blue line is on a dark stripe. Thin black slanted lines are cracks: skip them."

func _begin() -> void:
	lamp = 0.0
	speed = 0.0
	marks = []

func handle(event: InputEvent) -> bool:
	if not running: return false
	if event is InputEventMouseMotion:
		_moved += (event as InputEventMouseMotion).relative.x / 3600.0
		return true
	if (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_SPACE) or (event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		var on_band := false
		for band in truth.get("bands", []):
			if absf(float(band.x) - lamp) < MATCH + float(band.w) * .5: on_band = true
		marks.append(lamp)
		MHAudio.sfx("ui_click")
		note("On a band" if on_band else "No band there", on_band)
		queue_redraw()
		return true
	return false

func step(delta: float) -> void:
	if not running: return
	var move := _moved
	_moved = 0.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move += delta * (.32 if Input.is_key_pressed(KEY_SHIFT) else .1)
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move -= delta * .1
	# 29 Nov playtest: the mouse ran the lamp too fast to see anything at a
	# big screen. Without Shift it never outruns a steady pace.
	if not Input.is_key_pressed(KEY_SHIFT): move = clampf(move, -delta * .09, delta * .09)
	lamp = clampf(lamp + move, 0.0, 1.0)
	speed = lerpf(speed, absf(move) / maxf(delta, .001), clampf(delta * 6.0, 0.0, 1.0))
	if lamp >= 1.0: _score()
	queue_redraw()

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
	var q := float(hits) / maxf(1.0, bands.size()) - .12 * wrong
	var counted := marks.size()
	end_try(q, {"hits": hits, "of": bands.size(), "wrong": wrong, "bands": counted, "storms": storms, "spread": maxi(1, roundi((1.0 - clampf(q, 0.0, 1.0)) * bands.size() * .5))})

## The lamp's hum, rising as it runs faster.
func tone() -> Dictionary:
	if not running: return {"hz": 110.0, "amp": 0.0, "noise": 0.0}
	return {"hz": 110.0 + 260.0 * minf(speed, .5), "amp": .03 + .1 * clampf(speed / .3, 0.0, 1.0), "noise": .01}

func summary(result: Dictionary) -> String:
	if result.is_empty(): return ""
	var cycles := float(result.bands) * .5
	var line := "You caught %d of %d bands%s. Read: about %d climate cycles (give or take %d bands)." % [int(result.get("hits", 0)), int(result.get("of", 0)), (", %d mark%s on nothing" % [int(result.wrong), "" if int(result.wrong) == 1 else "s"]) if int(result.get("wrong", 0)) > 0 else "", roundi(cycles), int(result.spread)]
	if int(result.storms) > 0: line += " A thick storm band."
	return line

func _paint() -> void:
	text("Each pair of dark bands is one climate cycle. Faint bands only show under a slow lamp.", Vector2(LEFT, 110), 16, MUTED)
	var length := RIGHT - LEFT
	# The block, dim outside the lamp.
	draw_rect(Rect2(LEFT, TOP, length, BOTTOM - TOP), Color("#2a3438"))
	var lit_from := clampf(lamp - WINDOW, 0.0, 1.0)
	var lit_to := clampf(lamp + WINDOW, 0.0, 1.0)
	draw_rect(Rect2(LEFT + lit_from * length, TOP, (lit_to - lit_from) * length, BOTTOM - TOP), Color("#c9d8dc"))
	# How well you can see: a slow lamp shows the faint bands.
	var seeing := clampf(1.5 - speed / .16, 0.0, 1.0)
	for band in truth.get("bands", []):
		var x := float(band.x)
		if x < lit_from or x > lit_to: continue
		var dark := float(band.dark)
		var show := dark * (seeing if dark < .55 else clampf(seeing + .5, 0.0, 1.0))
		if show < .05: continue
		var w := maxf(2.0, float(band.w) * length)
		var colour := Color("#6b5a4c").darkened(dark * .3)
		colour.a = show
		draw_rect(Rect2(LEFT + x * length - w * .5, TOP, w, BOTTOM - TOP), colour)
	# A cracked block's cracks: sharp, black, slanting (not bands).
	if cracked:
		for c in truth.get("cracks", []):
			var x := float(c)
			if x < lit_from or x > lit_to: continue
			draw_line(Vector2(LEFT + x * length - 6, TOP), Vector2(LEFT + x * length + 6, BOTTOM), Color(0.05, .05, .06, .9), 2.0)
	# The lamp's line and your marks.
	var lx := LEFT + lamp * length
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
	var pace := "steady" if speed < .1 else ("quick" if speed < .2 else "too fast to see faint bands")
	text("Lamp: %s" % pace, Vector2(LEFT + 200, 430), 18, GOOD if speed < .1 else (TEXT if speed < .2 else AMBER))
