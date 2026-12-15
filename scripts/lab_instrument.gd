extends Control

## Base for the Lab's instrument games (docs/archive/design-notes/lab-minigames.md): the core
## reader, the thin-section microscope, the spectrometer and the bake-out
## oven. Each is drawn on its station's screen (scripts/lab_station_view.gd)
## at SIZE. A try gives a read quality 0–1 and a result; there's no fail and
## no limit on tries, and the best read is kept. A cracked sample makes the
## read noisier, never impossible.

signal tried(quality: float, result: Dictionary)

const SIZE := Vector2(1000, 620)
const BG := Color("#0b1317")
const PANEL := Color("#13222a")
const CYAN := Color("#6fd6e0")
const CYAN_DIM := Color("#2f6d75")
const AMBER := Color("#f0a04b")
const TEXT := Color("#e6eef0")
const MUTED := Color("#8aa1a8")
const GOOD := Color("#7fd68a")

var kind := ""
var title := ""
var hint := ""
# 29 Nov playtest: "I don't understand how to do any of them, or when I've
# been successful". Each game says, before its first try, what it finds out,
# how to play it step by step and what a good read looks like; each action
# answers at once (note()); and a try ends on a result panel.
var goal := ""                 # what you're finding out, one sentence
var how: Array = []            # the steps, with their keys
var good := ""                 # what a good read looks like
var briefing := true           # the how-to card is up (Space/Enter to start)
var headline := ""             # the briefing's one line: what you're finding out
var steps: Array = []          # the briefing's picture steps: a short caption each
var _note := ""
var _note_good := true
var _note_left := 0.0
var record: Dictionary = {}
var truth: Dictionary = {}
var cracked := false
var rng := RandomNumberGenerator.new()
var tries := 0
var running := false
var best_q := -1.0
var best: Dictionary = {}
var last_q := -1.0
var last: Dictionary = {}
var font: Font

func setup(sample_record: Dictionary, sample_truth: Dictionary) -> Control:
	record = sample_record
	truth = sample_truth
	cracked = not bool(record.get("intact", true))
	return self

func _ready() -> void:
	size = SIZE
	font = ThemeDB.fallback_font
	briefing = true
	queue_redraw()

## The how-to card's gone: the first try starts.
func start_from_briefing() -> void:
	briefing = false
	start_try()

## A word on what you just did, for a moment over the game: right or wrong.
func note(words: String, right: bool) -> void:
	_note = words
	_note_good = right
	_note_left = 1.6
	queue_redraw()

func _process(delta: float) -> void:
	if _note_left > 0.0:
		_note_left -= delta
		if _note_left <= 0.0: queue_redraw()
	if _pushed_left > 0.0:
		_pushed_left -= delta
		if _pushed_left <= 0.0: queue_redraw()

func start_try() -> void:
	tries += 1
	running = true
	rng.seed = hash(int(record.get("id", 0)) * 7919 + tries * 104729 + kind.hash())
	_begin()
	queue_redraw()

## A try is over: its quality and what it showed.
func end_try(quality: float, result: Dictionary) -> void:
	running = false
	last_q = clampf(quality, 0.0, 1.0)
	result["q"] = last_q
	last = result
	if last_q > best_q:
		best_q = last_q
		best = result
	MHAudio.sfx("ui_confirm" if last_q >= .55 else "suit_beep", -4.0)
	tried.emit(last_q, result)
	queue_redraw()

## The words for a read this good: plain, or hedged.
static func certainty(q: float) -> String:
	if q >= .8: return "Sharp read"
	if q >= .55: return "Good read"
	if q >= .3: return "Rough read"
	return "Very rough read"

# ---------- for each instrument ----------

func _begin() -> void:
	pass

func handle(_event: InputEvent) -> bool:
	return false

func step(_delta: float) -> void:
	pass

func _paint() -> void:
	pass

