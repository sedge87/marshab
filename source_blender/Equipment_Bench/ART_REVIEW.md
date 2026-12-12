# Equipment benches — December 6 brief

## Indoor equipment bench

`Equipment_Bench.blend` is the editable source. `candidate/equipment_bench.glb` is installed at `assets/models/loop/equipment_bench.glb`. Its actual exported dimensions are 1.50 × 1.67 × 0.90 m, with a 0.90 m worktop, floor origin and front facing −Z. It has 9,376 triangles and three embedded 1024 px PBR maps. The material roles include the exact indoor `screen` and `lamp` names.

The model includes an enclosed print bay with build-plate springs, guide rods, carriage, nozzle, cable loop, hinges and a handle. The optical fixture clamps a finned helmet lamp aimed at a matte rear target. A second padded fixture holds a curved tinted visor. The right-hand vice has guide geometry, a threaded spindle, tommy bar and serrated jaws. The empty helmet bracket, five hand tools, two parts drawers, cable tray, leg wiring, levelling feet and frame fasteners are editable geometry. There is no readable text.

Visual revision mirrored the working zones into the operator's view, strengthened the visor tint and darkened the screen. `previews/front.png`, `rear.png` and `optics.png` are final Cycles views. `previews/printer.png`, `vice.png` and `frame.png` are additional views rendered from the saved Blender source by `render_details.py`. All six were visually reviewed together in `previews/Equipment_Bench_contact_sheet.jpg`. `previews/Godot_Forward_Plus.png` shows the actual game placement and palette pass on the Intel Arc Vulkan renderer.

`check_bench.gd` calls the normal `BuildController.free_interior_visual` path, verifies catalogue selection, detailed model loading, the existing collision box, screen/lamp meshes, front ray collision and dispatch to the equipment-bench UI handler. These checks passed, as did the Forward+ screenshot check. `tests/equipment_bench_test.gd` passed its crafting, suit-gear and saved-state assertions. That existing regression fixture also reports ObjectDB/resource leaks at shutdown; it is not a completely clean shutdown log.

The first imported runtime used text-path fallbacks for three new texture UIDs. A subsequent project editor scan indexed them. Its separate editor process encountered an already-open Terrain3D temporary DLL, but completed its resource scan. The follow-up `integration_indexed.log` records all seven checks passing with no UID warnings. The gameplay tests and Forward+ view use the runtime path and succeeded. See `project_import.log`, `integration.log`, `regression.log` and `forward_plus.log` for the exact results rather than interpreting this as a complete game playthrough.

The delivery changes art resources only. The catalogue, recipes, collision generation, UI and player saves are unchanged. `INSTALLATION.json` records the installed GLB hash. If an asset existed before installation, rollback files are retained in `backups/Equipment_Bench/pre_upgrade_2026-12-06/`; if none existed, removing this new GLB and its import sidecar restores the existing catalogue stand-in.

Regenerate with `clean_finishes.py` using Python/Pillow, followed by `build_bench.py` in Blender and `render_details.py` for the close views. The geometry helpers are in `../Cargo_Trike/fabrication.py`.

## Outdoor robot bench

`Kit_Equipment_Bench.blend` and `candidate/kit_equipment_bench.glb` are the editable source and production export. The GLB is installed at `assets/models/outposts/kit_equipment_bench.glb`. It retains the indoor worktop and print chamber and replaces the service hardware with folding feet, a dust hood, floodlight fixture, two robot tool heads, gripper docking pin, geometric fiducial and ground cable.

The export has 10,036 triangles, three correctly bound embedded 1024 px PBR maps, a 1.60 × 1.00 m footprint and a top at 1.60 m. The footing extends 6.75 cm below the floor origin. Lamps are unlit. Settled dust uses its own regolith material with a feathered alpha channel. Scissor braces occupy separate planes; the hood dust is baked into the hood's actual transform. Initial map-packing and normal/ORM binding errors were corrected before production installation.

Six actual Blender views are `previews/kit_front.png`, `kit_rear.png`, `kit_lamp.png`, `kit_hood.png`, `kit_feet.png` and `kit_printer.png`. `Kit_Godot_Forward_Plus.png` shows the installed outdoor asset in the Vulkan renderer. The normal outpost loader selected the new GLB, retained its scanner group and plan identity, and retained its collision box. A reticle ray reached the machine. All six headless assertions and the Forward+ screenshot assertion passed. New texture UIDs used successful text-path fallbacks in that test; the logs retain those warnings.

Prepare field textures with `prepare_field_finishes.py`, build with `build_outdoor.py`, and render close views with `render_field_details.py`. `OUTDOOR_VALIDATION.json` and `OUTDOOR_INSTALLATION.json` record the contract and installed hash. These tests verify model selection and scanner registration, not a complete player scan-and-build walkthrough.
