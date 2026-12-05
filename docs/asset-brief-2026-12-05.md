# Asset brief: models to replace (5 Dec 2026)

**Game:** Outpost One: Mars. It's a near-future survival and building game set on Mars, played in first person in Godot 4 (Forward+ renderer). Today's models were built quickly in Blender. This brief asks for better replacements that drop straight into the same slots.

## Rules for every model

**Look:**
- Grounded near-future NASA and ESA hardware, a few decades on from today: the ISS, Mars 2020 and Artemis kit, and current robot vehicles. It should be believable and serviceable, not sci-fi.
- Panel seams, fasteners, cable runs, wear, and Mars dust settled in crevices and on upward faces.
- **No lettering of any kind:** no text, numbers, logos, flags or decals. Use colour bands, icons or shapes instead.

**Palette:** the game recolours materials by role, using each material's name. Name every material with one of these words:

| Name | Colour | Use |
|---|---|---|
| `white` / `shell` | #F2F3F0 / #E3E7E5 | Painted composite shells, panels |
| `metal` | #C3CDD1 | Bare or brushed alloy, steel |
| `frame` | #8796A0 | Frames, chassis |
| `graphite` | #4C5A61 | Dark parts, recesses, powder coat |
| `rubber` | #323B40 | Tyres, gaskets, hoses, feet |
| `glass` | #25333A | Dark glass, lenses, sensor windows, solar cells |
| `orange` | #E98A45 | The house accent: one or two thin bands per model. The colony colour replaces it, so keep it a separate material |
| `amber` / `teal` | — | Caution yellow / soft trim, sparingly |
| `rock`, `regolith`, `sand`, `soil` | — | Natural or printed Mars material. These keep their own colours: rusty red-brown (#8E5E43 to #9A6446) |
| `led` / `screen` / `emit` | — | Anything that glows. Keep these separate and unbaked |

**Format:**
- glTF binary (`.glb`), metres, Y up.
- Textures embedded. PBR: base colour, normal, and ORM (occlusion/roughness/metal). 2048 px atlases at most, 1024 for small things.
- Apply all transforms, except on the named moving parts below.
- **Origin:** the floor centre, unless noted. The model's base sits at y = 0.
- **Front:** −Z in glTF, unless noted.
- **Mesh names:** `Component_material`, e.g. `Body_shell_white`, `Tyre_rubber`.
- **Triangle budgets:** about 2–5k for small finds, 10–20k for furniture and benches, 15–30k for vehicles and robots, 25–40k for buildings. LODs aren't needed.

Each section below gives the file path the game loads, the size and shape it must keep (the game's colliders and interactions are built around these), and any named parts the code looks for.

---

## 1. Field vehicle

### Cargo trike: `assets/models/field/cargo_trike.glb`
An open electric three-wheeler you build at the Garage. You ride it suited, so there's no cabin.
- One steered wheel in front, two behind under a cargo rack. A suit-sized seat, handlebars, footboards either side, a battery box under the seat, a headlamp, tail lamps, and a small solar panel on the rack.
- **Size:** about 1.93 m wide × 2.74 m long × 1.30 m tall.
- **Wheels:** wheel radius 0.42 m. The front hub is 0.95 m ahead of centre, the rear axle 0.95 m behind, and the rear wheels' centres 0.80 m out from the middle.
- **Front:** +Z in glTF. The game turns this model half round.

**Named parts (exact names, separate objects):**

| Part | Origin | Notes |
|---|---|---|
| `Wheel_FC` | Its hub | The front wheel. Spins about X. A child of `Steer_FC` |
| `Steer_FC` | On the steering axis | The front fork. It turns |
| `Wheel_RL`, `Wheel_RR` | Their hubs | The rear wheels. Spin about X |
| `Steering_Yoke` | Its pivot | The handlebars. They turn |
| `Board_Left`, `Board_Right` | — | The footboards |
| `Cargo_Rack` | — | The rack behind the seat: an open tray, about 1.2 × 0.9 m. Make it look roomy |

Add-ons that may get their own model later, so leave room for them:
- a wider rack extension;
- a second battery module under the seat;
- a fold-out solar wing over the seat.

## 2. Buildings and outposts

### Vehicle Yard hangar: `assets/models/outposts/yard_hangar.glb`
An open-fronted robot vehicle shed at an abandoned outpost. A scout buggy waits inside.
- White ribbed cladding on graphite portal frames, a shallow gable roof, a slab floor.
- **Inside:** a charger post with its lead, a workbench and tool board, overhead light strips, painted bay lines, and a spare wheel and a crate on the floor.
- **Footprint:** about 9.0 m wide × 11.0 m deep inside the walls. Eaves 4.0 m, ridge about 4.9 m.
- **The open front** faces −Z. The walls and roof must stay where they are now, because the game puts colliders on them:
  - side walls at x = ±4.2 m;
  - back wall at z = +5.2 m;
  - roof at about 4.6 m.
- The doorway must leave a clear 8 m wide × 3.8 m high opening for the buggy.

## 3. Lander interior

### The lander's bench: `assets/models/loop/lander_bench.glb`
A fold-down workbench in the lander's cabin with three small stations. The player uses it from minute one.
- **Size:** 1.0 m wide × 0.5 m deep. Worktop at 0.82 m, with a back panel up to about 1.52 m.
- **Front:** −Z in glTF. Origin at the floor centre.

**Station positions** (x across, from the centre; on the worktop unless noted):

| Station | Position | Size | What it is |
|---|---|---|---|
| Ice melter | x = −0.32 | About 0.26 × 0.22 × 0.30 m | A small heated box with a sight-glass showing the water level |
| Hand lens | x = 0 | — | A magnifier on an arm over a small sample tray |
| Suit printer | x = +0.32 | About 0.28 × 0.30 × 0.30 m | A compact desktop 3D printer: a door window, a build plate inside |
| Suit rack | Back panel, about 0.36 m above the worktop, at x = −0.32 | — | Five clips |

- A shelf across the back panel, about 0.52 m above the worktop.
- **Printer screen:** name its mesh `display_screen_glass_printer`. The game draws on it.
- Keep the stations where they are. The game's interaction boxes sit on them.

### Suit locker: `assets/equipment/outpost_lockers_v1/models/suit_locker.glb`
A tall single-door stowage locker in the style of the ISS: soft cargo transfer bags and bins on three shelves, a glove hook bar, a lit interior.
- **Size:** about 1.0 m wide × 0.72 m deep × 2.02 m tall. Front −Z.
- **The door:** every door mesh is named starting `Locker_Door`. It hinges on its −X edge (the game swings it 100°).

### Stores locker: `assets/equipment/outpost_lockers_v1/models/stores_locker.glb`
The same family, twice as wide, with two doors: deep shelves of bins and bags, and a pull-out bottom drawer.
- **Size:** about 1.95 m wide × 0.72 m deep × 2.02 m tall.
- **Doors:** `Locker_Door_L` hinges on its −X edge and `Locker_Door_R` on its +X edge.

## 4. Finds on the ground (picked up by hand)

All of these are small, about fist to forearm size. Floor origin, lying naturally on the ground. Realistic Mars geology, not glowing gems. Use `rock` / `regolith` / `sand` material names so they keep their colour. 2–5k triangles each, 1024 textures.

| File (`assets/models/loop/`) | What | Size |
|---|---|---|
| `basalt_chip.glb` | A fist-sized piece of dark grey vesicular basalt | ~0.19 × 0.10 × 0.13 m |
| `hematite_nodule.glb` | Grey-red haematite spherules ("blueberries", like Opportunity's) on a scrap of crust | ~0.20 × 0.07 × 0.17 m |
| `salt_crust.glb` | A thin white salt crust broken into plates | ~0.32 × 0.02 × 0.26 m |
| `silica_nodule.glb` | Pale, knobbly opaline silica (Spirit's Home Plate) | ~0.22 × 0.09 × 0.14 m |
| `copper_scrap.glb` | A torn harness of copper wiring on a bracket, from a descent stage. Man-made: alloy, insulation, bare copper | ~0.34 × 0.08 × 0.13 m |
| `gypsum_vein.glb` | A slab of red-brown layered mudstone crossed by bright white gypsum veins (Curiosity at Gale) | ~0.39 × 0.10 × 0.27 m |
| `clay_lump.glb` | A mud-cracked lump of grey-tan smectite clay | ~0.32 × 0.02 × 0.27 m |
| `magnetite_sand.glb` | A small drift of black, glinting magnetite sand | ~0.32 × 0.05 × 0.25 m |

### Beacon stake: `assets/models/loop/beacon_stake.glb`
A planted marker you print and push into the ground: a thin pole with a pointed foot, an orange band, and a small lit head on top.
- **Size:** about 0.1 m across, 1.32 m tall.
- The head's light must be a separate `led` material.

## 5. The robots' stalled units (out on the plain)

These are autonomous robots that went silent. The player finds them, reads their logs, pulls a data drive from a slot, and strips them for copper.
- **Mood:** abandoned mid-task, dust-covered, lights dead, sand drifted against them on one side.
- One shared family look across all six: white shells, graphite frames, one orange band.
- **Beacons:** each needs a small **locator beacon housing** (a short cylinder about 0.14 m across) at the exact spot below. The game puts its blinking lamp on top of it.
- **A data-drive slot:** a small recessed port with a puck-sized drive in it, somewhere you'd reach standing beside the unit.
- **Floor origin.** The model sits on the ground as the game places it, with no turn. Positions below are glTF/Godot metres: x right, y up, z toward the viewer.

| File (`assets/models/stops/`) | What it is | Size (x × y × z) | Beacon top at |
|---|---|---|---|
| `hauler.glb` | An autonomous six-wheeled flatbed freight hauler, its cargo cradle empty. A drive module and sensors at the +X end | ≤ 3.2 × 1.3 × 2.0 m | (1.2, 1.32, 0) |
| `drone.glb` | A survey drone parked on its round charging pad (radius 1.5 m), rotors folded, flat. A short beacon post at the pad's edge | ≤ 3.2 × 0.6 × 3.2 m | (1.3, 0.55, 0) |
| `walker.glb` | A four-legged cargo walker, standing still, belly hook empty, sensor head facing the wrong way | ≤ 2.4 × 2.6 × 2.4 m | (0, 2.6, 0.5) |
| `stakes.glb` | A small tracked stake-planting robot with a magazine of orange survey stakes and a short antenna mast. The line of planted stakes is added by the game, along +X from 2 m out, so don't model it | ≤ 0.9 × 1.3 × 0.7 m | (0, 1.3, 0) |
| `rover.glb` | A six-wheel survey rover sunk to its hubs in sand, with a solar deck, a camera mast and a sampling arm reaching down into the sand. Model the sand mound round it as part of the model | ≤ 2.2 × 1.1 × 1.6 m (sand can spread wider) | (0.4, 1.1, 0.3) |
| `printer.glb` | A gantry 3D-printing robot building a wall of printed regolith. The wall runs 6 m along X and stops partway up; the arm's nozzle is set into it, frozen mid-course. It has ploughed straight through an older wall at right angles. Two portal posts on rails at x = ±2.8 m (at z ≈ +0.6), a beam on top at about 3.5 m, a carriage, a feed hose | ≤ 6.5 × 3.8 × 1.4 m | (0, 3.75, 0.6) |

### Fragment: `assets/models/stops/fragment.glb`
A broken piece of a robot lying on the ground, which the player scans to learn a plan.
- It should clearly read as "part of a machine worth scanning": a torn white panel with a bracket, a small circuit board, a cut cable.
- **Size:** about 0.8 × 0.25 × 0.6 m. Floor origin.

---

**When the models come back:** drop each `.glb` at its path (same file name) and let Godot import it. Keep the named parts and sizes above, and nothing else in the code needs to change.
