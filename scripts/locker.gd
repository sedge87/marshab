extends RefCounted
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")

# Loaded with preload() (const MHLocker) like scripts/pack.gd, not a global class.

## The base's lockers (docs/archive/design-notes/inventory.md, step 2, 5 Dec): each placed suit
## locker or stores locker keeps its own grid, packed by hand like the suit
## pack. E on one opens the two-sided screen (scripts/pack_page.gd): the pack
## on the left, the locker on the right, drag across.
##
## Unlike the pack, a locker holds its things itself: a sample's whole record,
## a part's kind, a lump of iron-rich rock. Moving one into the pack hands it
## back to the system that keeps carried things (MHSamples.case_items,
## MHRepairKit.pocket, MHMaterials.carried).

const SIZES := {"suit_locker": Vector2i(8, 6), "stores_locker": Vector2i(10, 6), "trike_rack": Vector2i(6, 4), "trike_rack_big": Vector2i(8, 5)}
const IDS := ["suit_locker", "stores_locker"]
const NEAR_M := 16.0   # the Lab and the Print Shop's hopper reach lockers this close

## placement id -> {"id": equipment id, "things": {key: thing}, "placed": {key: {x, y, turned}}}
## thing: {"kind", "source", "ref", "label", "record" (a sample's), "scrap"}
static var lockers: Dictionary = {}
static var _next := 1

static func reset() -> void:
	lockers = {}
	_next = 1

static func export_state() -> Dictionary:
	return {"lockers": lockers.duplicate(true), "next": _next}

static func load_state(state: Dictionary) -> void:
	reset()
	var saved: Dictionary = state.get("lockers", {})
	for pid in saved:
		var entry: Dictionary = saved[pid]
		var placed := {}
		var raw: Dictionary = entry.get("placed", {})
		for key in raw: placed[str(key)] = {"x": int(raw[key].x), "y": int(raw[key].y), "turned": bool(raw[key].turned)}
		lockers[str(pid)] = {"id": str(entry.get("id", "suit_locker")), "things": (entry.get("things", {}) as Dictionary).duplicate(true), "placed": placed}
	_next = int(state.get("next", 1))

## The locker for a placement, made empty the first time it's opened.
static func ensure(pid: String, equipment_id: String) -> Dictionary:
	if not lockers.has(pid): lockers[pid] = {"id": equipment_id, "things": {}, "placed": {}}
	return lockers[pid]

static func size_of(pid: String) -> Vector2i:
	return SIZES.get(str(lockers.get(pid, {}).get("id", "suit_locker")), SIZES.suit_locker)

static func label_of(pid: String) -> String:
	match str(lockers.get(pid, {}).get("id", "")):
		"stores_locker": return "STORES LOCKER"
		"trike_rack", "trike_rack_big": return "TRIKE'S CARGO RACK"
	return "SUIT LOCKER"

# ---------- the grid (the same shape rules as the pack) ----------

## Everything in a locker: [{key, kind, label, shape, source, ref, scrap}], like MHPack.items().
static func items(pid: String) -> Array:
	var out: Array = []
	var things: Dictionary = lockers.get(pid, {}).get("things", {})
	for key in things:
		var t: Dictionary = things[key]
		out.append({"key": str(key), "kind": str(t.kind), "label": str(t.label), "shape": MHPack.shape_of(str(t.kind)),
			"source": str(t.source), "ref": t.get("ref", ""), "scrap": bool(t.get("scrap", false))})
	return out

static func placed(pid: String) -> Dictionary:
	return lockers.get(pid, {}).get("placed", {})

static func taken(pid: String, skip := "") -> Dictionary:
	var out := {}
	var shapes := {}
	for it in items(pid): shapes[str(it.key)] = it.shape
	var spots := placed(pid)
	for key in spots:
		if key == skip or not shapes.has(key): continue
		for c in MHPack.cells_of(shapes[key], Vector2i(int(spots[key].x), int(spots[key].y)), bool(spots[key].turned)): out[c] = key
	return out

static func fits_at(pid: String, shape: Vector2i, at: Vector2i, turned: bool, skip := "") -> bool:
	var used := taken(pid, skip)
	var s := size_of(pid)
	for c in MHPack.cells_of(shape, at, turned):
		if c.x < 0 or c.y < 0 or c.x >= s.x or c.y >= s.y or used.has(c): return false
	return true

static func first_fit(pid: String, shape: Vector2i) -> Dictionary:
	var s := size_of(pid)
	for turned in [false, true]:
		for y in s.y:
			for x in s.x:
				if fits_at(pid, shape, Vector2i(x, y), turned): return {"x": x, "y": y, "turned": turned}
	return {}

