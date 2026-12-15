extends RefCounted

# Loaded with preload() (const MHItems) like scripts/pack.gd, not a global class.

## Loop slice 1 (docs/archive/design-notes/subnautica-loop-gap.md, 5 Dec): Mars materials you pick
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
	"gear:jump_pack_big": {"label": "Big jump pack", "shape": Vector2i(1, 1), "slot": "belt", "what": "Eight charges on your belt instead of five: enough to wake a hatch, light a beacon and still limp a flat buggy home. Goes on as soon as it's made."},
	"gear:pack_frame_6x6": {"label": "6 × 6 pack frame", "shape": Vector2i(1, 1), "slot": "pack", "what": "A taller frame for your suit pack: two more rows. Your pack grows the moment it's made."},
	"gear:pack_frame_8x6": {"label": "8 × 6 pack frame", "shape": Vector2i(1, 1), "slot": "pack", "what": "The robots' wide frame: two more columns on the 6 × 6. Your pack grows the moment it's made."},
	"perchlorate": {"label": "Perchlorate salt", "shape": Vector2i(1, 1), "what": "White salt left when the ice fields' salty ice is melted down in the Lab. Toxic to drink, but it holds oxygen: the bench makes oxygen candles from it."},
	"water_pouch": {"label": "Water pouch", "shape": Vector2i(1, 2), "what": "A litre of drinking water in a soft pouch. Fill it at a dispenser. Outside, open the pack (I), point at it and press E: it clips to the suit's fill port and tops up the drink bag."},
	"packed_meal": {"label": "Packed meal", "shape": Vector2i(1, 1), "what": "Your own harvest, cooked and sealed at the galley. It keeps about 30 sols. Eat it inside (E in the pack), like a ration: trip food."},
	"algae_culture": {"label": "Algae culture", "shape": Vector2i(1, 1), "what": "A sealed bag of live spirulina, green and warm. E on an empty algae tank seeds it. A thick tank can give you another."},
	"seed_tubers": {"label": "Seed tubers", "shape": Vector2i(1, 1), "what": "Seed potatoes from the Greenhouse's frozen store. G on a grow tray picks potatoes: the first planting uses this, and the trays keep their own seed after that."},
	"ration": {"label": "Ration pack", "shape": Vector2i(1, 1), "what": "A day's sealed meal from the lander's crate. Eat it inside (E in the pack): the lander, a base, a vehicle's cabin. Outside, the helmet stays on."},
	"o2_candle": {"label": "Oxygen candle", "shape": Vector2i(1, 2), "what": "Perchlorate and iron powder in a can. Open the pack (I), point at it and press E: it burns for about two hours of air, like the ISS's backup oxygen. One use."},
	"gear:slate_thermal": {"label": "Slate thermal core", "shape": Vector2i(1, 1), "slot": "belt", "what": "A small uncooled heat sensor for the slate's camera: the Thermal lens. Rock glows after dusk, ice-cold ground shows in the afternoon, and holes into the ground stand out, warm at night and cool by day."},
	"gear:slate_demod": {"label": "Slate demodulator", "shape": Vector2i(1, 1), "slot": "belt", "what": "A board for the slate's radio. The Signal lens shows each peak's shape (steady or blip), learns what each shape is once you've stood on one, and the mouse wheel tunes it to one shape."},
	"gear:line_launcher": {"label": "Line launcher", "shape": Vector2i(1, 1), "slot": "belt", "what": "A gas launcher clipped to your line kit: it fires an anchor dart up to 35 m onto rock above you, and a rope drops to you. One line kit a shot. Mesa tops, scarps, ice walls, and the way back up out of the deep."},
	"line_kit": {"label": "Line kit", "shape": Vector2i(1, 3), "what": "A 40 m basalt-fibre rope and two anchors. Hold the line kit (6), test the rock with a tap, hold to set an anchor at an edge, and the rope drops to the next place you can stand. A rigged rope stays for good."},
	"relay_stake": {"label": "Relay stake", "shape": Vector2i(1, 1), "what": "A stake with a little radio relay. Underground your slate has no link; each stake carries it about 30 m. Plant a chain from the cave's mouth (Q in the pack) and the map works down there. E pulls one up."},
	"gear:cape": {"label": "Storm cape", "shape": Vector2i(2, 2), "slot": "layer", "what": "Basalt cloth lined with gypsum board: it does the heater pack's job at night, and keeps the cold off you."},
	# Slice 8 (6 Dec): made at the Workshop's equipment bench (scripts/equipment_bench.gd).
	# One lamp head at a time in the lamp slot (the helmet's own lamp when it's empty).
	"gear:lamp_wide": {"label": "Wide lamp head", "shape": Vector2i(1, 1), "slot": "lamp", "what": "A broad, even flood: everything at arm's length and the ground round your feet lit at once. For work, not distance."},
	"gear:lamp_long": {"label": "Long-throw head", "shape": Vector2i(1, 1), "slot": "lamp", "what": "A tight, hard beam that reaches about 60 m at night. You see the next rock before you walk into it, and not much either side."},
	"gear:lamp_amber": {"label": "Amber lamp head", "shape": Vector2i(1, 1), "slot": "lamp", "what": "Amber light scatters less off fine dust than white, so in a storm it throws less glare back at you and reaches further."},
	"gear:lamp_red": {"label": "Red lamp head", "shape": Vector2i(1, 1), "slot": "lamp", "what": "A dim red glow, enough for your feet and your hands. It leaves your night sight alone, and the stars stay out."},
	"gear:lamp_uv": {"label": "UV lamp head", "shape": Vector2i(1, 1), "slot": "lamp", "what": "Ultraviolet, the field geologist's trick: at night, gypsum veins glow blue-white and opal silica glows green, out to about 40 m. Little light to see by."},
	"gear:visor_range": {"label": "Rangefinder visor", "shape": Vector2i(1, 1), "slot": "visor", "what": "A laser rangefinder in the visor: the distance to whatever you look at, and to every mark on your compass."},
	"gear:visor_mineral": {"label": "Mineral visor", "shape": Vector2i(1, 1), "slot": "visor", "what": "A small reflectance spectrometer in the visor: look at a rock or the ground nearby and it names what it's made of."},
	# 6 Dec: the HabRover's parts, made at the equipment bench once you've scanned its wreck.
	"rover_hub": {"label": "Wheel hub", "shape": Vector2i(2, 2), "what": "A printed iron hub with a basalt-fibre bearing sleeve, for the HabRover's broken wheels. Heavy: the trike's rack carries two easily."},
	"rover_battery": {"label": "Battery module", "shape": Vector2i(2, 1), "what": "Copper bus bars and a salt-cell module, to replace the HabRover's cracked one."},
	"rover_seal": {"label": "Cab seal", "shape": Vector2i(1, 1), "what": "A fired-clay and basalt-fibre gasket for the HabRover's cab door."},
	"beacon": {"label": "Beacon stake", "shape": Vector2i(1, 2), "what": "Plant it (Q in the pack) and its light shows on your compass. E to pull it up again."},
}
## The Worn strip's slots, in order, and the suit add-on that fits each.
const SLOTS := ["tank", "back", "lamp", "visor", "boots", "layer", "power"]
const SLOT_LABELS := {"tank": "Tank", "back": "Back", "lamp": "Lamp", "visor": "Visor", "boots": "Boots", "layer": "Layer", "power": "Power"}

static var carried: Array = []    # kinds, one entry per thing in the pack
## Packed meals' hours left before they go off, one per packed meal carried,
## soonest first (F2, scripts/carry_food.gd).
static var packed_left: Array = []

static func reset() -> void:
	carried = []
	packed_left = []

static func export_state() -> Dictionary:
	return {"carried": carried.duplicate(), "packed_left": packed_left.duplicate()}

static func load_state(state: Dictionary) -> void:
	carried = (state.get("carried", []) as Array).map(func(k): return str(k))
	packed_left = (state.get("packed_left", []) as Array).map(func(h): return float(h))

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
