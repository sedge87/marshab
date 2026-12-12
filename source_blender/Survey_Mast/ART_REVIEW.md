# Survey mast — 7 December 2026

Installed `assets/models/loop/survey_mast.glb`. Editable source: `Survey_Mast.blend`. The six actual Blender renders are in `previews/`, alongside `Survey_Mast_contact_sheet.jpg` and the actual Godot Forward+ placement screenshot.

## Model and visual review

1.2 × 6.0 × 1.2 metres, floor origin, front −Z, applied transforms. 18,716 triangles. Three embedded 1024 × 1024 base-colour, normal and ORM maps; role materials include shell, metal, frame, graphite, rubber, glass and separate regolith.

Inspected the existing camera mast before modelling. Added telescoping tripod members and mast collars, guy wires and turnbuckles, pan/tilt fork, primary spectrometer and stereo lenses, photovoltaic cells and bus bars, service cables, power enclosure and restrained dust on upward-facing surfaces. Visual revision corrected coaxial tripod sections and the solar panel inclination. The side render was reframed to remove the studio floor's horizon. All six final views and the Godot placement view were inspected.

## Godot integration

The catalogue already selected this final path, but the outdoor build list only contained `camera_mast`; the existing survey logic specifically requires `survey_mast`. Added Survey Mast to Surface gear → Masts while retaining Camera Mast. Its collider is 6 m tall with an enclosing 0.85 m radius.

The functional mast now uses Chapter One's existing plan, first printed copy, additional-copy cost and refund accounting. Its exterior catalogue group previously exempted it from stock checks. The explicit survey-mast exception preserves the plan in `data/plans.json`: scan the robots' survey console, print the first copy, then additional copies cost 12 kg metal and 8 kg salvage. Placement/removal records contribute to stock accounting. The wheel shows the corresponding plan/stock state. Existing decorative props retain their cost rules.

`check_mast.gd` exercises real BuildController placement, collision, stock accounting, material costs/refunds, save record export, range bonus and removal, plus preservation of Camera Mast. `integration_final.log` records the final headless run after the project import indexed the texture UIDs. `forward_plus.log` records the GPU run and screenshot. The GPU run occurred before UID indexing and therefore logged path-fallback warnings. Test teardown reports retained ObjectDB/resources; functional assertions are recorded separately from these exit warnings.

`console_regression.log` records the existing survey-console interaction and survey-job regression. `VALIDATION.json` records GLB dimensions, triangles, transforms, embedded image dimensions and material bindings. `INSTALLATION.json` records the installed hash. Original files, where present, were backed up under `backups/Survey_Mast/pre_upgrade_2026-12-07/`.

Automatic mesh LOD generation is disabled for this detailed asset. No exported playtest build was made in this task; the user is exporting it. Asset production stopped here at the user's request.
