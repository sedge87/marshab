extends Node
const MHItems := preload("res://scripts/items.gd")
const MHPack := preload("res://scripts/pack.gd")
const LIFEPOD := preload("res://scripts/lifepod.gd")

## Slice 8 (docs/archive/design-notes/subnautica-loop-gap.md, 6 Dec): the Workshop's equipment
## bench, Subnautica's modification station. The Print Shop makes things for
## the base; this makes things for you: lamp heads, visors, the later suit
## gear that used to come off the lander's printer (big bottle, scrubber, cape),
## and (7 Dec) the lander printer's everyday gear and kit, so a base far from
## the lander can make air bottles, boots, heater packs, stakes and fertiliser.
##
## The bench's own plan: scan Walker W-2's field bench at stop s04
## (data/outposts.json kit_finds). Its upgrades come two ways (the user's
## mix): most appear once you've held every material in them, like the suit
## printer; three are print files on data drives at robot stops (long-throw
## head s03, UV head s07, mineral visor s08). E on a placed bench opens
## scripts/equipment_bench_screen.gd. A job runs about 20 s, then the piece
## is in your pack: drag it onto its Worn slot (I).

const BENCH := "equipment_bench"
const MAKE_SECONDS := 20.0
## id -> recipe, and whether a data drive teaches it (found). The moved gear
## keeps the lander printer's recipes (scripts/lifepod.gd RECIPES).
const UPGRADES := {
	"lamp_wide": {"recipe": {"copper": 1, "silica": 2}},
	"lamp_red": {"recipe": {"copper": 2, "silica": 1}, "_why": "copper ruby glass: copper in the melt turns it red"},
	"lamp_amber": {"recipe": {"silica": 1, "ore": 1, "gypsum": 1}, "_why": "amber glass is iron and sulphur; the sulphur comes from gypsum"},
	"lamp_long": {"recipe": {"copper": 2, "silica": 2, "ore": 1}, "found": true},
	"lamp_uv": {"recipe": {"copper": 2, "silica": 1, "salt": 1}, "found": true},
	"visor_range": {"recipe": {"copper": 2, "silica": 1}},
	"visor_mineral": {"recipe": {"copper": 2, "silica": 2, "clay": 1}, "found": true},
	# 7 Dec playtest: the lander's everyday suit gear can be made at a base too
	# (the lander still prints them). Same recipes, same held-materials rule.
	"air_pack": {"recipe": {}},
	"boots": {"recipe": {}},
	"heater": {"recipe": {}},
	"big_bottle": {"recipe": {}},
	"scrubber": {"recipe": {}},
	"cape": {"recipe": {}},
	# 6 Dec: made for you, not worn: they take effect the moment they're done,
	# once each (SELF). The big jump pack's file is behind a dead hatch far out
	# (s12); the 8 x 6 frame's behind another (s09).
	"jump_pack_big": {"recipe": {"copper": 3, "salt": 2, "silica": 1}, "found": true, "_why": "salt cells and copper bus bars, like the HabRover's battery"},
	"pack_frame_6x6": {"recipe": {"basalt": 2, "ore": 1}, "_why": "basalt-fibre webbing on an iron frame"},
	"pack_frame_8x6": {"recipe": {"basalt": 3, "ore": 2, "copper": 1}, "found": true},
	# 6 Dec, gear that opens places: the line launcher fires an anchor up a
	# face (scripts/rope_routes.gd launch). Its file is in s11's hatch.
	"line_launcher": {"recipe": {"copper": 2, "magnetite": 1, "ore": 1}, "found": true},
	# 6 Dec: the slate's demodulator (scripts/slate_lens.gd): the Signal lens
	# reads each peak's shape, and the wheel tunes it to one. File at s02.
	"slate_demod": {"recipe": {"copper": 2, "silica": 1}, "found": true},
	# The slate's thermal core (docs/archive/design-notes/thermal-lens.md): the Thermal lens. File at s05.
	"slate_thermal": {"recipe": {"copper": 2, "silica": 2, "magnetite": 1}, "found": true},
}
## Field kit made as often as you like, into the pack: line kits (learned by
## scanning the surveyors' kit at s03) and relay stakes (a drive at the stop
## by the lava tube's mouth).
const KIT := {
	"line_kit": {"basalt": 3, "ore": 1},
	"relay_stake": {"copper": 1, "silica": 1},
	# 6 Dec, far places: the ISS's backup oxygen is a candle of chlorate and
	# iron powder. Ours burns the perchlorate from the ice fields' salty ice,
	# learned the first time the Lab leaves you some.
	"o2_candle": {"perchlorate": 2, "ore": 1},
}
## 7 Dec: the lander printer's field kit, made here too (its recipes, scripts/
## lifepod.gd RECIPES): id -> how many one job makes. Offered once you've held
## its materials, like the lander. The water filter and Walker's seal stay
## at the lander: they're fitted to it.
const LANDER_KIT := {"beacon": 2, "fertiliser": 1}
## Done the moment they're made: the jump pack's charges, the pack's grid.
const SELF := {"jump_pack_big": 8, "pack_frame_6x6": Vector2i(6, 6), "pack_frame_8x6": Vector2i(8, 6), "line_launcher": true, "slate_demod": true, "slate_thermal": true}
## 6 Dec: the HabRover's parts, once you've scanned its wreck (scripts/crew_rover.gd ROVER_PARTS).
const PARTS := {
	"rover_hub": {"ore": 2, "basalt": 1},
	"rover_battery": {"copper": 3, "salt": 2},
	"rover_seal": {"clay": 1, "basalt": 1},
}
const ORDER := ["air_pack", "boots", "heater", "lamp_wide", "lamp_long", "lamp_amber", "lamp_red", "lamp_uv", "visor_range", "visor_mineral", "big_bottle", "scrubber", "cape", "pack_frame_6x6", "pack_frame_8x6", "jump_pack_big", "line_launcher", "slate_demod", "slate_thermal"]
const TELL_EVERY := 3.0

