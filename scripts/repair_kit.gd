class_name MHRepairKit
extends RefCounted
const MHPack := preload("res://scripts/pack.gd")

## What you carry for repairs (docs/archive/design-notes/silent-outposts.md §13-14): the jump
## pack on your belt, and the parts in your pockets: pulled, found in cargo
## or stripped from another machine. Scorched ones are kept as scrap.
##
## The jump pack is a portable battery (2 Dec playtest): a few charges, each a
## lump of energy (CHARGE_KWH) that wakes a dead machine out in the world.
## It refills at a safe spot (the lander's cabin, inside a base), one charge
## at a time, and each one really comes out of that place's batteries; out in
## the world a wreck's or a lost drone's cell can be drained into it once
## (docs/archive/design-notes/silent-outposts.md §17). A bigger pack holds more charges.
## The brush is always with you. The glove heater is gear you find later
## (§17, 2 Dec): until then a frozen part can't be thawed.

const JUMP_CHARGES := 3          # the pack you start with
const CHARGE_KWH := .5           # energy in one charge
const CHARGE_SECONDS := 12.0     # to refill one charge from a safe spot
## The packs there are, by charges held.
const PACK_SIZES := [3, 5, 8]
## Seconds each hand job takes (hold the left mouse). Slower hungry or tired (hands_speed).
const HOLD := {"brush": 3.0, "heat": 5.0, "splice": 3.5, "pull": 1.6, "fit": 1.4, "panel": 2.0, "reseat": 2.0}
const VERBS := {"brush": "Brush the dust off", "heat": "Warm it with your glove heater", "splice": "Splice the connector", "pull": "Pull the part", "fit": "Fit the part", "panel": "Unbolt the panel", "reseat": "Push the connector home and lock it"}
## Bare-hand jobs: hold E, no tool out.
const HAND_JOBS := ["heat", "reseat"]
## Charges a drained cell (a wreck's, a lost drone's) gives, at most.
const CELL_CHARGES := 2
## Suit power the hand heater draws for one thaw.
const HEATER_POWER := .02

static var jump_charges := JUMP_CHARGES
static var jump_capacity := JUMP_CHARGES
static var charge_progress := 0.0      # toward the next charge, 0..1
static var charging := false           # plugged in and drawing just now
static var carried := false            # on your belt in this game (the outposts opening sets it)
static var pocket: Array = []          # part kinds: "relay", or "bad:relay" for scrap
static var heater := false             # the glove heater: found later, not starting kit
static var drained: Array = []         # ids of cells already drained into the pack

static func reset() -> void:
	jump_charges = JUMP_CHARGES
	jump_capacity = JUMP_CHARGES
	charge_progress = 0.0
	charging = false
	carried = false
	pocket = []
	heater = false
	drained = []

static func has_part(kind: String) -> bool:
	return pocket.has(kind)

static func take_part(kind: String) -> bool:
	var i := pocket.find(kind)
	if i < 0: return false
	pocket.remove_at(i)
	return true

## Into the pack (scripts/pack.gd): a part always goes in; if there's no
## space it waits loose until you repack.
static func add_part(kind: String) -> void:
	pocket.append(kind)
	MHPack.sync()

## "relay" → "Relay"; "bad:relay" → "Scorched relay".
static func part_label(kind: String) -> String:
	if kind.begins_with("bad:"): return "Scorched " + kind.trim_prefix("bad:").replace("_", " ")
	return kind.replace("_", " ").capitalize()

## Spend jump-pack charges (a heavier load takes more). False when there
## aren't enough.
static func use_jump(cost := 1) -> bool:
	if jump_charges < cost: return false
	jump_charges -= cost
	return true

static func pack_full() -> bool:
	return jump_charges >= jump_capacity

## Plugged in at a safe spot for `delta` seconds. `draw` is a Callable(kwh)
## -> bool that takes the energy from that place's batteries (false: it can't
## spare it). Returns "charged" when a charge lands, "short" when the place
## couldn't spare the energy, "" otherwise.
static func charge_tick(delta: float, draw: Callable) -> String:
	if pack_full():
		charging = false
		charge_progress = 0.0
		return ""
	charging = true
	charge_progress += delta / CHARGE_SECONDS
	if charge_progress < 1.0: return ""
	if not bool(draw.call(CHARGE_KWH)):
		charge_progress = 0.0
		charging = false
		return "short"
	charge_progress = 0.0
	jump_charges += 1
	if pack_full(): charging = false
	return "charged"

## Unplugged: what was going in is lost.
static func stop_charging() -> void:
	charging = false
	charge_progress = 0.0

## A bigger pack: holds `charges`, and comes with what it holds.
static func upgrade_pack(charges: int) -> bool:
	if charges <= jump_capacity: return false
	jump_capacity = charges
	jump_charges = charges
	return true

## A wreck's or a lost drone's cell, drained into the pack once. Returns the
## charges it gave (0: already drained, or the pack's full).
static func drain_cell(cell_id: String) -> int:
	if drained.has(cell_id) or pack_full(): return 0
	var got := mini(CELL_CHARGES, jump_capacity - jump_charges)
	jump_charges += got
	drained.append(cell_id)
	return got

static func cell_drained(cell_id: String) -> bool:
	return drained.has(cell_id)

## Old saves: fill it all at once.
static func recharge() -> bool:
	if pack_full(): return false
	jump_charges = jump_capacity
	return true

static func export_state() -> Dictionary:
	return {"jump": jump_charges, "jump_cap": jump_capacity, "pocket": pocket.duplicate(), "heater": heater, "drained": drained.duplicate()}

static func load_state(saved: Dictionary) -> void:
	reset()
	if saved.is_empty(): return
	jump_capacity = int(saved.get("jump_cap", JUMP_CHARGES))
	jump_charges = clampi(int(saved.get("jump", jump_capacity)), 0, jump_capacity)
	for p in saved.get("pocket", []): pocket.append(str(p))
	heater = bool(saved.get("heater", false))
	for c in saved.get("drained", []): drained.append(str(c))
