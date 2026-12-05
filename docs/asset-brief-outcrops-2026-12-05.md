# Asset brief: breakable rock outcrops (5 Dec 2026)

**Game:** Outpost One: Mars. It's a near-future survival and building game set on Mars, played in first person in Godot 4 (Forward+ renderer). Out on the plains the player finds rock outcrops and breaks chunks off them with a rock hammer, then picks the chunks up. This brief asks for seven outcrops, one rubble pile and seven loose chunks.

## Rules for every model

**Look:**
- Real Mars geology, as NASA's rovers photographed it. Not fantasy crystals, and no glow.
- The outcrops must read from about 100 m away across a red-brown plain, so each kind needs its own clear silhouette and tone.
- Wind-scoured faces, dust settled on upward faces and in cracks, and a little drift sand banked against one side.
- **No lettering, numbers, logos or decals.**

**Materials:** name every material with one of the words `rock`, `regolith`, `sand` or `soil`, e.g. `Outcrop_rock`, `Drift_sand`. The game keeps those materials' own colours, so the textures carry the colour. Don't use any other material names.

**Format:**
- glTF binary (`.glb`), metres, Y up.
- Embedded PBR textures (base colour, normal, ORM). 2048 px at most for outcrops, 1024 for chunks.
- Apply all transforms. Origin at the floor centre, with the base sitting at y = 0 and sunk about 0.1–0.2 m below, so it looks bedded in, not placed on top.
- Front −Z. The game turns each outcrop to a random angle, so make them look good from all sides.
- **Triangle budgets:** outcrops 8–15k, rubble 4–6k, chunks 1–2k. LODs aren't needed.
- One mesh per file is fine. No named moving parts.

## The outcrops

Files go in `assets/models/loop/`. Sizes are x × y (height) × z, in metres.

| File | What it is (real reference) | Size |
|---|---|---|
| `outcrop_basalt.glb` | A cluster of 3–5 dark grey vesicular basalt boulders, the biggest about chest-high. Pitted with gas holes, wind-faceted (ventifacts), rust dust in the hollows. *Spirit at Gusev: "Adirondack".* | ~2.6 × 1.6 × 2.2 |
| `outcrop_haematite.glb` | A low ledge of rust-dark, layered sandstone, its surface studded with hundreds of small grey-blue spherules (5 mm "blueberries"), more piled loose at its foot. *Opportunity at Meridiani: "Berry Bowl", "Eagle crater".* Should read darker and redder than the plain. | ~2.8 × 1.2 × 2.0 |
| `outcrop_salt.glb` | A low pale mound in a hollow, crusted with white-to-cream chloride salt in polygonal, upturned plates, with dust in the joints. *Orbital chloride deposits; Curiosity's salty crusts.* The brightest thing on the plain. | ~3.0 × 0.8 × 2.6 |
| `outcrop_silica.glb` | Knobbly, nodular pale-grey opaline silica, finger- and cauliflower-shaped, pushing up through dark rubble. *Spirit at Home Plate: "Kitty Litter" / "Fuzzy Smith" nodular silica.* | ~2.2 × 1.4 × 1.8 |
| `outcrop_gypsum.glb` | A tilted slab of red-brown, finely layered mudstone crossed by bright white gypsum veins a few cm wide, some standing proud where the softer rock wore away. *Curiosity at Gale: "Homestake", "Garden City".* | ~2.6 × 1.8 × 1.6 |
| `outcrop_clay.glb` | A rounded grey-tan mound of smectite clay with mud-crack polygons on top and crumbly, flaking sides. *Curiosity at Yellowknife Bay: "John Klein"; mudcracks at "Old Soaker".* | ~2.8 × 1.1 × 2.4 |
| `outcrop_magnetite.glb` | A steep-sided ridge of black sand, crusted and slightly cemented, with glinting grains and a wind ripple pattern, a dark rock core showing at one end. *Curiosity at the Bagnold Dunes: "Namib Dune".* Darker than everything else. | ~3.2 × 1.2 × 1.8 |

## Rubble (what's left when an outcrop is spent)

`outcrop_rubble.glb`: a low scatter of broken angular rock, about 1.4 × 0.35 × 1.2 m, mid grey-brown, with fresh broken faces slightly paler than the weathered ones. The game tints it per kind.

## Loose chunks (what drops when you break one off)

One per kind, about forearm size (~0.30 × 0.18 × 0.22 m), with one fresh fractured face. Each should match its outcrop's rock: `chunk_basalt.glb`, `chunk_haematite.glb`, `chunk_salt.glb`, `chunk_silica.glb`, `chunk_gypsum.glb`, `chunk_clay.glb`, `chunk_magnetite.glb`.

---

**When they come back:** drop each `.glb` at its path, same file name, and let Godot import it. The game uses stand-in shapes until the files are there, and nothing else in the code needs to change.
