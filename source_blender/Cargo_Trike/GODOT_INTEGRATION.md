# Cargo Trike integration

The game loads `res://assets/models/field/cargo_trike.glb` through `FIELD_MODELS["trike"]` in `scripts/crew_rover.gd`. The Garage creates the vehicle through `mars_world.build_vehicle("trike", at, yaw)`. The existing GLB resource UID is `uid://cyu0fvorrrqxb`.

## Installation

The production file and the three Godot-extracted texture dependencies are in `assets/models/field/`. The GLB also carries all three images internally. The original scene import configuration remains at `cargo_trike.glb.import`. When transferring this change, include the three `cargo_trike_cargo_trike_*.png` files and their Godot import sidecars. They keep the previous resource paths and UIDs. Godot can regenerate its local import cache.

For this installation, Godot 4.7.2 imported the GLB in a separate Forward+ project with the same resource path and scene import settings. The verified scene, extracted images and their import artifacts were installed together. The real project was then run against that installation. This confines the import to the trike in a working copy containing unrelated changes.

## Controller bindings

| Game lookup | Model binding |
| --- | --- |
| `Wheel_FC` | Mesh pivot at the front hub. The mesh is a direct child of `Steer_FC`. Tread, rim, rotor and fasteners spin together about X. |
| `Wheel_RL`, `Wheel_RR` | Independent rear hub pivots. The controller classifies left and right from position after the visual half-turn. |
| `Steer_FC` | The fork casting, front guard, fixed front caliper, headlamp and stays turn about the steering head. |
| `Steering_Yoke` | A separate root-level mesh with the original handlebar pivot. The controller supplies its axis and motion independently. |
| `Board_Left`, `Board_Right` | The two original step positions drive the near-side boarding camera path. |
| `Cargo_Rack` | The open carrier. The locker keeper opens inventory ID `trike_rack`. The model origin stays at floor centre as on the original rack mesh. |

The visual faces +Z in the GLB. The controller applies a half-turn under `Body`. The gameplay box remains 1.70 × 1.00 × 2.80 m in Godot XYZ order. The seat, eye height, wheel contact offsets, steering gain, energy use and movement all come from the existing controller.

Textured finishes use the palette's existing texture-preservation branch. The separate untextured `orange_enamel` material follows the colony accent. Lights use independent emissive surfaces. The open deck and the outboard solar cassette leave the rear opening accessible for loading.

## Repeat the checks

From the project root with Godot on PATH, run the project’s Garage regression and the supplied world test. The latter uses a dedicated test save directory.

```powershell
godot --headless --path . --script res://tests/vehicle_bench_test.gd
godot --headless --path . --script ./source_blender/Cargo_Trike/world_check.gd
python ./source_blender/Cargo_Trike/inspect_glb.py ./assets/models/field/cargo_trike.glb
```

For an interactive check, build a trike at the Garage, open its rack, approach a footboard, board, drive a turn and dismount. The Garage test also exercises the range pack and rack extension.

## Restore the previous trike

The versioned backup is `backups/Cargo_Trike/pre_upgrade_2026-12-05/`. Its `assets/models/field/` directory contains the previous GLB, its import settings and the previous extracted textures. Its `imported/` directory holds their prior Godot import artifacts.

With the game and editor closed, copy the backup's field files back into `assets/models/field/` and its imported files back into `.godot/imported/`, then reopen the project. The previous GLB has SHA-256 `8fd44741c3bff6ba6915e27e9b024cc5c065e9eb08911bfe482e7d9b6b7ab6c7`.

## Blender source

Open `Cargo_Trike_Final.blend` in Blender 5.2.2 or later. The scene contains the model, packed textures, studio camera and lights. The named mesh objects group related manufactured solids for editing in Edit Mode. Several assemblies have an editable Decimate modifier. The wheel contact surface is finalized after reduction so the rolling radius remains 0.42 m.

The fabrication sources reconstruct the full part geometry. To regenerate from the project root, run the following commands. The export is staged in `source_blender/Cargo_Trike/candidate/` for inspection.

```powershell
python ./source_blender/Cargo_Trike/make_finishes.py
blender -b --factory-startup --python-exit-code 1 -P ./source_blender/Cargo_Trike/build_trike.py
blender -b ./source_blender/Cargo_Trike/Cargo_Trike_Final.blend --python-exit-code 1 -P ./source_blender/Cargo_Trike/render_views.py
python ./source_blender/Cargo_Trike/contact_sheet.py
```

The atlas painter and contact-sheet script use Pillow. The modeling scripts use the Python and NumPy bundled with Blender. The calibration stage, cameras and lights are excluded from the GLB.