## The instrument's running sound, for the station's synth
## (scripts/lab_station_view.gd): {hz, amp, noise}. Silent unless overridden.
func tone() -> Dictionary:
	return {"hz": 120.0, "amp": 0.0, "noise": 0.0}

## One line under the result: what it means.
func summary(_result: Dictionary) -> String:
	return ""

# ---------- drawing ----------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), BG)
	draw_rect(Rect2(0, 0, SIZE.x, 54), PANEL)
	text(title.to_upper(), Vector2(24, 35), 20, CYAN)
	if briefing:
		_draw_briefing()
		return
	var right := "TRY %d" % tries
	if best_q >= 0.0: right += "   ·   BEST: %s" % certainty(best_q).to_upper()
	text(right, Vector2(SIZE.x - 24 - font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 33), 15, MUTED)
	_paint()
	# What you just did, right or wrong.
	if _note_left > 0.0 and running:
		var w := font.get_string_size(_note, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 36.0
		draw_rect(Rect2(SIZE.x * .5 - w * .5, 66, w, 36), Color(PANEL, .95))
		draw_rect(Rect2(SIZE.x * .5 - w * .5, 66, 5, 36), GOOD if _note_good else AMBER)
		centred(_note, Vector2(SIZE.x * .5, 91), 20, GOOD if _note_good else AMBER)
	# The footer: what to do, or how the try went.
	if running:
		draw_rect(Rect2(0, SIZE.y - 76, SIZE.x, 76), PANEL)
		text(hint, Vector2(24, SIZE.y - 44), 17, TEXT)
		text(("The block is cracked: expect a noisier read.   " if cracked else "") + "Tab: skip this instrument   ·   Esc: step back", Vector2(24, SIZE.y - 18), 14, AMBER if cracked else MUTED)
	else:
		_draw_result()

## Before the first try: what this instrument is for and how to play it.
func _draw_briefing() -> void:
	if not steps.is_empty():
		_draw_picture_briefing()
		return
	var y := 100.0
	text("WHAT YOU'RE FINDING OUT", Vector2(48, y), 14, AMBER)
	y += 30.0
	y = _wrapped(goal, Vector2(48, y), 20, TEXT, SIZE.x - 96.0) + 22.0
	text("HOW", Vector2(48, y), 14, AMBER)
	y += 30.0
	for i in how.size():
		text("%d." % (i + 1), Vector2(48, y), 18, CYAN)
		y = _wrapped(str(how[i]), Vector2(80, y), 18, TEXT, SIZE.x - 128.0) + 10.0
	y += 12.0
	text("A GOOD READ", Vector2(48, y), 14, AMBER)
	y += 30.0
	_wrapped(good + " There's no fail: try as often as you like, and the best read is kept.", Vector2(48, y), 17, MUTED, SIZE.x - 96.0)
	draw_rect(Rect2(0, SIZE.y - 76, SIZE.x, 76), PANEL)
	centred("Space or Enter: start   ·   Tab: skip this instrument   ·   Esc: step back", Vector2(SIZE.x * .5, SIZE.y - 32), 18, CYAN)

## The briefing as pictures (29 Nov playtest: the cards were walls of
## text): one line on what you're finding out, then a drawn panel for each
## step with its keys on the drawn controls, and a short caption.
func _draw_picture_briefing() -> void:
	text("WHAT YOU'RE FINDING OUT", Vector2(40, 92), 13, AMBER)
	_wrapped(headline if not headline.is_empty() else goal, Vector2(40, 118), 19, TEXT, SIZE.x - 80.0)
	var n := steps.size()
	var gap := 20.0
	var w := (SIZE.x - 80.0 - gap * (n - 1)) / n
	for i in n:
		var r := Rect2(40.0 + i * (w + gap), 150, w, 300)
		draw_rect(r, PANEL)
		draw_circle(r.position + Vector2(20, 20), 13.0, CYAN)
		centred(str(i + 1), r.position + Vector2(20, 26), 16, BG)
		_brief_picture(i, Rect2(r.position + Vector2(12, 42), Vector2(r.size.x - 24, 190)))
		_wrapped(str(steps[i]), r.position + Vector2(14, 258), 16, TEXT, r.size.x - 28.0)
	_wrapped("A good read: " + good, Vector2(40, 482), 15, MUTED, SIZE.x - 80.0)
	draw_rect(Rect2(0, SIZE.y - 76, SIZE.x, 76), PANEL)
	centred("Space or Enter: start   ·   Tab: skip this instrument   ·   Esc: step back", Vector2(SIZE.x * .5, SIZE.y - 32), 18, CYAN)

## Each instrument draws its briefing step `i` inside `r` (its own controls,
## small). Nothing by default.
func _brief_picture(_i: int, _r: Rect2) -> void:
	pass

## After a try: how good the read was, as a word and a bar, what it showed,
## and what to press.
func _draw_result() -> void:
	var top := SIZE.y - 150.0
	draw_rect(Rect2(0, top, SIZE.x, 150), Color(PANEL, .97))
	var colour := GOOD if last_q >= .55 else AMBER
	text("THIS TRY", Vector2(24, top + 28), 13, MUTED)
	text(certainty(last_q).to_upper(), Vector2(24, top + 56), 24, colour)
	var bar := Rect2(300, top + 38, 360, 16)
	draw_rect(bar, Color("#0b1317"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * last_q, bar.size.y)), colour)
	for mark: float in [.3, .55, .8]: draw_line(Vector2(bar.position.x + bar.size.x * mark, bar.position.y - 3), Vector2(bar.position.x + bar.size.x * mark, bar.end.y + 3), MUTED, 1.0)
	text("%d%%" % roundi(last_q * 100.0), Vector2(bar.end.x + 14, top + 54), 18, colour)
	if best_q > last_q: text("Best so far: %s (kept)" % certainty(best_q).to_lower(), Vector2(bar.end.x + 80, top + 54), 15, MUTED)
	_wrapped(summary(last), Vector2(24, top + 90), 17, TEXT, SIZE.x - 48.0)
	text("R: try again   ·   Enter: keep the best read and go on   ·   Esc: step back (keeps it)", Vector2(24, SIZE.y - 14), 15, CYAN)

