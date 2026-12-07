# Asset brief: water and food (7 Dec 2026)

**Game:** Outpost One: Mars, a near-future, NASA-realistic survival and building game on Mars. First person, Godot 4 (Forward+).

**What these are:** the new water and food loop (docs/water-loop.md, docs/food-loop-rundown.md).
- You drink from tanks, carry water pouches and ration packs, and find food the robots left at their outposts.
- You grow and cook your own food, and farm algae.

Every model below has a stand-in in the game now. Each loads by its file name as soon as it's dropped in, except the indoor algae tank (see "When they come back").

## Rules for every model

- **Format:**
  - glTF binary (`.glb`): metres, Y up, transforms applied.
  - Origin at the floor centre (base at y = 0). Front faces −Z.
- **Textures:** embedded PBR (base colour, normal, ORM): a 1024 px atlas, or 512 px for the small pack items.
- **Triangles:**
  - outdoor pieces about 8–20k;
  - the indoor tank about 10–20k;
  - pack items about 1–3k.
- **Materials:** the game's role colours. Name each material with its role word so the game can tint it:

  | Role | Colour |
  |---|---|
  | `white` | #F2F3F0 |
  | `shell` | #E3E7E5 |
  | `metal` | #C3CDD1 |
  | `frame` | #8796A0 |
  | `graphite` | #4C5A61 |
  | `rubber` | #323B40 |
  | `glass` | #25333A |
  | `orange` (house accent, sparingly) | #E98A45 |
  | `amber` (caution) | #F2C35A |
  | `teal` (soft trim) | #8CC3CB |

  For example: `Body_shell`, `Legs_frame`, `Hose_rubber`.
