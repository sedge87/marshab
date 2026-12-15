# Asset brief: everything since the outcrops (6 Dec 2026)

**Game:** Outpost One: Mars. It's a near-future, NASA-realistic survival and building game set on Mars, played in first person in Godot 4 (Forward+ renderer).

**This brief asks for 16 models in four groups:**
- **A.** Four robot machines left at the outposts.
- **B.** The Workshop's equipment bench: an indoor bench and the robots' outdoor one.
- **C.** The Survey room: an indoor console, the robots' outdoor console and an outdoor survey mast.
- **D.** Seven "Mk II" machines: the robots' better versions of machines the player already has.

It replaces the two earlier briefs dated 6 Dec, for the kit finds and the equipment bench. Groups A and B are the same models as those briefs.

**Background for A, C and D:**
- Before the player landed, robots built and ran outposts on the plain. Then they went quiet, about two Mars years ago.
- Their own machines still stand **outdoors**, where they were last used.
- The player walks round one with a handheld scanner to learn it. Then they build their own (A, B, C) or upgrade the one they already have (D).
- So each outdoor model is a **weathered, robot-serviced version of an indoor machine**. It must be recognisable as that machine.
- Players see them from about 30–50 m away as they walk up, then walk all the way round, so all four sides need to read well.

## Rules for every model

- **Format:** glTF binary (`.glb`). Units are metres, Y up, all transforms applied.
- **Origin:** the floor centre, with the base at y = 0. **Facing:** the front, the side a user stands at, faces −Z.
- **Textures:** embedded PBR (base colour, normal, ORM), a 1024 px atlas each, or 2048 px only if needed.
- **Triangles:** about 8–20k each. LODs aren't needed.
- **Collision:** the game uses one simple box, so keep the outline roughly box-shaped. The survey mast is the one exception: tall and thin is fine.
- **No lettering,** logos, numbers or readable labels anywhere. Plain colour bands and pictogram-free status lamps are fine.
- **Materials:** use the game's role colours, and name each material with its role word so the game can tint it.

  | Role | Colour |
  |---|---|
  | `white` | #F2F3F0 |
  | `shell` | #E3E7E5 |
  | `metal` | #C3CDD1 |
  | `frame` | #8796A0 |
  | `graphite` | #4C5A61 |
  | `rubber` | #323B40 |
  | `glass` | #25333A |
  | `orange` (the house accent, used sparingly) | #E98A45 |
  | `amber` (caution) | #F2C35A |
  | `teal` (soft trim) | #8CC3CB |

  For example: `Panel_shell`, `Legs_frame`, `Hose_rubber`.
- **Indoor models only:** name a screen's material `screen` and any small status lamp `lamp`, so the game can light them. Indoor models are clean and cared-for, with no dust and only light wear at the edges people touch.

### Extra rules for the outdoor (robot) models

- **Footing:** feet, skids or a small ballast pad that sinks about 5–10 cm below y = 0, so it never floats on uneven ground.
- **Dust** is part of the look. Put it in its own material named with `regolith` (for example `Dust_regolith`), so the game leaves its colour alone. Use rusty regolith, #8E5E43 to #9A6446:
  - drifted against the windward side and the feet;
  - settled on every upward face;
  - thinner on the vertical faces.
- **Weathering:**
  - sun-faded paint, light pitting and grit scuffs;
  - no rust: it's dry on Mars, so metals dull rather than rust;
  - nothing broken or burnt: these machines stopped, they didn't fail.
- **Robot-serviced:** every outdoor model needs these three signs that robots, not people, worked it:
  - a robot docking or grab point (a T-handle or knob for a gripper);
  - a fiducial target plate: a plain geometric black-and-white square pattern, no text;
  - a cable to a ground stake or a buried line.
- Status lamps are unlit. Screens are dark.

All outdoor files go in `assets/models/outposts/` with the exact names below. For reference, each one lists the indoor model the game already has, which is also its stand-in until the file arrives. Keep that model's overall shape and proportions.

