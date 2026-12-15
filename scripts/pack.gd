extends RefCounted
const MHItems := preload("res://scripts/items.gd")

# Loaded with preload() by the scripts that use it (const MHPack), not
# registered as a global class, so it works before the editor rescans.

## The suit pack (docs/archive/design-notes/inventory.md, 5 Dec): one grid for what you carry
## out, packed by hand. Each thing takes a shape; you drag and turn (R) them
## to fit. A full pack is a real choice in the field.
##
## The things themselves stay where each system keeps them (the samples in
## MHSamples.case_items, the parts in MHRepairKit.pocket, the iron-rich rock in
## MHMaterials.carried). The pack owns where each sits on the grid and
## whether there's room: a system asks room_for() before it adds, then sync()
## places the new one in the first space it fits.

## The pack frame you start with; bigger frames come later (step 3).
const START := Vector2i(6, 4)
## Shapes, in cells (w, h) before turning.
const SHAPES := {"regolith": Vector2i(1, 1), "rock": Vector2i(1, 1), "ice_core": Vector2i(1, 3), "part": Vector2i(1, 1), "ore": Vector2i(2, 2)}
const ORE_LUMP_KG := 10.0   # one lump of iron-rich rock (MHMaterials.PULL_KG)

static var size := START
## key -> {"x", "y", "turned"}: where each thing sits.
static var placed: Dictionary = {}

## A kind's shape: samples, parts and rock here, materials and gear in scripts/items.gd.
static func shape_of(kind: String) -> Vector2i:
	if SHAPES.has(kind): return SHAPES[kind]
	return MHItems.shape(kind)

static func reset() -> void:
	size = START
	placed = {}

static func export_state() -> Dictionary:
	var out := {}
	for key in placed: out[key] = [int(placed[key].x), int(placed[key].y), bool(placed[key].turned)]
	return {"size": [size.x, size.y], "placed": out}

static func load_state(state: Dictionary) -> void:
	reset()
	var s: Array = state.get("size", [START.x, START.y])
	size = Vector2i(int(s[0]), int(s[1]))
	var saved: Dictionary = state.get("placed", {})
	for key in saved:
		var p: Array = saved[key]
		placed[str(key)] = {"x": int(p[0]), "y": int(p[1]), "turned": bool(p[2])}
	# No sync here: the parts load later (the opening's kit); the next sync places and tidies.

# ---------- what's in it ----------

## Everything you're carrying: [{key, kind, label, shape, source, ref}].
static func items() -> Array:
	var out: Array = []
	for record in MHSamples.case_items:
		var kind := str(record.kind)
		out.append({"key": "s:%d" % int(record.id), "kind": kind, "label": MHSamples.sample_label(record).capitalize(),
			"shape": SHAPES.get(kind, Vector2i.ONE), "source": "sample", "ref": int(record.id)})
	var seen := {}
	for part in MHRepairKit.pocket:
		var n := int(seen.get(part, 0))
		seen[part] = n + 1
		out.append({"key": "p:%s#%d" % [part, n], "kind": "part", "label": MHRepairKit.part_label(str(part)),
			"shape": SHAPES.part, "source": "part", "ref": str(part), "scrap": str(part).begins_with("bad:")})
	for rock in MHMaterials.carried:
		var lumps := ceili(float(MHMaterials.carried[rock]) / ORE_LUMP_KG - .001)
		for n in lumps:
			out.append({"key": "r:%s#%d" % [rock, n], "kind": "ore", "label": "Iron-rich rock · " + MHSamples.rock_label(str(rock)).to_lower(),
				"shape": SHAPES.ore, "source": "ore", "ref": str(rock)})
	# Loop slice 1: materials and printed gear (scripts/items.gd).
	var counts := {}
	for kind in MHItems.carried:
		var k := str(kind)
		var n := int(counts.get(k, 0))
		counts[k] = n + 1
		out.append({"key": "i:%s#%d" % [k, n], "kind": k, "label": MHItems.label(k), "shape": MHItems.shape(k), "source": "item", "ref": k})
	return out

static func item(key: String) -> Dictionary:
	for it in items():
		if str(it.key) == key: return it
	return {}

## Cells a thing covers where it sits (turned swaps its width and height).
static func cells_of(shape: Vector2i, at: Vector2i, turned: bool) -> Array:
	var s := Vector2i(shape.y, shape.x) if turned else shape
	var out: Array = []
	for x in s.x:
		for y in s.y: out.append(at + Vector2i(x, y))
	return out

