extends Node

## The slate's lenses (docs/silent-outposts.md §16, phase 3): the slate held
## low in front of you as a camera, its glass showing the live view ahead
## (a little magnified) with each lens's reading in a strip over it. No hand
## analyser: its jobs are the slate camera's lenses and the corer's counter.
##
## C straight from walking about, never through the slate's menu:
## - tap C: the slate comes up on the lens you used last; tap again lowers it;
## - hold C: the lens wheel over the live view; nudge the mouse at a lens and
##   let go of C to open it;
## - R: the next lens; Esc or Tab: lower it.
## E (or a click) works the lens:
## - Photo: the slate camera's shutter (scripts/slate_camera.gd), as before.
## - Spectrum: hold E on a rock and the trace settles out of the noise as it
##   averages; swing off and it starts again. Done, the nearest reference
##   card lands on it with a rough name, and a lead is logged for the Lab.
## - Scan: E starts and stops. Walk round a scannable object: tracked points
##   stick to the sides you've captured, and the little model in the corner
##   closes its holes. Whole, it's a print file (data/scannables.json).
## - Signal: turn on the spot and strength plots against heading; walk the
##   peak up. E marks the heading on the compass.
## The reading getting better is the progress; Spectrum also fills a ring
## round the aim mark (6 Dec playtest: how long's left wasn't clear).
## The page it draws on is scripts/slate_lens_page.gd. Saved under "lens".