---

## A. Four robot machines at the outposts

| File | What it is | Size (W × H × D, m) | Outdoor details |
|---|---|---|---|
| `kit_greenhouse_planter.glb` | The planter from the robots' Greenhouse dome, set outside on a test plot beside the dome. Indoor version: `assets/equipment/mars_habitat_martian_hailmary_room_refresh_v2/greenhouse_planter.*` | about 2.2 × 1.6 × 1.25 | A clear, dust-hazed lid hinged at the back; the plants inside are long dead, dry grey stalks. An insulated skirt round the base. A grow-lamp bar folded down over the lid. A robot-height service hatch at one end. |
| `kit_science_workbench.glb` | The weather mast's instrument bench, where robots prepped sensor heads and samples. Indoor version: `assets/equipment/mars_science_geology_ice_martian_hailmary_v1/science_workbench.*` | about 1.5 × 1.7 × 0.95 | A low, hooded bench with a fold-down dust cover half open over the sample tray. A dark screen panel. A robot arm's tool rail along the back holding two simple tool heads. Levelling feet on small ground pads. |
| `kit_rover_charger.glb` | The haulers' charging dock beside a stalled hauler: a pad the robot reverses onto and a pylon with a plug. Indoor version: `assets/equipment/mars_rover_dock_v1/rover_charger.*` | about 1.2 × 1.05 × 1.6 | A heavier, outdoor version of the indoor dock. The plug arm is parked. Tyre-worn grooves in the dust on the pad. A thick armoured cable to a ground stake. An amber caution band on the pylon. |
| `kit_storm_shelter_locker.glb` | The Fuel Plant's storm locker: a tall, shielded cabinet where robots kept spare electronics through solar storms. Indoor version: `assets/equipment/mars_living_on_mars_v1/storm_shelter_locker.*` | about 0.95 × 2.0 × 0.6 | Thick double-skinned walls; show the thickness at the door seam. Heavy latches with robot grab knobs. Bolted to a ballast plinth. One door slightly ajar, showing dark, empty shelves. |

---

## B. The Workshop's equipment bench

The player makes upgrades for their spacesuit at this bench: helmet lamp heads, visors, air bottles, a CO2 scrubber and a storm cape. They also make spare parts for a broken rover here. Think of a careful lab bench crossed with an electronics bench: a small enclosed print bay, a vice, and a test rig where a lamp head or a visor is clamped and checked.

### B1. The indoor bench: `assets/models/loop/equipment_bench.glb`

**Size:** about 1.5 m wide × 1.7 m tall × 0.9 m deep, with the worktop at 0.9 m.

It needs to read as a **suit-gear bench**, not a general workshop bench:
- **Print bay:** a small glass-fronted box, about 0.45 m on a side, with a print bed inside, on the left third of the worktop.
- **Test rig** in the middle:
  - a padded clamp holding a **helmet lamp head** (a squat cylinder with a lens), aimed at a small matte target plate on the back wall;
  - beside it, a second clamp holding a **visor insert**: a curved, tinted, palm-sized glass shield.
- **A vice** on the right front corner.
- **Back panel:** a small dark screen, a rail of four or five hand tools, and two little drawers of parts bins.
- **Helmet stand:** an empty bracket shaped to hold a suit helmet, on the right end of the worktop.
- **Underneath:** a cable tray, and a power cable running down one leg to the floor.

### B2. The robots' outdoor bench: `assets/models/outposts/kit_equipment_bench.glb`

**Size:** about 1.6 × 1.6 × 1.0 m.

A walking robot carried this bench and set it down beside itself to service its own lamps and cameras. Keep the print bay, test rig and back panel from B1, then change it like this:
- **Folding legs** with wide splayed feet on small ground pads.
- **A hinged dust cover** over the worktop, propped half open.
- **No vice and no helmet stand.** Instead:
  - a robot arm's tool rail along the back holding two simple tool heads;
  - a big floodlight-style lamp head clamped in the test rig.

