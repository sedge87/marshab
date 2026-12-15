extends RefCounted

## What the Lab's instruments read in a sample (docs/archive/design-notes/lab-minigames.md):
## each sample's truth (its bands, grains, spectrum and gases, from what it
## is and where it came from), which instrument games each station runs, the
## rough read a station gives by itself, and what a read means: words, and
## what it changes (an intake's water, the washer, leads, a mark on the Map).
## Reads live on the sample record as reads: {instrument: {q, ...}}; a new
## read replaces an old one only if it's sharper.

const CORE := preload("res://scripts/lab_core_reader.gd")
const MICRO := preload("res://scripts/lab_microscope.gd")
const SPECTRUM := preload("res://scripts/lab_spectrometer.gd")
const OVEN := preload("res://scripts/lab_oven.gd")
const MHResources := preload("res://scripts/mh_resources.gd")
const AUTO_Q := .4                 # a station on its own: a rough read
const LAYERED_ROCKS := ["sandstone", "mudstone", "conglomerate", "gypsum"]
const LAYERED_UNITS := ["canyon_layers", "mound_sulfates", "crater_lakebed", "delta_clays"]
const YEARS_PER_CYCLE := 120000.0  # Mars's tilt cycle, roughly
## Rocks the oven reads too (phase 3, the water story): their gases tell them apart.
const OVEN_ROCKS := ["gypsum", "jarosite", "siderite", "mg_carbonate", "chloride", "mn_oxide", "fe_clay", "clay", "mudstone"]

## Marks for the Map from reads (proven ice): [{id, kind, at (region m), name}].
static var pending_marks: Array = []

static func layered(record: Dictionary) -> bool:
	return str(record.get("kind", "")) == "rock" and (LAYERED_ROCKS.has(str(record.get("rock", ""))) or LAYERED_UNITS.has(str(record.get("unit", ""))))

## The instrument games a station runs for this sample, in order (ids).
static func instruments(station: String, record: Dictionary) -> Array:
	var kind := str(record.get("kind", ""))
	match station:
		"rock_saw": return ["core"] if kind == "ice_core" or layered(record) else []
		"microscope_station": return ["micro"] if kind in ["rock", "regolith"] else []
		"spectrometer": return ["spectrum"]
		"bake_oven": return ["oven"] if kind in ["ice_core", "regolith"] or (kind == "rock" and OVEN_ROCKS.has(str(record.get("rock", "")))) else []
	return []

static func make_game(id: String, record: Dictionary) -> Control:
	var game: Control
	match id:
		"core": game = CORE.new()
		"micro": game = MICRO.new()
		"spectrum": game = SPECTRUM.new()
		"oven": game = OVEN.new()
	return game.setup(record, truth(record)) if game != null else null

# ---------- what's really in it ----------

