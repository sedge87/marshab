extends SceneTree
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const MHItems := preload("res://scripts/items.gd")
const MHPack := preload("res://scripts/pack.gd")
const BENCH := preload("res://scripts/equipment_bench.gd")
const LAB_READS := preload("res://scripts/lab_reads.gd")
const SUIT := preload("res://scripts/suit.gd")

# 6 Dec, far places give their own stuff: olivine sand on the east's young
# lava, manganese-oxide fills under the canyon walls, pure sulfur in the deep
# (discoveries); perchlorate from the ice fields' salty ice, melted in the
# Lab, makes oxygen candles at the bench. On the real region.
# Run with: godot --headless --path . --script res://tests/far_places_test.gd
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHGame.site_id = "region_plains"
	MHGame.game_mode = "survival"
	MHPack.reset(); MHItems.carried.clear()
	var zone := MHSiteTerrain.region_zone()
	var origin := Vector2(float(zone.centre[0]), float(zone.centre[1]))

	# ---- the exposures, each on its own ground ----
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/outposts.json"))
	var by_rock := {}
	for e in data.exposures.list:
		if not e.has("rock"): continue
		var rock := str(e.rock)
		if not rock in ["olivine", "sulfur"] and not (rock == "mn_oxide" and float(e.at[1]) < -1500.0): continue
		by_rock[rock] = int(by_rock.get(rock, 0)) + 1
		var unit := str(MHSiteTerrain.RegionTerrain.geology(float(e.at[0]), float(e.at[1])))
		if rock == "olivine": _check(unit == "young_lava", "olivine on the young lava (%s at %s)" % [unit, str(e.at)])
		if rock == "mn_oxide": _check(unit == "canyon_layers" or unit == "talus_debris", "Mn oxide under the canyon walls (%s at %s)" % [unit, str(e.at)])
		if rock == "sulfur": _check(str(e.get("cave", "")) == "lava_tube", "sulfur's in the deep")
	_check(int(by_rock.get("olivine", 0)) == 3 and int(by_rock.get("mn_oxide", 0)) == 3 and int(by_rock.get("sulfur", 0)) == 3, "three of each (%s)" % str(by_rock))

	# ---- a rock in a cave answers on its floor, not the ground above ----
	var tube := {}
	for c in MHCaves.caves():
		if str(c.id) == "lava_tube": tube = c
	var at := Vector2(2903.0, 276.0) - origin
	var floor_y := MHCaves.floor_in(tube, at.x, at.y)
	MHSamples.placed_rocks.append([at, 1.0, "sulfur", floor_y])
	_check(MHSamples.rock_at(Vector3(at.x, floor_y, at.y)) == "sulfur", "on the tube's floor: sulfur")
	_check(MHSamples.rock_at(Vector3(at.x, MHSiteTerrain.height(at.x, at.y), at.y)) != "sulfur", "on the ground above: not")
	MHSamples.placed_rocks.pop_back()
	var sulfur := MHSamples.discovery("sulfur")
	_check(str(sulfur.get("wonder", "")).contains("deep"), "the sulfur asks what's hot down there")

	# ---- perchlorate from the ice fields ----
	var salty := LAB_READS.truth({"id": 1, "kind": "ice_core", "unit": "ice_mantle", "rock": ""})
	_check(float((salty.mix as Dictionary).get("salty_ice", 0.0)) > .1, "ice-field cores are salty")
	var core := {"kind": "ice_core", "unit": "ice_mantle"}
	var said: Array = MHSamples._salts(core, ["oven"])
	_check(MHItems.count("perchlorate") == 2 and not said.is_empty(), "the oven leaves two pinches of perchlorate salt")
	MHSamples._salts(core, ["oven"])
	_check(MHItems.count("perchlorate") == 2, "once per core")
	MHSamples._salts({"kind": "ice_core", "unit": "tube_ice"}, ["oven"])
	_check(MHItems.count("perchlorate") == 2, "clean tube ice leaves none")
	_check(BENCH.KIT.has("o2_candle") and (BENCH.KIT.o2_candle as Dictionary).has("perchlorate"), "the bench makes candles from it")
	_check(MHItems.KINDS.has("perchlorate") and MHItems.KINDS.has("o2_candle"), "both are pack items")

	# ---- the candle ----
	var suit: Node = SUIT.new()
	suit.set_process(false)
	suit.set_physics_process(false)
	root.add_child(suit)
	suit.where = "outside"
	suit.o2 = .05
	var before: float = suit.o2
	_check(suit.light_candle() and suit.o2 > before + .1, "lit outside: about two hours more air (%.2f -> %.2f)" % [before, suit.o2])
	suit.where = "habitat"
	_check(not suit.light_candle(), "not indoors")

	print("far_places_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