static func move(pid: String, key: String, at: Vector2i, turned: bool) -> bool:
	var things: Dictionary = lockers.get(pid, {}).get("things", {})
	if not things.has(key): return false
	var shape: Vector2i = MHPack.shape_of(str(things[key].kind))
	if not fits_at(pid, shape, at, turned, key): return false
	placed(pid)[key] = {"x": at.x, "y": at.y, "turned": turned}
	return true

static func line(pid: String) -> String:
	var s := size_of(pid)
	var n := items(pid).size()
	return "%s: %d of %d cells · %d thing%s" % [label_of(pid).capitalize(), taken(pid).size(), s.x * s.y, n, "" if n == 1 else "s"]

# ---------- moving things between the pack and a locker ----------

## Put a thing in a locker at `spot` ({} for the first fit). False if it doesn't fit.
static func _put(pid: String, thing: Dictionary, spot := {}) -> bool:
	var shape: Vector2i = MHPack.shape_of(str(thing.kind))
	if spot.is_empty(): spot = first_fit(pid, shape)
	if spot.is_empty() or not fits_at(pid, shape, Vector2i(int(spot.x), int(spot.y)), bool(spot.turned)): return false
	var key := "L%d" % _next
	_next += 1
	(lockers[pid].things as Dictionary)[key] = thing
	placed(pid)[key] = {"x": int(spot.x), "y": int(spot.y), "turned": bool(spot.turned)}
	return true

## From the pack into a locker, at `at` (turned or not). False if it doesn't fit there.
static func from_pack(pid: String, pack_key: String, at: Vector2i, turned: bool) -> bool:
	var it := MHPack.item(pack_key)
	if it.is_empty() or not lockers.has(pid) or not fits_at(pid, it.shape, at, turned): return false
	var thing := _thing_from(it)
	if thing.is_empty(): return false
	_take_from_pack(it)
	return _put(pid, thing, {"x": at.x, "y": at.y, "turned": turned})

## From a locker into the pack, at `at`. False if it doesn't fit there.
static func to_pack(pid: String, key: String, at: Vector2i, turned: bool) -> bool:
	var things: Dictionary = lockers.get(pid, {}).get("things", {})
	if not things.has(key): return false
	var thing: Dictionary = things[key]
	var shape: Vector2i = MHPack.shape_of(str(thing.kind))
	MHPack.sync()
	if not MHPack.fits_at(shape, at, turned): return false
	var before := {}
	for it in MHPack.items(): before[str(it.key)] = true
	_give_to_pack(thing)
	things.erase(key)
	placed(pid).erase(key)
	# The new key in the pack goes where it was dropped, not the first fit.
	for it in MHPack.items():
		if not before.has(str(it.key)):
			MHPack.placed[str(it.key)] = {"x": at.x, "y": at.y, "turned": turned}
			break
	MHPack.sync()
	return true

static func _thing_from(it: Dictionary) -> Dictionary:
	match str(it.source):
		"sample":
			for record in MHSamples.case_items:
				if int(record.id) == int(it.ref): return {"kind": str(it.kind), "source": "sample", "ref": int(it.ref), "label": str(it.label), "record": (record as Dictionary).duplicate(true)}
			return {}
		"part": return {"kind": "part", "source": "part", "ref": str(it.ref), "label": str(it.label), "scrap": bool(it.get("scrap", false))}
		"ore": return {"kind": "ore", "source": "ore", "ref": str(it.ref), "label": str(it.label)}
		"item": return {"kind": str(it.kind), "source": "item", "ref": str(it.ref), "label": str(it.label)}
	return {}

static func _take_from_pack(it: Dictionary) -> void:
	match str(it.source):
		"sample":
			for i in MHSamples.case_items.size():
				if int(MHSamples.case_items[i].id) == int(it.ref):
					MHSamples.case_items.remove_at(i)
					break
		"part":
			MHRepairKit.pocket.erase(str(it.ref))
		"ore":
			var rock := str(it.ref)
			MHMaterials.carried[rock] = float(MHMaterials.carried.get(rock, 0.0)) - MHPack.ORE_LUMP_KG
			if float(MHMaterials.carried[rock]) <= .001: MHMaterials.carried.erase(rock)
		"item":
			MHItems.carried.erase(str(it.ref))
	MHPack.placed.erase(str(it.key))
	MHPack.sync()

## Hands a thing back to the system that keeps carried things (no sync: the caller places it).
static func _give_to_pack(thing: Dictionary) -> void:
	match str(thing.source):
		"sample": MHSamples.case_items.append((thing.record as Dictionary).duplicate(true))
		"part": MHRepairKit.pocket.append(str(thing.ref))
		"ore": MHMaterials.carried[str(thing.ref)] = float(MHMaterials.carried.get(str(thing.ref), 0.0)) + MHPack.ORE_LUMP_KG
		"item": MHItems.carried.append(str(thing.ref))