## Cells taken, except by `skip`: cell -> key.
static func taken(skip := "") -> Dictionary:
	var out := {}
	var shapes := {}
	for it in items(): shapes[str(it.key)] = it.shape
	for key in placed:
		if key == skip or not shapes.has(key): continue
		for c in cells_of(shapes[key], Vector2i(int(placed[key].x), int(placed[key].y)), bool(placed[key].turned)): out[c] = key
	return out

## Whether a thing of `shape` can sit at `at` (turned or not).
static func fits_at(shape: Vector2i, at: Vector2i, turned: bool, skip := "") -> bool:
	var used := taken(skip)
	for c in cells_of(shape, at, turned):
		if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y or used.has(c): return false
	return true

## The first space a shape fits: {"x", "y", "turned"}, or {}.
static func first_fit(shape: Vector2i, skip := "") -> Dictionary:
	for turned in [false, true]:
		for y in size.y:
			for x in size.x:
				if fits_at(shape, Vector2i(x, y), turned, skip): return {"x": x, "y": y, "turned": turned}
	return {}

## Room for one more of this kind ("regolith", "rock", "ice_core", "part", "ore").
static func room_for(kind: String) -> bool:
	sync()
	return unplaced().is_empty() and not first_fit(shape_of(kind)).is_empty()

## Things you carry that have no space on the grid (an old save's overfull
## case, say): they're still yours, shown loose until you make room.
static func unplaced() -> Array:
	return items().filter(func(it): return not placed.has(str(it.key)))

## New things take the first space they fit; gone things free theirs.
static func sync() -> void:
	var list := items()
	var keys := {}
	for it in list: keys[str(it.key)] = true
	for key in placed.keys():
		if not keys.has(key): placed.erase(key)
	for it in list:
		if placed.has(str(it.key)): continue
		var spot := first_fit(it.shape)
		if not spot.is_empty(): placed[str(it.key)] = spot

## Move (or turn) a thing to `at`: false if it doesn't fit there.
static func move(key: String, at: Vector2i, turned: bool) -> bool:
	var it := item(key)
	if it.is_empty() or not fits_at(it.shape, at, turned, key): return false
	placed[key] = {"x": at.x, "y": at.y, "turned": turned}
	return true

## Leave it behind (Q): it's gone from the pack. A message for the notices.
static func drop(key: String) -> Dictionary:
	var it := item(key)
	if it.is_empty(): return {}
	match str(it.source):
		"sample":
			for i in MHSamples.case_items.size():
				if int(MHSamples.case_items[i].id) == int(it.ref):
					it["data"] = (MHSamples.case_items[i] as Dictionary).duplicate(true)   # step 3: it lies where you left it
					MHSamples.case_items.remove_at(i)
					break
		"part":
			MHRepairKit.take_part(str(it.ref))
		"ore":
			var rock := str(it.ref)
			MHMaterials.carried[rock] = float(MHMaterials.carried.get(rock, 0.0)) - ORE_LUMP_KG
			if float(MHMaterials.carried[rock]) <= .001: MHMaterials.carried.erase(rock)
		"item":
			MHItems.carried.erase(str(it.ref))
	placed.erase(key)
	sync()
	return {"id": "dropped", "title": "Put down: %s" % str(it.label), "text": "It lies where you left it: E picks it up again. " + line(), "tone": "info", "thing": it}

## "Pack: 9 of 24 cells · 2 samples, 1 part, 1 lump of rock"
static func line() -> String:
	sync()
	var used := taken().size()
	var counts := {"sample": 0, "part": 0, "ore": 0, "item": 0}
	for it in items(): counts[str(it.source)] = int(counts[str(it.source)]) + 1
	var bits: Array = []
	if int(counts.sample) > 0: bits.append("%d sample%s" % [counts.sample, "" if int(counts.sample) == 1 else "s"])
	if int(counts.part) > 0: bits.append("%d part%s" % [counts.part, "" if int(counts.part) == 1 else "s"])
	if int(counts.ore) > 0: bits.append("%d lump%s of rock" % [counts.ore, "" if int(counts.ore) == 1 else "s"])
	if int(counts.item) > 0: bits.append("%d material%s and gear" % [counts.item, "" if int(counts.item) == 1 else "s"])
	var loose := unplaced().size()
	return "Pack: %d of %d cells%s%s" % [used, size.x * size.y, (" · " + ", ".join(bits)) if not bits.is_empty() else " · empty", (" · %d loose, no room" % loose) if loose > 0 else ""]

static func full_message(what: String) -> Dictionary:
	return {"id": "pack_full", "title": "No room in the pack", "text": "Not for %s. Open the pack (I) and repack it, leave something behind (Q), or take it home." % what, "tone": "warn"}
