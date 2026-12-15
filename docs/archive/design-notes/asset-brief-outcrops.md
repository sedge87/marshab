# Asset brief: resource outcrops (5 Dec 2026)

**Game:** Outpost One: Mars. It's a near-future, NASA-realistic survival and building game set on Mars, played in first person in Godot 4 (Forward+ renderer).

**What these are:** outcrops of raw material stand on the plains. The player walks up and breaks chunks off them with a rock hammer, three or four blows each, until the outcrop is spent. A spent outcrop is swapped for a rubble pile. They don't grow back. Players spot them from a distance, so each kind must be recognisable by its **shape and colour from about 100 m away**, and still look good up close.

Base them on real Mars geology, not fantasy crystals. There are no glowing gems or bright colours beyond what the real minerals show.

## Rules for every model

- **Format:** glTF binary (`.glb`). Units are metres, Y up, and all transforms are applied.
- **Origin:** the floor centre, with the base sitting at y = 0. Sink the base about 5–10 cm below y = 0 so it never floats on uneven ground.
- **Textures:** embedded PBR (base colour, normal, ORM). Use a 1024 px atlas per model; 2048 px only if it really needs it.
- **Triangles:** about 3–8k per outcrop and 1–3k for the rubble. LODs aren't needed.
- **Material names:** the game recolours materials by name, but leaves `rock`, `regolith` and `sand` alone. Name every material with one of those words, for example `Outcrop_rock`, `Base_regolith` or `Drift_sand`, so that your texture colours show as made.
- **Dust:** blend each outcrop into the ground with a skirt of rusty regolith dust (#8E5E43 to #9A6446) round the base. Settle dust on the upward faces too, so it doesn't look pasted on.
- **No lettering,** markers or man-made objects of any kind.
- **Size:** about 1.5–2.5 m tall and about 1.5–3 m across. Make each one a clear cluster: one main mass with a few smaller pieces round it.
- **Footprint:** keep it roughly round, so the game can use a simple collider.

## The seven outcrops

Every file goes in `assets/models/loop/`, with these exact names.

| File | What it is | Real reference | How it should read at 100 m |
|---|---|---|---|
| `outcrop_basalt.glb` | A cluster of dark grey vesicular basalt boulders, pitted with gas holes, with a few angular breaks showing fresher, darker rock | Spirit's Gusev plains boulders (e.g. "Adirondack"), Curiosity's float rocks | A dark grey, blocky heap |
| `outcrop_haematite.glb` | A rust-dark, layered sandstone outcrop studded with small grey spherules (BB- to pea-sized, the "blueberries"). Many lie loose round the base, and more weather out of the rock faces | Opportunity at Meridiani Planum: Eagle crater, Berry Bowl | A dark red-brown ledge with a grey, speckled apron |
| `outcrop_salt.glb` | A low, pale mound capped and fringed by flat white crust slabs: cracked, curled at the edges and stacked. It is shorter and wider than the rest (about 1.2–1.5 m tall, 2.5–3 m across) | Chloride deposits seen from orbit (bright, polygonal-cracked patches); salty crusts at Gale | Bright white patches on a low mound, the brightest thing on the plain |
| `outcrop_silica.glb` | Pale grey-white, knobbly "cauliflower" opaline silica nodules and fingers on a darker base. Lumpy, not crystalline | Spirit at Home Plate / "Gertrude Weise" (nearly pure opaline silica) | A pale, lumpy, bubbly cluster |
| `outcrop_gypsum.glb` | A tilted slab of finely layered red-brown mudstone, crossed in several directions by bright white gypsum veins (5–30 mm wide, slightly raised where the rock has worn round them) | Curiosity at Gale crater: "Garden City", Yellowknife Bay | A red slab with white lines across it |
| `outcrop_clay.glb` | A rounded grey-tan to blue-grey mound with a mud-cracked polygonal surface (cells about 10–25 cm wide, edges slightly lifted) and a few broken plates at the foot | Curiosity's smectite clays in Gale (Glen Torridon), Mawrth Vallis clays from orbit | A smooth, pale greyish dome with a crazed surface |
| `outcrop_magnetite.glb` | A drift of black sand heaped against a low dark rock, rippled on top with a thin crust, broken open in places. Fine metallic glints in the sand (low roughness, slight metal in ORM) | The Bagnold Dunes at Gale (dark basaltic, magnetite-rich sand); Spirit's "El Dorado" ripples | A black, rippled heap that catches the light |

## The rubble: `outcrop_rubble.glb`

A low pile of broken pieces that replaces any spent outcrop.

- **Size:** about 1.2 m across and 0.3–0.4 m tall.
- **Look:** angular chips and a few fist- to head-sized blocks on a dusty regolith patch, with fresh, slightly paler broken faces. Keep it neutral grey-brown, because the same rubble is used for every kind.

## When they come back

Drop each `.glb` at its path with the exact file name, then let Godot import it. Nothing else is needed: the game loads these files by name and uses simple stand-in shapes until they exist.
