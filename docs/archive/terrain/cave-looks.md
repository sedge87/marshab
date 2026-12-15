# Cave looks (talk of 29 Nov 2026)

Notes for B6 (cave networks) and B4 (cave kit and hazards); see `docs/build-plan-2026-11-14.md`. Nothing here is built.

## Why caves are assets, not sculpted terrain
Our land is a heightmap (Terrain3D and `tools/generate_region.py`): one height per point, so no roofs or overhangs. Today `scripts/caves.gd` builds each cave in code as a swept, noisy tube and sinks the ground at the mouths. That is why the walls and mouths look fake (landmark review T2).

## Direction (user, 29 Nov)
- **Start with vast, awe-inspiring dark halls**: huge tubes where the lamp can't find the walls, light shafts from skylights, rubble cones. Wonder first; fear from dark and scale.
- **A mix by depth later**: wide tube near the surface, tighter side passages further in, a huge hidden chamber at the heart.
- **Method (recommended, not yet chosen by the user):** keep the heightmap outdoors; a spline layout for each cave the editor can move (B6 passages and junctions); a modular broken-rock kit to dress passages; hand-sculpted Blender meshes for a few hero caves (lava tube mouth, skylight pit, the deep's heart); mouths as meshes blended into the slope with the `ground_rock` shader. Voxel terrain rejected as too big a rewrite for a 7 km region.

## What a Mars cave might look like (inference, nobody has seen inside one)
- Mars gravity is about 38% of Earth's, so lava tubes can be far wider than Earth's; the Arsia Mons pits are 50-180 m across.
- Glazed walls with horizontal ledges where the lava level fell; sometimes lava drips from the roof; ropy or smooth crust floors; breakdown rubble under each skylight.
- Sharp, well-preserved walls (no rain or running water) with a fine dust coat under skylights.
- Cold, dark, still, quiet; light only in shafts from skylights. Ice possible in cold traps, unproven.
- Signature look: a bright dusty shaft of light on a rubble cone with black beyond it, and scale that swallows the lamp.

## Real references (HiRISE; NASA/JPL-Caltech/UArizona)
Orbit images show only entrances: dark pits in a plain, layered rock in the walls, pit chains in a line. HiRISE can't see inside (late-afternoon passes leave the pits shadowed). The interior look must come from Earth lava tubes (Hawaii, Iceland, Lava Beds): to be researched.
- [Jeanne, candidate cavern entrance NE of Arsia Mons](https://hirise.lpl.arizona.edu/PSP_003647_1745)
- [Chain of pits on Arsia Mons](https://hirise.lpl.arizona.edu/PSP_005414_1735)
- [Pit craters and giant volcanoes](https://hirise.lpl.arizona.edu/ESP_065887_1660)
- [The pits of Elysium Mons](https://hirise.lpl.arizona.edu/ESP_056026_2050)
- [HiRISE spots the mouth of a martian lava tube](https://science.nasa.gov/resource/hirise-spots-the-mouth-of-a-martian-lava-tube/)
A **pit chain** (several skylights in a line) is the standout look: a trail to follow and a reason to descend.
Images were downloaded to a scratch folder only (not the repo); credit them if used.

## Open
- Pick the method (hero caves + kit recommended).
- Earth lava tube references for interiors.
- Crop close-ups of the pits for the phone.