var world: Node
var learned := {}          # found upgrades whose drive you've pulled (saved)
var told := {}             # upgrades already announced as new (saved)
var parts_known := false  # the HabRover's wreck scanned (saved)
var kits := {}             # KIT ids you know (saved)
var making := ""           # the id on the bench now
var left := 0.0            # s still to go
var _tell := 0.0

func setup(target_world: Node) -> Node:
	world = target_world
	name = "EquipmentBench"
	return self

func _ready() -> void:
	add_to_group("interaction_claims")
	add_to_group("equipment_bench_logic")

static func recipe(id: String) -> Dictionary:
	if PARTS.has(id): return PARTS[id]
	if KIT.has(id): return KIT[id]
	if LANDER_KIT.has(id): return LIFEPOD.RECIPES.get(id, {}) as Dictionary
	var own: Dictionary = UPGRADES.get(id, {}).get("recipe", {})
	return own if not own.is_empty() else (LIFEPOD.RECIPES.get(id, {}) as Dictionary)

static func label(id: String) -> String:
	return MHItems.label(item_kind(id))

## What it is in the pack: "gear:<id>" for suit gear, the part's own kind.
static func item_kind(id: String) -> String:
	return id if PARTS.has(id) or KIT.has(id) or LANDER_KIT.has(id) else "gear:" + id

func _bench(target: Node) -> Node3D:
	var node := target
	while node != null:
		if node.has_meta("interior_placement_id"):
			return node as Node3D if str(node.get_meta("equipment_id", "")) == BENCH else null
		node = node.get_parent()
	return null

func claim_label(target: Node) -> String:
	if target == null or _bench(target) == null: return ""
	return "Equipment bench · making the %s (%ds)" % [label(making).to_lower(), ceili(left)] if making != "" else "Equipment bench · make suit upgrades"

func claim(target: Node, method_name: String) -> bool:
	if method_name != "interact" or _bench(target) == null: return false
	world.call("open_equipment_bench")
	return true

