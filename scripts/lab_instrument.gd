extends Control

## Base for the Lab's instrument games (docs/lab-minigames.md): the core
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
	start_try()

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
	var right := "TRY %d" % tries
	if best_q >= 0.0: right += "   ·   BEST: %s" % certainty(best_q).to_upper()
	text(right, Vector2(SIZE.x - 24 - font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 33), 15, MUTED)
	_paint()
	# The footer: what to do, or how the try went.
	draw_rect(Rect2(0, SIZE.y - 76, SIZE.x, 76), PANEL)
	if running:
		text(hint, Vector2(24, SIZE.y - 44), 17, TEXT)
		text(("The block is cracked: expect a noisier read.   " if cracked else "") + "Tab: skip this instrument   ·   Esc: step back", Vector2(24, SIZE.y - 18), 14, AMBER if cracked else MUTED)
	else:
		text("%s.  %s" % [certainty(last_q), summary(last)], Vector2(24, SIZE.y - 46), 17, GOOD if last_q >= .55 else AMBER)
		text("R: try again   ·   Enter: keep the best read   ·   Esc: step back (keeps it)", Vector2(24, SIZE.y - 18), 15, MUTED)

func text(words: String, at: Vector2, font_size: int, colour: Color) -> void:
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)

func centred(words: String, at: Vector2, font_size: int, colour: Color) -> void:
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(w * .5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
