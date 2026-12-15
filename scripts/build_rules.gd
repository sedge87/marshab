extends RefCounted

## The builder's rules for step 3c (docs/archive/design-notes/systems-and-items.md §14, "Setting
## it down"), split out of scripts/build_controller.gd so the first lesson
## lives in one place. Since 14 Nov (A3) the carried module is the walker's
## core (zone kind "general"): airlock, life support and the power hub on its
## rack, and a poor bunk. "Module" below means the core.
## - B does nothing before the General Module is home ("Nothing to build with
##   yet"). Creative stays open.
## - With the walker parked, the Site plan offers only the General Module
##   (its fixed footprint, carried whole) and its Airlock. Rooms go only where
##   you've explored.
## - Once both are placed and the plan is closed, the walker carries the
##   module there and lowers it (scripts/walker.gd).
## - Inside, the Interior view offers only the fit-out kit until it's placed.
## No walker in the world (Creative, older saves, tests): no rules.
## Several bases (A4): each walker seeds its own base (its id is the base's).
## These rules are about the base the Site plan is on (builder.active_base):
## its walker, its core.

const CELL := 3.0
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
## The module as the walker carries it: 2 × 3 cells (6 × 9 m).
const MODULE_CELLS := Vector2i(2, 3)
## Seen this much on the Map (scripts/known_things.gd seen_at) counts as explored.
const EXPLORED := .5
## The fit-out kit that rides with the module: unfolded where you put it.
## 6 Dec playtest: "the player shouldn't start with any free objects to
## place. Just the print shop and site plan terminal." No bunk, rack, table or
## chair: print them. (The terminal is added by kit(); the Print Shop comes
## in its own box, unpack_print_shop().)
const KIT := {}

## The walker of the base the plan is on, or null.
static func walker(builder: Node) -> Node:
	if builder == null or not builder.is_inside_tree(): return null
	var base := str(builder.get("active_base"))
	for node in builder.get_tree().get_nodes_in_group("walker"):
		if str(node.get("base_id")) == base: return node
	return null

## A version 3 game (the opening slice, docs/archive/design-notes/opening-slice.md).
static func slice(builder: Node) -> bool:
	var world: Node = builder.get("world") if builder != null else null
	return world != null and int(world.get("opening_version")) >= 3

## The kit's pieces, by game: version 3 adds the Site plan terminal.
static func kit(builder: Node) -> Dictionary:
	var out := KIT.duplicate()
	if slice(builder): out[TERMINAL] = 1
	return out
const TERMINAL := "site_plan_terminal"

## Any walker in the world: the core comes only on one.
static func active(builder: Node) -> bool:
	return MHGame.game_mode != "creative" and builder != null and builder.is_inside_tree() and builder.get_tree().get_first_node_in_group("walker") != null

## "" (no rules, or the module is down), "waiting" (still out there),
## "set_down" (parked: place the module and its airlock), "delivering"
## (carrying it to the spot and lowering it).
static func stage(builder: Node) -> String:
	if not active(builder) or walker(builder) == null: return ""
	match str(walker(builder).get("state")):
		"stalled", "walking", "ready", "travelling", "heading": return "waiting"
		"parked": return "set_down"
		"coming": return "delivering" if bool(walker(builder).get("marked")) else "set_down"   # v2: mark the spot while it crawls home
		"carrying", "lowering": return "delivering"
	return ""

## Why B can't open the Site plan now ("" when it can).
static func b_reason(builder: Node, at_terminal := false) -> String:
	# The opening slice's rule: rooms are planned at a Site plan terminal. B
	# inside a room furnishes it (22 Nov playtest: "bring it back... i never
	# meant for us to remove it": snap, turn and remove all live there).
	# 23 Nov: B furnishes inside a room and places outdoor props outside;
	# it works once the fit-out kit's box is open. Rooms stay at the terminal.
	match stage(builder):
		"waiting": return "Nothing to build with yet" if str(walker(builder).get("state")) != "travelling" else "The walker is still on its way"
		"delivering":
			if str(walker(builder).get("state")) == "coming": return "The module's spot is marked"
			return "The walker is setting the module down"
	if not at_terminal and slice(builder) and not kit_open() and not kit_left(builder).is_empty(): return "Open the fit-out kit first"
	return ""