func _open_rules() -> bool:
	return not MHChapterOne.on() or str(MHGame.rule("plans")) == "all"

## The bench's own plan is known (scanned, or the older rules).
func bench_known() -> bool:
	return _open_rules() or MHChapterOne.known.has(BENCH)

## You've held every material this takes (the suit printer's rule, 6 Dec).
func _met(id: String) -> bool:
	if _open_rules(): return true
	var pod: Node = world.get("lifepod") if world != null else null
	var held: Dictionary = pod.held if pod != null else {}
	for kind in recipe(id):
		if not held.has(str(kind)) and MHItems.count(str(kind)) <= 0: return false
	return true

## Whether the bench offers it: its drive found, or its materials met.
func known(id: String) -> bool:
	if not UPGRADES.has(id): return false
	if bool(UPGRADES[id].get("found", false)) and not _open_rules() and not learned.has(id): return false
	return _met(id)

## You have one already: worn, waiting to go on, or in your pack. For the
## SELF ones: your jump pack or your pack frame is that big already.
func have(id: String) -> bool:
	if SELF.has(id):
		if id == "jump_pack_big": return MHRepairKit.jump_capacity >= int(SELF[id])
		if id == "line_launcher": return _ropes() != null and bool(_ropes().launcher)
		if id == "slate_demod": return _lens() != null and bool(_lens().demod)
		if id == "slate_thermal": return _lens() != null and (_lens().unlocked as Dictionary).has("thermal")
		var frame: Vector2i = SELF[id]
		return MHPack.size.x >= frame.x and MHPack.size.y >= frame.y
	var suit: Node = world.get("suit") if world != null else null
	if suit != null and ((suit.addons as Array).has(id) or (suit.waiting as Array).has(id) or (suit.stowed as Array).has(id)): return true
	return MHItems.carried.has("gear:" + id)

## The screen's rows: {id, name, what, needs, short, state: making/have/busy/short/ready}.
func rows() -> Array:
	var out: Array = []
	for id in ORDER:
		if not known(id): continue
		var short := MHItems.short_of(recipe(id))
		var state := "ready"
		if making == id: state = "making"
		elif have(id): state = "have"
		elif making != "": state = "busy"
		elif not short.is_empty(): state = "short"
		var bits: Array = []
		for k in short: bits.append("%d %s" % [int(short[k]), MHItems.label(str(k)).to_lower()])
		out.append({"id": id, "name": label(id), "what": str(MHItems.KINDS.get("gear:" + id, {}).get("what", "")), "slot": MHItems.slot_of(id), "self": SELF.has(id), "needs": MHItems.recipe_line(recipe(id)), "short": ("Short: " + ", ".join(bits)) if not bits.is_empty() else "", "state": state})
	return out

## How many found upgrades are still out there (drives not pulled).
func still_out_there() -> int:
	if _open_rules(): return 0
	var n := 0
	for id in UPGRADES:
		if bool(UPGRADES[id].get("found", false)) and not learned.has(id): n += 1
	return n

## The HabRover's parts: [{id, name, what, needs, short, state, have}] while its wreck waits.
func part_rows() -> Array:
	var out: Array = []
	if not parts_known or not _rover_waiting(): return out
	for id in PARTS:
		var short := MHItems.short_of(PARTS[id])
		var state := "ready"
		if making == id: state = "making"
		elif making != "": state = "busy"
		elif not short.is_empty(): state = "short"
		var bits: Array = []
		for k in short: bits.append("%d %s" % [int(short[k]), MHItems.label(str(k)).to_lower()])
		var rover: Node = world.get("crew_rover") if world != null else null
		var got: int = int(rover.parts_have(id)) if rover != null and rover.has_method("parts_have") else MHItems.count(id)
		out.append({"id": id, "name": label(id), "what": str(MHItems.KINDS.get(id, {}).get("what", "")), "slot": "", "needs": MHItems.recipe_line(PARTS[id]), "short": ("Short: " + ", ".join(bits)) if not bits.is_empty() else "", "state": state, "have": got, "want": int(ROVER_WANT.get(id, 1))})
	return out