static func truth(record: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("lab:%d:%s" % [int(record.get("id", 0)), str(record.get("unit", ""))])
	var kind := str(record.get("kind", ""))
	var unit := str(record.get("unit", ""))
	var purity := float(record.get("purity", .7))
	var out := {}
	# Bands: the tube's clean ice keeps a long record; the pit's band a short one.
	var n := 14 if unit == "tube_ice" else (8 if unit == "pit_ice_band" else (10 if kind == "rock" else 5 + int(float(record.get("depth_m", 1.0)))))
	var storms := 2 if unit == "tube_ice" else 1
	var bands: Array = []
	for k in n:
		var x := .05 + .9 * (k + .5) / n + rng.randf_range(-.25, .25) / n
		bands.append({"x": x, "w": rng.randf_range(.004, .01), "dark": rng.randf_range(.3, .85), "storm": false})
	for k in storms:
		var b: Dictionary = bands[rng.randi_range(1, n - 2)]
		b.storm = true
		b.w = .024
		b.dark = .9
	out.bands = bands
	out.cracks = [rng.randf_range(.1, .3), rng.randf_range(.4, .6), rng.randf_range(.7, .9)]
	# Grains.
	var rock := str(record.get("rock", "basalt"))
	match rock if kind == "rock" else kind:
		"basalt", "dusty": out.minerals = {"plagioclase": .4, "pyroxene": .35, "olivine": .1, "glass": .15}; out.origin = "a lava flow that cooled slowly"
		"vesicular": out.minerals = {"glass": .45, "plagioclase": .3, "pyroxene": .25}; out.origin = "the frothy top of a lava flow, cooled fast"
		"olivine": out.minerals = {"olivine": .6, "pyroxene": .2, "plagioclase": .2}; out.origin = "lava from deep down, rich in olivine"
		"clay", "mudstone": out.minerals = {"clay": .65, "plagioclase": .2, "pyroxene": .15}; out.origin = "rock altered by water, long ago"
		"magnetic_vein": out.minerals = {"glass": .5, "pyroxene": .3, "plagioclase": .2}; out.origin = "glassy lava thick with magnetite, and still faintly warm: nothing in it explains the warmth"
		"regolith": out.minerals = {"plagioclase": .3, "pyroxene": .3, "glass": .2, "olivine": .1, "clay": .1}; out.origin = "broken-down basalt and ash, with a little clay from old water"
		# Phase 3, the water story: each teaches one idea (docs/archive/design-notes/minerals-and-finds.md §7).
		"gypsum": out.minerals = {"clay": .2, "glass": .5, "plagioclase": .3}; out.origin = "a white mineral left by water moving through cracks, after the rock had formed"
		"jarosite": out.minerals = {"clay": .3, "glass": .4, "plagioclase": .3}; out.origin = "sand cemented by a yellow mineral that only forms in acid water"
		"fe_clay": out.minerals = {"clay": .7, "plagioclase": .15, "pyroxene": .15}; out.origin = "mud altered by gentle, neutral water, like a pond's"
		"siderite": out.minerals = {"clay": .2, "glass": .3, "plagioclase": .3, "pyroxene": .2}; out.origin = "layers cemented by an iron carbonate: air and water turned to stone"
		"mg_carbonate": out.minerals = {"olivine": .35, "clay": .25, "pyroxene": .2, "glass": .2}; out.origin = "olivine altered by water into carbonate: old air, locked in stone"
		"chloride": out.minerals = {"glass": .6, "clay": .2, "plagioclase": .2}; out.origin = "salt cubes left by the last water to dry in a basin"
		"mn_oxide": out.minerals = {"glass": .4, "plagioclase": .3, "pyroxene": .3}; out.origin = "dark manganese oxide filling cracks: it only forms with oxygen in the water"
		_: out.minerals = {"plagioclase": .35, "pyroxene": .35, "glass": .15, "olivine": .15}; out.origin = "volcanic rock, weathered"
	# The spectrum's mix.
	match kind:
		"ice_core":
			var salt := .2 if unit in ["pit_ice_band", "ice_mantle", "glacier_ice"] else (0.0 if unit == "tube_ice" else .05)
			out.mix = {"ice": purity * (1.0 - salt), "salty_ice": purity * salt, "dust": 1.0 - purity}
		"regolith": out.mix = {"dust": .55, "basalt": .2, "hematite": .1, "clay": .1, "perchlorate": .05}
		_:
			match rock:
				"clay", "mudstone": out.mix = {"clay": .55, "basalt": .2, "dust": .25}
				"hematite": out.mix = {"hematite": .5, "dust": .3, "basalt": .2}
				"gypsum": out.mix = {"gypsum": .6, "dust": .3, "clay": .1}
				"sulfur": out.mix = {"sulfur": .55, "gypsum": .2, "dust": .25}
				"perchlorate_crust": out.mix = {"perchlorate": .5, "dust": .35, "clay": .15}
				"mineral_crust": out.mix = {"gypsum": .4, "perchlorate": .3, "dust": .3}
				"olivine": out.mix = {"olivine": .5, "basalt": .3, "dust": .2}
				"magnetic_vein": out.mix = {"magnetite": .5, "basalt": .3, "pyroxene": .2}
				"jarosite": out.mix = {"jarosite": .55, "dust": .3, "clay": .15}
				"fe_clay": out.mix = {"fe_clay": .6, "basalt": .2, "dust": .2}
				"siderite": out.mix = {"siderite": .45, "basalt": .3, "dust": .25}
				"mg_carbonate": out.mix = {"carbonate": .45, "olivine": .35, "dust": .2}
				"chloride": out.mix = {"chloride": .7, "dust": .3}
				"mn_oxide": out.mix = {"mn_oxide": .5, "basalt": .3, "dust": .2}
				"meteorite": out.mix = {"magnetite": .4, "olivine": .3, "pyroxene": .3}
				"fresh_basalt": out.mix = {"basalt": .5, "pyroxene": .3, "olivine": .2}
				"dusty": out.mix = {"dust": .5, "basalt": .35, "pyroxene": .15}
				"sandstone", "conglomerate", "breccia", "layered_sediments": out.mix = {"basalt": .4, "dust": .35, "hematite": .15, "clay": .1}
				_: out.mix = {"basalt": .55, "pyroxene": .25, "dust": .2}
	# The spectrometer's six references (29 Nov playtest: the same six every
	# time): what's in it, then plausible others for its kind, shuffled.
	var decoys: Array = {"ice_core": ["co2_frost", "clay", "perchlorate", "gypsum", "basalt", "carbonate"],
		"regolith": ["olivine", "pyroxene", "gypsum", "ice", "sulfur", "carbonate", "magnetite"]}.get(kind,
		["olivine", "pyroxene", "hematite", "gypsum", "sulfur", "perchlorate", "carbonate", "clay", "magnetite", "dust", "basalt", "jarosite", "fe_clay", "siderite", "chloride"])
	var refs: Array = (out.mix as Dictionary).keys()
	refs.sort_custom(func(a, b): return float(out.mix[a]) > float(out.mix[b]))
	refs = refs.slice(0, 5)
	var others: Array = decoys.filter(func(d): return not refs.has(d))
	while refs.size() < 6 and not others.is_empty(): refs.append(others.pop_at(rng.randi() % others.size()))
	for i in range(refs.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = refs[i]; refs[i] = refs[j]; refs[j] = t
	out.refs = refs
	# The oven's gases.
	var peaks: Array = []
	if kind == "ice_core":
		var dirty := 1.0 - purity
		peaks.append({"gas": "water", "t": 10.0, "h": .1 + .9 * purity, "w": 28.0})
		if dirty > .3: peaks.append({"gas": "bound_water", "t": 300.0, "h": .25, "w": 40.0})
		if unit != "tube_ice": peaks.append({"gas": "perchlorate", "t": 450.0, "h": .3, "w": 32.0})
		if dirty > .3: peaks.append({"gas": "carbonate", "t": 760.0, "h": .15, "w": 40.0})
		if unit == "tube_ice" and int(record.get("id", 0)) % 3 == 0: peaks.append({"gas": "organic", "t": 395.0, "h": .1, "w": 22.0})
	elif kind == "regolith":
		peaks.append({"gas": "water", "t": 90.0, "h": .25, "w": 35.0})
		peaks.append({"gas": "bound_water", "t": 310.0, "h": .3, "w": 40.0})
		peaks.append({"gas": "perchlorate", "t": 460.0, "h": .4, "w": 32.0})
		peaks.append({"gas": "carbonate", "t": 740.0, "h": .2, "w": 40.0})
	elif kind == "rock":
		match rock:
			"gypsum": peaks = [{"gas": "bound_water", "t": 160.0, "h": .5, "w": 30.0}, {"gas": "sulfate", "t": 880.0, "h": .4, "w": 40.0}]
			"jarosite": peaks = [{"gas": "bound_water", "t": 400.0, "h": .35, "w": 35.0}, {"gas": "sulfate", "t": 700.0, "h": .5, "w": 40.0}]
			"siderite": peaks = [{"gas": "carbonate", "t": 500.0, "h": .45, "w": 40.0}]
			"mg_carbonate": peaks = [{"gas": "carbonate", "t": 650.0, "h": .45, "w": 40.0}]
			"mn_oxide": peaks = [{"gas": "mn_oxide", "t": 500.0, "h": .4, "w": 32.0}]
			"fe_clay", "clay", "mudstone": peaks = [{"gas": "bound_water", "t": 330.0, "h": .35, "w": 40.0}]
			"chloride": peaks = []   # nothing comes off: read the blank
	out.peaks = peaks
	return out

# ---------- reads ----------

## A station's read on its own: rough, and it misses the faint things.
static func auto_read(id: String, record: Dictionary) -> Dictionary:
	var t := truth(record)
	match id:
		"core":
			var n: int = (t.bands as Array).size()
			return {"q": AUTO_Q, "bands": n, "spread": maxi(1, roundi(n * .3)), "storms": 0}
		"micro": return {"q": AUTO_Q, "right": 0, "of": 0, "said": [], "origin": str(t.origin)}
		"spectrum":
			var mix: Dictionary = t.mix
			var ice := float(mix.get("ice", 0.0)) + float(mix.get("salty_ice", 0.0))
			return {"q": AUTO_Q, "shares": mix.duplicate(), "ice": ice, "salty": float(mix.get("salty_ice", 0.0)) > .02, "spread": .22}
		"oven":
			var gases: Array = []
			for peak in t.peaks:
				if float(peak.h) >= .25: gases.append(str(peak.gas))
			return {"q": AUTO_Q, "gases": gases, "of": (t.peaks as Array).size()}
	return {}

## Puts reads onto the record where they're sharper. Returns the ids changed.
static func merge(record: Dictionary, reads: Dictionary) -> Array:
	var have: Dictionary = record.get("reads", {})
	var changed: Array = []
	for id in reads:
		var r: Dictionary = reads[id]
		if r.is_empty(): continue
		if not have.has(id) or float(r.get("q", 0.0)) > float((have[id] as Dictionary).get("q", 0.0)):
			have[id] = r
			changed.append(str(id))
	record.reads = have
	return changed

## The stations' own rough reads for whatever's not been read yet.
static func fill_auto(record: Dictionary, stations: Array) -> Array:
	var reads := {}
	var have: Dictionary = record.get("reads", {})
	for station in stations:
		for id in instruments(str(station), record):
			if not have.has(id): reads[id] = auto_read(str(id), record)
	return merge(record, reads)

## What the changed reads mean, as messages; leads and Map marks too.
static func messages(record: Dictionary, changed: Array, hours: float) -> Array:
	var out: Array = []
	var reads: Dictionary = record.get("reads", {})
	var kind := str(record.get("kind", ""))
	for id in changed:
		var r: Dictionary = reads[id]
		var q := float(r.get("q", 0.0))
		var sure := "" if q >= .55 else "Probably: "
		var head := "%s · %s" % [{"core": "Core reader", "micro": "Microscope", "spectrum": "Spectrometer", "oven": "Oven"}[id], CORE.certainty(q).to_lower()]
		var text := ""
		var found := ""   # the lab report's short lines (29 Nov playtest: wordy)
		var why := ""
		match id:
			"core":
				var years := float(r.bands) * .5 * YEARS_PER_CYCLE
				var age := ("%.1f million years" % (years / 1000000.0)) if years >= 1000000.0 else ("%d thousand years" % roundi(years / 1000.0))
				text = "%s%d dust bands, give or take %d: about %s of climate, laid down layer on layer." % [sure, int(r.bands), int(r.spread), age]
				found = "%s%d layers · about %s%s" % [sure, int(r.bands), age, " · tied to the pit wall" if bool(r.get("tied", false)) else ""]
				why = "Dates the ice: how long it's lain here"
				if int(r.storms) > 0:
					text += " One band is thick: a dust storm bigger than any seen from orbit. The same storm should have left a layer in the canyon walls."
					found += " · a storm layer"
					why = "Dates the ice, and a storm this big should show in the canyon walls"
					var lead_id := "layered_sediments"
					if not MHSamples.found.has(lead_id) and not MHSamples.discovery(lead_id).is_empty(): MHSamples.leads[lead_id] = hours
			"micro":
				text = "%s%s." % [sure, str(r.origin).capitalize() if sure.is_empty() else str(r.origin)]
				found = text.trim_suffix(".")
				why = "How this rock formed"
				if str(r.origin).contains("water"):
					text += " Water was here once. Where it went is worth finding."
					why = "Water was here once"
			"spectrum":
				if kind == "ice_core":
					var purity := float(r.ice)
					var litres := roundi(MHResources.setting("ice_drill_l", 120.0) * purity)
					text = "%sice, %d%% pure (give or take %d)%s. An intake on this ice would give about %d L a sol." % [sure, roundi(purity * 100.0), roundi(float(r.spread) * 100.0), ", with salt in it" if bool(r.salty) else "", litres]
					found = "%s%d%% ice%s" % [sure, roundi(purity * 100.0), ", salty" if bool(r.salty) else ""]
					why = "An intake here: about %d L of water a sol" % litres
					pending_marks.append({"id": "ice_read_%d" % int(record.id), "kind": "find", "at": Vector2(float(record.get("rx", 0.0)), float(record.get("rz", 0.0))), "name": "Ice, %d%% pure" % roundi(purity * 100.0)})
				else:
					text = "%s%s" % [sure, SPECTRUM.describe(r)]
					found = text.trim_suffix(".")
					why = "What the ground here is made of"
			"oven":
				var gases: Array = r.get("gases", [])
				var bits: Array = gases.map(func(g): return str(OVEN.LABELS.get(str(g), g)).to_lower())
				text = ("%sgas came off as %s." % [sure, ", then ".join(bits)]) if not bits.is_empty() else "Nothing clear came off."
				found = (sure + ", ".join(bits)) if not bits.is_empty() else "Nothing clear"
				why = "What's locked in it"
				if gases.has("perchlorate"):
					text += " Perchlorate: its meltwater needs filtering before anyone drinks it." if kind == "ice_core" else " Perchlorate: soil from here goes through the washer before it's planted."
					why = "Perchlorate: filter it before drinking" if kind == "ice_core" else "Perchlorate: wash the soil before planting"
				elif kind == "ice_core" and q >= .55:
					text += " No perchlorate: melt it and it's fit to drink."
					why = "No perchlorate: fit to drink"
				if gases.has("sulfate"): text += " Sulfur dioxide: a sulfate, left by water."
				if gases.has("mn_oxide"): text += " Oxygen with no chlorine beside it: not perchlorate. A manganese oxide, which needs oxygen in the water to form."
				if gases.has("carbonate") and kind == "rock": text += " Carbon dioxide: a carbonate. The heat it came off at says which."
				if kind == "rock" and gases.is_empty() and q >= .55 and str(record.get("rock", "")) == "chloride": text = "Nothing came off at all. A salt that holds no water and no oxygen: chloride."
				if gases.has("organic"):
					text += " And a faint organic trace. Not life, not on its own, but Earth will want to know."
					why += " · an organic trace: Earth will want to know"
		out.append({"id": "read_" + str(id), "title": head, "text": text, "tone": "valid" if q >= .55 else "info", "read": id, "q": q, "found": found, "why": why})
	return out
