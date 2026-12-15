class_name MHRoomTypes
extends RefCounted

## The room model of 14 Nov (docs/archive/design-notes/rooms-and-equipment.md; build plan A3):
## plan by type, place freely.
## 6 Dec (docs/archive/design-notes/timed-plans-pass.md, "Free rooms, found machines"): Subnautica's
## rule. Every room type can be planned from day one; a room does nothing until
## its key machine is in it, and the key machines are scanned where the robots
## left them (data/outposts.json kit_finds) or worked out (the galley). Only the
## felt-need rooms' keys (free_key: Quarters' bunk, Storage's rack) come with
## the room. The core upgrades that once opened room types are gone.
## - Rooms only ever help: no noise or cramped penalties.
## The ids stay from before, so saves keep working; only the names changed.

const ROOMS := {
	# "bonus" is what the build bar says it does now; "" where the bonus
	# comes with a later phase (A5 station chains, A7 vehicles).
	"engineering": {"key": "fabricator", "bonus": "Its Print Shop prints faster", "owner": "Achterberg"},
	"science": {"key": "science_workbench", "bonus": "Finds are analysed here", "owner": "Tupou"},
	"living": {"key": "crew_bunk", "free_key": true, "bonus": "A full night's sleep: rested for longer", "owner": "Mwangi"},
	"galley": {"key": "galley_kitchenette", "bonus": "", "owner": "Mwangi"},
	"hydroponics": {"key": "greenhouse_planter", "bonus": "Grows food", "owner": "Tupou"},
	"storage": {"key": "cargo_rack", "free_key": true, "bonus": "", "owner": ""},
	"vehicle_bay": {"key": "rover_charger", "bonus": "Rover dock: fast charge, air, water and food, wheel bench and add-ons; a drone dock outside", "owner": "Castle"},
	"medical": {"key": "storm_shelter_locker", "bonus": "Twice the hull's shielding", "owner": "Rao"},
	# 6 Dec: Subnautica's scanner room (scripts/survey_console.gd).
	"survey": {"key": "survey_console", "bonus": "Sweeps the land for a material: every outcrop it finds goes on your map", "owner": ""},
}

## Quarters sleep: rested this much longer than a night anywhere else.
const QUARTERS_REST := 1.5
## The Workshop's Print Shop prints this much faster.
const WORKSHOP_PRINT := 1.5

## Old saves' fitted core upgrades, by base: kept and saved so nothing is lost,
## but nothing reads them any more (6 Dec).
static var fitted: Dictionary = {}
## The base you're at (the builder keeps it): "" below means this one.
static var here := "w1"

static func reset() -> void:
	fitted = {}
	here = "w1"

static func export_state() -> Dictionary:
	return {"fitted": fitted.duplicate(true)}

static func load_state(state: Dictionary) -> void:
	fitted = (state.get("fitted", {}) as Dictionary).duplicate(true)

static func gated() -> bool:
	return MHChapterOne.on()

static func label(kind: String) -> String:
	return str(BuildController.ZONE_TYPES.get(kind, {}).get("label", kind))

static func key_of(kind: String) -> String:
	return str(ROOMS.get(kind, {}).get("key", ""))

static func key_label(kind: String) -> String:
	var id := key_of(kind)
	return "" if id.is_empty() else MHChapterOne.label(id)

## Whether a new room of this kind brings its key machine with it.
static func free_key(kind: String) -> bool:
	return not gated() or bool(ROOMS.get(kind, {}).get("free_key", false))

## Whether this room type is on the build bar yet (6 Dec, "appear when found"):
## the felt-need rooms from the start, the rest once you know their key
## machine's plan, and any type you've already built (older saves).
static func found(kind: String, builder: Object = null) -> bool:
	if not gated() or free_key(kind) or not ROOMS.has(kind): return true
	if MHChapterOne.plan_known(key_of(kind)): return true
	if builder != null:
		for z in builder.get("zones"):
			if str(z.get("kind", "")) == kind: return true
	return false

## The room types a newly learned plan puts on the build bar.
static func opened_by(plan_id: String) -> Array:
	var out: Array = []
	if not gated(): return out
	for kind in ROOMS:
		if key_of(str(kind)) == plan_id and not free_key(str(kind)): out.append(str(kind))
	return out

## Room types are never locked now (6 Dec). Kept for the build bar's callers.
static func locked_reason(_kind: String, _base := "") -> String:
	return ""

## What an empty room still needs, for its card and its label ("" when the
## key's in, or the room has none): "No rover charger yet: <where it comes from>".
static func missing_key(kind: String, builder: Object = null, zone: Dictionary = {}) -> String:
	var id := key_of(kind)
	if id.is_empty() or not gated() or free_key(kind): return ""
	if not zone.is_empty() and key_inside(builder, zone): return ""
	var name := MHChapterOne.label(id)
	if MHChapterOne.plan_known(id): return "No %s in it yet: print one and place it" % name
	return "No %s yet. %s" % [name, MHChapterOne.plan_hint(id)]

# ---------- key pieces ----------

## Free key pieces the rooms brought (zones placed with "key_piece"), by id.
static func key_grants(id: String, builder: Object) -> int:
	if builder == null: return 0
	var count := 0
	for zone in builder.get("zones"):
		if bool(zone.get("key_piece", false)) and key_of(str(zone.get("kind", ""))) == id: count += 1
	return count

## Whether the room's key piece is inside it: its bonus works.
static func key_inside(builder: Object, zone: Dictionary) -> bool:
	var id := key_of(str(zone.get("kind", "")))
	if id.is_empty() or builder == null: return false
	for item in builder.get("placed_interior"):
		if str(item.get("id", "")) != id: continue
		var at: Vector3 = item.get("position", Vector3.ZERO)
		if is_same(builder.call("_zone_at_point", Vector2(at.x, at.z)), zone): return true
	return false

## The room the player is in has its bonus working: the kind, or "".
static func bonus_room_at(builder: Object, point: Vector3) -> String:
	if builder == null or not bool(builder.call("is_inside", point)): return ""
	var zone: Dictionary = builder.call("_zone_at_point", Vector2(point.x, point.z))
	if zone.is_empty() or not ROOMS.has(str(zone.get("kind", ""))): return ""
	return str(zone.kind) if key_inside(builder, zone) else ""