static func b_detail(builder: Node) -> String:
	if slice(builder) and stage(builder) in ["", "set_down"]:
		if not kit_open() and not kit_left(builder).is_empty(): return "The kit box is on the General Module's floor. Open it (E), then B furnishes."
		return "B furnishes the room you're in, or places outdoor gear outside. New rooms are planned at a Site plan terminal."
	match stage(builder):
		"waiting": return "The base's first room is still out there on its walker."
		"delivering":
			if str(walker(builder).get("state")) == "coming": return "Walker 1 brings it in overnight and sets it down on your mark."
			return "Watch it come down, then walk over and cycle in."
	return ""

## Whether a part is on the bar right now.
static func offered(builder: Node, kind: String) -> bool:
	if stage(builder) == "set_down": return kind in ["general", "airlock"]
	# The core comes only on a walker (one walker, one base; A3, 14 Nov):
	# never drawn by hand once there's a walker in the world. Creative still can.
	if kind == "general" and active(builder): return stowed(builder)   # a core you took down goes back up from the store
	# The story game: the crew's pad goes where you've proven the ground
	# (the new job, docs/archive/design-notes/opening-slice.md Scene 12), not straight off the
	# bar (23 Nov playtest). Until that's built, it isn't offered.
	if kind == "landing_pad" and slice(builder): return false
	# 6 Dec: a room type shows on the bar once you've found its key machine (Subnautica's blueprints).
	if MHRoomTypes.ROOMS.has(kind) and not MHRoomTypes.found(kind, builder): return false
	return true

## A base's carried core, once placed in the plan (or {}): the plan's base
## unless one's named.
static func module_zone(builder: Node, base := "") -> Dictionary:
	if base.is_empty(): base = str(builder.get("active_base"))
	for zone in builder.get("zones"):
		if bool(zone.get("carried", false)) and str(zone.get("base", "w1")) == base: return zone
	return {}

## The General Module's fixed footprint at `at`, or [] when it isn't fixed.
## R (the airlock arrow) turns it: long side along the arrow.
## The kit drop: a click (or the hover) is the full 6-cell hab, turned by R;
## a drag draws your own rectangle (from `from` to `at`), up to 6 cells.
static func fixed_cells(builder: Node, kind: String, at: Vector2i, from := Vector2i(999, 999)) -> Array:
	if kind != "general" or stage(builder) != "set_down" or at.x == 999: return []
	if kit_drop(builder) and from.x != 999 and from != at: return []
	var dir: Vector2i = builder.get("airlock_direction")
	var size := MODULE_CELLS if dir.y != 0 else Vector2i(MODULE_CELLS.y, MODULE_CELLS.x)
	var out: Array = []
	var start := at - Vector2i(size.x / 2, size.y / 2)
	for x in size.x:
		for z in size.y: out.append(start + Vector2i(x, z))
	return out

## The cargo a placement costs, or -1 to use the usual cost. The carried
## module came down whole: nothing to pay.
static func cost(builder: Node, kind: String) -> int:
	if kind == "general" and (stage(builder) == "set_down" or stowed(builder)): return 0
	# 23 Nov playtest: the first Quarters is paid like any room, as big as
	# the regolith allows (the Print Shop's sack and the starter bin).
	if first_quarters(builder, kind) and not slice(builder): return 0
	return -1

## A6: the guided chapters' first Quarters liner came with Walker 1 (nothing
## printed yet to pay for a shell), at its base, while none stands.
static func first_quarters(builder: Node, kind: String) -> bool:
	if kind != "living" or not active(builder) or module_zone(builder).is_empty(): return false
	var world: Node = builder.get("world")
	var days: Node = world.get("opening_days") if world != null else null
	if days == null or not days.has_method("guided") or not bool(days.guided()): return false
	for zone in builder.get("zones"):
		if str(zone.get("kind", "")) == "living": return false
	return true

## Walker 1's free Quarters liner: up to this many cells (a 6 × 6 m room).
const FREE_QUARTERS_CELLS := 4

## Extra reasons a zone can't go here ("" when it can).
static func zone_reason(builder: Node, kind: String, cells: Array) -> String:
	if not active(builder): return ""
	if first_quarters(builder, kind) and not slice(builder) and cells.size() > FREE_QUARTERS_CELLS: return "Walker 1's Quarters liner covers up to %d cells" % FREE_QUARTERS_CELLS
	if stage(builder) == "set_down":
		if not offered(builder, kind): return "Only the core and its airlock for now"
		if kind == "general" and not module_zone(builder).is_empty(): return "There's only the one module: undo it to move it"
		if kind == "airlock" and module_zone(builder).is_empty(): return "Set the module down first"
		# The silent-outposts carrier (3 Dec): anywhere on its site's levelled square.
		if kind in ["general", "airlock"] and bool(walker(builder).get("carrier")):
			if kind == "general" and cells.size() > KIT_CELLS: return "Walker 1 carries shell for %d cells: this is %d" % [KIT_CELLS, cells.size()]
			if kind == "general" and cells.size() < MIN_HAB_CELLS: return "At least %d cells: the terminal, the Print Shop and a bunk need the room" % MIN_HAB_CELLS
			var check: Array = cells.duplicate()
			if kind == "general": check.append(airlock_cell(cells, builder.get("airlock_direction")))
			for cell in check:
				if not MHSiteTerrain.in_graded(cell.x * CELL, cell.y * CELL, -1.5): return "Keep it on the levelled ground (the door too)"
			return ""
	if kind != "trench":
		for cell in cells:
			if not explored(builder, Vector2(cell.x * CELL, cell.y * CELL)): return "Only where you've explored: walk there first"
	return ""