## "Stow all": the pack's samples to the base's sample store, its rock to the
## ore store, its parts, materials and gear into this locker where they fit. Notices.
static func stow_all(pid: String) -> Array:
	var out: Array = []
	var samples := MHSamples.unload()
	if samples > 0: out.append({"id": "unloaded", "title": "%d sample%s to the store" % [samples, "" if samples == 1 else "s"], "text": "Analyse them at a Science Workbench.", "tone": "valid"})
	out.append_array(MHMaterials.unload())
	var moved := 0
	var left := 0
	for it in MHPack.items():
		if not str(it.source) in ["part", "item"]: continue
		var thing := _thing_from(it)
		if first_fit(pid, it.shape).is_empty():
			left += 1
			continue
		_take_from_pack(it)
		_put(pid, thing)
		moved += 1
	if moved > 0 or left > 0:
		out.append({"id": "stowed", "title": "%d thing%s into the locker" % [moved, "" if moved == 1 else "s"], "text": ("%d didn't fit." % left) if left > 0 else line(pid), "tone": "warn" if left > 0 else "valid"})
	MHPack.sync()
	if out.is_empty(): out.append({"id": "stowed", "title": "Nothing to stow", "text": MHPack.line(), "tone": "info"})
	return out

# ---------- the base around them ----------

## Placed lockers: [{pid, id, position}].
static func placed_lockers(builder: Object) -> Array:
	var out: Array = []
	if builder == null: return out
	for item in builder.get("placed_interior"):
		if str(item.get("id", "")) in IDS: out.append({"pid": str(item.get("placement_id", "")), "id": str(item.id), "position": item.get("position", Vector3.ZERO)})
	return out

## Lockers within reach of a spot (the Lab's bench, the Print Shop).
static func near(builder: Object, at: Vector3) -> Array:
	return placed_lockers(builder).filter(func(l): return (l.position as Vector3).distance_to(at) <= NEAR_M)

## A part from a crate: in the pack if it fits, else the base's first locker
## with room, else loose in the pack. Returns where it went: "pack", "locker" or "loose".
static func add_part(builder: Object, kind: String) -> String:
	if MHPack.room_for("part"):
		MHRepairKit.add_part(kind)
		return "pack"
	for l in placed_lockers(builder):
		ensure(str(l.pid), str(l.id))
		if _put(str(l.pid), {"kind": "part", "source": "part", "ref": kind, "label": MHRepairKit.part_label(kind), "scrap": kind.begins_with("bad:")}): return "locker"
	MHRepairKit.add_part(kind)
	return "loose"

## Samples in lockers near `at`, counted (the Lab offers to take them).
static func samples_near(builder: Object, at: Vector3) -> int:
	var n := 0
	for l in near(builder, at):
		for t in (lockers.get(str(l.pid), {}).get("things", {}) as Dictionary).values():
			if str(t.source) == "sample": n += 1
	return n

## The Lab takes the samples from lockers near `at` into the base's store. How many.
static func samples_to_store(builder: Object, at: Vector3) -> int:
	var n := 0
	for l in near(builder, at):
		var pid := str(l.pid)
		var things: Dictionary = lockers.get(pid, {}).get("things", {})
		for key in things.keys():
			if str(things[key].source) != "sample": continue
			MHSamples.store.append((things[key].record as Dictionary).duplicate(true))
			things.erase(key)
			placed(pid).erase(key)
			n += 1
	return n

## Iron-rich rock in lockers near `at`, in kg.
static func rock_near(builder: Object, at: Vector3) -> float:
	var kg := 0.0
	for l in near(builder, at):
		for t in (lockers.get(str(l.pid), {}).get("things", {}) as Dictionary).values():
			if str(t.source) == "ore": kg += MHPack.ORE_LUMP_KG
	return kg

## The hopper takes the rock from lockers near `at` into the ore store. Kg moved.
static func rock_to_store(builder: Object, at: Vector3) -> float:
	var kg := 0.0
	for l in near(builder, at):
		var pid := str(l.pid)
		var things: Dictionary = lockers.get(pid, {}).get("things", {})
		for key in things.keys():
			if str(things[key].source) != "ore": continue
			var rock := str(things[key].ref)
			MHMaterials.ore[rock] = float(MHMaterials.ore.get(rock, 0.0)) + MHPack.ORE_LUMP_KG
			things.erase(key)
			placed(pid).erase(key)
			kg += MHPack.ORE_LUMP_KG
	return kg
