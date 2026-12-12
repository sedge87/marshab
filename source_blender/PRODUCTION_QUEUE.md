# Production queue

The user added `docs/asset-brief-2026-12-06.md` on 6 December 2026. Read in full. Its sixteen files are additional scope, not a replacement for unfinished original assets. It supersedes the earlier December 6 kit-find and equipment-bench briefs, as specified by the new document. No duplicate versions are planned.

## Existing work

- Cargo Trike: installed; Blender renders and Godot vehicle interaction checks recorded in `Cargo_Trike/`.
- Lander bench: installed; station dispatch checks recorded in `Lander_Bench/`.
- Fifteen outcrops, rubble and matching chunks: installed; actual GLB validation, Forward+ renders and harvesting regression recorded in `Outcrops/`.
- Suit and stores lockers: installed; exact GLB dimensions, door opening/closing and inventory regression passed. Sources, renders and notes in `Lockers/`.
- Original remaining scope: yard hangar, eight loose finds, beacon stake, six stalled robot stations and torn fragment. Preserve the original production contracts.

## Added December 6 scope

The indoor and outdoor equipment benches are installed. Indoor placement, collision, interaction, crafting and Forward+ checks passed. Outdoor model selection, scanner registration, collision, reticle ray and Forward+ checks passed. Each has six Blender renders in `Equipment_Bench/`. The outdoor survey console is installed with six Blender renders, reviewed rear revision and passing outpost scanner/Forward+ checks in `Survey_Console/`. The indoor survey console is installed with six renders and fifteen passing functional assertions plus a corrected Forward+ view in `Survey_Console/`; automatic LOD generation is disabled to preserve its curved bezel. The survey mast is installed with six reviewed Blender renders, a Godot Forward+ view, and tested outdoor placement, plan/stock accounting and range bonus in `Survey_Mast/`. Outdoor greenhouse planter, science workbench and rover charger are installed with six reviewed renders each and Godot outpost checks in `Greenhouse_Planter/`, `Science_Workbench/` and `Rover_Charger/`. Other entries remain pending. Reference assets must be inspected before modeling. Preserve their recognizable proportions. Indoor machines receive clean finishes; outdoor machines receive regolith material dust, dull weathering, grab point, geometric fiducial and ground cable. Keep named role materials, embedded PBR maps, floor origin and front facing −Z. See the full brief for individual requirements.

| Destination | Asset | Size W × H × D (m) |
|---|---|---|
| assets/models/outposts/ | kit_greenhouse_planter.glb | 2.2 × 1.6 × 1.25 |
| assets/models/outposts/ | kit_science_workbench.glb | 1.5 × 1.7 × 0.95 |
| assets/models/outposts/ | kit_rover_charger.glb | 1.2 × 1.05 × 1.6 |
| assets/models/outposts/ | kit_storm_shelter_locker.glb | 0.95 × 2.0 × 0.6 |
| assets/models/loop/ | equipment_bench.glb | 1.5 × 1.7 × 0.9 |
| assets/models/outposts/ | kit_equipment_bench.glb | 1.6 × 1.6 × 1.0 |
| assets/models/loop/ | survey_console.glb | 1.4 × 1.9 × 1.0 |
| assets/models/outposts/ | kit_survey_console.glb | 1.6 × 1.8 × 1.1 |
| assets/models/loop/ | survey_mast.glb | 1.2 × 6.0 × 1.2 |
| assets/models/outposts/ | kit_ice_drill.glb | 2.6 × 2.9 × 1.9 |
| assets/models/outposts/ | kit_water_reclaimer.glb | 1.7 × 1.9 × 1.4 |
| assets/models/outposts/ | kit_grow_tray.glb | 1.5 × 2.1 × 0.9 |
| assets/models/outposts/ | kit_oxygen_generator.glb | 1.5 × 1.9 × 0.9 |
| assets/models/outposts/ | kit_solar.glb | match base array footprint |
| assets/models/outposts/ | kit_suit_service_panel.glb | 1.0 × 1.9 × 0.7 |
| assets/models/outposts/ | kit_fabricator.glb | 1.8 × 1.6 × 1.0 |

The seven Mk II machines require distinct bolted-on upgrades with a thin teal band. The new brief's note about later applying separate upgrade modules to indoor machines is future context, not a request to change gameplay now.

## Added water and food scope � 7 December 2026

`docs/asset-brief-water-food.md` was read in full. Eleven additional assets are queued: outdoor rodwell, crew_food_locker, seed_store, culture_bank and kit_algae_tank; indoor algae_tank; and five loop pack items (water_pouch, ration_pack, packed_meal, seed_tubers, algae_culture). Preserve its exact paths, sizes, role material names, child node `Algae_liquid`, and the indoor catalogue switch after delivery. This brief adds scope; it does not replace unfinished earlier assets. The greenhouse planter is the latest completed kit.
