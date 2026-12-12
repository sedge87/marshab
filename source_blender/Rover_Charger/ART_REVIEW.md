# Outdoor rover charger — 8 December 2026

Editable source: `Kit_Rover_Charger.blend`. Production asset: `assets/models/outposts/kit_rover_charger.glb`. Six final Blender views and an actual Godot Forward+ image are in `previews/`.

The existing `mars_rover_dock_v1` charger was rendered and inspected. Its charging identity and pad/pylon silhouette remain, but the outdoor version adds a bolted ballast frame, reinforced pylon, rear maintenance cassette and vents, amber caution beam, recessed charge socket with visible contacts, articulated parked plug and cable loop, traction grooves worn into the dusty pad, robot grab point, geometric fiducial and armoured ground-stake cable. Light regolith appears on the pad and separate footing surfaces. The first render revealed floating dust above the pylon recess; those patches were removed before final export.

The reference GLB included a `pylon-colonly` mesh. Godot imported it as an extra collision shape alongside the outpost box. It was removed from the production GLB after the first integration check caught it. The final check confirms exactly one outpost collision box, while preserving the reticle ray and scanner identity.

Final GLB validation: 1.2 m wide, 1.05 m above ground, 1.6 m deep; ballast extends 7 cm below grade. 12,844 triangles, applied transforms, three embedded 1024 px base-colour/normal/ORM maps and role materials. `VALIDATION.json` and `OUTDOOR_INSTALLATION.json` hold measurements and installed hash. `check_outdoor.gd` and `forward_plus_final.log` cover real outpost loading, scan ID, collision, robot details, ray and GPU placement. The initial run logged texture UID path fallback during indexing; the asset loaded and rendered correctly.
