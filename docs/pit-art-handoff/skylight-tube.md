# Outpost One · Skylight lava tube

This is the companion to the GAR-Y scout passage, built on the 96 points in the prototype’s `skylight_tube` manifest. The cave runs 191.53 m from the skylight threshold past stranded lava benches and the magnetic reach to the choke and lower exposure. The wall shapes widen at major landmarks. Basalt, oxide bands and regolith textures are embedded in the GLB.

## Placement

The GLB origin is the `skylight_tube` mouth floor. Its axes already face the correct way in Godot. Use identity rotation and place it at the first live point of `skylight_tube`. To join it to the standalone scout layout, snap its origin to the scout layout’s `SKYLIGHT_TUBE_Mouth` marker. The threshold shares the 18 vertices of the scout layout’s end profile. The end of the lower reach is an open section boundary for the prototype’s existing end treatment or future extension.

The five export sections include simplified `-colonly` shell meshes. The landmark slabs are visual meshes. Keep the existing prototype gate and gameplay data when staging this asset. The two collapse shoulders mark the choke while its gate remains controlled by the existing quake logic. The magnetic reach and lower exposure are visual features and anchors for the existing sampling locations.

## Checks

The Blender collision meshes returned floor and roof hits at all 94 interior route stations. The lowest centreline clearance sampled was 4.33 m. The package contains the measurement data, editable Blender geometry, a GLB and eye-height viewport screenshots. Godot placement, slab collision, the live gate and terrain fit remain to be tested. The game project was used as a read-only reference.
