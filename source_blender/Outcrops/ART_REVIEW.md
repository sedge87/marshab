# Geological assets

The set comprises seven outcrops, seven matching chunks and one spent-outcrop rubble mesh. Editable Blender scenes are in `blend/`, production GLBs in `candidate/`, and actual Cycles renders in `previews/`. The game destination is `assets/models/loop/`.

The explicit dimensions in `docs/asset-brief-outcrops-2026-12-05.md` match the existing `scripts/outcrops.gd` definitions. Those dimensions take precedence over the more general size ranges in `docs/asset-brief-outcrops.md`. The authored origin stays at ground centre. Outcrops include a 0.15 m buried skirt, and loose chunks rest on the floor. The distinctive authored face points along glTF −Z.

Basalt uses four wind-faceted masses with vesicle normal detail. Haematite uses eroded ledges and small dark spherules. Salt and clay use individual irregular fracture plates. Silica has clustered nodules and irregular fingers. Gypsum has an inclined continuous mudstone face with narrow surface-following veins. Magnetite uses a raised ripple field with its edges sunk into the substrate. Rubble consists of angular fragments with a neutral grey-brown finish.

The material library embeds base colour, normal and ORM images. Each image is 1024 square. Names contain `rock` or `sand`. Chunk materials and fractured faces follow their parent outcrop. Geometry, textures and renders are authored in Blender and Python. The generation sources are included.

## Inspection and validation

`VALIDATION.json` records actual exported bounds, triangle counts and image dimensions. The validator checks applied transforms, ground position, upper triangle limits, UVs, material-role naming, and the three embedded PBR image roles. The current meshes use fewer triangles than the suggested lower range where the surface is simple, particularly the salt and clay crusts. The detailed brief's upper limits are respected.

Visual revisions replaced the first stacked haematite slabs with eroded continuous ledges, replaced repeated crust cells with irregular Voronoi fractures, added branching silica nodules, attached the gypsum veins to the sampled rock face, and buried the magnetite edges. Render sheets show the final mesh surfaces. The camera and stage are excluded from GLB exports.

`import_check.log` records 15 imported assets in the isolated Godot project. `forward_plus.log` records the Vulkan Forward+ render. The supplied existing `tests/outcrops_test.gd` checks breaking, chunk pickup, depleted-state persistence and survey selection. `baseline.log` records its result before installation, and `integration.log` records the installed-set result.

The 100 m screenshot is a visibility inspection in a flat, neutral test field. Terrain occlusion, weather, and the player's graphics settings can alter distant recognition in play. It is included as visual evidence rather than a universal visibility guarantee.

## References

The geological direction follows the user's supplied references and NASA rover observations. Adirondack is volcanic basalt with small cavities and a fine-grained interior. The Meridiani spherules occur within rock and as loose accumulations. Homestake is an Opportunity observation, while the brief's Garden City reference belongs to Curiosity.

- [Adirondack's Finer Side](https://science.nasa.gov/photojournal/adirondacks-finer-side/)
- [Opportunity Dips into Berry Bowl](https://www.jpl.nasa.gov/images/pia05563-opportunity-dips-in-to-berry-bowl/)
- [Mars Exploration Rover science highlights, including Homestake](https://science.nasa.gov/mission/mars-exploration-rovers-spirit-and-opportunity/science-highlights/)

## Integration and rollback

The game loads these filenames through `scripts/outcrops.gd`. Haematite maps to inventory kind `ore`. Each spent outcrop uses `outcrop_rubble.glb`. The existing collision shapes, harvesting timing and saved state are controlled by the game scripts.

The GLBs and Godot-extracted textures were imported in an isolated project at the same resource paths and installed together with the corresponding scene import artifacts. Source and staged GLB hashes were checked before installation. New textures may produce UID fallback warnings until the editor refreshes its resource index. Their resource paths resolve normally.

The original project used stand-in geometry for this set. Any pre-existing source GLB found at installation was copied into `backups/Outcrops/pre_upgrade_2026-12-06/field/`. To restore the previous stand-ins, close the project, move the 15 GLBs out of `assets/models/loop/`, and reopen it. If a prior GLB exists in that backup, restore it to its original filename instead.

To regenerate, run Blender in background with `build_outcrops.py`. A mineral name after `--` builds that outcrop and its chunk. `chunk_gypsum`, for example, builds only the matching chunk. Run `validate_assets.py` with Python after exporting and `contact_sheet.py` to assemble the render sheets. The latter uses Pillow. Blender supplies the NumPy and mesh tools used by the model generator.
