# Survey console

Installed at `assets/models/loop/survey_console.glb`. Editable source: `Survey_Console.blend`. The final export is 1.40 × 1.90 × 1.00 m, 13,512 triangles, floor-centred with front −Z and applied transforms. Three embedded 1024 px PBR maps have verified base-colour, normal and ORM bindings. `VALIDATION.json` and `INSTALLATION.json` record the export contract and installed SHA-256 hash.

The existing communications-station GLB was imported and rendered in `reference.png`. That actual stand-in is a tall equipment rack. The December 6 brief explicitly calls for a sit-or-stand desk, so this console uses a new desk silhouette with the reference's white panels, dark frames, service hardware and restrained trim.

Geometry includes the curved and tilted main display, two separately articulated side displays and their cable loops, five guarded toggles, knurled band-selector dial, trackball, a partly open drawer with seven colour-capped sample tubes, telescoping desk columns, cable tray, rear harness, connectors, captive fasteners and two lamp apertures. There is no lettering. The screen material retains the exact `screen` name; the lamp material is `lamp`.

Six final Cycles renders are in `previews/`, together with `Survey_Console_contact_sheet.jpg`. Review corrected the rear access-panel fit and the lamp support. The first Forward+ view exposed automatic-LOD simplification artifacts where the curved display meets its bezel. `meshes/generate_lods=false` in the import sidecar fixes that issue and matches the brief's no-LOD requirement. The importer preserves this setting. The corrected actual-game view is `previews/Godot_Forward_Plus.png`.

`check_console.gd` uses the normal game placement and survey logic. Fifteen headless assertions cover model selection, three screens, collision, reticle interaction and UI dispatch; standard and mast-assisted range; exclusion of spent and distant outcrops; survey mark replacement while preserving manual marks; job completion; and saved-state restoration. The Forward+ view adds a sixteenth successful assertion. The fixture supplies controlled outcrop records and a UI-handler counter; it is not a complete manual exploration playthrough. The final GPU run reports resource/ObjectDB cleanup warnings at shutdown, separately from its zero assertion failures.

The game currently opens its survey map through `survey_screen.gd`. This delivery retains the screen material bindings but does not add a new in-world map-texture feature. Catalogue rules, scanning code, placement collision, power rules and player saves were not changed.

New-resource UID warnings in the first test were resolved by the project import scan. The final Forward+ log has no UID fallback warnings. The GLB initially did not exist, so removing it and its import sidecar restores the catalogue's original stand-in. The installer only creates pre-upgrade backups on its first installation, preserving any genuinely pre-existing resources.

Regenerate with Blender's `--background --python build_console.py`, then `import_asset.py` to stage and `import_asset.py --install` to install and run the checks. `contact_sheet.py` assembles the actual model renders. The geometry helpers are shared with `../Cargo_Trike/`; clean stock textures derive from `../Equipment_Bench/finishes/` and are copied to console-specific filenames.

## Robot field survey console (7 December 2026)

`Kit_Survey_Console.blend` and `assets/models/outposts/kit_survey_console.glb` are the outpost twin of the indoor console. The build retains its three-screen silhouette and articulated side displays. A sealed robot service cabinet, recessed ports, half-closed dust hood, ballasted skid frame, stowed stereo instrument mast, grab knob, geometric fiducial, ground stake cable and distinct regolith dust adapt it for the Relay Mast.

Visual inspection of the first rear render found its closed service face too bare. The final model adds a bolted access cassette, vent bank, connectors and grab handles. Final GLB validation: 1.6 m wide, 1.8 m above ground, 1.1 m deep with footing 6.5 cm buried; 12,148 triangles, applied transforms, three embedded 1024 px PBR maps and role materials. The six final Blender views are in `previews/` with a contact sheet.

The existing `outposts_opening.gd` loader selects the file by its final path. `check_outdoor.gd` confirmed the actual find, scanner identity, collision, ray target and robot detail nodes. `outdoor_forward_plus_final.log` and `previews/Kit_Godot_Forward_Plus.png` record the revised model in Godot Forward+. `OUTDOOR_VALIDATION.json` and `OUTDOOR_INSTALLATION.json` contain the final geometry and installed hash. The original stand-in remains untouched; where an earlier file existed, the first install was backed up in `backups/Kit_Survey_Console/pre_upgrade_2026-12-07/`.