const LENS_PAGE := preload("res://scripts/slate_lens_page.gd")
const LAB_READS := preload("res://scripts/lab_reads.gd")
const SPECTRUM := preload("res://scripts/lab_spectrometer.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const MHFragments := preload("res://scripts/fragments.gd")
const MHItems := preload("res://scripts/items.gd")
const SCANNABLES_PATH := "res://data/scannables.json"

const LENSES := ["photo", "spectrum", "scan", "signal", "thermal"]
const NAMES := {"photo": "PHOTO", "spectrum": "SPECTRUM", "scan": "SCAN", "signal": "SIGNAL", "thermal": "THERMAL"}
const THERMAL := preload("res://scripts/thermal.gd")
const HOLD_FOR_WHEEL := .22      # s: C held this long shows the wheel
const WHEEL_PICK := 40.0         # mouse travel (px) before a lens lights
const FEED_ZOOM := 1.3           # the glass is a little magnified

# Spectrum
const SPEC_BINS := 120
const SPEC_REACH := 30.0
const SPEC_LOOKS := 90           # looks to settle (30 a second: about 3 s)
const SPEC_NOISE := .2
# Scan
const SCAN_FACES := 5            # four sides and the top (or, for tall things, the top seen from close below)
const SCAN_NEED := .7            # s a face has to stay in view to be captured
const SCAN_NEAR := .5
const SCAN_FAR := 9.0
const SCAN_AIM := 14.0           # degrees off the middle of the view
# Signal
const SIG_BINS := 72
const SIG_FLOOR := -120.0        # dBm: the receiver's noise floor
const SIG_SPAN := 60.0           # dB the plot shows above the floor (less the attenuator)
const SIG_FOUND_M := 6.0
const SIG_RESET_M := 25.0        # walk this far and the old plot is cleared
## 6 Dec: what the lens hears, and how it says so without saying what it is.
## Every source has a shape (a working machine's steady carrier, a lost unit's
## slow blip) and a sort within it. Radio only: caves give off none (they're
## for a thermal lens, docs/thermal-lens.md). The lens only ever
## hears the 3 loudest; a source goes quiet once there's nothing left there.
const SIG_HEAR := 3
const FIND_DBM := -62.0          # a machine lying out: faint, close only
const FIND_RANGE_M := 120.0
const SHAPES := ["steady", "blip"]
const SHAPE_WORDS := {"steady": "STEADY", "blip": "BLIP"}
const SHAPE_KNOWN := {"steady": "A WORKING MACHINE", "blip": "A LOST UNIT'S BEACON"}
const SUB_KNOWN := {"stop": "A ROBOT STOP", "stop_hatch": "A ROBOT STOP · SEALED HATCH", "kit": "A MACHINE LYING OUT", "wreck": "A CRASHED UNIT"}
const SUB_LEARN := 2             # stand on this many of a sort and the lens names the sort
const SIG_FACING := 25.0         # degrees: the peak you're facing

var world: Node
var lens := "photo"              # the last one used
var up := false                  # raised as a camera
var wheel := false               # the lens wheel's showing
var wheel_pick := Vector2.ZERO
var page: Control
var _c_down := -1.0              # when C went down (s), or -1
var _c_was_up := false           # C went down with the slate already up
var _e_held := false
var _clock := 0.0

# ---------- what's been learned (saved) ----------
var spec_reads: Dictionary = {}  # rock key -> {rock, words, sol}
var scanned: Dictionary = {}     # scannable id -> sol
var coverage: Dictionary = {}    # scannable id -> [s per face]
var signal_mark := -1.0          # a compass bearing marked from the signal's peak, or -1
var heard: Dictionary = {}       # signal source id -> true once stood on
var thermal_mark := -1.0         # a compass bearing marked on the Thermal lens, or -1
var demod := false               # the demodulator's fitted (equipment bench, file at s02)
var band := "all"                # the shape the wheel's tuned to (with the demodulator)
var shapes_known: Dictionary = {}   # shape -> true once you've stood on one
var subs_found: Dictionary = {}  # sort -> how many you've stood on
## 6 Dec (docs/unlock-map.md): lenses open as you first need them, Photo from
## the start. Not under the new rules (Creative, tests): all open.
var unlocked: Dictionary = {"photo": true}
const LENS_LINES := {
	"signal": ["New lens: Signal", "Something's pinging. Hold C, pick Signal, and turn until it peaks."],
	"scan": ["New lens: Scan", "Hold C, pick Scan, and walk round it to learn how it's made."],
	"thermal": ["New lens: Thermal", "Hold C, pick Thermal. Warm reads amber, cold blue: rock holds the day's heat, dust loses it, and a hole into the ground hardly changes at all."],
	"spectrum": ["New lens: Spectrum", "Hold C, pick Spectrum, and look at the ground to see what it's made of."],
}

func setup(target_world: Node, saved: Dictionary) -> Node:
	world = target_world
	name = "SlateLens"
	add_to_group("slate_lens")
	lens = str(saved.get("lens", "photo"))
	if not LENSES.has(lens): lens = "photo"
	spec_reads = (saved.get("spec_reads", {}) as Dictionary).duplicate(true)
	scanned = (saved.get("scanned", {}) as Dictionary).duplicate(true)
	coverage = (saved.get("coverage", {}) as Dictionary).duplicate(true)
	signal_mark = float(saved.get("signal_mark", -1.0))
	heard = (saved.get("heard", {}) as Dictionary).duplicate(true)
	demod = bool(saved.get("demod", false))
	thermal_mark = float(saved.get("thermal_mark", -1.0))
	band = str(saved.get("band", "all"))
	shapes_known = (saved.get("shapes_known", {}) as Dictionary).duplicate()
	subs_found = (saved.get("subs_found", {}) as Dictionary).duplicate()
	# A save from before staged lenses has them all.
	if saved.has("unlocked"): unlocked = (saved.get("unlocked", {}) as Dictionary).duplicate(true)
	elif not saved.is_empty(): for id in LENSES: unlocked[id] = true
	unlocked["photo"] = true
	_spec_reset()
	_sig_reset()
	return self

func export_state() -> Dictionary:
	return {"lens": lens, "spec_reads": spec_reads.duplicate(true), "scanned": scanned.duplicate(true), "coverage": coverage.duplicate(true), "signal_mark": signal_mark, "heard": heard.duplicate(true), "unlocked": unlocked.duplicate(),
		"demod": demod, "band": band, "thermal_mark": thermal_mark, "shapes_known": shapes_known.duplicate(), "subs_found": subs_found.duplicate()}

func _pda() -> Node:
	return world.get("pda") if world != null else null

func _camera() -> Node:
	return world.get("slate_camera") if world != null else null

func _eye() -> Camera3D:
	return world.player.get_node_or_null("Head/Camera3D") as Camera3D if world != null and world.get("player") != null else null

func _hours() -> float:
	return float(world.builder.simulation().hours_run) if world.get("builder") != null else 0.0

func _sol() -> int:
	return floori(_hours() / 24.0) + 1

func _think(id: String, stage := "start") -> void:
	var notes: Node = world.get("notes")
	if notes != null: notes.think(id, stage)

# ---------- up and down ----------

## Whether the slate can come up as a camera now (as the slate itself).
func can_raise() -> bool:
	var pda := _pda()
	return pda != null and not bool(pda.is_open) and pda.can_open()

func raise(which := "") -> void:
	var pda := _pda()
	if pda == null: return
	if not which.is_empty() and has_lens(which): lens = which
	if not has_lens(lens): lens = "photo"
	if not up:
		if not pda.open_lens(self): return
		up = true
	_enter(lens)

func lower() -> void:
	if not up: return
	var pda := _pda()
	if pda != null and bool(pda.get("lens_mode")): pda.close()
	else: lowered()

## The slate went down (pda.close calls this in lens mode).
func lowered() -> void:
	if not up: return
	up = false
	wheel = false
	_leave(lens)
	_e_held = false

## Whether a lens is open to you yet.
func has_lens(which: String) -> bool:
	return not MHChapterOne.on() or unlocked.has(which)

## A lens opens: a notice and one line in your head.
func unlock(which: String) -> void:
	if unlocked.has(which) or not LENSES.has(which): return
	unlocked[which] = true
	if not MHChapterOne.on(): return
	var line: Array = LENS_LINES.get(which, ["New lens", ""])
	MHNotices.post("valid", str(line[0]), str(line[1]), "log")
	_think("lens_" + which)
	if page != null: page.lens_changed()

## The first time each lens has something to do (checked every few seconds).
func _check_unlocks() -> void:
	if not unlocked.has("signal") and not _sources_in_range().is_empty(): unlock("signal")
	var you: Vector3 = world.player.global_position
	if not unlocked.has("scan"):
		for node in get_tree().get_nodes_in_group("scannable"):
			var n := node as Node3D
			if n != null and n.is_visible_in_tree() and n.global_position.distance_to(you) < 15.0:
				unlock("scan")
				break
	if not unlocked.has("spectrum"):
		var rock := MHItems.carried.any(func(k): return str(k) in ["basalt", "ore", "salt", "silica", "gypsum", "clay", "magnetite", "haematite"])
		if rock or not MHSamples.case_items.is_empty() or not MHSamples.store.is_empty(): unlock("spectrum")

func choose(which: String) -> void:
	if not LENSES.has(which) or which == lens or not has_lens(which): return
	_leave(lens)
	lens = which
	_enter(lens)
	MHAudio.sfx("ui_click", -10.0, 0.0)

func next_lens(step := 1) -> void:
	for k in range(1, LENSES.size()):
		var which: String = LENSES[posmod(LENSES.find(lens) + step * k, LENSES.size())]
		if has_lens(which):
			choose(which)
			return

func _enter(which: String) -> void:
	var camera := _camera()
	if camera != null:
		camera.viewfinder()
		camera.zoom = FEED_ZOOM
	match which:
		"spectrum": _spec_reset()
		"scan": _scan_stop()
		"signal": _sig_reset()
	if page != null: page.lens_changed()

func _leave(which: String) -> void:
	match which:
		"scan": _scan_stop()
	if not up:
		var camera := _camera()
		if camera != null: camera.stop_viewfinder()

## Whether a lens has nothing to read yet (shown dim on the wheel).
func dim(which: String) -> bool:
	if not has_lens(which): return true
	if which == "signal": return _sources_in_range().is_empty()
	if which == "thermal": return false
	return false

## The page drawn on the slate's glass in lens mode.
func make_page() -> Control:
	page = LENS_PAGE.new()
	page.lens_node = self
	return page

# ---------- keys ----------

## C from walking about (the slate isn't up yet).
func _unhandled_input(event: InputEvent) -> void:
	if up or not (event is InputEventKey) or (event as InputEventKey).echo: return
	if not MHInput.pressed(event, "camera_view"): return
	if not can_raise(): return
	_c_down = _clock
	_c_was_up = false
	get_viewport().set_input_as_handled()

## Everything while the slate's up as a camera (scripts/pda.gd routes it here).
## True when it's used (the mouse's look passes through otherwise).
func handle(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.echo: return true
		if MHInput.pressed(event, "camera_view"):
			_c_down = _clock
			_c_was_up = true
			return true
		if (key.physical_keycode == KEY_C or key.keycode == KEY_C) and not key.pressed:
			_c_released()
			return true
		if key.pressed and (key.keycode == KEY_ESCAPE or key.keycode == KEY_TAB):
			lower()
			return true
		if key.pressed and (key.physical_keycode == KEY_R or key.keycode == KEY_R):
			next_lens(-1 if key.shift_pressed else 1)
			return true
		if key.physical_keycode == KEY_E or key.keycode == KEY_E:
			_use(key.pressed)
			return true
		return false   # walking keys: the player polls them
	if event is InputEventMouseMotion and wheel:
		wheel_pick += (event as InputEventMouseMotion).relative
		if wheel_pick.length() > 140.0: wheel_pick = wheel_pick.normalized() * 140.0
		return true
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_use(button.pressed)
			return true
		if button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			lower()
			return true
		if button.pressed and lens == "signal" and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			tune(1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			return true
		if button.pressed and lens == "photo" and _camera() != null:
			if button.button_index == MOUSE_BUTTON_WHEEL_UP: _camera().zoom_by(1); return true
			if button.button_index == MOUSE_BUTTON_WHEEL_DOWN: _camera().zoom = maxf(FEED_ZOOM, float(_camera().zoom) / 1.25); return true
		return button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	if event is InputEventJoypadButton:
		if MHInput.pressed(event, "cancel"): lower()
		elif MHInput.pressed(event, "page_next"): next_lens(1)
		elif MHInput.pressed(event, "page_prev"): next_lens(-1)
		elif (event as InputEventJoypadButton).button_index == JOY_BUTTON_A: _use((event as InputEventJoypadButton).pressed)
		return true
	return false

## The hovered lens on the wheel ("" when the mouse hasn't moved far).
func wheel_hover() -> String:
	if wheel_pick.length() < WHEEL_PICK: return ""
	var angle := wheel_pick.angle()   # 0 right, PI/2 down
	# Photo up, then round clockwise (Spectrum, Scan, Signal, Thermal).
	var index := posmod(roundi((angle + PI / 2.0) / (TAU / LENSES.size())), LENSES.size())
	var which: String = LENSES[index]
	return "" if dim(which) else which

func _c_released() -> void:
	if _c_down < 0.0: return
	var held := _clock - _c_down
	_c_down = -1.0
	if wheel:
		var pick := wheel_hover()
		wheel = false
		if not pick.is_empty(): choose(pick)
		if page != null: page.lens_changed()
		return
	if held < HOLD_FOR_WHEEL:
		if _c_was_up: lower()
		elif not up: raise()

var _listen := 0.0

func _process(delta: float) -> void:
	_clock += delta
	# Now and then: something faint in reach that you haven't found yet
	# comes to mind (a thought, never a marker).
	_listen -= delta
	if _listen <= 0.0 and world != null and world.get("player") != null:
		_listen = 3.0
		_check_unlocks()
		for source in _sources_in_range():
			if str(source.id) == "lost_drone" and not heard.has("lost_drone"): _think("lost_drone")
	# C let go while walking (the key-up isn't routed anywhere else).
	if _c_down >= 0.0 and not up and not Input.is_physical_key_pressed(KEY_C):
		_c_released()
	# Held long enough: the wheel (raising the slate first if it's down).
	if _c_down >= 0.0 and not wheel and _clock - _c_down >= HOLD_FOR_WHEEL and Input.is_physical_key_pressed(KEY_C):
		if not up:
			if not can_raise():
				_c_down = -1.0
				return
			raise()
			_c_was_up = true   # its own release must not lower it again
		wheel = true
		wheel_pick = Vector2.ZERO
		MHAudio.sfx("ui_click", -14.0, 0.0)
	if up and _pda() != null and not bool(_pda().is_open): lowered()
	if not up: return
	if wheel: return
	match lens:
		"spectrum": _spec_tick(delta)
		"scan": _scan_tick(delta)
		"signal": _sig_tick(delta)
		"thermal": _th_tick(delta)

func _use(pressed: bool) -> void:
	_e_held = pressed
	if wheel: return
	match lens:
		"photo":
			if pressed and _camera() != null and _camera().can_take(): _camera().take()
		"scan":
			if pressed: _scan_toggle()
		"signal":
			if pressed: _sig_mark()
		"thermal":
			if pressed: _th_mark()

# ---------- what you're aimed at ----------

## The first thing the middle of the view hits within `reach`: {point, normal, collider} or {}.
func _aim_hit(reach: float) -> Dictionary:
	var eye := _eye()
	if eye == null: return {}
	var from := eye.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - eye.global_basis.z * reach)
	query.exclude = [world.player.get_rid()]
	return world.player.get_world_3d().direct_space_state.intersect_ray(query)

# ---------- Spectrum ----------

var spec_target := {}            # {key, rock, kind, point}
var spec_sum := PackedFloat32Array()
var spec_looks := 0
var spec_done := false
var spec_off := 0.0              # the aim mark stays amber this long after you swung off
var spec_ring_left := 0.0        # how full the ring was when you swung off (it drains)
var spec_words := ""
var spec_ref := ""               # the reference card that landed on it
var _spec_tick_left := 0.0
var _rng := RandomNumberGenerator.new()

func _spec_reset() -> void:
	spec_sum = PackedFloat32Array()
	spec_sum.resize(SPEC_BINS)
	spec_sum.fill(0.0)
	spec_looks = 0
	spec_done = false
	spec_words = ""
	spec_ref = ""

static func wavelength(i: int) -> float:
	return lerpf(.45, 2.55, float(i) / (SPEC_BINS - 1))

## What's under the aim mark: a rock (the site's rocks, a story's placed
## exposure, a cave wall) or the dusty ground. {} if nothing in reach.
func spec_aimed() -> Dictionary:
	var hit := _aim_hit(SPEC_REACH)
	if hit.is_empty(): return {}
	var p: Vector3 = hit.position
	var tools: Node = world.get("sample_tools")
	var rocks: Array = tools.get("_rocks") if tools != null and tools.get("_rocks") != null else []
	var cave := MHCaves.cave_at(p)
	if not cave.is_empty() and (hit.normal as Vector3).y < .7:
		return {"key": "%s:%d,%d" % [cave.id, roundi(p.x / 3.0), roundi(p.z / 3.0)], "rock": MHSamples.rock_at(p), "kind": "rock", "point": p}
	var at := Vector2(p.x, p.z)
	for placed in MHSamples.placed_rocks:
		if (placed as Array).size() > 3 and absf(p.y - float(placed[3])) > 6.0: continue
		if (placed[0] as Vector2).distance_to(at) <= float(placed[1]) + .4:
			return {"key": MHSamples.rock_key(placed[0]), "rock": str(placed[2]), "kind": "rock", "point": p}
	var best: Array = []
	var best_gap := INF
	for rock in rocks:
		var gap := (rock[0] as Vector2).distance_to(at)
		if gap < float(rock[1]) * 1.3 + .4 and gap < best_gap:
			best = rock
			best_gap = gap
	if not best.is_empty():
		var point: Vector2 = best[0]
		var on := Vector3(point.x, MHSiteTerrain.height(point.x, point.y), point.y)
		return {"key": MHSamples.rock_key(point), "rock": MHSamples.rock_at(on), "kind": "rock", "point": p}
	# The ground itself: the dust, which reads the same anywhere.
	if (hit.normal as Vector3).y > .6 and hit.collider != null and not (hit.collider as Node).has_method("interaction_prompt"):
		return {"key": "ground", "rock": "", "kind": "regolith", "point": p}
	return {}

## The real reflectance of what's aimed at (the Lab's truth: the same shapes
## its spectrometer reads).
static func spectrum_truth(target: Dictionary) -> PackedFloat32Array:
	var record := {"id": 0, "kind": str(target.get("kind", "rock")), "rock": str(target.get("rock", "basalt")), "unit": ""}
	var mix: Dictionary = LAB_READS.truth(record).get("mix", {"dust": 1.0})
	var out := PackedFloat32Array()
	out.resize(SPEC_BINS)
	for i in SPEC_BINS: out[i] = SPECTRUM.mix(mix, wavelength(i))
	return out

## How far the reading's got, 0..1 (the ring round the aim mark).
func spec_progress() -> float:
	return 1.0 if spec_done else clampf(float(spec_looks) / float(SPEC_LOOKS), 0.0, 1.0)

## The averaged trace so far (empty before the first look).
func spec_trace() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if spec_looks <= 0: return out
	out.resize(SPEC_BINS)
	for i in SPEC_BINS: out[i] = spec_sum[i] / float(spec_looks)
	return out

## The reference card's own curve, once one has landed.
func spec_ref_curve() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if spec_ref.is_empty(): return out
	out.resize(SPEC_BINS)
	for i in SPEC_BINS: out[i] = SPECTRUM.mix(spec_mix_of(spec_target), wavelength(i))
	return out

static func spec_mix_of(target: Dictionary) -> Dictionary:
	var record := {"id": 0, "kind": str(target.get("kind", "rock")), "rock": str(target.get("rock", "basalt")), "unit": ""}
	return LAB_READS.truth(record).get("mix", {"dust": 1.0})

## The rough name: the strongest component that isn't dust, as a field read.
const SPEC_WORDS := {
	"gypsum": "SULFATE · WATER-BEARING?", "jarosite": "IRON SULFATE · ACID WATER?",
	"clay": "AL CLAY · WATER-ALTERED?", "fe_clay": "FE/MG CLAY · GENTLE WATER?",
	"carbonate": "CARBONATE?", "siderite": "IRON CARBONATE?", "chloride": "ALMOST NOTHING · SALT?",
	"mn_oxide": "DARK, NO DIPS · OXIDE?", "hematite": "IRON OXIDE · HAEMATITE?",
	"olivine": "OLIVINE-RICH · DRY SINCE", "pyroxene": "BASALTIC · PYROXENE", "basalt": "BASALTIC · PYROXENE",
	"perchlorate": "HYDRATED SALT?", "sulfur": "YELLOW EDGE · SULFUR?", "magnetite": "DARK, FLAT · METALLIC?",
	"ice": "WATER ICE", "salty_ice": "SALTY ICE", "dust": "DUST · IRON OXIDE"}

static func spec_answer(target: Dictionary) -> Array:
	var mix := spec_mix_of(target)
	var keys: Array = mix.keys()
	keys.sort_custom(func(a, b): return float(mix[a]) > float(mix[b]))
	var main := "dust"
	for k in keys:
		if str(k) != "dust" or keys.size() == 1:
			main = str(k)
			break
	return [main, str(SPEC_WORDS.get(main, "UNKNOWN"))]

func _spec_tick(delta: float) -> void:
	spec_off = maxf(0.0, spec_off - delta)
	var aimed := spec_aimed()
	if not _e_held:
		# Let go: the trace stays as it is (a finished one stays up).
		if not aimed.is_empty() and spec_target.get("key", "") != aimed.get("key", "") and not spec_done: spec_target = aimed
		return
	if aimed.is_empty() or (not spec_target.is_empty() and str(aimed.key) != str(spec_target.get("key", ""))):
		# Swung off: start again on whatever it's on now.
		if spec_looks > 0 and not spec_done:
			spec_off = .6
			spec_ring_left = spec_progress()
		_spec_reset()
		spec_target = aimed
		return
	if spec_target.is_empty(): spec_target = aimed
	if spec_done: return
	_spec_tick_left -= delta
	var truth := spectrum_truth(spec_target)
	while _spec_tick_left <= 0.0:
		_spec_tick_left += 1.0 / 30.0
		for i in SPEC_BINS: spec_sum[i] += truth[i] + _rng.randfn(0.0, SPEC_NOISE)
		spec_looks += 1
	if spec_looks >= SPEC_LOOKS: _spec_finish()

func _spec_finish() -> void:
	spec_done = true
	var answer := spec_answer(spec_target)
	spec_ref = str(answer[0])
	spec_words = str(answer[1])
	MHAudio.sfx("ui_confirm", -10.0, 0.0)
	var key := str(spec_target.get("key", ""))
	var fresh := not spec_reads.has(key)
	spec_reads[key] = {"rock": str(spec_target.get("rock", "")), "words": spec_words, "sol": _sol()}
	_think("spectrum_lens")
	if str(spec_target.kind) != "rock": return
	# A lead for the Lab: the discovery this rock would be.
	var rock := str(spec_target.rock)
	for d in MHSamples.discoveries():
		if str(d.get("rock", "")) != rock: continue
		var id := str(d.id)
		if MHSamples.found.has(id) or MHSamples.leads.has(id) or str(d.get("lead", "")).is_empty(): break
		MHSamples.leads[id] = _hours()
		MHNotices.post("info", "A lead for the Lab", "%s · chip a sample and the Lab can confirm it." % str(d.lead), "log")
		break
	if fresh and ["gypsum", "jarosite", "fe_clay", "clay", "siderite", "mg_carbonate", "chloride", "mn_oxide"].has(rock): _think("water_story")

# ---------- Scan ----------

var scanning := false
var scan_target: Node3D
var scan_fresh := {}             # face index -> s since captured (the points pop in)
var just_scanned := ""           # the last thing scanned closed (the page's stamp)
var just_scanned_at := -100000   # when (ms)
var _scan_box := {}              # node instance id -> AABB in the node's own space
var _scan_points := {}           # node instance id -> [[Vector3 local, face]]

## What a scan id is, for the page's "PRINT FILE SAVED" line.
func scan_label(id: String) -> String:
	var plan := MHFragments.plan_of(id)
	if not plan.is_empty(): return "%s · %d/%d" % [MHFragments.label(plan), MHFragments.count(plan, scanned), MHFragments.need(plan)]
	return str(scannables_data().get(id, {}).get("name", "OBJECT"))

static func scannables_data() -> Dictionary:
	var f := FileAccess.open(SCANNABLES_PATH, FileAccess.READ)
	if f == null: return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return (d as Dictionary).get("objects", {}) if d is Dictionary else {}

func _scan_toggle() -> void:
	scanning = not scanning
	MHAudio.sfx("ui_click", -8.0, 0.0)
	if not scanning: scan_target = null

func _scan_stop() -> void:
	scanning = false
	scan_target = null

## The scannable nearest the middle of the view, in range, or null.
func scan_aimed() -> Node3D:
	var eye := _eye()
	if eye == null: return null
	var look := -eye.global_basis.z
	var best: Node3D = null
	var best_angle := SCAN_AIM
	for node in get_tree().get_nodes_in_group("scannable"):
		var n := node as Node3D
		if n == null or not n.is_visible_in_tree(): continue
		var centre := scan_centre(n)
		var d := eye.global_position.distance_to(centre)
		if d < SCAN_NEAR or d > SCAN_FAR: continue
		# Aimed at its middle or at its top (looking down on it, or up at a tall one's head).
		var box := scan_box(n)
		var top_at: Vector3 = n.global_transform * Vector3(box.get_center().x, box.end.y, box.get_center().z)
		var angle := minf(rad_to_deg(look.angle_to((centre - eye.global_position).normalized())), rad_to_deg(look.angle_to((top_at - eye.global_position).normalized())))
		if angle < best_angle:
			best_angle = angle
			best = n
	return best

## The object's box in its own space, from its meshes (cached).
func scan_box(n: Node3D) -> AABB:
	var id := n.get_instance_id()
	if _scan_box.has(id): return _scan_box[id]
	var box := AABB()
	var first := true
	var inv := n.global_transform.affine_inverse()
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		if mesh.mesh == null: continue
		var local: AABB = (inv * mesh.global_transform) * mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	if first: box = AABB(Vector3(-.5, 0, -.5), Vector3(1, 1, 1))
	_scan_box[id] = box
	return box

func scan_centre(n: Node3D) -> Vector3:
	return n.global_transform * scan_box(n).get_center()

## Which face you see it from: 0–3 the sides (+x, +z, -x, -z in its own
## space), 4 the top. The top needs you looking down on it from above, or,
## for one taller than you, looking steeply up at its head from close under.
func _scan_face(n: Node3D, eye: Camera3D) -> int:
	var box := scan_box(n)
	var local := n.global_transform.affine_inverse() * eye.global_position
	var top_at: Vector3 = n.global_transform * Vector3(box.get_center().x, box.end.y, box.get_center().z)
	var to_top := top_at - eye.global_position
	var elevation := rad_to_deg(asin(clampf(to_top.normalized().y, -1.0, 1.0)))
	var look := -eye.global_basis.z
	if rad_to_deg(look.angle_to(to_top.normalized())) < 22.0:
		# Close and looking steeply down on it (2 Dec: at -8° a waist-high
		# rack only ever gave its top from a standing eye a few metres off).
		var beside := Vector2(local.x - box.get_center().x, local.z - box.get_center().z).length() < maxf(box.size.x, box.size.z) * .5 + .8
		if eye.global_position.y > top_at.y + .05 and (elevation < -30.0 or beside): return 4
		if eye.global_position.y < top_at.y and elevation > 50.0: return 4
	var rel := Vector2(local.x - box.get_center().x, local.z - box.get_center().z)
	var a := rel.angle()
	return posmod(roundi(a / (PI / 2.0)), 4)

func faces(id: String) -> Array:
	if not coverage.has(id):
		var zeros: Array = []
		zeros.resize(SCAN_FACES)
		zeros.fill(0.0)
		coverage[id] = zeros
	return coverage[id]

## How much of it's captured, 0..1 (each face counts as far as SCAN_NEED).
func scan_progress(id: String) -> float:
	if scanned.has(id): return 1.0
	var have := faces(id)
	var total := 0.0
	for v in have: total += minf(float(v), SCAN_NEED)
	return total / (SCAN_NEED * maxf(1.0, have.size()))

func face_done(id: String, face: int) -> bool:
	return float(faces(id)[face]) >= SCAN_NEED

func _scan_tick(delta: float) -> void:
	for k in scan_fresh.keys(): scan_fresh[k] = float(scan_fresh[k]) + delta
	if not scanning: return
	var eye := _eye()
	scan_target = scan_aimed()
	if scan_target == null or eye == null: return
	var id := str(scan_target.get_meta("scan_id", scan_target.name))
	if scanned.has(id): return
	var face := _scan_face(scan_target, eye)
	var have: Array = faces(id)
	var was := float(have[face]) >= SCAN_NEED
	have[face] = float(have[face]) + delta
	if not was and float(have[face]) >= SCAN_NEED:
		scan_fresh[face] = 0.0
		MHAudio.sfx("ui_click", -14.0, 0.0)
	if have.all(func(v): return float(v) >= SCAN_NEED): _scan_finish(id)

func _scan_finish(id: String) -> void:
	var piece_known := MHFragments.known(MHFragments.plan_of(id))
	scanned[id] = _sol()
	scanning = false
	just_scanned = id
	just_scanned_at = Time.get_ticks_msec()
	if id.begins_with("frag:"):   # slice 6: a piece of a plan, by a robot stop
		MHAudio.sfx("ui_confirm", -1.0, 0.0)
		var r := MHFragments.scanned_piece(id, scanned, piece_known)
		MHNotices.post("valid", "Plan learned" if bool(r.learned) else "Scanned: a piece", MHFragments.line(r), "log")
		var opening: Node = world.get("outposts") if world != null else null
		if opening != null and opening.has_method("say_once"): opening.say_once("oo_first_fragment")
		_think("scan_lens")
		return
	var spec: Dictionary = scannables_data().get(id, {})
	MHAudio.sfx("ui_confirm", -1.0, 0.0)
	MHAudio.sfx("mode_build", -8.0)
	var learned := MHChapterOne.learn_after("scan:" + id)
	if id == "kit_rover_charger":   # 6 Dec: the Garage's dock, scanned by hauler s01
		var garage: Node = world.get("outposts") if world != null else null
		if garage != null and garage.has_method("garage_found"): garage.garage_found()
	if str(spec.get("bench_kit", "")) != "":   # 6 Dec: field kit for the equipment bench (line kits)
		var kit_bench: Node = world.get("equipment_bench") if world != null else null
		if kit_bench != null: kit_bench.learn_kit(str(spec.bench_kit))
	if str(spec.get("mk2", "")) != "":   # 6 Dec: a robot's Mk II machine (scripts/machine_tiers.gd)
		var tiers: Node = world.get("machine_tiers") if world != null else null
		if tiers != null: tiers.learn(str(spec.mk2))
	if id == "habrover_wreck":   # 6 Dec: the HabRover's parts at the Workshop's bench
		var bench: Node = world.get("equipment_bench") if world != null else null
		if bench != null: bench.learn_parts()
	if id == "buggy_wreck":   # loop slice 4: Castle on the Garage
		var opening: Node = world.get("outposts") if world != null else null
		if opening != null and opening.has_method("wreck_scanned"): opening.wreck_scanned()
	var what := str(spec.get("name", id.capitalize()))
	var parts: Array = spec.get("parts", [])
	var text := "%s: a print file for its frame." % what
	if not learned.is_empty(): text = "%s · print file: %s." % [what, ", ".join(learned.map(func(p): return MHChapterOne.label(str(p))))]
	if not parts.is_empty(): text += " Inside: %s (salvage, not printed)." % ", ".join(parts)
	MHNotices.post("valid", "Scanned", text, "log")
	_think("scan_lens")

## For the page: tracked points on the captured faces, in world space, with
## each face's age (s since captured). [[Vector3, face, fresh]]
func scan_points(n: Node3D) -> Array:
	var id := n.get_instance_id()
	if not _scan_points.has(id):
		var box := scan_box(n)
		var pts: Array = []
		var r := RandomNumberGenerator.new()
		r.seed = id
		for face in SCAN_FACES:
			for k in 26:
				var u := r.randf()
				var v := r.randf()
				var p := box.position
				match face:
					0: p += Vector3(box.size.x, v * box.size.y, u * box.size.z)
					1: p += Vector3(u * box.size.x, v * box.size.y, box.size.z)
					2: p += Vector3(0, v * box.size.y, u * box.size.z)
					3: p += Vector3(u * box.size.x, v * box.size.y, 0)
					4: p += Vector3(u * box.size.x, box.size.y, v * box.size.z)
				pts.append([p, face])
		_scan_points[id] = pts
	var out: Array = []
	var sid := str(n.get_meta("scan_id", n.name))
	for entry in _scan_points[id]:
		var face: int = entry[1]
		if face_done(sid, face) or scanned.has(sid): out.append([n.global_transform * (entry[0] as Vector3), face, float(scan_fresh.get(face, 9.0))])
	return out

## The box's eight corners, in world space (for the mesh lines).
func scan_corners(n: Node3D) -> Array:
	var box := scan_box(n)
	var out: Array = []
	for i in 8: out.append(n.global_transform * box.get_endpoint(i))
	return out

# ---------- Signal ----------

var sig_plot := PackedFloat32Array()   # dBm per heading bin, or -999 not yet heard
var sig_att := 0                       # dB the attenuator's taken off (0, 10, 20, 30)
var sig_now := SIG_FLOOR
var sig_heading := 0.0
var _sig_from := Vector3.INF

func _sig_reset() -> void:
	sig_plot = PackedFloat32Array()
	sig_plot.resize(SIG_BINS)
	sig_plot.fill(-999.0)
	_sig_from = Vector3.INF

## Everything still calling, in reach: [{id, name, at, power, range, shape,
## sort, found_m, node}]. Beacons and robots (the "signal_source" group), and
## the machines lying out that you haven't scanned.
func _sources_in_range(you := Vector3.INF) -> Array:
	var out: Array = []
	if you == Vector3.INF: you = world.player.global_position if world != null and world.get("player") != null else Vector3.ZERO
	var near := func(at: Vector3, reach: float) -> bool: return Vector2(at.x - you.x, at.z - you.z).length() <= reach
	for node in get_tree().get_nodes_in_group("signal_source"):
		var n := node as Node3D
		if n == null or bool(n.get_meta("signal_off", false)): continue
		var reach := float(n.get_meta("signal_range", 800.0))
		if not near.call(n.global_position, reach): continue
		out.append({"id": str(n.get_meta("signal_id", n.name)), "name": str(n.get_meta("signal_name", "Beacon")), "at": n.global_position, "power": float(n.get_meta("signal_power", -20.0)), "range": reach,
			"shape": str(n.get_meta("signal_shape", "steady")), "sort": str(n.get_meta("signal_sub", "stop")), "found_m": SIG_FOUND_M, "node": n})
	for node in get_tree().get_nodes_in_group("scannable"):
		var n := node as Node3D
		if n == null or not n.is_visible_in_tree(): continue
		var id := str(n.get_meta("scan_id", ""))
		if not id.begins_with("kit_") or scanned.has(id) or not near.call(n.global_position, FIND_RANGE_M): continue
		out.append({"id": "find:" + id, "name": str(n.get_meta("scan_name", "Machine")), "at": n.global_position, "power": FIND_DBM, "range": FIND_RANGE_M,
			"shape": "steady", "sort": "kit", "found_m": SIG_FOUND_M, "node": n})
	return out

## What the lens actually hears from `you`: the 3 loudest (as the antenna
## would hear them all round), only the tuned shape if it's tuned. At most one
## machine lying out among them, so a faint one close by never drowns the
## far beacons that lead you on.
func heard_now(you := Vector3.INF) -> Array:
	if you == Vector3.INF: you = world.player.global_position if world != null and world.get("player") != null else Vector3.ZERO
	var out: Array = []
	for s in _sources_in_range(you):
		if demod and band != "all" and str(s.shape) != band: continue
		var off: Vector3 = (s.at as Vector3) - you
		s["rx"] = float(s.power) - 20.0 * log(maxf(1.0, Vector2(off.x, off.z).length())) / log(10.0)
		out.append(s)
	out.sort_custom(func(a, b): return float(a.rx) > float(b.rx))
	var kept: Array = []
	var finds := 0
	for s in out:
		if str(s.sort) == "kit":
			if finds >= 1: continue
			finds += 1
		kept.append(s)
		if kept.size() >= SIG_HEAR: break
	return kept

## The peak you're facing: {shape, sort, dy, words, height_words} or {}.
## Above or below always; the shape with the demodulator; its name once learned.
func sig_facing(you := Vector3.INF, heading := -1.0) -> Dictionary:
	if you == Vector3.INF: you = world.player.global_position if world != null and world.get("player") != null else Vector3.ZERO
	if heading < 0.0: heading = sig_heading
	var best := {}
	for s in heard_now(you):
		var off: Vector3 = (s.at as Vector3) - you
		var d := Vector2(off.x, off.z).length()
		var bearing := wrapf(rad_to_deg(atan2(off.x, -off.z)), 0.0, 360.0)
		if d > float(s.found_m) and absf(wrapf(bearing - heading, -180.0, 180.0)) > SIG_FACING: continue
		best = s
		break   # loudest first
	if best.is_empty(): return {}
	var dy := (best.at as Vector3).y - you.y
	var out := {"shape": str(best.shape), "sort": str(best.sort), "dy": dy, "height_words": height_words(dy), "words": ""}
	if demod:
		var shape := str(best.shape)
		out.words = str(SHAPE_WORDS.get(shape, ""))
		if int(subs_found.get(str(best.sort), 0)) >= SUB_LEARN: out.words += " · " + str(SUB_KNOWN.get(str(best.sort), ""))
		elif shapes_known.has(shape): out.words += " · " + str(SHAPE_KNOWN.get(shape, ""))
	return out

static func height_words(dy: float) -> String:
	if dy > 30.0: return "WELL ABOVE YOU"
	if dy > 6.0: return "ABOVE YOU"
	if dy < -30.0: return "DEEP BELOW"
	if dy < -6.0: return "BELOW YOU"
	return "LEVEL"

## The wheel (with the demodulator): All, then each shape you've learned.
func bands() -> Array:
	var out: Array = ["all"]
	if demod:
		for shape in SHAPES:
			if shapes_known.has(shape): out.append(shape)
	return out

func tune(step: int) -> void:
	var all := bands()
	if all.size() < 2: return
	band = all[posmod(all.find(band) + step, all.size())] if all.has(band) else "all"
	sig_plot.fill(-999.0)
	MHAudio.sfx("ui_click", -10.0, 0.0)

## Stood on a source: the lens learns its shape, and after a few, its sort.
func _learn_source(s: Dictionary) -> void:
	var shape := str(s.get("shape", ""))
	var sort := str(s.get("sort", ""))
	if not shape.is_empty() and not shapes_known.has(shape):
		shapes_known[shape] = true
		if demod: MHNotices.post("valid", "Signal learned: " + str(SHAPE_WORDS[shape]).to_lower(), "That shape is %s. The lens names it from now on." % str(SHAPE_KNOWN.get(shape, "")).to_lower(), "log")
	if sort.is_empty(): return
	subs_found[sort] = int(subs_found.get(sort, 0)) + 1
	if demod and int(subs_found[sort]) == SUB_LEARN:
		MHNotices.post("valid", "Signal learned", "You can tell %s from its signal now." % str(SUB_KNOWN.get(sort, "it")).to_lower(), "log")

## Strength (dBm) facing `heading` (compass degrees) from `you`: each source's
## power less the spreading loss, times the slate's directional antenna.
func strength(you: Vector3, heading: float) -> float:
	var total := pow(10.0, SIG_FLOOR / 10.0)
	for s in heard_now(you):
		var off: Vector3 = (s.at as Vector3) - you
		var d := maxf(1.0, Vector2(off.x, off.z).length())
		var bearing := wrapf(rad_to_deg(atan2(off.x, -off.z)), 0.0, 360.0)
		var miss := absf(wrapf(bearing - heading, -180.0, 180.0))
		# A patch antenna: about 25° to its half-power points, -20 dB at the back;
		# stood right on it the pattern doesn't matter.
		var gain := -20.0 * (1.0 - exp(-pow(miss / 32.0, 2.0)))
		if d < SIG_FOUND_M * 2.0: gain *= d / (SIG_FOUND_M * 2.0)
		var dbm := float(s.power) - 20.0 * log(d) / log(10.0) + gain
		total += pow(10.0, dbm / 10.0)
	return 10.0 * log(total) / log(10.0)

func compass_heading() -> float:
	var eye := _eye()
	if eye == null: return 0.0
	var look := -eye.global_basis.z
	return wrapf(rad_to_deg(atan2(look.x, -look.z)), 0.0, 360.0)

func _sig_tick(_delta: float) -> void:
	var you: Vector3 = world.player.global_position
	if _sig_from == Vector3.INF or Vector2(you.x - _sig_from.x, you.z - _sig_from.z).length() > SIG_RESET_M:
		sig_plot.fill(-999.0)
		_sig_from = you
	sig_heading = compass_heading()
	sig_now = strength(you, sig_heading) + _rng.randfn(0.0, .8)
	var bin := posmod(roundi(sig_heading / (360.0 / SIG_BINS)), SIG_BINS)
	sig_plot[bin] = sig_now
	# Topped out: the attenuator clicks down a step.
	var top := SIG_FLOOR + SIG_SPAN + sig_att
	if sig_now > top - 2.0 and sig_att < 30:
		sig_att += 10
		MHAudio.sfx("ui_click", -10.0, 0.0)
	# Stood on a source: strong all round.
	for s in heard_now(you):
		var off: Vector3 = (s.at as Vector3) - you
		if Vector2(off.x, off.z).length() < float(s.found_m) and not heard.has(str(s.id)):
			heard[str(s.id)] = _sol()
			_learn_source(s)
			MHAudio.sfx("ui_confirm", -6.0, 0.0)
			MHNotices.post("valid", "On it", "%s: strong at every heading. It's right here." % str(s.name), "log")
			var n: Node = s.node
			if n != null and n.has_method("signal_found"): n.signal_found()

func _sig_mark() -> void:
	if _sources_in_range().is_empty(): return
	# The heading with the strongest reading on the plot.
	var best := -1
	for i in SIG_BINS:
		if sig_plot[i] > -900.0 and (best < 0 or sig_plot[i] > sig_plot[best]): best = i
	if best < 0: return
	signal_mark = best * (360.0 / SIG_BINS)
	MHAudio.sfx("place", -8.0)
	MHNotices.post("info", "Heading marked", "The peak's at %d°: on your compass as SIG." % roundi(signal_mark), "log")
	_think("signal_lens")

## For the compass (scripts/explore_hud.gd): the heading you marked.
func compass_markers(_you: Vector3) -> Array:
	var out: Array = []
	if signal_mark >= 0.0: out.append({"bearing": signal_mark, "label": "SIG", "always": true, "distance": -1.0})   # a heading, not a place: no distance
	if thermal_mark >= 0.0: out.append({"bearing": thermal_mark, "label": "IR", "always": true, "distance": -1.0})
	return out

# ---------- Thermal (docs/thermal-lens.md) ----------

const TH_REACH := 1500.0         # cave openings this far (in sight)
const TH_EVERY := .25            # s between fresh looks
const TH_DISTS := [8.0, 14.0, 22.0, 34.0, 50.0, 75.0, 110.0, 160.0]
const TH_SPREAD := 36.0          # degrees either side of where you face
const TH_STEP := 8.0

var th_ref := 0.0                # the ground at your feet (°C)
var th_aim := NAN                # what the aim mark reads (°C)
var th_samples: Array = []       # the ground ahead [{at, d}] (d: °C off th_ref)
var th_features: Array = []      # what stands out [{id, at, d, kind}]
var th_cracks: Array = []        # the heart's cracks close by [Vector3]
var _th_left := 0.0

func th_hour() -> float:
	return float(MHGame.sol_hour)

## Seeing a hole from here: no ground in the way.
func _th_in_sight(from: Vector3, at: Vector3) -> bool:
	if world == null or world.get("player") == null or not world.player.is_inside_tree() or not world.player.has_method("get_rid"): return true
	var to := at + Vector3(0, 1.5, 0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [world.player.get_rid()]
	var hit: Dictionary = world.player.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(from) > from.distance_to(to) * .97

## A fresh look from `you` facing `heading` (compass degrees).
func th_look(you: Vector3, heading: float, eye := Vector3.INF) -> void:
	var hour := th_hour()
	var in_cave := not MHCaves.cave_at(you).is_empty() and you.y < MHSiteTerrain.height(you.x, you.z) - 2.0
	th_ref = THERMAL.cave_air(you) if in_cave else THERMAL.ground(you, hour)
	th_samples.clear()
	th_features.clear()
	th_cracks.clear()
	if in_cave: return
	var a := -TH_SPREAD
	while a <= TH_SPREAD + .01:
		var dir := deg_to_rad(heading + a)
		for d in TH_DISTS:
			var p := Vector2(you.x + sin(dir) * d, you.z - cos(dir) * d)
			var at := Vector3(p.x, MHSiteTerrain.height(p.x, p.y), p.y)
			th_samples.append({"at": at, "d": THERMAL.ground(at, hour) - th_ref})
		a += TH_STEP
	if eye == Vector3.INF: eye = you + Vector3(0, 1.6, 0)
	for o in THERMAL.cave_openings(you, TH_REACH):
		if Vector2(o.at.x - you.x, o.at.z - you.z).length() > 60.0 and not _th_in_sight(eye, o.at): continue
		th_features.append({"id": o.id, "at": o.at, "kind": o.kind, "radius": o.radius, "d": THERMAL.CAVE_T - th_ref})
	for node in get_tree().get_nodes_in_group("outcrop"):
		var n := node as Node3D
		if n == null or Vector2(n.global_position.x - you.x, n.global_position.z - you.z).length() > 200.0: continue
		th_features.append({"id": "outcrop:" + str(n.name), "at": n.global_position + Vector3(0, .6, 0), "kind": "outcrop", "radius": 1.5, "d": THERMAL.curve("rock", hour) - th_ref})
	for line in THERMAL.cracks():
		for q in (line as PackedVector3Array):
			if Vector2(q.x - you.x, q.z - you.z).length() <= THERMAL.CRACK_SEEN_M: th_cracks.append(q)

## How much the heart's cracks show: plain at night, all but lost by day.
func th_crack_seen() -> float:
	return lerpf(1.0, .15, clampf(MHGame.solar_irradiance(th_hour()) * 2.0, 0.0, 1.0))

func _th_tick(delta: float) -> void:
	_th_left -= delta
	if _th_left > 0.0: return
	_th_left = TH_EVERY
	var eye := _eye()
	th_look(world.player.global_position, compass_heading(), eye.global_position if eye != null else Vector3.INF)
	var hit := _aim_hit(400.0)
	if hit.is_empty(): th_aim = NAN
	else:
		var p: Vector3 = hit.position
		var hour := th_hour()
		var n := hit.collider as Node
		if n != null and (n.is_in_group("outcrop") or (n.get_parent() != null and n.get_parent().is_in_group("outcrop"))): th_aim = THERMAL.curve("rock", hour)
		elif not MHCaves.cave_at(p).is_empty() and p.y < MHSiteTerrain.height(p.x, p.z) - 1.0: th_aim = THERMAL.cave_air(p)
		else: th_aim = THERMAL.ground(p, hour)

## The opening you're facing (within 10°): {id, at, d, kind, height_words} or {}.
func th_facing(you := Vector3.INF, heading := -1.0) -> Dictionary:
	if you == Vector3.INF: you = world.player.global_position
	if heading < 0.0: heading = compass_heading()
	var best := {}
	var best_miss := 10.0
	for f in th_features:
		if str(f.kind) == "outcrop": continue
		var off: Vector3 = (f.at as Vector3) - you
		var miss := absf(wrapf(rad_to_deg(atan2(off.x, -off.z)) - heading, -180.0, 180.0))
		if miss < best_miss:
			best_miss = miss
			best = f.duplicate()
			best["height_words"] = height_words(off.y)
	return best

func _th_mark() -> void:
	thermal_mark = compass_heading()
	MHAudio.sfx("place", -8.0)
	MHNotices.post("info", "Heading marked", "%d°: on your compass as IR." % roundi(thermal_mark), "log")