---

## C. The Survey room

This is a room in the player's base for finding minerals. Its console sends out a sweep and maps every rock outcrop of one kind within 500 m. A **survey mast** standing outside the room extends the range to 1.5 km.

The real reference is a cross between a mission-operations desk and an orbital spectrometer:
- the console looks at the ground through instruments, like a rover's ChemCam or Mastcam pipeline;
- the mast carries an instrument head, like a rover's mast head, raised up high.

### C1. The indoor survey console: `assets/models/loop/survey_console.glb`

**Size:** about 1.4 m wide × 1.9 m tall × 1.0 m deep. Its stand-in is the comms desk at `assets/equipment/mars_mission_operations_repack/communications_station.*` (1.37 × 2.07 × 0.99).

- **A sit-or-stand desk** with a worktop at about 0.9 m.
- **A wide main screen**, slightly curved and angled back, named `screen`. The game shows a map on it.
- **Two small side screens** on arms, also named `screen`.
- **A physical control surface:**
  - a large rotary dial for choosing a band (a spectrometer's channel selector);
  - a row of five chunky toggle switches;
  - a trackball.
- **A sample drawer** in the desk front, slightly open, with a small rack of labelled-by-colour sample tubes. Use colour caps only, no text.
- **A thick cable loom** rising out of the desk back into the ceiling, which shows it's wired to something on the roof.
- **Two status lamps** named `lamp`.

### C2. The robots' outdoor survey console: `assets/models/outposts/kit_survey_console.glb`

**Size:** about 1.6 × 1.8 × 1.1 m. It stands at the Relay Mast outpost, beside a tall radio mast.

This is the same machine as C1, rebuilt for robots in the open:
- **No seat space.** The front is a robot-height service face, with the control surface replaced by a recessed port block.
- **A dust hood** hinged over the screens, half closed.
- **Mounted on a skid frame** with ballast weights.
- **A short instrument mast,** about 1.5 m, bolted to one corner. It has a small boxy head with two round lenses and a little dish, stowed and pointing down.
- All three outdoor signs: grab point, fiducial plate, and a cable to a ground stake.

### C3. The survey mast: `assets/models/loop/survey_mast.glb`

**Size:** about 1.2 × 6.0 × 1.2 m. It's placed **outside** the player's base, on the ground beside the Survey room. Its stand-in is `assets/equipment/mars_observation_v1/camera_mast.*` (1.71 × 6.2 × 1.52).

It's not a radio mast. It's an instrument mast:
- **A tripod or three-guy-wire base** on ground anchors, with a small ballast box at the foot. The base sits at y = 0.
- **A slim lattice or tube mast** about 5 m tall.
- **The head on top:** a rover-style instrument head. It needs:
  - a boxy body;
  - a large round telescope lens (the spectrometer);
  - two small stereo camera lenses;
  - a short rod antenna.

  The head is about 0.5 m across and sits on a pan-tilt joint.
- **A small solar panel** partway up, angled.
- **A cable** running down the mast into the ground, toward the base.
- **Clean and new.** The player built it, so it has light dust on the upward faces only, in a `regolith` material.

---

## D. Seven Mk II machines (the robots' better versions)

**What they are:**
- The robots ran improved versions of seven machines at the far outposts.
- The player scans one, then upgrades their own machine in place by bolting on new parts. So each **Mk II must look like the player's machine with a visible, believable upgrade added**. That's how the player recognises it as "a better one of mine".
- Each Mk II has its **own model**: keep the base machine's shape, then add the upgrade listed below as a distinct bolted-on module.
- Give the upgrade module a thin `teal` band so it reads as "the new part" across all seven.
- Apply all the outdoor rules: footing, dust, weathering, and the three robot signs.

| File | Machine (indoor or base version) | Size (W × H × D, m, about) | The visible upgrade |
|---|---|---|---|
| `kit_ice_drill.glb` | Ice extractor: `assets/equipment/mars_exterior_hero_refresh_martian_hailmary_v1/ice_drill.*` (2.39 × 2.64 × 1.75) | 2.6 × 2.9 × 1.9 | A second, heated auger beside the first. A bigger insulated melt tank on the side with a lagged pipe. A heat-exchanger fin block on top. |
| `kit_water_reclaimer.glb` | Water processor: `assets/equipment/mars_habitat_martian_hailmary_room_refresh_v2/water_reclaimer.*` (1.42 × 1.88 × 1.31) | 1.7 × 1.9 × 1.4 | A second filter column, clear-walled, with layered media inside: grey, white, then black carbon. A small vapour-compression still on the side, a dome on a cylinder. |
| `kit_grow_tray.glb` | Grow tray: `assets/equipment/mars_habitat_martian_hailmary_room_refresh_v2/grow_tray.*` (1.47 × 2.07 × 0.85) | 1.5 × 2.1 × 0.9 | An extra tier of shelves. Dense LED light bars (dark) above each tier. A nutrient-dosing pump box with thin tubes running to each tier. Outdoors it's sealed behind dusty clear panels, and the plants inside are dry and grey. |
| `kit_oxygen_generator.glb` | Oxygen generator: `assets/equipment/mars_oxygen_generator_v1/oxygen_generator.*` (1.21 × 1.86 × 0.8) | 1.5 × 1.9 × 0.9 | A second solid-oxide electrolysis stack beside the first: a ribbed, insulated box like NASA's MOXIE, doubled. A gold-foil heat shield wrapped round both stacks. A twin outlet manifold. |
| `kit_solar.glb` | Solar array: `assets/showcase_modules/mh_solar_array.glb` | the base array's footprint | The same panels on a **sun-tracking mount**: a single-axis tilt frame with a slew drive and a small motor housing at the pivot. A sun sensor (a small cube with an eye) at one corner. |
| `kit_suit_service_panel.glb` | Airlock suit fill: the wall panel at `assets/equipment/mars_house_refresh_v1/suit_service_panel.*` (0.89 × 1.07 × 0.26) | 1.0 × 1.9 × 0.7 | Outdoors this is a **free-standing post**: the wall panel's face mounted on a pedestal, with a bigger high-flow compressor in a ribbed housing at the foot. A buffer tank bolted behind it. Two quick-connect hoses coiled on hooks. |
| `kit_fabricator.glb` | Print Shop: `assets/equipment/mars_fabrication_v1/fabricator.*` (1.57 × 1.46 × 0.93) | 1.8 × 1.6 × 1.0 | A second print head on the gantry, so two heads are visible through the dusty window. A feedstock hopper on top with a powder auger. An extra cooling fan box on one side. |

**Note for later (not part of this brief):** for now, the player's own machines don't change look when upgraded. If the Mk II upgrade modules are modelled as separate named parts (for example `Upgrade_module`), they could be lifted onto the indoor machines later. That would be nice to have, but don't plan the models around it.

---

## When they come back

Drop each `.glb` at its path with the exact file name, then let Godot import it. Nothing else is needed: the game loads every one of these files by name, and uses the stand-ins listed above until a file exists.

**Checklist (16 files):**
- `assets/models/outposts/`:
  - `kit_greenhouse_planter.glb`
  - `kit_science_workbench.glb`
  - `kit_rover_charger.glb`
  - `kit_storm_shelter_locker.glb`
  - `kit_equipment_bench.glb`
  - `kit_survey_console.glb`
  - `kit_ice_drill.glb`
  - `kit_water_reclaimer.glb`
  - `kit_grow_tray.glb`
  - `kit_oxygen_generator.glb`
  - `kit_solar.glb`
  - `kit_suit_service_panel.glb`
  - `kit_fabricator.glb`
- `assets/models/loop/`:
  - `equipment_bench.glb`
  - `survey_console.glb`
  - `survey_mast.glb`