## Ground you've seen with your own eyes (the Map's clear part).
static func explored(builder: Node, site: Vector2) -> bool:
	var world: Node = builder.get("world")
	var known: Node = world.get("known") if world != null else null
	if known == null: return true
	return float(known.seen_at(site + known.origin)) >= EXPLORED

## A zone just placed: the module is marked as carried (free, one only).
static func placed(builder: Node, zone: Dictionary) -> void:
	if str(zone.kind) == "general" and (stage(builder) == "set_down" or stowed(builder)):
		if stowed(builder): zone["rebuilt"] = true
		zone["carried"] = true
		zone["cost"] = 0
	elif first_quarters(builder, str(zone.kind)) and not slice(builder):
		zone["kit"] = true   # A6: the first Quarters liner came in Walker 1's kit (not the story game, 23 Nov)
		zone["cost"] = 0

## The carrier's hab (3 Dec playtest: "so it's theirs"): one click places the
## module and its airlock together, the airlock out the middle of the side
## the arrow points to. Placing again (after an undo) replaces the old one.
static func with_airlock(builder: Node, zone: Dictionary) -> void:
	if bool(zone.get("rebuilt", false)):
		zone.erase("rebuilt")
		var base := str(builder.get("active_base"))
		zone["base"] = base
		(builder.get("bases")[base] as Dictionary).erase("core_stowed")
		var world: Node = builder.get("world")
		builder.call("_rebuild")
		if world != null and world.has_method("start_core"): world.start_core(base)
		var opening: Node = world.get("outposts") if world != null else null
		if opening != null and opening.has_method("core_back_up"): opening.core_back_up()
		builder.call("_flash_notice", "valid", "The core's back up", "Its life support's starting. The grow cabinet's back in its place.")
		return
	if str(zone.kind) != "general" or not bool(zone.get("carried", false)) or walker(builder) == null or not bool(walker(builder).get("carrier")): return
	var base := str(builder.get("active_base"))
	var zones: Array = builder.get("zones")
	for i in range(zones.size() - 1, -1, -1):
		if str(zones[i].kind) == "airlock" and str(zones[i].get("base", "w1")) == base: zones.remove_at(i)
	var dir: Vector2i = builder.get("airlock_direction")
	var at := airlock_cell(zone.cells, dir)
	zone["base"] = base
	zones.append({"kind": "airlock", "cells": [at], "door_direction": dir, "cost": 0, "base": base})
	var used: int = (zone.cells as Array).size()
	# 6 Dec playtest: no confirm step. Drawn is built: Walker 1 sets off now.
	if build_now(builder):
		builder.call("_flash_notice", "valid", "Walker 1's building your hab: %d of %d cells" % [used, KIT_CELLS], "It walks to the stakes and puts it together, airlock first.")

## The kit drop (5 Dec, docs/archive/design-notes/first-base-kit.md): Walker 1 brings flat-packed
## shell for this many cells and one airlock, and you draw the hab.
const KIT_CELLS := 6
const MIN_HAB_CELLS := 4
## Shell you don't use goes to the Print Shop, melted down, this much a cell.
const SPARE_SHELL_KG := 25.0
## What's on Walker 1's cradle, in one line (the pad screen, the plan, notices).
const KIT_LINE := "hab shell for 6 cells · 1 airlock · the Site terminal · the Print Shop · 400 kg feedstock · 10 rations"

## The silent-outposts carrier's kit drop is on (not older openings' walkers).
static func kit_drop(builder: Node) -> bool:
	var w := walker(builder)
	return w != null and bool(w.get("carrier"))