- **Colours the game leaves alone:** name a material with one of these words: `regolith`, `water`, `liquid`, `food`, `pouch`, `plant`, `green`, `glow`, `ice`. Use them for:
  - dust (`Dust_regolith`, #8E5E43 to #9A6446);
  - water (`Tank_water`);
  - algae (`Algae_liquid`, a deep blue-green, about #1F6B52);
  - foil and food (`Foil_pouch`, `Meal_food`).
- **No lettering,** logos, numbers or readable labels anywhere. Plain colour bands and pictogram-free lamps are fine.
- **Mars realism:** dry, so metals dull rather than rust. Frost doesn't sit on things in the thin air.
- **Collision:** one simple box, so keep each outline roughly box-shaped.

## 1. Outdoors

### `assets/models/field/rodwell.glb`: the Rodwell well head (player-built, new)
A Rodwell drills into buried ice. A heated probe melts a pool down there, and a pump lifts the water up. NASA's Rodwell is real (South Pole, and planned for Mars). The player prints this and places it on ice they've cored themselves.
- **Size:** about 2.4 × 2.2 × 1.6 m (W × H × D).
- **Look:** new, printed and clean, with only light dust on the feet.
- **The well head** sits in the middle: a squat insulated casing over the bore, with a short drill mast folded down along the top. A thick insulated hot-water line goes down into the ground. Leave a dark ring of disturbed regolith round the bore.
- **Its own tank:** an insulated cylinder, about 0.65 m across and 0.8 m tall (200 L), on one side (+X). It has a fill coupling with a quick-connect at hand height for the rover's hose, and a capped hose outlet at ground level at the back (+Z), where the game lays its hose to the base.
- **Its own panel:** a small solar panel, about 1.2 × 0.8 m, on a short mast at the other side (−X), tilted, with a cable to the well head.
- **Lamps:** an unlit status lamp on the casing (`Status_glow` material).

### `assets/models/outposts/crew_food_locker.glb`: crew food locker (outpost, weathered)
The robots stocked it outdoors beside a hab outpost, for a crew that never came. It stood there about two Mars years.
- **Size:** about 1.0 × 1.9 × 0.6 m.
- **Look:** a tall insulated, sealed cabinet with double-skinned walls (show the thickness at the door seam). A heavy latch with a robot grab knob, and a plain fiducial target plate (black-and-white squares, no text).
- **Inside:** one door slightly ajar, showing stacked foil ration packs on shelves (`Foil_pouch`).
- **Footing:** bolted to a ballast plinth that sinks 5–10 cm below y = 0.
- **Weathering:** sun-faded paint and dust drifted on the windward side and the feet (`Dust_regolith`).

### `assets/models/outposts/seed_store.glb`: frozen seed store (the Greenhouse)
The Greenhouse's heater failed and everything froze, but this sealed store kept some seed potatoes.
- **Size:** about 1.0 × 0.9 × 0.7 m: a low cryo chest.
- **Look:** a thick insulated lid hinged at the back, opened a hand's width. Inside, a few net bags of small seed potatoes (`Tubers_food`).
- **Weathering:** a dust-hazed vacuum gauge (unlit) and a cable to a ground stake. Weathered and dusty like the locker.

### `assets/models/outposts/culture_bank.glb`: culture bank (the Greenhouse)
A small sealed cabinet that kept algae cultures alive on its own battery.
- **Size:** about 0.7 × 1.3 × 0.5 m.
- **Look:** a little window in the door showing a rack of vials of deep blue-green liquid (`Vials_glass` and `Culture_liquid`), lit faintly from inside (`Culture_glow`: a soft green emissive, very low).
- **Power:** a small battery box underneath, and a palm-sized solar panel on top.
- **Weathering:** weathered and dusty, with a robot grab knob and a fiducial plate.

### `assets/models/outposts/kit_algae_tank.glb`: the robots' algae tank (outpost, weathered)
The outdoor, robot-serviced twin of the indoor tank below (same shape and proportions), left by the Greenhouse dome.
- **The panel:** its liquid has dried to a dark green-brown crust on the inside of the panel (`Crust_plant`).
- **Robot details:** a robot docking knob, a fiducial plate, and a cable to a ground stake.
- **Weathering:** dusty, as the others.

## 2. Indoors

### `assets/equipment/mars_food_loop_v1/algae_tank.glb`: algae tank (player-built, new)
A flat-panel photobioreactor growing spirulina. Europe's MELiSSA project grows it for long missions.
- **Size:** about 1.0 × 2.0 × 0.5 m. It stands on the floor against a wall, and the front faces −Z.
- **The panel:** a tall, thin, clear acrylic panel, about 0.12 m deep, of deep blue-green liquid (`Algae_liquid`). Make it a separate child node named `Algae_liquid`, so the game can show an empty tank later.
- **Light:** an LED light board behind the panel (`Lights_glow`, soft white emissive).
- **The base:** a frame holding a pump, a small CO₂ bubbler line into the bottom of the panel, and a harvest tap with a fine mesh filter cup at hand height.
- **The culture port:** a small capped port near the top (where you pour a culture in and draw one off).
- **Look:** clean and new, white and metal, with one orange accent.

## 3. Pack items (dropped on the ground, shown real size)
All five go in `assets/models/loop/`. They're seen up close when you put one down and pick it up again.

| File | What it is | Size (m) | Look |
|---|---|---|---|
| `water_pouch.glb` | A 1 L soft water pouch | 0.22 × 0.30 × 0.06 | Clear-ish film pouch with water inside (`Pouch_water`), a stiff collar and a quick-connect valve at the top that clips to the suit's fill port, plus a loop to hang it. |
| `ration_pack.glb` | A day's sealed ration | 0.18 × 0.24 × 0.04 | A silver-grey foil retort pouch (`Foil_pouch`) with a tear notch and a plain colour band. |
| `packed_meal.glb` | Your own cooked meal, sealed at the galley | 0.18 × 0.05 × 0.14 | A printed shallow tray with a clear sealed lid, food visible inside (`Meal_food`, greens and potato), and a strap. |
| `seed_tubers.glb` | Seed potatoes | 0.18 × 0.12 × 0.14 | A small insulated net bag of five or six small potatoes (`Tubers_food`), with a drawstring. |
| `algae_culture.glb` | A live algae culture | 0.12 × 0.18 × 0.06 | A sealed, padded flat bag with a clear window of deep blue-green liquid (`Culture_liquid`) and a screw port. |

## When they come back
- **Everything except the indoor tank:** drop each `.glb` at its path with the exact file name and let Godot import it. The game loads it by name.
- **The indoor algae tank:** after it's in, its catalogue line (`data/equipment_catalog.json`, `algae_tank` `asset_scene`) changes from the water wall stand-in to the new file. Ask Claude to switch it.
