extends Node

## Slice 6 (docs/archive/design-notes/subnautica-loop-gap.md): the robots' stalled units out on the
## plain (data/outposts.json "stops"), the pull outward between the outposts.
## Each one: a log to read (E), which lights the locators of the units it
## names on the Signal lens (the chain); maybe a data drive to pull (E again):
## a suit printer cartridge or a plan; broken pieces lying by it to scan
## (scripts/fragments.gd); and parts to strip (the second key): copper for the
## pack, salvage for the Print Shop. Two ping from day one; three have no
## locator and are found by eye.
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const MHFragments := preload("res://scripts/fragments.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const MODEL_DIR := "res://assets/models/stops/"
const NAMES := {"hauler": "Hauler", "drone": "Drone pad", "walker": "Walker", "stakes": "Survey line", "rover": "Survey rover", "printer": "Printer arm"}
const SIGNAL_NAMES := {"hauler": "A hauler's locator", "drone": "A drone pad's beacon", "walker": "A walker's locator", "stakes": "A survey line's marker", "rover": "A survey rover's locator", "printer": "A printer arm's locator"}
const SIGNAL_DBM := -38.0
const SIGNAL_RANGE_M := 2200.0
## Cartridges for the lander's suit printer (scripts/lifepod.gd FOUND_PLANS).
const CARTRIDGES: Array = []   # 6 Dec: the suit printer's found cartridges were cut

var opening: Node
var list: Array = []          # data/outposts.json stops.list
var read: Dictionary = {}     # stop id -> true: its log read
var lit: Dictionary = {}      # stop id -> true: its locator pings
var drives: Dictionary = {}   # stop id -> true: its data drive pulled
var copper_left: Dictionary = {}   # stop id -> copper still on it (absent: not stripped yet)
var nodes: Dictionary = {}    # stop id -> Stop
## 6 Dec: a dead service hatch beside some stops ("hatch" in the data). A
## jump-pack charge (or two) wakes its latch; inside, a data drive or parts.
var hatches: Dictionary = {}  # stop id -> what's still inside [holds] (saved; present = open)
var hatch_nodes: Dictionary = {}

func setup(owner_opening: Node, saved: Dictionary) -> void:
	opening = owner_opening
	name = "RobotStops"
	list = ((opening.get("data") as Dictionary).get("stops", {}) as Dictionary).get("list", [])
	read = (saved.get("read", {}) as Dictionary).duplicate()
	lit = (saved.get("lit", {}) as Dictionary).duplicate()
	drives = (saved.get("drives", {}) as Dictionary).duplicate()
	copper_left = (saved.get("copper_left", {}) as Dictionary).duplicate()
	hatches = (saved.get("hatches", {}) as Dictionary).duplicate(true)
	for s in list:
		if bool(s.get("start", false)): lit[str(s.id)] = true
	for s in list: _build(s)

func export_state() -> Dictionary:
	return {"read": read.duplicate(), "lit": lit.duplicate(), "drives": drives.duplicate(), "copper_left": copper_left.duplicate(), "hatches": hatches.duplicate(true)}

func spec(id: String) -> Dictionary:
	for s in list:
		if str(s.id) == id: return s
	return {}

func label(id: String) -> String:
	return str(NAMES.get(str(spec(id).get("kind", "")), "Robot"))

# ---------- what's on each ----------

func drive_of(id: String) -> String:
	var all := drives_of(id)
	return "" if all.is_empty() else str(all[0])

## Every file on its drive (6 Dec: a stop can carry more than one).
func drives_of(id: String) -> Array:
	var out: Array = []
	for h in spec(id).get("holds", []):
		if str(h).begins_with("drive:"): out.append(str(h).substr(6))
	return out

## Kit lying by it for the slate's lens (6 Dec): "scan:line_kit" is the
## surveyors' rigged line kit at s03 (scannables.json kit_line_kit).
func scans_of(id: String) -> Array:
	var out: Array = []
	for h in spec(id).get("holds", []):
		if str(h).begins_with("scan:"): out.append(str(h).substr(5))
	return out

func fragments_of(id: String) -> Array:
	var out: Array = []
	for h in spec(id).get("holds", []):
		if str(h).begins_with("frag:"): out.append(str(h).substr(5))
	return out

func stripped(id: String) -> bool:
	return copper_left.has(id) and int(copper_left[id]) <= 0

## Nothing left to do there: read, drive pulled, stripped, its hatch emptied. Its locator goes quiet.
func done(id: String) -> bool:
	return read.has(id) and (drive_of(id).is_empty() or drives.has(id)) and stripped(id) and hatch_done(id)

func hatch_of(id: String) -> Dictionary:
	return spec(id).get("hatch", {})

func hatch_open(id: String) -> bool:
	return hatches.has(id)

func hatch_done(id: String) -> bool:
	return hatch_of(id).is_empty() or (hatches.has(id) and (hatches[id] as Array).is_empty())

func pinging(id: String) -> bool:
	return bool(spec(id).get("locator", true)) and lit.has(id) and not done(id)

# ---------- E: the log, then the drive ----------

func prompt(id: String) -> Dictionary:
	var s := spec(id)
	var bits: Array = [label(id)]
	if not read.has(id): bits.append("stalled · its log's still on")
	elif not drive_of(id).is_empty() and not drives.has(id): bits.append("a data drive in its slot")
	elif stripped(id): bits.append("stripped")
	else: bits.append("log read")
	var out := {"label": " · ".join(bits)}
	if not read.has(id): out["primary"] = "Read its log"
	elif not drive_of(id).is_empty() and not drives.has(id): out["primary"] = "Pull its data drive"
	else: out["primary"] = "Read its log again"
	if read.has(id) and not stripped(id):
		var strip: Dictionary = s.get("strip", {})
		out["secondary"] = "Strip it for parts (%d copper, %d kg salvage)" % [int(copper_left.get(id, int(strip.get("copper", 0)))), int(strip.get("salvage_kg", 0))]
	return out

func use(id: String) -> bool:
	if not read.has(id) or (drive_of(id).is_empty() or drives.has(id)): return read_log(id)
	return pull_drive(id)

func read_log(id: String) -> bool:
	var s := spec(id)
	if s.is_empty(): return false
	var first := not read.has(id)
	read[id] = true
	var woke: Array = []
	for n in s.get("next", []):
		if not lit.has(str(n)):
			lit[str(n)] = true
			woke.append(str(n))
	_sync_all()
	MHAudio.sfx("ui_confirm", -8.0)
	var text := str(s.get("log", ""))
	if not woke.is_empty(): text += "\n\nIts log names %s: %s now on the Signal lens." % ["another unit" if woke.size() == 1 else "%d more units" % woke.size(), "its locator's" if woke.size() == 1 else "their locators are"]
	elif first and not fragments_of(id).is_empty(): text += "\n\nPieces of something lie round it: worth a scan."
	if first and not hatch_of(id).is_empty(): text += "\n\nA service hatch beside it is dead, its latch unpowered. Your jump pack could wake it."
	MHNotices.post("info", label(id) + "'s log", text, "log")
	if first: _first_read()
	if not woke.is_empty(): _say("oo_stop_chain")
	return true

func pull_drive(id: String) -> bool:
	var what := drive_of(id)
	if what.is_empty() or drives.has(id): return false
	drives[id] = true
	_sync(id)
	_say("oo_first_drive")
	MHAudio.sfx("remove", -4.0)
	for file in drives_of(id): _learn_drive(str(file))
	return true

## What a data drive teaches: a bench file, a suit-printer cartridge, or a plan.
func _learn_drive(what: String) -> void:
	var world: Node = opening.get("world")
	var bench: Node = world.get("equipment_bench") if world != null else null
	if bench != null and bench.UPGRADES.has(what):
		bench.learn(what)   # slice 8: a print file for the Workshop's equipment bench
	elif CARTRIDGES.has(what):
		var pod: Node = world.get("lifepod") if world != null else null
		if pod != null and pod.has_method("learn_cartridge"): pod.learn_cartridge(what)
		else: MHNotices.post("info", "Data drive", "A print file for the lander's suit printer: %s." % what, "log")
	else:
		if not MHChapterOne.known.has(what): MHChapterOne.known[what] = "found"
		MHNotices.post("valid", "Data drive", "A plan on it: %s." % MHChapterOne.label(what), "log")

# ---------- the dead hatch (6 Dec) ----------

func hatch_prompt(id: String) -> Dictionary:
	var h := hatch_of(id)
	var cost := int(h.get("cost", 1))
	if not hatch_open(id):
		var out := {"label": "Service hatch · dead, its latch unpowered"}
		if MHRepairKit.carried: out["primary"] = "Jump it open (%d charge%s, %d in the pack)" % [cost, "" if cost == 1 else "s", MHRepairKit.jump_charges]
		return out
	if (hatches[id] as Array).is_empty(): return {"label": "Service hatch · open, empty"}
	return {"label": "Service hatch · open", "primary": "Take what's inside"}

## E on a dead hatch: the jump pack wakes the latch (spends its charges).
func open_hatch(id: String) -> bool:
	var h := hatch_of(id)
	if h.is_empty(): return false
	if hatch_open(id): return take_hatch(id)
	var cost := int(h.get("cost", 1))
	if not MHRepairKit.carried or not MHRepairKit.use_jump(cost):
		MHNotices.post("warn", "Not enough charge", "Its latch takes %d charge%s: your pack has %d. Refill it at the lander or a base." % [cost, "" if cost == 1 else "s", MHRepairKit.jump_charges], "log")
		return false
	hatches[id] = (h.get("holds", []) as Array).duplicate()
	MHAudio.sfx("remove", -4.0)
	_sync(id)
	return take_hatch(id)

## Take what's inside: drives are learned, parts go in the pack (what doesn't fit waits).
func take_hatch(id: String) -> bool:
	if not hatches.has(id): return false
	var left: Array = []
	var got: Array = []
	for h in hatches[id]:
		var what := str(h)
		if what.begins_with("drive:"):
			_learn_drive(what.substr(6))
			continue
		if what.begins_with("item:"):
			var bits := what.split(":")
			var kind := bits[1]
			var n := int(bits[2]) if bits.size() > 2 else 1
			var took := 0
			while took < n and MHPack.room_for(kind):
				MHItems.carried.append(kind)
				MHPack.sync()
				took += 1
			if took > 0: got.append("%d %s" % [took, MHItems.label(kind).to_lower()])
			if took < n: left.append("item:%s:%d" % [kind, n - took])
	hatches[id] = left
	_sync(id)
	MHPack.sync()
	if not got.is_empty(): MHNotices.post("info", "Service hatch", "Inside: %s, into your pack.%s" % [", ".join(got), " The rest waits: make room." if not left.is_empty() else ""], "log")
	elif not left.is_empty(): get_tree().call_group("explore_hud", "show_equipment_note", label(id), "Your pack's full: make room for what's in the hatch.")
	return true

# ---------- the second key: strip it ----------

func strip(id: String) -> bool:
	var s := spec(id)
	if s.is_empty() or not read.has(id) or stripped(id): return false
	var want: Dictionary = s.get("strip", {})
	var first := not copper_left.has(id)
	var left := int(copper_left.get(id, int(want.get("copper", 0))))
	var got := 0
	while left > 0 and MHPack.room_for("copper"):
		MHItems.carried.append("copper")
		left -= 1
		got += 1
	MHPack.sync()
	if got == 0 and not first:
		get_tree().call_group("explore_hud", "show_equipment_note", label(id), "Your pack's full: make room for its copper.")
		return false
	copper_left[id] = left
	if first: MHMaterials.add_salvage(float(want.get("salvage_kg", 0.0)))
	_sync(id)
	MHAudio.sfx("place", -4.0)
	var bits: Array = []
	if first:
		for found in want.get("gives", []): bits.append(_give(str(found)))
	if got > 0: bits.append("%d copper into your pack" % got)
	if first and float(want.get("salvage_kg", 0.0)) > 0.0: bits.append("%d kg of salvage for the Print Shop" % roundi(float(want.salvage_kg)))
	var tail := " Make room for the rest of its copper." if left > 0 else ""
	var said := ", ".join(bits)
	MHNotices.post("info", label(id) + " stripped", said.left(1).to_upper() + said.substr(1) + "." + tail, "log")
	return true

## Kit that used to come in the hab's crate, found on a stop now (5 Dec,
## docs/archive/design-notes/item-review-2026-12-05.md). Returns the words for the notice.
func _give(what: String) -> String:
	var world: Node = opening.get("world")
	match what:
		"jump_pack":
			MHRepairKit.upgrade_pack(MHRepairKit.PACK_SIZES[1])
			return "its crew jump pack (five charges) onto your belt"
		"neutron_counter":
			var counter: Node = world.get("corer_counter") if world != null else null
			if counter != null: counter.fit()
			return "its neutron counter, clipped into your corer"
	return what

# ---------- the bodies ----------

func _say(section: String) -> void:
	if opening != null and opening.has_method("say_once"): opening.say_once(section)

func _first_read() -> void:
	if read.size() != 1: return
	var world: Node = opening.get("world")
	var notes: Node = world.get("notes") if world != null else null
	if notes != null and notes.has_method("think"): notes.think("robot_stops")

func _build(s: Dictionary) -> void:
	var id := str(s.id)
	var world: Node = opening.get("world")
	var body := Stop.new()
	body.stops = self
	body.id = id
	body.name = "Stop_" + id
	world.add_child(body)
	var at: Vector3 = opening.to_world(s.at)
	body.global_position = at
	body.rotation.y = float(hash(id) % 628) / 100.0
	_model(body, str(s.kind))
	body.lamp = MHStandIn.lamp(body, _lamp_at(str(s.kind)), .05)
	body.set_meta("landmark_label", label(id).to_upper())
	if bool(s.get("locator", true)):
		body.add_to_group("signal_source")
		body.set_meta("signal_id", "stop:" + id)
		body.set_meta("signal_name", str(SIGNAL_NAMES.get(str(s.kind), "A robot's locator")))
		body.set_meta("signal_power", SIGNAL_DBM)
		body.set_meta("signal_range", SIGNAL_RANGE_M)
		# The Signal lens's shapes (6 Dec): a working machine's steady carrier,
		# or a lost unit's slow blip (the drones and rovers that came down).
		body.set_meta("signal_shape", "blip" if str(s.kind) in ["drone", "rover"] else "steady")
		body.set_meta("signal_sub", "wreck" if str(s.kind) in ["drone", "rover"] else "stop")
	nodes[id] = body
	if not hatch_of(id).is_empty(): _build_hatch(id, body)
	for kit in scans_of(id): _build_scan_kit(id, str(kit), body)
	var frags := fragments_of(id)
	for i in frags.size():
		var piece := StaticBody3D.new()
		piece.name = "Fragment_%s_%s" % [id, frags[i]]
		world.add_child(piece)
		var a := body.rotation.y + PI * .35 + i * 2.1
		var off := Vector3(cos(a), 0, sin(a)) * (5.0 + i * 1.5)
		var p := at + off
		piece.global_position = Vector3(p.x, MHSiteTerrain.height(p.x, p.z), p.z)
		piece.rotation = Vector3(deg_to_rad(8.0), a * 1.7, deg_to_rad(-6.0))
		_fragment_model(piece)
		piece.add_to_group("scannable")
		piece.set_meta("scan_id", MHFragments.scan_id(str(frags[i]), id))
		piece.set_meta("scan_name", "A broken piece of something")
	_sync(id)

## Kit to scan by a stop: a coil of orange rope on a stake with two anchors
## (stand-in until a model's briefed).
func _build_scan_kit(id: String, kit: String, unit: Node3D) -> void:
	var world: Node = opening.get("world")
	var piece := StaticBody3D.new()
	piece.name = "ScanKit_%s_%s" % [id, kit]
	world.add_child(piece)
	var a := unit.rotation.y + PI * .5
	var p := unit.global_position + Vector3(cos(a), 0, sin(a)) * 2.6
	piece.global_position = Vector3(p.x, MHSiteTerrain.height(p.x, p.z), p.z)
	MHStandIn.box(piece, Vector3(.05, 1.1, .05), Vector3(0, .55, 0), "frame")
	MHStandIn.cylinder(piece, .2, .14, Vector3(0, .75, .08), "orange", Vector3(PI * .5, 0, 0))
	MHStandIn.box(piece, Vector3(.06, .12, .06), Vector3(.12, .5, .1), "metal")
	MHStandIn.box(piece, Vector3(.06, .12, .06), Vector3(-.12, .5, .1), "metal")
	MHStandIn.collider(piece, Vector3(.5, 1.1, .4), Vector3(0, .55, 0))
	piece.add_to_group("scannable")
	piece.set_meta("scan_id", "kit_" + kit)
	piece.set_meta("scan_name", "The surveyors' line kit" if kit == "line_kit" else "Robot kit")

## The hatch: a stand-in service cabinet 3 m off the unit's side, until a model's made.
func _build_hatch(id: String, unit: Node3D) -> void:
	var world: Node = opening.get("world")
	var body := Hatch.new()
	body.stops = self
	body.id = id
	body.name = "Hatch_" + id
	world.add_child(body)
	var a := unit.rotation.y - PI * .5
	var p := unit.global_position + Vector3(cos(a), 0, sin(a)) * 3.2
	body.global_position = Vector3(p.x, MHSiteTerrain.height(p.x, p.z), p.z)
	body.rotation.y = unit.rotation.y
	MHStandIn.box(body, Vector3(.8, 1.1, .55), Vector3(0, .55, 0), "graphite")
	MHStandIn.box(body, Vector3(.66, .9, .04), Vector3(0, .58, -.29), "frame")
	MHStandIn.box(body, Vector3(.82, .06, .57), Vector3(0, .8, 0), "amber")
	MHStandIn.collider(body, Vector3(.8, 1.1, .55), Vector3(0, .55, 0))
	body.lamp = MHStandIn.lamp(body, Vector3(.3, 1.14, -.2), .035)
	hatch_nodes[id] = body

func _sync_all() -> void:
	for id in nodes: _sync(str(id))

func _sync(id: String) -> void:
	var body: Node3D = nodes.get(id)
	if body == null or not is_instance_valid(body): return
	if body.has_meta("signal_id"):
		body.set_meta("signal_off", not pinging(id))
		# A sealed hatch beside it pulses in the carrier.
		if str(body.get_meta("signal_shape", "")) == "steady": body.set_meta("signal_sub", "stop_hatch" if not hatch_of(id).is_empty() and not hatch_open(id) else "stop")
	MHStandIn.set_lamp(body.lamp, "amber" if pinging(id) else "off")
	var hatch: Node3D = hatch_nodes.get(id)
	if hatch != null and is_instance_valid(hatch): MHStandIn.set_lamp(hatch.lamp, "green" if hatch_open(id) else "off")

func _lamp_at(kind: String) -> Vector3:
	match kind:
		# On each model's beacon housing (asset_packs/outpost_stops_v1 beacon()).
		"hauler": return Vector3(1.2, 1.32, 0)
		"drone": return Vector3(1.3, .55, 0)
		"walker": return Vector3(0, 2.6, .5)
		"stakes": return Vector3(0, 1.3, 0)
		"rover": return Vector3(.4, 1.1, .3)
		"printer": return Vector3(0, 3.75, .6)
	return Vector3(0, 1, 0)

## The model (assets/models/stops/<kind>.glb), or a plain stand-in until it's built.
func _model(body: StaticBody3D, kind: String) -> void:
	var path := MODEL_DIR + kind + ".glb"
	if ResourceLoader.exists(path):
		var m := (load(path) as PackedScene).instantiate() as Node3D
		body.add_child(m)
		preload("res://scripts/mh_palette.gd").apply(m)
	else:
		_stand_in(body, kind)
	if kind == "stakes": _stake_line(body)
	match kind:
		"hauler": MHStandIn.collider(body, Vector3(3.2, 1.2, 2.0), Vector3(0, .6, 0))
		"drone": MHStandIn.collider(body, Vector3(3.2, .5, 3.2), Vector3(0, .25, 0))
		"walker": MHStandIn.collider(body, Vector3(2.4, 2.6, 2.4), Vector3(0, 1.3, 0))
		"stakes": MHStandIn.collider(body, Vector3(.6, 1.0, .6), Vector3(0, .5, 0))
		"rover": MHStandIn.collider(body, Vector3(2.2, 1.0, 1.6), Vector3(0, .5, 0))
		"printer": MHStandIn.collider(body, Vector3(6.5, 3.8, 1.2), Vector3(0, 1.9, 0))

func _stand_in(body: Node3D, kind: String) -> void:
	match kind:
		"hauler":
			MHStandIn.box(body, Vector3(3.0, .35, 1.8), Vector3(0, .75, 0), "white")
			MHStandIn.box(body, Vector3(2.4, .4, 1.6), Vector3(-.2, 1.1, 0), "frame")
			for w in [Vector3(1.1, .4, .95), Vector3(-1.1, .4, .95), Vector3(1.1, .4, -.95), Vector3(-1.1, .4, -.95)]:
				MHStandIn.cylinder(body, .4, .3, w, "rubber", Vector3(PI * .5, 0, 0))
		"drone":
			MHStandIn.cylinder(body, 1.5, .12, Vector3(0, .06, 0), "graphite")
			MHStandIn.box(body, Vector3(.6, .16, .6), Vector3(0, .25, 0), "white")
			for k in 4:
				var a := k * TAU / 4.0 + PI / 4.0
				MHStandIn.box(body, Vector3(.6, .03, .05), Vector3(cos(a), 0, sin(a)) * .55 + Vector3(0, .3, 0), "frame", Vector3(0, -a, 0))
		"walker":
			MHStandIn.box(body, Vector3(1.6, .8, 1.2), Vector3(0, 2.1, 0), "white")
			for l in [Vector3(.7, 1.0, .5), Vector3(-.7, 1.0, .5), Vector3(.7, 1.0, -.5), Vector3(-.7, 1.0, -.5)]:
				MHStandIn.box(body, Vector3(.14, 2.0, .14), l, "frame", Vector3(.15 * signf(l.z), 0, .15 * signf(l.x)))
		"stakes":
			MHStandIn.box(body, Vector3(.4, .5, .3), Vector3(0, .25, 0), "graphite")
		"rover":
			MHStandIn.box(body, Vector3(2.0, .6, 1.3), Vector3(0, .55, 0), "white")
			for w in [Vector3(.75, .15, .7), Vector3(-.75, .15, .7), Vector3(.75, .15, -.7), Vector3(-.75, .15, -.7)]:
				MHStandIn.cylinder(body, .35, .25, w, "rubber", Vector3(PI * .5, 0, 0))
			MHStandIn.box(body, Vector3(.08, .08, 1.0), Vector3(.9, .5, .3), "frame", Vector3(.6, 0, 0))
		"printer":
			MHStandIn.box(body, Vector3(6.0, 1.6, .35), Vector3(0, .8, 0), "ground_rock")
			MHStandIn.box(body, Vector3(.25, 3.6, .25), Vector3(-2.8, 1.8, .6), "frame")
			MHStandIn.box(body, Vector3(.25, 3.6, .25), Vector3(2.8, 1.8, .6), "frame")
			MHStandIn.box(body, Vector3(6.0, .25, .3), Vector3(0, 3.5, .6), "frame")
			MHStandIn.box(body, Vector3(.3, 1.9, .3), Vector3(.8, 2.4, .3), "graphite", Vector3(.25, 0, 0))

## A survey line's stakes, planted on the ground along its heading: nine in,
## the rest of the line never placed.
func _stake_line(body: Node3D) -> void:
	for k in 9:
		var local := Vector3(2.0 + k * 2.0, 0, 0)
		var w := body.global_transform * local
		var stake := MHStandIn.cylinder(body, .03, .6, local, "orange")
		stake.position.y = MHSiteTerrain.height(w.x, w.z) - body.global_position.y + .3

func _fragment_model(piece: StaticBody3D) -> void:
	var path := MODEL_DIR + "fragment.glb"
	if ResourceLoader.exists(path):
		var m := (load(path) as PackedScene).instantiate() as Node3D
		piece.add_child(m)
		preload("res://scripts/mh_palette.gd").apply(m)
	else:
		MHStandIn.box(piece, Vector3(.7, .06, .5), Vector3(0, .05, 0), "white", Vector3(0, 0, .2))
		MHStandIn.box(piece, Vector3(.25, .2, .2), Vector3(.2, .12, .1), "graphite")
	MHStandIn.collider(piece, Vector3(.8, .3, .6), Vector3(0, .12, 0))

class Hatch extends StaticBody3D:
	var stops: Node
	var id := ""
	var lamp: MeshInstance3D
	func _ready() -> void:
		set_meta("interaction_target", self)
	func interaction_prompt() -> Dictionary:
		return stops.hatch_prompt(id)
	func interact(_actor: Node = null) -> bool:
		return stops.open_hatch(id)

class Stop extends StaticBody3D:
	var stops: Node
	var id := ""
	var lamp: MeshInstance3D
	func _ready() -> void:
		set_meta("interaction_target", self)
	func interaction_prompt() -> Dictionary:
		return stops.prompt(id)
	func interact(_actor: Node = null) -> bool:
		return stops.use(id)
	func interact_secondary(_actor: Node = null) -> bool:
		return stops.strip(id)
	func signal_found() -> void:
		pass
