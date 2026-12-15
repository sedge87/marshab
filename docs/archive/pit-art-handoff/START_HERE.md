# Outpost One · Pit and skylight integration brief

Give Claude this entire archive. Extract it outside the game repository and use the game repository as the implementation workspace. The three companion ZIPs contain the GLBs, Blender source, previews, asset notes, and available checks. Inspect the current branch and preserve existing user edits. Use a reversible feature branch or prototype-only toggle. This handoff covers the collapse pit, GAR-Y scout passage and skylight lava tube. The earlier shallow lava tube is a separate site.

## Intended playtest

The player ropes into the collapse pit, can sample the south-wall ice band, sends GAR-Y into the low northwest opening, and uses GAR-Y’s survey to locate a separate surface skylight. The player enters that skylight to explore the larger lava tube, sample the magnetic seam, encounter the choke, and return after the quake. Preserve the existing rope, slab collapse, lab, checklist, map, gate, and save behaviours.

## Assets and placement

| GLB | Integration |
| --- | --- |
| `Volcanic_Collapse_Pit.glb` | Full art pit, nominal 46 × 34 m and 12 m deep. Local origin is the rim approach. Existing test pit is about 26 × 20 m. Use its geology as a donor for a first art pass or land the full pit as a second, reversible stage after terrain and interaction realignment. |
| `Pit_Tube_Portal.glb` | Legacy short insert. Superseded by the scout reach below. |
| `GAR-Y_Scout_Reach.glb` | 60.54 m visual lining matching the 31 generated `pit_tube` points. Place at the first live cave point with identity rotation and unit scale. Keep existing collision initially. The short insert’s helper rotates its mesh and does not apply here. |
| `GAR-Y_to_Skylight_Layout.glb` | 237.48 m connected layout, including the scout reach. Place at the same pit tube origin. Use this as the continuous-layout reference and adapt it if implementing the whole physical connection. Avoid stacking it with the scout-reach GLB. |
| `Skylight_Lava_Tube.glb` | 191.53 m player cave matching 96 generated `skylight_tube` points. Place at the first live cave point with identity rotation and unit scale. For the connected layout its origin snaps to the layout’s `SKYLIGHT_TUBE_Mouth` marker, with an 18-vertex shared profile. |

Read the live cave points from `MHCaves.caves()` or `PitSite.tube()`. The bundled survey JSON stores region coordinates and Blender offsets for reference. Game coordinates are site-relative and depend on the loaded zone. GLB textures are embedded. Godot imports the `-colonly` shell nodes as collision. Landmark slabs in the player cave are visuals and may need their own collision where the player can reach them.

## Implementation order

1. **Fit to the existing prototype first.** Inspect `scripts/caves.gd`, `scripts/pit_site.gd`, `scripts/pit_walls.gd`, `scripts/companion_rover.gd`, `data/region_layout.json`, `assets/terrain/test_region/region.json`, and `tools/generate_region.py`. Read the current code before selecting a hook. `caves.gd` assembles both visuals and a shared collision buffer. If the imported shell replaces tunnel visuals, retain the old tunnel faces in that buffer for the initial fit and avoid attaching duplicate imported colliders. Keep terrain height edits and any portal, lid, gate, vein or rubble pieces needed for gameplay. Scope changes to `pit_tube` and `skylight_tube` in the prototype.
2. **Bring in the pit art.** The full pit cannot be dropped over the old terrain using a scale transform alone. For an initial visual pass, adapt the layered scarp, rubble and rim dressing around the existing pit. For a full landform swap, update the Terrain3D aperture and collision, floor and rim datums, north escape route, dynamic east slab, west rope anchor, ledge, south ice-band targeting and northwest tunnel approach together. Check terrain and rock overlap from both floor and rim. Preserve the old prototype as fallback until the replacement passes playtesting.
3. **Decide how the scout discovers the skylight.** Today `_profile_tube()` tweens along `pit_tube` points with a 60 m travel budget including approach, then returns and pins the trace. The generated 60.54 m route ends about 168 m from the skylight. For the existing gameplay loop, preserve the 60 m drive and use the current map/discovery logic to identify the skylight. If GAR-Y should physically reach it, add a distinct scout-route extension based on the connected layout, make the tunnel collision and terrain cover agree with it, and update the travel budget, timing, pinning, and discovery trigger together. Keep the on-foot route beyond the skylight and the choke independently addressable. Use `tools/generate_region.py` and its source data for any generated terrain or route changes.
4. **Swap shell collision only after fit checks.** Confirm no double floors, route gaps, one-sided collision issues or terrain inside either mesh. Preserve `tube_choke` as driven by the current quake logic and use the live gate and sample positions as authority. The player cave ends at an open section boundary that needs the existing end treatment or equivalent collision before enabling it.

## Acceptance

- Run `tests/pit_prototype_test.gd` and `tests/pit_escape_test.gd` using the project’s Godot executable. Record any failures and whether they also occur on the baseline.
- Play the pit prototype from rim to floor and back. Check rope placement, breakaway lip, slope escape, south-wall ice sampling and the GAR-Y order from floor height. The 5 m/s proxy briefly lost floor contact on the standalone ramp descent, so verify that segment with the actual controller if using the full landform.
- Watch GAR-Y traverse and return from the full enabled scout reach, with his actual visual mesh and scripted +0.3 m route offset. Verify his trace, pin and skylight reveal. Check that the player cannot bypass the intended low opening.
- At the skylight, verify the terrain opening, descent, daylight transition, ice sample, footprints around the seam, the closed and open gate states, the lower reach, and save/reload on both sides of the quake. Ensure unrelated caves still render and collide.
- Provide the changed files, the placement method, screenshots from the pit floor and skylight, and any remaining fit or playtest issues.

## Existing evidence

The pit and legacy portal passed isolated Godot import and proxy traversal. The 6 × 6 m pit floor was clear in that test. The revised scout reach returned roof hits at 267 sampled mesh positions, with minimum measured roof height 0.902 m. The player cave returned floor and roof hits at 94 interior stations, with minimum sampled centreline clearance 4.33 m. The revised scout mesh and player cave have yet to be tested with the live world, GAR-Y, terrain or gate.