## Words wrapped to a width; returns the baseline after the last line.
func _wrapped(words: String, at: Vector2, font_size: int, colour: Color, width: float) -> float:
	var line := ""
	var y := at.y
	for word in words.split(" "):
		var next := word if line.is_empty() else line + " " + word
		if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width and not line.is_empty():
			text(line, Vector2(at.x, y), font_size, colour)
			y += font_size * 1.35
			line = word
		else:
			line = next
	if not line.is_empty(): text(line, Vector2(at.x, y), font_size, colour)
	return y + font_size * 1.35

# ---------- the instrument's own controls (29 Nov playtest) ----------
# Each game draws its controls on the instrument (a handle, a knob, a switch,
# a row of buttons, a done lever), each with its key on a keycap beside it,
# lit while it's in use: what you're doing, how, and that you're doing it.
# The keys stay whatever suits each instrument best.

var _pushed := ""        # the button last pressed, shown pushed in for a moment
var _pushed_left := 0.0

## Shows a drawn button pushed in for a moment (call when its key is pressed).
func push_button(id: String) -> void:
	_pushed = id
	_pushed_left = .22
	queue_redraw()

## A keycap: the key's name on a small light key. Returns its width.
func keycap(words: String, at: Vector2, lit := false) -> float:
	var w := maxf(22.0, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12.0)
	draw_rect(Rect2(at.x, at.y + 2, w, 20), Color("#56636a"))
	draw_rect(Rect2(at.x, at.y, w, 19), GOOD if lit else Color("#dfe7ea"))
	draw_string(font, at + Vector2(6, 14), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#0b1317"))
	return w

## A labelled control's caption under it, with its key.
func _caption(words: String, key: String, at: Vector2, lit: bool) -> void:
	var w := keycap(key, at, lit)
	text(words, at + Vector2(w + 6, 15), 13, TEXT if lit else MUTED)

## A turning knob: `turn` 0–1 round its scale, lit while it's being turned.
func knob(at: Vector2, turn: float, words: String, key: String, lit := false, r := 20.0) -> void:
	draw_arc(at, r + 7.0, PI * .75, PI * 2.25, 24, Color("#2f6d75"), 2.0)
	draw_circle(at, r, Color("#2c3438"))
	draw_arc(at, r, 0.0, TAU, 28, GOOD if lit else Color("#56636a"), 2.5)
	var a := PI * .75 + clampf(turn, 0.0, 1.0) * PI * 1.5
	draw_line(at, at + Vector2.from_angle(a) * (r - 4.0), AMBER, 3.0)
	_caption(words, key, at + Vector2(-r, r + 12.0), lit)

## A two-way rocker switch: `on` picks the right-hand side.
func rocker(at: Vector2, on: bool, left_words: String, right_words: String, key: String) -> void:
	draw_rect(Rect2(at, Vector2(64, 30)), Color("#2c3438"))
	draw_rect(Rect2(at + Vector2(4 if not on else 34, 4), Vector2(26, 22)), AMBER)
	text(left_words, at + Vector2(0, 46), 12, TEXT if not on else MUTED)
	text(right_words, at + Vector2(34, 46), 12, TEXT if on else MUTED)
	keycap(key, at + Vector2(72, 5))

## A motor's run button: a big lamp-lit button you hold.
func motor(at: Vector2, running_now: bool, words: String, key: String) -> void:
	draw_circle(at, 20.0, Color("#2c3438"))
	draw_circle(at, 14.0, GOOD if running_now else Color("#3d4a50"))
	if running_now: draw_arc(at, 24.0, 0.0, TAU, 28, Color(GOOD, .5), 3.0)
	_caption(words, key, at + Vector2(-20, 32), running_now)

## A row of labelled buttons, each with its number key on it; the one last
## pressed shows pushed in. `ids` and `words` match; `lit` marks one as chosen.
func button_row(at: Vector2, ids: Array, words: Array, keys: Array, w := 120.0, lit := -1) -> void:
	for i in ids.size():
		var down := _pushed == str(ids[i]) and _pushed_left > 0.0
		var p := at + Vector2(i * (w + 8.0), 3.0 if down else 0.0)
		if not down: draw_rect(Rect2(at + Vector2(i * (w + 8.0), 4), Vector2(w, 34)), Color("#1a2226"))
		draw_rect(Rect2(p, Vector2(w, 34)), Color("#36454c") if i != lit else Color(CYAN, .35))
		if down: draw_rect(Rect2(p, Vector2(w, 34)), GOOD, false, 2.0)
		keycap(str(keys[i]), p + Vector2(6, 7), down)
		draw_string(font, p + Vector2(34, 22), str(words[i]), HORIZONTAL_ALIGNMENT_LEFT, w - 38.0, 13, TEXT)

## The done lever: up until you pull it (Enter).
func lever(at: Vector2, key := "Enter", words := "done") -> void:
	var pulled := _pushed == "lever" and _pushed_left > 0.0
	draw_rect(Rect2(at + Vector2(-14, 30), Vector2(28, 14)), Color("#2c3438"))
	var tip := at + (Vector2(18, 26) if pulled else Vector2(0, -6))
	draw_line(at + Vector2(0, 32), tip, Color("#8aa1a8"), 5.0)
	draw_circle(tip, 8.0, AMBER)
	_caption(words, key, at + Vector2(-14, 52), pulled)

## A tool held in the hand (the saw's handle, a lens): its key beside it.
func handle_tag(at: Vector2, key: String, lit := false) -> void:
	keycap(key, at, lit)

func text(words: String, at: Vector2, font_size: int, colour: Color) -> void:
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)

func centred(words: String, at: Vector2, font_size: int, colour: Color) -> void:
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(w * .5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