## The airlock's cell: out of the middle of the side the arrow points to.
static func airlock_cell(cells: Array, dir: Vector2i) -> Vector2i:
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := -lo
	for c in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var mid := (lo + hi) / 2
	return Vector2i(hi.x + 1 if dir.x > 0 else (lo.x - 1 if dir.x < 0 else mid.x), hi.y + 1 if dir.y > 0 else (lo.y - 1 if dir.y < 0 else mid.y))

## The Site plan's tray line while you plan the kit hab.
static func tray_line(builder: Node) -> String:
	if stage(builder) != "set_down" or not kit_drop(builder): return ""
	var module := module_zone(builder)
	var used := 0 if module.is_empty() else (module.cells as Array).size()
	return "WALKER 1'S KIT · shell %d of %d cells · airlock %s · Site terminal · Print Shop" % [used, KIT_CELLS, "planned" if used > 0 else "1"]

## The plan's ready to build: the hab and its airlock are placed.
static func ready_to_build(builder: Node) -> bool:
	if stage(builder) != "set_down" or not kit_drop(builder) or module_zone(builder).is_empty(): return false
	for zone in builder.get("zones"):
		if str(zone.kind) == "airlock" and str(zone.get("base", "w1")) == str(builder.get("active_base")): return true
	return false

## Taking the core down (3 Dec playtest: "complete freedom for their base"):
## the base's core module whose walker has gone, packed into the store whole.
static func stowed(builder: Node, base := "") -> bool:
	if base.is_empty(): base = str(builder.get("active_base"))
	return bool((builder.get("bases") as Dictionary).get(base, {}).get("core_stowed", false))

## Why this core can't come down yet ("" when it can): it comes down empty.
static func core_down_reason(builder: Node, zone: Dictionary) -> String:
	var cells: Array = zone.cells
	var things := 0
	for item in builder.get("placed_equipment"):
		if cells.has(item.get("cell", Vector2i(9999, 9999))): things += 1
	for item in builder.get("placed_interior"):
		if cells.has(item.get("zone_cell", Vector2i(9999, 9999))): things += 1
	var world: Node = builder.get("world")
	var opening: Node = world.get("outposts") if world != null else null
	var crates := int(opening.sealed_crates()) if opening != null and opening.has_method("sealed_crates") and str(zone.get("base", "w1")) == "w1" else 0
	if things > 0 and crates > 0: return "%d thing%s inside, and %d sealed crate%s: take them out first" % [things, "" if things == 1 else "s", crates, "" if crates == 1 else "s"]
	if things > 0: return "%d thing%s inside: take %s out first (Delete on each)" % [things, "" if things == 1 else "s", "it" if things == 1 else "them"]
	if crates > 0: return "%d sealed crate%s inside: open %s first" % [crates, "" if crates == 1 else "s", "it" if crates == 1 else "them"]
	return ""

## The plan closed: with the module and an airlock placed, the walker goes.
static func plan_closed(builder: Node) -> void:
	# The crew's pad, once the plan closes on it, is down for good (A4).
	for zone in builder.get("zones"):
		if str(zone.get("kind", "")) == "landing_pad" and not bool(zone.get("down", false)):
			zone["down"] = true
			builder.set("_history", (builder.get("_history") as Array).filter(func(step): return not (str(step.get("type", "")) == "zone" and is_same(step.zone, zone))))
			MHNotices.post("valid", "The landing pad is down", "%s is the main base now: the crew will land here." % MHBases.label_for(str(zone.get("base", "w1"))), "log")
	if stage(builder) != "set_down": return
	var module := module_zone(builder)
	if module.is_empty(): return
	var has_airlock := false
	for zone in builder.get("zones"):
		if str(zone.kind) == "airlock" and str(zone.get("base", "w1")) == str(builder.get("active_base")): has_airlock = true
	if not has_airlock: return
	if kit_drop(builder):
		# The kit drop: closing keeps the plan; Build this sends the walker.
		MHNotices.post("info", "Your hab plan's kept", "Walker 1 waits. Open the Site plan again (E on it, or B) and press Build this when you're happy.", "", 1)
		return
	build_now(builder)

## Build this (the kit drop), or the old close: the walker takes the plan.
static func build_now(builder: Node) -> bool:
	var module := module_zone(builder)
	if module.is_empty() or walker(builder) == null: return false
	if kit_drop(builder): MHChapterOne.unpacked["starter_feedstock"] = true   # the kit's feedstock comes with the Print Shop instead
	var spare := KIT_CELLS - (module.cells as Array).size()
	if kit_drop(builder) and spare > 0 and not bool(module.get("spare_paid", false)):
		module["spare_paid"] = true
		MHChapterOne.feedstock_kg += spare * SPARE_SHELL_KG
	# Set down for good: undo no longer takes the module or its airlock back.
	builder.set("_history", (builder.get("_history") as Array).filter(func(step): return not (str(step.get("type", "")) == "zone" and (bool(step.zone.get("carried", false)) or str(step.zone.get("kind", "")) == "airlock"))))
	if str(walker(builder).get("state")) == "coming": walker(builder).mark(module)
	else: walker(builder).deliver(module)
	return true

