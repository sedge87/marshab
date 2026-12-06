# Asset brief: field gear and outpost extras (6 Dec 2026, second brief)

**Game:** Outpost One: Mars. It's a near-future, NASA-realistic survival and building game set on Mars, played in first person in Godot 4 (Forward+ renderer).

**This brief asks for 6 models**, all stand-ins in the game today:
1. A dead service hatch beside some robot outposts.
2. The surveyors' rigged line kit, left at one outpost for the player to scan.
3. The line kit as carried and placed: rope coil, anchor and descender.
4. The line launcher: a gas launcher that fires an anchor dart up a cliff.
5. A relay stake the player plants in caves to carry radio out.
6. A crashed survey drone lying on top of a mesa.

**Background:** before the player landed, robots built and ran outposts on the plain. Then they went quiet, about two Mars years ago. Their machines still stand outdoors. Models 1, 2 and 6 are the robots' and are weathered. Models 3, 4 and 5 are the player's own kit and are clean and new.

## Rules for every model

These are the same as the earlier 6 Dec brief (`docs/asset-brief-2026-12-06.md`). In short:

- **Format:** glTF binary (`.glb`). Units are metres, Y up, all transforms applied.
- **Origin:** the floor centre, with the base at y = 0. **Facing:** the front faces −Z.
- **Textures:** embedded PBR (base colour, normal, ORM), 1024 px each.
- **Triangles:** 3–12k for the small items, up to 20k for the drone.
- **No lettering,** logos, numbers or readable labels anywhere.
- **Materials:** use the role colours (`white` #F2F3F0, `shell` #E3E7E5, `metal` #C3CDD1, `frame` #8796A0, `graphite` #4C5A61, `rubber` #323B40, `glass` #25333A, `orange` #E98A45 used sparingly, `amber` #F2C35A, `teal` #8CC3CB), and name each material with its role word, e.g. `Door_graphite`.
- **Status lamps:** name any small status lamp material `lamp`, so the game can light it (green, amber or off).
- **Robot models (1, 2, 6)** follow the outdoor rules from the earlier brief:
  - dust in its own `regolith` material (#8E5E43 to #9A6446);
  - sun-faded and pitted, no rust;
  - stopped, not broken. The drone (6) is the exception: it crashed.
  - every robot model needs a robot grab point, a fiducial target plate (a black-and-white square pattern, no text) and a cable to a ground stake.

---

## 1. Dead service hatch: `assets/models/outposts/stop_hatch.glb`

**Size:** about 0.8 m wide × 1.1 m tall × 0.55 m deep.

A sealed, ground-standing service cabinet about 3 m from a robot. It ran on the robot's power and its latch died with it. The player wakes the latch with a jolt from their jump pack (a belt battery), and the door swings open to a data drive or a few parts inside.

- **Body:** squat and heavily built, in a graphite body with a frame-coloured door on the front (−Z).
- **The door:**
  - an amber caution band across the top;
  - a recessed **latch box** beside it with two exposed contact studs, where the jump pack's leads clip on. This is the thing the player looks for.
- **A small status lamp** (`lamp`) on top, at the front.
- **Inside**, as a **separate node named `Door`** with its pivot on the hinge (left edge) so the game can swing it:
  - a shallow shelf;
  - a slot holding a small **data drive**, a palm-sized ruggedised cartridge.
- **The base:** bolted to a ballast pad, with a cable running off to the ground.

## 2. The surveyors' rigged line kit: `assets/models/outposts/kit_line_kit.glb`

**Size:** about 0.6 × 1.2 × 0.5 m.

The rope kit the survey robots used on cliffs, rigged on a stake at an outpost where they left it. The player scans it to learn how to make their own.

- **A survey stake** (frame) driven into the ground. Hung on it:
  - a **coil of rope**, orange and about 40 m by its size, hanging from a hook;
  - an **anchor**: a short ice-screw-style bolt with a hanger plate;
  - a **descender**, a figure-eight-style metal piece;
  - two **carabiners**, metal.
- Dust on the coil's top. The rope has faded to a paler orange.

## 3. The line kit (the player's): `assets/models/loop/line_kit.glb`

**Size:** about 0.35 × 0.5 × 0.2 m.

The same kit as 2, but new, as the player carries it and sets it down: a neat rope coil (bright `orange`) strapped with a webbing band (`rubber`), with the anchor, descender and two carabiners clipped to the band. It's used as the pack icon render and when dropped on the ground.

## 4. Line launcher: `assets/models/loop/line_launcher.glb`

**Size:** about 0.45 m long × 0.2 × 0.12 m.

A compact gas launcher clipped to the line kit. It fires an anchor dart up to 35 m onto a rock face, trailing a thin line that the rope is then hauled up on. It's held in the right hand.

- **The body:** a short, chunky barrel (`metal`) with a pistol grip (`rubber`). A small gas bottle (`white` with a `teal` band) sits under the barrel.
- **The dart** sits in the muzzle: a sharp hardened tip (`graphite`) with folding barbs.
- **A line spool** (`orange` line) on the side of the barrel.
- A simple open sight on top.
- **Origin:** at the grip, with the muzzle pointing −Z.

## 5. Relay stake: `assets/models/loop/relay_stake.glb`

**Size:** about 0.15 × 1.1 × 0.15 m. The bottom 0.15 m goes into the ground, below y = 0.

A pocket radio repeater on a spike. The player plants a chain of them down a lava tube, every 30 m or so, to carry the slate's link back out.

- **The spike:** a slim `frame` spike with a T-handle for pushing it in.
- **Near the top:** a small `graphite` box radio with a short whip antenna (`metal`) and a green status lamp (`lamp`) on the front.
- **Below the radio:** a little fold-out solar fin (`glass` cells in a `frame` edge), folded flat against the spike. It's underground, so it trickle-charges by day near skylights.

## 6. Crashed survey drone: `assets/models/outposts/stop_drone_crashed.glb`

**Size:** a footprint of about 2.2 × 2.2 m, about 0.7 m high as it lies.

A quadcopter survey drone, built for Mars's thin air, that came down on top of a 34 m high mesa. That's why the player needs a line launcher to reach it. It holds a data drive (the 8 × 6 pack frame's file).

- **The airframe:** four long arms with large, very thin rotors. That's real for Mars: they're oversized for the thin air, like the Ingenuity helicopter's.
- **The crash:**
  - two rotors are snapped;
  - one arm is bent under the body;
  - the body rests tilted, about 15°, on a landing leg and the broken arm;
  - a short drag scar in the dust behind it.
- **The sensor head:** a camera ball (`glass` in a `graphite` mount) under the body.
- **A data drive bay:** a hatch on the body's side (−Z), with its own **`Door`** node so the game can open it.
- **Robot-serviced signs:** a fiducial plate and a grab knob on the top shell.
- **Weathering:** dust has partly buried the downhill side. The status lamp (`lamp`) is dead.
