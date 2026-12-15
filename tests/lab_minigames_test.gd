extends SceneTree

# The Lab's instrument games (docs/archive/design-notes/lab-minigames.md): each one played well
# gives a sharp read and played badly a rough one, never a fail, with tries
# unlimited; a cracked block reads noisier; the stations' own reads are
# rough; and a hand run's reads come out as words that change play (an
# intake's litres, perchlorate, a lead, a mark on the Map).
# Run with: godot --headless --path . --script res://tests/lab_minigames_test.gd
const LAB_READS := preload("res://scripts/lab_reads.gd")
const DISPLAY := preload("res://scripts/sample_display.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e

func _game(id: String, record: Dictionary) -> Control:
	var game: Control = LAB_READS.make_game(id, record)
	root.add_child(game)
	await process_frame
	game.start_from_briefing()   # past its how-to card
	return game

func _initialize() -> void:
	MHSamples.reset()
	var tube := {"id": 3, "kind": "ice_core", "unit": "tube_ice", "purity": .9, "intact": true, "rx": -1220.0, "rz": 1173.0, "x": 180.0, "z": 173.0, "sol": 3, "hours": 50.0}
	var band := {"id": 4, "kind": "ice_core", "unit": "pit_ice_band", "purity": .45, "intact": false, "rx": -1050.0, "rz": 1348.0, "x": 350.0, "z": 348.0, "sol": 3, "hours": 50.0}
	var basalt := {"id": 5, "kind": "rock", "rock": "basalt", "unit": "plains_basalt"}
	var soil := {"id": 6, "kind": "regolith", "unit": "plains_basalt"}
	# Which games each station runs.
	_check(LAB_READS.instruments("rock_saw", tube) == ["core"], "the saw's light table reads ice")
	_check(LAB_READS.instruments("rock_saw", basalt).is_empty(), "plain basalt has no layers to read")
	_check(LAB_READS.instruments("spectrometer", tube) == ["spectrum"] and LAB_READS.instruments("bake_oven", tube) == ["oven"], "ice gets the spectrum, then the oven at its own station")
	_check(LAB_READS.instruments("bake_oven", basalt).is_empty(), "a plain rock has nothing to bake out")
	_check(MHSamples.KIND_STEPS.ice_core == ["rock_saw", "spectrometer", "bake_oven"], "ice goes saw, spectrometer, oven")
	_check(LAB_READS.instruments("microscope_station", soil) == ["micro"], "soil goes under the microscope")

	# Rock saw (29 Nov rework): a cut, logging each layer, then matching the pit wall.
	var core: Control = await _game("core", tube)
	_check(core.phase == "saw", "it starts with the saw")
	core.phase = "log"   # the cut itself is hand work
	for i in core.truth.bands.size():
		core.cursor = float(core.truth.bands[i].x)
		core.handle(_key(KEY_1 + core.TYPES.find(str(core.types[i]))))
	core.handle(_key(KEY_ENTER))
	_check(core.phase == "match", "Enter ends the log and starts the match")
	core.slide = core.wall_at
	core.handle(_key(KEY_ENTER))
	_check(core.best_q > .9, "a careful log, tied to the wall, is a sharp read (%.2f)" % core.best_q)
	_check(int(core.best.storms) == 2 and bool(core.best.tied), "it finds the tube ice's two storm layers and ties to the wall")
	core.start_try()
	_check(core.tries == 2 and core.running and core.phase == "saw", "try again as often as you like")
	core.phase = "match"
	core.handle(_key(KEY_ENTER))
	_check(core.last_q < .4 and core.best_q > .9, "a rushed try reads little, and the best read stays")
	core.queue_free()

	# Microscope (29 Nov rework): grind the slide to 0.03 mm, then point-count.
	var micro: Control = await _game("micro", basalt)
	_check(micro.phase == "grind" and micro.thickness > 60.0, "the slide starts thick")
	micro.thickness = micro.RIGHT_UM
	micro.handle(_key(KEY_ENTER))
	_check(micro.phase == "count", "Enter ends the grind and starts the count")
	while micro.running:
		var g: Dictionary = micro.grains[micro.targets[micro.named.size()]]
		micro.handle(_key(KEY_6 if micro._plucked(g) else KEY_1 + micro.MINERALS.find(str(g.mineral))))
	_check(is_equal_approx(micro.best_q, 1.0), "a well-ground slide counted right is a sharp read")
	_check(not micro.best.modes.is_empty(), "the count gives the rock's make-up")
	_check(str(micro.best.origin).contains("lava"), "basalt reads as a lava flow")
	micro.queue_free()

	# Spectrometer: a slow sweep and the right mix.
	var spec: Control = await _game("spectrum", tube)
	while spec.detector < 1.0:
		spec._moved = .01
		spec.step(.05)
	for id in spec.truth.mix: spec.amounts[id] = float(spec.truth.mix[id])
	spec.handle(_key(KEY_ENTER))
	_check(spec.best_q > .75, "the right mix on a slow sweep matches (%.2f)" % spec.best_q)
	_check(absf(float(spec.best.ice) - .9) < .03, "and reads the tube ice about 90%% pure (%.2f)" % float(spec.best.ice))
	spec.queue_free()
	# A cracked block is noisier, so the same play reads less sharply.
	var cracked: Control = await _game("spectrum", band)
	while cracked.detector < 1.0:
		cracked._moved = .01
		cracked.step(.05)
	for id in cracked.truth.mix: cracked.amounts[id] = float(cracked.truth.mix[id])
	cracked.handle(_key(KEY_ENTER))
	_check(cracked.best_q < .95 and cracked.best_q > .2, "a cracked block's read is noisier but still a read (%.2f)" % cracked.best_q)
	cracked.queue_free()

	# Oven: slow near each peak, catch them all; fast smears.
	var oven: Control = await _game("oven", band)
	var gases: Array = oven.truth.peaks.map(func(p): return str(p.gas))
	_check(gases.has("perchlorate"), "the pit's band holds perchlorate")
	# Oven (29 Nov rework): pick a ramp, bake, then read the traces.
	_check(oven.phase == "ramp", "it starts with the heating rate")
	oven.handle(_key(KEY_2))
	oven.handle(_key(KEY_ENTER))
	oven.handle(_key(KEY_SPACE))
	_check(oven.phase == "read", "Space skips the bake to the reading")
	for p in oven.truth.peaks:
		oven.cursor = float(oven.shown(p).t)
		oven.handle(_key(KEY_1 + oven.ORDER.find(str(p.gas))))
	oven.handle(_key(KEY_ENTER))
	_check(oven.best_q > .9, "every hump labelled right is a sharp read (%.2f)" % oven.best_q)
	_check(str(oven.best.ramp) == "medium", "the read keeps its ramp")
	oven.queue_free()
	_check(not LAB_READS.truth(tube).peaks.any(func(p): return str(p.gas) == "perchlorate"), "the tube ice is clean of perchlorate")

	# A hand run's reads become words that change play.
	var record := tube.duplicate(true)
	MHSamples.store.append(record)
	MHSamples.hand = {"sample": int(record.id), "bench": "b", "done": ["rock_saw", "microscope_station", "spectrometer"], "reads": {}}
	MHSamples.keep_reads({"spectrum": {"q": .9, "ice": .9, "salty": false, "spread": .05, "shares": {"ice": .9, "dust": .1}}, "core": {"q": .95, "bands": 14, "spread": 1, "storms": 2}, "oven": {"q": .9, "gases": ["water"], "of": 1}})
	var said: Array = MHSamples.finish_hand(10.0)
	var words := " ".join(said.map(func(m): return str(m.get("text", ""))))
	_check(words.contains("An intake on this ice would give about"), "the purity read gives an intake's water")
	_check(words.contains("fit to drink"), "no perchlorate: drinkable")
	_check(words.contains("canyon"), "a storm band points to the canyon walls")
	_check(not LAB_READS.pending_marks.is_empty(), "proven ice goes on the Map")
	LAB_READS.pending_marks.clear()
	# Read again by hand: a sharper read replaces the old one, a worse one doesn't.
	_check(MHSamples.start_hand("b", int(record.id)).is_empty(), "an analysed sample can be read again by hand")
	MHSamples.hand.done = ["rock_saw", "microscope_station", "spectrometer"]
	MHSamples.keep_reads({"spectrum": {"q": .97, "ice": .91, "salty": false, "spread": .04, "shares": {"ice": .91, "dust": .09}}, "core": {"q": .3, "bands": 9, "spread": 4, "storms": 0}})
	MHSamples.finish_hand(11.0)
	_check(is_equal_approx(float(record.reads.spectrum.q), .97) and is_equal_approx(float(record.reads.core.q), .95), "the sharper read wins each time")
	LAB_READS.pending_marks.clear()
	# Each running instrument has a sound.
	var hum: Control = await _game("oven", band)
	hum.start_bake()
	for i in 20: hum.step(.05)
	_check(float(hum.tone().amp) > .03, "the oven hums as it heats")
	hum.queue_free()
	# The bench on its own: rough reads, and the faint things missed.
	var auto := band.duplicate(true)
	MHSamples.store.append(auto)
	var bench_said: Array = MHSamples.finish_analysis(auto, 12.0, MHSamples.CHAIN)
	_check(float(auto.reads.spectrum.q) < .5 and float(auto.reads.oven.q) < .5, "a bench's own reads are rough")
	_check(" ".join(bench_said.map(func(m): return str(m.get("text", "")))).contains("Perchlorate"), "but it still flags the perchlorate")
	LAB_READS.pending_marks.clear()
	# The display case: analysed samples on its shelves, discoveries on top.
	var shown: Array = DISPLAY.layout()
	_check(shown.size() == MHSamples.store.filter(func(r): return bool(r.get("analysed", false))).size(), "every analysed sample stands in the case")
	MHSamples.found["clean_tube_ice"] = {"hours": 11.0, "sol": 1, "sample": int(record.id), "replied": false}
	var top: Array = DISPLAY.layout().filter(func(e): return int(e.shelf) == DISPLAY.SHELVES.size() - 1)
	_check(top.any(func(e): return int(e.record.id) == int(record.id)), "the sample that proved a discovery goes on the top shelf (%s, found %s)" % [str(top.map(func(e): return int(e.record.id))), str(MHSamples.found.keys())])
	_check(DISPLAY.read_lines(record).size() >= 2 and str(DISPLAY.read_lines(record)[0]).contains("sharp read"), "its card lists each read and how sure it is")
	MHSamples.found.erase("clean_tube_ice")
	if failures == 0: print("Lab minigames test passed: the four games read sharp when played well and rough when rushed, tries are unlimited, a cracked block is noisier, the benches' own reads are rough, a hand run gives an intake's water, drinkability, a canyon lead and a Map mark, the oven is its own station, and the display case shows analysed samples with discoveries on top.")
	quit(1 if failures > 0 else 0)