## The fit-out kit still to place: the only things on the Interior bar until
## it's all out of its crate.
static func kit_left(builder: Node) -> Array:
	if not active(builder) or str(walker(builder).get("state")) != "done": return []
	var out: Array = []
	for id in kit(builder):
		if MHChapterOne.available(str(id), builder) > 0: out.append(str(id))
	return out

## Lowered: the kit's pieces join the stock (placed for free).
static func give_kit(builder: Node = null) -> void:
	var pieces: Dictionary = kit(builder) if builder != null else KIT
	for id in pieces:
		MHChapterOne.stock[id] = int(MHChapterOne.stock.get(id, 0)) + int(pieces[id])
	# 22 Nov playtest: something to work with. Walker 1 carries a starter bin
	# of feedstock (a sol's intake), so the first prints don't wait.
	if builder != null and slice(builder) and not MHChapterOne.unpacked.has("starter_feedstock"):
		MHChapterOne.unpacked["starter_feedstock"] = true
		MHChapterOne.feedstock_kg += STARTER_FEEDSTOCK_KG
const STARTER_FEEDSTOCK_KG := 150.0

## 23 Nov playtest: in the story game the Print Shop comes packed in the
## fit-out kit box, with its regolith intake and a sack of regolith (it was
## pallet 6's crate; pallet 6 now carries the survey sled). Once only.
const PRINT_SHOP_FEEDSTOCK_KG := 250.0
static func unpack_print_shop() -> bool:
	if MHChapterOne.unpacked.has("print_shop"): return false
	MHChapterOne.unpacked["print_shop"] = true
	for id in ["fabricator", "regolith_intake"]:
		MHChapterOne.stock[id] = int(MHChapterOne.stock.get(id, 0)) + 1
	MHChapterOne.feedstock_kg += PRINT_SHOP_FEEDSTOCK_KG
	unpack_chunk_three()
	return true

## Chunk 3 (24 Nov, docs/archive/design-notes/assets-chunk3-review.md): the EVA station, the base
## radio and the salvage tub come in the same kit box. Extra stock, not KIT
## pieces, so a save past the kit isn't told it has pieces left to place.
## 6 Dec playtest ("no free objects"): only the EVA station now, a survival
## basic (suit air and power). The base radio and salvage tub are printed.
## The regolith intake stays in the Print Shop's box: it's the base's one
## steady regolith supply, and printing it takes 250 kg of regolith.
const CHUNK_THREE_KIT := ["eva_station"]
static func unpack_chunk_three() -> bool:
	if MHChapterOne.unpacked.has("eva_station"): return false
	MHChapterOne.unpacked["eva_station"] = true
	for id in CHUNK_THREE_KIT:
		MHChapterOne.stock[id] = int(MHChapterOne.stock.get(id, 0)) + 1
	return true

## A save whose kit box was opened before chunk 3: give them once.
static func catch_up_chunk_three(builder: Node) -> void:
	if MHChapterOne.unpacked.has("eva_station") or not MHChapterOne.unpacked.has("print_shop") or not slice(builder): return
	unpack_chunk_three()

## A save from before the move: its kit box was opened without the Print
## Shop in it. Give it once, unless it already came off pallet 6.
static func catch_up_print_shop(builder: Node) -> void:
	if MHChapterOne.unpacked.has("print_shop") or not slice(builder) or not kit_open(): return
	if int(MHChapterOne.stock.get("fabricator", 0)) > 0 or MHChapterOne.placed_count("fabricator", builder) > 0:
		MHChapterOne.unpacked["print_shop"] = true
		return
	unpack_print_shop()

## Version 3: the whole kit goes on the build list once its box is open
## (scripts/kit_crate.gd), and nothing before.
static func unpacked_kit(builder: Node) -> Array:
	var left := kit_left(builder)
	if not slice(builder) or kit_open(): return left
	return []

## The fit-out kit box is open (23 Nov: one box unlocks B). A save from the
## crate-a-piece days counts as open once any crate was.
static func kit_open() -> bool:
	if MHChapterOne.unpacked.has("kit_box"): return true
	for key in MHChapterOne.unpacked:
		if str(key).begins_with("kit:"): return true
	return false
