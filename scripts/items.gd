extends RefCounted

# Loaded with preload() (const MHItems) like scripts/pack.gd, not a global class.

## Loop slice 1 (docs/subnautica-loop-gap.md, 5 Dec): Mars materials you pick
## up and the gear the lander's printer makes from them, as things in the
## pack. Iron-rich rock stays in MHMaterials.carried (one 10 kg lump is the
## "iron" of a recipe). Worn gear lives on the suit (scripts/suit.gd addons);
## gear that's printed but not worn is an item here.

const KINDS := {
	"copper": {"label": "Copper wire", "shape": Vector2i(1, 1), "what": "Stripped from the descent stage's torn harnesses and storm debris. Copper's rare on Mars: salvage is where it comes from."},
	"silica": {"label": "Silica", "shape": Vector2i(1, 1), "what": "Pale opaline silica, laid down by hot water long ago. The printer melts it into glass."},
	"basalt": {"label": "Basalt chip", "shape": Vector2i(1, 1), "what": "Dark volcanic rock, everywhere. The printer melts and spins it into basalt fibre, for cloth, straps and soles."},
	"salt": {"label": "Salt crust", "shape": Vector2i(1, 1), "what": "Chloride salts from water that dried in a hollow. The heater pack's chemistry starts here."},
	"gear:air_pack": {"label": "Spare air bottle", "shape": Vector2i(1, 2), "slot": "tank", "what": "A second bottle on the suit's back: about three more hours of air."},
	"gear:lamp": {"label": "Helmet lamp+", "shape": Vector2i(1, 1), "slot": "lamp", "what": "A brighter lamp with a longer, wider beam, for night and the dark under the rim."},
	"gear:boots": {"label": "Lope boots", "shape": Vector2i(2, 2), "slot": "boots", "what": "Basalt-fibre soles with a sprung heel: faster over flat ground, walking or loping."},
	"gear:heater": {"label": "Heater pack", "shape": Vector2i(2, 1), "slot": "layer", "what": "Warms the suit through the night: the cold costs the battery much less."},
	"gear:battery": {"label": "Spare battery", "shape": Vector2i(1, 2), "slot": "power", "what": "A longer charge, for the heater and the lamp."},
	"beacon": {"label": "Beacon stake", "shape": Vector2i(1, 2), "what": "Plant it (Q in the pack) and its light shows on your compass. E to pull it up again."},
}
## The Worn strip's slots, in order, and the suit add-on that fits each.
const SLOTS := ["tank", "lamp", "boots", "layer", "power"]
const SLOT_LABELS := {"tank": "Tank", "lamp": "Lamp", "boots": "Boots", "layer": "Layer", "power": "Power"}

static var carried: Array = []    # kinds, one entry per thing in the pack

static func reset() -> void:
	carried = []

static func export_state() -> Dictionary:
	return {"carried": carried.duplicate()}

static func load_state(state: Dictionary) -> void:
	carried = (state.get("carried", []) as Array).map(func(k): return str(k))

static func label(kind: String) -> String:
	if kind == "ore": return "Iron-rich rock"
	return str(KINDS.get(kind, {}).get("label", kind))

static func shape(kind: String) -> Vector2i:
	return KINDS.get(kind, {}).get("shape", Vector2i.ONE)

static func slot_of(addon: String) -> String:
	return str(KINDS.get("gear:" + addon, {}).get("slot", ""))

static func addon_for(slot: String) -> String:
	for kind in KINDS:
		if str(KINDS[kind].get("slot", "")) == slot: return str(kind).trim_prefix("gear:")
	return ""

## How many of a kind you carry ("ore" counts 10 kg lumps of iron-rich rock).
static func count(kind: String) -> int:
	if kind == "ore": return floori(MHMaterials.carried_kg() / 10.0 + .001)
	return carried.count(kind)

## Takes `n` of a kind from the pack. False (and nothing taken) if short.
static func take(kind: String, n := 1) -> bool:
	if count(kind) < n: return false
	for i in n:
		if kind == "ore":
			for rock in MHMaterials.carried.keys():
				if float(MHMaterials.carried[rock]) >= 10.0 - .001:
					MHMaterials.carried[rock] = float(MHMaterials.carried[rock]) - 10.0
					if float(MHMaterials.carried[rock]) <= .001: MHMaterials.carried.erase(rock)
					break
		else:
			carried.erase(kind)
	return true

## A recipe ({kind: n}) as words: "1 iron-rich rock · 1 copper wire".
static func recipe_line(recipe: Dictionary) -> String:
	var bits: Array = []
	for kind in recipe: bits.append("%d %s" % [int(recipe[kind]), label(str(kind)).to_lower()])
	return " · ".join(bits)

## What's short for a recipe: {kind: missing}.
static func short_of(recipe: Dictionary) -> Dictionary:
	var out := {}
	for kind in recipe:
		var missing := int(recipe[kind]) - count(str(kind))
		if missing > 0: out[str(kind)] = missing
	return out
