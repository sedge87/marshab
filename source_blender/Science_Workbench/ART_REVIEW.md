# Outdoor science workbench — 7 December 2026

Editable source: `Kit_Science_Workbench.blend`. Installed production file: `assets/models/outposts/kit_science_workbench.glb`. Six real Blender renders and a Godot Forward+ view are in `previews/`.

The game's existing `mars_science_geology_ice_martian_hailmary_v1` science bench was imported and rendered as a mechanical reference. The field model keeps its enclosed instrument chamber, core clamp, controls and drawers. Added a hooded, recessed sample tray, half-open dust cover with hinges and stays, dark display panel, rear robot tool rail with clamp and optical heads, adjustable feet on ground pads, grab point, geometric fiducial, service contacts, ground stake cable and separate regolith dust. The first visual pass hid the screen behind the rail; its placement was corrected before final export. Final front, rear, side and detail views were inspected.

GLB validation: 1.5 m wide, 1.7 m above ground, 0.95 m deep; feet extend 7 cm below grade. 19,480 triangles, applied transforms, three embedded 1024 px base-colour, normal and ORM atlases, role-named materials. `VALIDATION.json` records exact checks; `OUTDOOR_INSTALLATION.json` records the installed hash.

The existing outpost loader selects this final path. `check_outdoor.gd` passed actual find lookup, GLB selection, scan identity, collision box, robot details and reticle ray. `forward_plus.log` passed the same checks and recorded the actual Intel Arc Forward+ placement view. Initial texture UID path fallback warnings occurred before the main project scan indexed the new textures; paths resolved and rendering passed. No interactions or outpost data were changed.
