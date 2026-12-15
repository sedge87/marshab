# Asset brief: the Workshop's equipment bench (6 Dec 2026)

**Game:** Outpost One: Mars. It's a near-future, NASA-realistic survival and building game set on Mars, played in first person in Godot 4 (Forward+ renderer).

**What it is:**
- A workbench in the player's Workshop where they make upgrades for their spacesuit: helmet lamp heads, visors, air bottles, a CO2 scrubber and a storm cape.
- It works like a small, careful lab bench crossed with an electronics bench: a little enclosed print bay, a vice, and a test rig where a lamp head or a visor is clamped and checked.
- The player learns it by scanning a weathered robot version of it out on the plain, so there are **two models**: the indoor bench, and the robots' outdoor one.

## Rules for both models

- **Format:** glTF binary (`.glb`). Units are metres, Y up, and all transforms are applied.
- **Origin:** the floor centre, with the base at y = 0.
- **Facing:** the front, the side the player stands at, faces −Z.
- **Textures:** embedded PBR (base colour, normal, ORM), a 1024 px atlas each, or 2048 px only if needed.
- **Triangles:** about 10–20k each. LODs aren't needed.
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

  For example: `Worktop_metal`, `Legs_frame`, `Cover_glass`.
- **Screens and lamps:** name the screen's material `screen` and any small status lamp `lamp`, so the game can light them.
- **No lettering,** logos, numbers or readable labels anywhere. Plain colour bands and pictogram-free status lamps are fine.
- **Collision:** the game uses one simple box, so keep the outline roughly box-shaped.

## 1. The indoor bench

**File:** `assets/models/loop/equipment_bench.glb`

**Size:** about 1.5 m wide × 1.7 m tall × 0.9 m deep. The worktop sits at 0.9 m.

**What it needs, so it reads as a suit-gear bench and not a general workshop bench:**
- **A small enclosed print bay** on the left third of the worktop: a glass-fronted box, about 0.45 m on a side, with a print bed inside. This is where pieces are made.
- **A test rig** in the middle: a padded clamp holding a **helmet lamp head** (a squat cylinder with a lens) aimed at a small matte target plate on the back wall. Beside it, a second clamp holding a **visor insert** (a curved tinted glass shield, roughly palm-sized).
- **A vice** on the right front corner.
- **A back panel** with a small dark screen (unlit), a rail of four or five hand tools, and two little drawers of parts bins.
- **A suit-helmet stand** on the right end of the worktop: an empty bracket shaped to hold a helmet, so it's clear this bench works on suits.
- **A cable tray** underneath and a power cable running down one leg to the floor.
- Clean, cared-for, and indoor: no dust, no weathering. Light wear only at the vice and the worktop edge.

## 2. The robots' outdoor bench

**File:** `assets/models/outposts/kit_equipment_bench.glb`

**Size:** about 1.6 m wide × 1.6 m tall × 1.0 m deep.

**What it is:** before the player landed, the robots ran the plain. A walking robot carried this bench and set it down beside itself to service its own lamps and cameras. Then the robots went quiet, about two Mars years ago. It has stood in the open ever since. The player walks all the way round it, from 30–50 m away and then close up, so all four sides need to read well.

**Keep it recognisably the same machine as the indoor bench** (print bay, test rig with a lamp head, back panel), then make it the outdoor, robot-serviced version:
- **Folding legs** with wide splayed feet on small ground pads, sinking about 5–10 cm below y = 0 so it never floats on uneven ground.
- **A hinged dust cover** over the worktop, propped **half open**.
- **No vice and no helmet stand.** Instead, a robot arm's **tool rail** along the back holding two simple tool heads, and a **lamp-head test rig** with a big floodlight-style head clamped in it.
- **Robot-serviced signs:**
  - a robot docking or grab point (a T-handle or knob for a gripper);
  - a fiducial target plate, a plain geometric black-and-white square pattern with no text;
  - a cable to a ground stake.
- **Dust:** in its own material named with `regolith` (for example `Dust_regolith`) so the game leaves its colour alone. Rusty regolith dust, #8E5E43 to #9A6446: drifted against the windward side and the feet, settled on every upward face, thinner on the vertical faces.
- **Weathering:** sun-faded paint, light pitting and grit scuffs. No rust: it's dry on Mars, so metals dull rather than rust. Nothing broken or burnt: it stopped, it didn't fail.

## When they come back

Drop each `.glb` at its path with the exact file name, then let Godot import it. Nothing else is needed: the game loads both by name. Until they exist, the game uses the existing engineering bench as a stand-in for both.
