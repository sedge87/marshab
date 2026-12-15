extends RefCounted
const MHItems := preload("res://scripts/items.gd")
const MHPack := preload("res://scripts/pack.gd")
const MHLocker := preload("res://scripts/locker.gd")

# Loaded with preload() (const MHFinds), like scripts/pack.gd.

## Loop slice 5 (docs/archive/design-notes/subnautica-loop-gap.md, 5 Dec): base recipes by item.
## Some Print Shop plans (data/plans.json "items") and the hydroponics room
## need named finds as well as bulk kg: clay, silica, gypsum, magnetite,
## copper, iron-rich rock ("ore"). They come from your pack and from lockers
## within reach of the spot (MHLocker.NEAR_M, as the Lab and the hopper reach).

## How many of a kind there are: the pack, then the lockers near `at`.
static func have(kind: String, builder: Object, at: Vector3) -> int:
	var n := MHItems.count(kind)
	if builder == null or at == Vector3.INF: return n
	for l in MHLocker.near(builder, at):
		for it in MHLocker.items(str(l.pid)):
			if str(it.kind) == kind: n += 1
	return n

## What's short: {kind: missing}.
static func short_of(items: Dictionary, builder: Object, at: Vector3) -> Dictionary:
	var out := {}
	for kind in items:
		var missing := int(items[kind]) - have(str(kind), builder, at)
		if missing > 0: out[str(kind)] = missing
	return out

## Takes them: the pack first, then the nearby lockers. False (nothing taken) if short.
static func take(items: Dictionary, builder: Object, at: Vector3) -> bool:
	if not short_of(items, builder, at).is_empty(): return false
	for kind in items:
		var left := int(items[kind])
		var from_pack := mini(left, MHItems.count(str(kind)))
		if from_pack > 0: MHItems.take(str(kind), from_pack)
		left -= from_pack
		if left <= 0 or builder == null: continue
		for l in MHLocker.near(builder, at):
			var pid := str(l.pid)
			for it in MHLocker.items(pid):
				if left <= 0: break
				if str(it.kind) != str(kind): continue
				var locker: Dictionary = MHLocker.lockers.get(pid, {})
				(locker.get("things", {}) as Dictionary).erase(str(it.key))
				(locker.get("placed", {}) as Dictionary).erase(str(it.key))
				left -= 1
	MHPack.sync()
	return true

## A cancelled job's finds back into the pack (loose if it's full).
static func give_back(items: Dictionary) -> void:
	for kind in items:
		for i in int(items[kind]):
			if str(kind) == "ore": MHMaterials.carried["hematite"] = float(MHMaterials.carried.get("hematite", 0.0)) + MHPack.ORE_LUMP_KG
			else: MHItems.carried.append(str(kind))
	MHPack.sync()

static func label(kind: String) -> String:
	return "iron-rich rock" if kind == "ore" else MHItems.label(kind).to_lower()

## "2 clay · 1 silica".
static func line(items: Dictionary) -> String:
	var bits: Array = []
	for kind in items: bits.append("%d %s" % [int(items[kind]), label(str(kind))])
	return " · ".join(bits)

## "Short: 1 clay (the raised riverbeds, ...)", with where the field says it lies.
static func short_line(items: Dictionary, builder: Object, at: Vector3, field: Object = null) -> String:
	var short := short_of(items, builder, at)
	if short.is_empty(): return ""
	var bits: Array = []
	for kind in short:
		var where := str(field.call("hint", str(kind))) if field != null and field.has_method("hint") else ""
		if str(kind) == "copper" and where.is_empty(): where = "strip debris or wrecks"
		bits.append("%d %s%s" % [int(short[kind]), label(str(kind)), (" (" + where + ")") if not where.is_empty() else ""])
	return "Short: " + ", ".join(bits)
