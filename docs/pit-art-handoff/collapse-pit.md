# Outpost One · Volcanic collapse pit

Open `source/02_Collapse_Pit_and_Portal.blend` in Blender for the textured review model. The first source file preserves the editable landform. The review model groups the ramp, slumps, field exposure, basalt fragments, skirt, collision and markers separately. Enable **Prototype portal insert** in the Outliner to edit the insert parked beside the pit. Five live Blender viewport screenshots and an annotated survey are included.

## Full pit

`original/Volcanic_Collapse_Pit.glb` is a standalone 46 × 34 m nominal rim with a roughly 14 × 11 m floor, 12.00 m below rim datum. Its switchback passes a rafted crust and descends to the working floor, opposite a scarp of faulted flow bands and jointed basalt. At the entrance datum, Blender +Z maps to Godot +Y. The outer skirt provides an open terrain contact. Six simplified `-colonly` meshes import as static collision. The GLB carries the PBR images. The ten independent texture maps in `textures/` include sRGB color and linear roughness and tangent-space normals.

## Existing Pit prototype

The live prototype landform is approximately 26 × 20 m and has a north escape slope, an east breakaway lip, and a south ice-band interaction. The full pit GLB is sized to the art brief. Adopting it in that prototype would require realigning the terrain aperture and those gameplay features.

For the existing GAR-Y test, use `original/Pit_Tube_Portal.glb`. The insert covers a 5.8 m span around the mouth, with a nominal opening 1.6 m wide and about 0.95 m high. It uses origin at the mouth floor and Godot local −Z pointing into the tube. The existing `pit_tube` definition describes the 60 m route. Keep its route, survey behaviour, and connection to the separate skylight in the prototype.

The optional `docs/Pit_Portal_Placement.gd` helper stages the insert against the first two live points from `PitSite.tube()`. Call `attach_to(pit_site, portal_packed_scene)` after the site and cave data are ready in the test copy. The helper uses the existing cave for collision by default so you can check art fit before changing collision. Inspect the overlap with the existing cave mouth and terrain from floor height. The generated geometry can require local seam fitting or hiding the overlapping mouth render section. The helper also accepts a third argument of `true` for testing the insert’s own collision in isolation.

## Validation

Godot 4.7.2 imported the GLBs in an isolated project. CharacterBody3D proxies matching the game’s Pathfinder and GAR-Y collision shapes completed all 16 ramp waypoints in both directions without jumping. The Pathfinder proxy briefly lost floor contact on descent at 5 m/s. GAR-Y’s proxy remained grounded in both directions and completed an out-and-back portal drive. A crouched 1.15 m Pathfinder capsule intersected the portal roof. The 6 × 6 m working area returned zero obstructions and all floor samples were at −12.00 m. The shell audit found zero unintended open boundary edges. See `docs/Validation.json` for measurements and export hashes.

The live prototype’s terrain fit, guard and interaction positions, and autonomous GAR-Y survey still need testing in the scene. The package was authored and validated outside the game project.
