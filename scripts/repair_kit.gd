class_name MHRepairKit
extends RefCounted

## What you carry for repairs (docs/silent-outposts.md §13-14): the jump
## pack on your belt (wakes a dead display for a minute; three charges,
## topped up at home), and the parts in your pockets: pulled, found in cargo
## or stripped from another machine. Scorched ones are kept as scrap.
## The brush and the suit's hand heater are always with you.

const JUMP_CHARGES := 3
## Seconds each hand job takes (hold E). Slower hungry or tired (hands_speed).
const HOLD := {"brush": 3.0, "heat": 5.0, "splice": 3.5, "pull": 1.6, "fit": 1.4, "panel": 2.0}
const VERBS := {"brush": "Brush the dust off", "heat": "Thaw it with the hand heater", "splice": "Splice the connector", "pull": "Pull the part", "fit": "Fit the part", "panel": "Unbolt the panel"}
## Suit power the hand heater draws for one thaw.
const HEATER_POWER := .02

static var jump_charges := JUMP_CHARGES
static var pocket: Array = []          # part kinds: "relay", or "bad:relay" for scrap

static func reset() -> void:
	jump_charges = JUMP_CHARGES
	pocket = []

static func has_part(kind: String) -> bool:
	return pocket.has(kind)

static func take_part(kind: String) -> bool:
	var i := pocket.find(kind)
	if i < 0: return false
	pocket.remove_at(i)
	return true

static func add_part(kind: String) -> void:
	pocket.append(kind)

## "relay" → "Relay"; "bad:relay" → "Scorched relay".
static func part_label(kind: String) -> String:
	if kind.begins_with("bad:"): return "Scorched " + kind.trim_prefix("bad:").replace("_", " ")
	return kind.replace("_", " ").capitalize()

## Use one jump-pack charge. False when it's flat.
static func use_jump() -> bool:
	if jump_charges <= 0: return false
	jump_charges -= 1
	return true

static func recharge() -> bool:
	if jump_charges >= JUMP_CHARGES: return false
	jump_charges = JUMP_CHARGES
	return true

static func export_state() -> Dictionary:
	return {"jump": jump_charges, "pocket": pocket.duplicate()}

static func load_state(saved: Dictionary) -> void:
	reset()
	if saved.is_empty(): return
	jump_charges = int(saved.get("jump", JUMP_CHARGES))
	for p in saved.get("pocket", []): pocket.append(str(p))
