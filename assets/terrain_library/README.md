# Outpost One · Terrain3D geology library

This first library contains 26 metre-scale models across volcanic rock, rockfall, sedimentary exposures, impacts and landmarks. It includes editable Blender source, a standalone Godot gallery, a dimension and triangle-count manifest, and shared PBR maps referenced by the glTFs. Keep `godot/assets` together so each model can resolve its buffer and textures.

| Family | Models | Where to use them |
| --- | ---: | --- |
| Basalt | 6 | Lava plains, exposed tracks and weathered rocky slopes |
| Rockfall | 6 | Angular slabs at a cliff foot and clustered talus downslope |
| Sedimentary | 6 | Dry channel lag, a low delta ledge, banks and pale mineral exposures |
| Impact | 3 | A rim outcrop and nearby breccia or ejecta |
| Landmarks | 5 | Yardang, basalt wall and return, jointed ribs and a scarp for testing pale or frosted terrain |

Open `godot/project.godot` in Godot 4.7. Run the gallery and use **Left** and **Right** to inspect models. Press **Space** for the full library. `godot/manifest.json` records each asset’s bounds, triangle count, intended use and suggested draw range.

## Install in a test region

The game currently builds its Terrain3D mesh bank in `scripts/original_mars_environment.gd` using `ROCK_MODELS` from `scripts/site_terrain.gd`. Copy `assets/`, `manifest.json`, and `terrain3d_mesh_bank.gd` together to a test resource folder. Run `append_scatter(assets, first_slot, library_root)` on the existing Terrain3DAssets after setting its current slots. Use the first free contiguous slot. The helper returns a dictionary mapping names to IDs. It retains each asset’s material and leaves existing slots in place.

Registration makes 16 models available to the instancer. The game’s region scatter, rock collision and any saved placements still use their existing model list. Use the returned IDs for a test placement pass. Preserve existing IDs and make sure any new blocker is visible to both collision and rover routing. The 10 hand-placed pieces are intended for authored locations. Bury the base into the terrain and align exposed layers with the local wall. The pale scarp has a light sediment finish suitable for look-development. Add an ice material if the site calls for exposed ice.

## Place by geology

- On the **lava plains**, let cobbles and basalt chips gather around occasional protruding slabs. Keep long open stretches.
- On a **canyon wall**, align fractured ribs with an exposed layer. Put the widest slabs next to the wall and let talus thin out downhill.
- In the **old riverbed**, use low gravel clusters in the channel and layered banks at bends. Place pale seams in individual exposures.
- At an **impact rim**, turn breccia blocks with the rim and spread smaller shards outward in uneven groups.

## Performance and collision

The glTFs reference a shared texture directory. Scatter entries use conservative starting draw ranges of 95–200 m and fade margins. Registration does not set a shared rock material override. Profile material surfaces, shadows, and texture memory with a dense test placement before expanding coverage. Keep collision on the larger obstacles and leave the smallest fragments decorative. Thicker landmark pieces need site-specific collision and Terrain3D fit. The library includes visual meshes and does not install collisions or change terrain automatically.