const ROVER_WANT := {"rover_hub": 2, "rover_battery": 1, "rover_seal": 2}

func _rover_waiting() -> bool:
	var rover: Node = world.get("crew_rover") if world != null else null
	return rover == null or (rover.get("wrecked") == true and str(rover.get("repair")) == "parts")

func learn_parts() -> void:
	if parts_known: return
	parts_known = true
	MHNotices.post("valid", "The HabRover: what's broken", "Two wheel hubs, a battery module, two cab seals. The Workshop's equipment bench can make them%s." % ("" if bench_known() else ", once you have one"), "log")

func start(id: String) -> bool:
	if PARTS.has(id):
		if making != "" or not parts_known: return false
	elif KIT.has(id) or LANDER_KIT.has(id):
		if making != "" or not kit_known(id): return false
	elif making != "" or not known(id) or have(id): return false
	var needs := recipe(id)
	if not MHItems.short_of(needs).is_empty(): return false
	for k in needs: MHItems.take(str(k), int(needs[k]))
	MHPack.sync()
	making = id
	left = MAKE_SECONDS
	MHAudio.sfx("mode_build", -10.0)
	return true

func _process(delta: float) -> void:
	if making != "":
		left -= delta
		if left <= 0.0: finish()
	_tell -= delta
	if _tell <= 0.0:
		_tell = TELL_EVERY
		_announce()

func finish() -> void:
	var id := making
	making = ""
	left = 0.0
	if id.is_empty(): return
	MHAudio.sfx("all_clear", -10.0)
	if SELF.has(id):
		_fit_self(id)
		return
	for n in int(LANDER_KIT.get(id, 1)): MHItems.carried.append(item_kind(id))
	MHPack.sync()
	if PARTS.has(id):
		MHNotices.post("valid", "Made: %s" % label(id).to_lower(), "In your pack, for the HabRover. The trike's rack carries what your pack can't.", "log")
		return
	if KIT.has(id) or LANDER_KIT.has(id):
		var made := label(id).to_lower() if int(LANDER_KIT.get(id, 1)) == 1 else "%d %ss" % [int(LANDER_KIT[id]), label(id).to_lower()]
		MHNotices.post("valid", "Made: %s" % made, "In your pack. %s" % str(MHItems.KINDS.get(id, {}).get("what", "")), "log")
		return
	MHNotices.post("valid", "Made: %s" % label(id).to_lower(), "In your pack. Open it (I) and drag it onto its %s slot to wear it." % str(MHItems.SLOT_LABELS.get(MHItems.slot_of(id), "Worn")).to_lower(), "log")

## The big jump pack onto your belt, or a bigger frame into your pack: no
## slot to put it in, it's just bigger now.
func _ropes() -> Node:
	return get_tree().get_first_node_in_group("rope_routes") if is_inside_tree() else null

func _lens() -> Node:
	return world.get("slate_lens") if world != null else null

func _fit_self(id: String) -> void:
	if id == "slate_thermal":
		if _lens() != null: _lens().unlock("thermal")
		MHNotices.post("valid", "Made: the slate's thermal core", "A new lens on the wheel: Thermal. Warm reads amber, cold blue. Rock holds the day's heat after dark; dust loses it fast; a hole into the ground hardly changes all sol.", "log")
		return
	if id == "slate_demod":
		if _lens() != null: _lens().demod = true
		MHNotices.post("valid", "Made: the slate's demodulator", "The Signal lens now shows each peak's shape: a steady carrier or a slow blip. Stand on one of each and it learns what they are. The mouse wheel tunes it to one shape.", "log")
		return
	if id == "line_launcher":
		if _ropes() != null: _ropes().launcher = true
		MHNotices.post("valid", "Made: the line launcher", "Clipped to your line kit. With the line kit in hand (6), aim up at rock above you and hold to fire an anchor up to %d m: a rope drops to you, and you climb. It takes one line kit a shot." % 35, "log")
		return
	if id == "jump_pack_big":
		MHRepairKit.upgrade_pack(int(SELF[id]))
		MHNotices.post("valid", "Made: the big jump pack", "It's on your belt: %d charges, full. It refills at the lander or in a base, like the old one." % MHRepairKit.jump_capacity, "log")
		return
	var frame: Vector2i = SELF[id]
	MHPack.size = Vector2i(maxi(MHPack.size.x, frame.x), maxi(MHPack.size.y, frame.y))
	MHPack.sync()
	MHNotices.post("valid", "Made: a %d × %d pack frame" % [frame.x, frame.y], "Your pack's bigger now: %d × %d. %s" % [MHPack.size.x, MHPack.size.y, MHPack.line()], "log")

