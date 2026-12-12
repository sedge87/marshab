# Cargo Trike review

The visual direction was approved in chat on 6 December 2026. Nine Cycles renders and the contact sheet are in `previews/`. The editable source is `Cargo_Trike_Final.blend`. The production destination is `assets/models/field/cargo_trike.glb`.

The exported vehicle has 29,408 triangles, 17 functional mesh assemblies, and embedded 2048 px base colour, normal and ORM atlases. Its measured envelope is 1.930 m wide, 2.740 m long and 1.300 m tall. All tyre radii are 0.420 m. Floor contact is zero within floating-point tolerance. The eight required names, their original pivots, the front wheel parenting, and +Z forward direction pass the exported-GLB inspection.

The Scout 02 and Traverse 06 production meshes and supplied previews informed the white shell, recessed graphite, exposed alloy, moulded rubber and oxide finish. The open tray has punched handholds, folding tie-down eyes, a rear gate and an outboard trickle panel. The steering assembly includes brake rotor, fixed caliper, hose, telescopic fork, bellows and a protected lamp. The rear assembly includes reduction housing, shafts, boots, trailing arms and dampers. The exchangeable battery has access panels, cooling slots, latches, handle and protected wiring.

Visual revisions included a continuous upholstered saddle to eliminate shell intersections, stronger rack supports, pressed guard beads, a six-element work lamp, more settled oxide on the tyres, and a reduction from the first 56,460-triangle export to the final budget. The images depict the evaluated mesh used for export. Generation used Blender Python and actual Cycles rendering. The live Blender MCP connection was unavailable.

## Validation

- `GLB_VALIDATION.json` records bounds, wheel radii, named pivots, material roles and embedded image dimensions.
- `import_check.log` confirms 17 imported meshes and all eight interface pivots.
- `forward_plus.log` and `previews/Godot_Forward_Plus.png` document a Vulkan Forward+ viewport on the Intel Arc GPU.
- `garage_check.log` records the existing Garage regression passing, including building the trike and fitting its rack extension and range pack.
- `world_check.log` records zero assertion failures for spawning through the Garage path, rack UI, boarding from both sides, driving and turning through input actions, braking, wheel/fork/yoke animation and dismounting.

The first world test used a legacy save fixture that omitted the chapter inventory system. Adding the current chapter state to the test fixture enabled the actual locker keeper and resolved its rack assertion. The final world test reports cleanup resource warnings on process exit. Runtime interaction assertions pass.

The final texture names match the original extracted texture paths and UIDs. An earlier export with new image names produced UID fallback warnings. Only image metadata changed when correcting this, and the binary geometry and texture payloads were verified identical. A Windows mapped-file lock prevented overwriting the existing file in place. An atomic replacement successfully installed the final source GLB on 6 December 2026.

Game steering and suspension remain controller-driven. The controller independently supplies yoke rotation and fork yaw. Suspension animation moves wheel hubs vertically, so the detailed fixed links do not implement a complete articulated suspension rig. An EVA character rig was unavailable for a posed fit test. The saddle, controls and steps were checked against the game's existing seat and eye coordinates.

See `GODOT_INTEGRATION.md` for regeneration, installation and rollback. The original asset is backed up under `backups/Cargo_Trike/pre_upgrade_2026-12-05/`.
