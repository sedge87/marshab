# Outpost One · GAR-Y scout passage

This package supersedes the short portal insert from the collapse pit package. Both GLBs embed the basalt and regolith materials. The Blender source contains the exact scout reach, the proposed continuation, and the skylight section as separate editable meshes.

- **GAR-Y_Scout_Reach.glb** follows all 31 points of the existing `pit_tube` manifest. Its 60.54 m centreline matches the existing geometry data. The scripted survey still uses the game's 60 m travel budget, which includes the move from GAR-Y's starting position.
- **GAR-Y_to_Skylight_Layout.glb** shows a proposed continuous 237.48 m route through the skylight floor to the existing `skylight_tube` mouth. The current scout reach ends 167.60 m from the skylight centre. The proposed span has bends, an offset vault, irregular flow benches and an open crown at the skylight.
- Both GLBs use Godot world-aligned axes relative to the existing pit tube mouth. Place the root at `PitSite.tube().points[0]` with identity rotation and unit scale. The prior short portal helper applies a heading rotation and is for that prior insert only.

The scout reach is a visual lining. Use the existing game collision, mission and survey path when evaluating it in the prototype. Hide the overlapping generated tunnel render mesh in the test copy. The proposed continuation would require terrain and collision fitting as well as routing and discovery changes before a live playtest.

The scout mesh returned roof hits at all 267 sampled points across the centre and ±0.45 m offsets. The minimum measured roof height was 0.902 m above the route. This was a Blender mesh check. Live terrain fit and GAR-Y's scripted model sweep remain unverified.