func kit_known(id: String) -> bool:
	if LANDER_KIT.has(id): return _met(id)
	return _open_rules() or kits.has(id)

## A field kit's file: the surveyors' line kit scanned at s03, or a drive.
func learn_kit(id: String) -> void:
	if not KIT.has(id) or kits.has(id): return
	kits[id] = true
	var where := "Make them at the Workshop's equipment bench (%s each)." % MHItems.recipe_line(KIT[id]) if bench_known() else "They're made at an equipment bench: the robots must have had one out here. Scan it."
	MHNotices.post("valid", "New file: %s" % label(id).to_lower(), where, "log")

## The screen's field-kit rows: {id, name, what, needs, short, state, have}.
func kit_rows() -> Array:
	var out: Array = []
	for id in LANDER_KIT.keys() + KIT.keys():
		if not kit_known(str(id)): continue
		var short := MHItems.short_of(recipe(str(id)))
		var state := "ready"
		if making == id: state = "making"
		elif making != "": state = "busy"
		elif not short.is_empty(): state = "short"
		var bits: Array = []
		for k in short: bits.append("%d %s" % [int(short[k]), MHItems.label(str(k)).to_lower()])
		out.append({"id": id, "name": label(id), "what": str(MHItems.KINDS.get(id, {}).get("what", "")), "needs": MHItems.recipe_line(recipe(str(id))), "short": ("Short: " + ", ".join(bits)) if not bits.is_empty() else "", "state": state, "have": MHItems.count(str(id))})
	return out

## A data drive at a robot stop (scripts/robot_stops.gd pull_drive).
func learn(id: String) -> void:
	if KIT.has(id):
		learn_kit(id)
		return
	if not UPGRADES.has(id) or learned.has(id): return
	learned[id] = true
	var where := "Make it at the Workshop's equipment bench." if bench_known() else "It's for an equipment bench. The robots must have had one out here somewhere: scan it."
	MHNotices.post("valid", "Data drive: %s" % label(id).to_lower(), where, "log")
	if bench_known(): told[id] = true

## Once the bench is known: anything newly on offer is told once.
func _announce() -> void:
	if world == null or not bench_known() or not MHChapterOne.on(): return
	var names: Array = []
	for id in ORDER:
		if told.has(id) or not known(id): continue
		told[id] = true
		names.append(label(id).to_lower())
	if names.is_empty(): return
	var line := ", ".join(names)
	MHNotices.post("valid", "New at the equipment bench", line.substr(0, 1).to_upper() + line.substr(1) + ".", "log")

func export_state() -> Dictionary:
	return {"learned": learned.keys(), "told": told.keys(), "making": making, "left": left, "parts_known": parts_known, "kits": kits.keys()}

func load_state(state: Dictionary) -> void:
	learned = {}
	for id in state.get("learned", []): learned[str(id)] = true
	told = {}
	for id in state.get("told", []): told[str(id)] = true
	parts_known = bool(state.get("parts_known", false))
	kits = {}
	for id in state.get("kits", []): kits[str(id)] = true
	making = str(state.get("making", ""))
	left = float(state.get("left", 0.0))
