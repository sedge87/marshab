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
	"gear:air_pack": {"label": "Spare air bottle", "shape": Vector2i(1, 2), "slot": "tank", "what": "A second bottle on the suit's back: about five more hours of air."},
	"gear:headlamp": {"label": "Helmet lamp", "shape": Vector2i(1, 1), "slot": "lamp", "what": "A plain lamp for the helmet: the bare suit has none. F lights the way at night."},
	"gear:lamp": {"label": "Helmet lamp+", "shape": Vector2i(1, 1), "slot": "lamp", "what": "A brighter lamp with a longer, wider beam, for night and the dark under the rim."},
	"gear:boots": {"label": "Lope boots", "shape": Vector2i(2, 2), "slot": "boots", "what": "Basalt-fibre soles with a sprung heel: faster over flat ground, walking or loping."},
	"gear:heater": {"label": "Heater pack", "shape": Vector2i(2, 1), "slot": "layer", "what": "Warms the suit through the night: the cold costs the battery much less."},
	"gear:battery": {"label": "Spare battery", "shape": Vector2i(1, 2), "slot": "power", "what": "A longer charge, for the heater and the lamp."},
	"gypsum": {"label": "Gypsum", "shape": Vector2i(1, 1), "what": "White calcium sulphate from the veins in the dry channel's walls: water ran through cracks here and left it behind (Curiosity found veins like these at Gale). Plaster, and a fertiliser for the greens."},
	"magnetite": {"label": "Magnetite sand", "shape": Vector2i(1, 1), "what": "Black, heavy, magnetic sand, sorted out by the wind on the dark dune sea. Magnets and motors: the Print Shop needs it for the ice drill and the atmosphere processor."},
	"clay": {"label": "Clay", "shape": Vector2i(1, 1), "what": "Smectite clay from the raised riverbeds: mud an old river laid down. Fired, it makes ceramic: filters and the scrubber's bed."},
	"fertiliser": {"label": "Fertiliser", "shape": Vector2i(1, 1), "what": "Gypsum ground fine with a little salt. E on the grow cabinet feeds it: the greens grow twice as fast for three sols."},
	"gear:big_bottle": {"label": "Big air bottle", "shape": Vector2i(1, 3), "slot": "tank", "what": "A long iron bottle with a clay-sealed regulator: about eight more hours of air, where the spare gives five. Enough to walk to the dark dune sea and back."},
	"gear:scrubber": {"label": "CO2 scrubber", "shape": Vector2i(2, 2), "slot": "back", "what": "A clay-bed scrubber on the back plate: when you lope or work hard you breathe easier, and the air lasts about a quarter longer."},
	"gear:cape": {"label": "Storm cape", "shape": Vector2i(2, 2), "slot": "layer", "what": "Basalt cloth lined with gypsum board: it does the heater pack's job at night, and keeps the cold off you."},
	"beacon": {"label": "Beacon stake", "shape": Vector2i(1, 2), "what": "Plant it (Q in the pack) and its light shows on your compass. E to pull it up again."},
}
## The Worn strip's slots, in order, and the suit add-on that fits each.
const SLOTS := ["tank", "back", "lamp", "boots", "layer", "power"]
const SLOT_LABELS := {"tank": "Tank", "back": "Back", "lamp": "Lamp", "boots": "Boots", "layer": "Layer", "power": "Power"}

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

## The add-on worn in a slot, from the suit's list ("" for none). Some slots
## take one of two (tank: spare or big bottle; layer: heater or cape).
static func worn_in(slot: String, addons: Array) -> String:
	for a in addons:
		if slot_of(str(a)) == slot: return str(a)
	return ""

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
