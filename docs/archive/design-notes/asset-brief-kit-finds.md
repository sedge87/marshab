# Asset brief: the robots' machines left at the outposts (6 Dec 2026)

**Game:** Outpost One: Mars. It's a near-future, NASA-realistic survival and building game set on Mars, played in first person in Godot 4 (Forward+ renderer).

**What these are:**
- Before the player landed, robots built and ran outposts on the plain. Then they went quiet.
- At four outposts the robots' own machines still stand **outdoors**, where they were last used, about two Mars years ago.
- The player walks round one with a handheld scanner to learn its print file, then prints a new one for their own base.
- So each model is the **outdoor, weathered, robot-serviced version** of a machine the player will later have indoors.
- It must be recognisable as that machine. It must also look like it has stood in the open: dusty, sun-faded, and built for robots, with no human comforts.

Players see them from about 30–50 m away, walking up. They walk all the way round each one, so all four sides need to read well.

The game already has indoor versions of these four machines. For reference, the folder each one lives in:
- `assets/equipment/mars_habitat_martian_hailmary_room_refresh_v2/greenhouse_planter.*`
- `assets/equipment/mars_science_geology_ice_martian_hailmary_v1/science_workbench.*`
- `assets/equipment/mars_rover_dock_v1/rover_charger.*`
- `assets/equipment/mars_living_on_mars_v1/storm_shelter_locker.*`

Keep the same overall shape and proportions as the indoor version, so the player can tell it's the same machine. Then add the outdoor, robot-serviced details below.

## Rules for every model

- **Format:** glTF binary (`.glb`). Units are metres, Y up, and all transforms are applied.
- **Origin:** the floor centre, with the base at y = 0. Give it a footing (feet, skids or a small ballast pad) that sinks about 5–10 cm below y = 0, so it never floats on uneven ground.
- **Facing:** the front, the side a user would stand at, faces −Z.
- **Textures:** embedded PBR (base colour, normal, ORM), a 1024 px atlas each, or 2048 px only if needed.
- **Triangles:** about 8–20k each. LODs aren't needed.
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
- **Dust:** dust is part of the look, and it needs its own material named with `regolith` (for example `Dust_regolith`) so the game leaves its colour alone. Use rusty regolith dust, #8E5E43 to #9A6446:
  - drifted against the windward side and the feet;
  - settled on every upward face;
  - thinner on the vertical faces.
- **Weathering:** sun-faded paint, light pitting and grit scuffs. No rust: it's dry on Mars, so metals dull rather than rust. Nothing broken or burnt. These machines stopped; they didn't fail.
- **No lettering,** logos, numbers or readable labels anywhere. Plain colour bands and pictogram-free status lamps (unlit) are fine.
- **Robot-serviced:** each one needs these signs that robots, not people, worked it:
  - a robot docking or grab point (a T-handle or knob for a gripper);
  - a fiducial target plate, a plain geometric black-and-white square pattern with no text;
  - a cable to a ground stake or a buried line.
- **Collision:** the game uses one simple box, so keep the outline roughly box-shaped.

## The four models

Every file goes in `assets/models/outposts/`, with these exact names.

| File | What it is | Size (W × H × D, m) | Outdoor details |
|---|---|---|---|
| `kit_greenhouse_planter.glb` | The planter from the robots' Greenhouse dome, set outside on a test plot beside the dome | about 2.2 × 1.6 × 1.25 | A clear, dust-hazed lid hinged at the back (the plants inside are long dead, dry grey stalks). An insulated skirt round the base. A grow-lamp bar folded down over the lid. A robot-height service hatch at one end. |
| `kit_science_workbench.glb` | The weather mast's instrument bench, where robots prepped sensor heads and samples | about 1.5 × 1.7 × 0.95 | A low, hooded bench with a fold-down dust cover half open over the sample tray. A dark screen panel (unlit). A robot arm's tool rail along the back holding two simple tool heads. Levelling feet on small ground pads. |
| `kit_rover_charger.glb` | The haulers' charging dock beside a stalled hauler: a pad the robot reverses onto and a pylon with a plug | about 1.2 × 1.05 × 1.6 | A heavier, outdoor version of GAR-Y's dock. The plug arm is parked. Tyre-worn grooves in the dust on the pad. A thick armoured cable to a ground stake. An amber caution band on the pylon (unlit). |
| `kit_storm_shelter_locker.glb` | The Fuel Plant's storm locker: a tall, shielded cabinet where robots kept spare electronics through solar storms | about 0.95 × 2.0 × 0.6 | Thick double-skinned walls (show the thickness at the door seam). Heavy latches with robot grab knobs. Bolted to a ballast plinth. One door slightly ajar, showing dark shelves (empty). |

## When they come back

Drop each `.glb` at its path with the exact file name, then let Godot import it. Nothing else is needed: the game loads these files by name. Until they exist it shows the indoor model as a stand-in.
