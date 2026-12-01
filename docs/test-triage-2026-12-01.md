# Test triage, 1 Dec 2026 (clean-up phase 0)

The test suite was run before and after the old opening was removed. These tests were already failing **before** that change, so they are not regressions. Fixing them now would mean patching systems that the silent-outposts plan (`docs/silent-outposts.md` §12) is about to rework. Each one is filed under the phase that will touch its system. When a phase starts, its tests are fixed, rewritten or deleted first.

## Done in the clean-up

- **Deleted: tests of the old imported environment (October), which no longer exists.**
  - `m0_smoke_test`
  - `player_jump_test`
  - `habitat_build_test` (and its .tscn)
- **`opening_devices_test`:** passes again. The removed checks were for Castle's old d1_slate talk-through.
- **`notes_test`:** passes again. It looked for an old thought's wording.
- **Updated, and passing, after the old opening's removal:**
  - arrival
  - bases
  - needs
  - notes
  - radio
  - replies
  - suit
  - tutorial
  - vehicle_board
  - pit_prototype

## Still failing, filed by phase

### Phase 1–2 (repair kit, Depot and the new opening)

| Test | What fails | Why it's here |
|---|---|---|
| `crew_lander_test` | Freedom doesn't land exactly on target | The descent and landing are redone for the outposts opening. |
| `start_and_chapter_one_test` (3) | Print Shop costs (3 kg iron per copy, the hull kit as the Earth budget, the "short of feedstock" text) | The start and the Print Shop's materials change with the outposts (salvage, place-only materials). |
| `tutorial_test` | Passes, but logs "previously freed instance" errors | The old chapter-one checklist. It's replaced by the new opening; delete it then. |
| `dock_wreck_test` (3) | The spares-kit fix prompt | Vehicles and wrecks become the Vehicle Yard's (phase 10); the repair prompts move to the phase 1 repair kit. |
| `gar_y_nav_test` | Passes, but logs "previously freed instance" errors | GAR-Y's role is rebuilt as the survivor in phase 2. |

### Phase 3 (hand analyser, materials)

| Test | What fails |
|---|---|
| `room_workflows_test` (5) | The smelter and Lab chain costs and order (40 kg iron, rock → regolith) |

### Survival audit (before phase 5: outposts powering the network)

| Test | What fails |
|---|---|
| `habitat_sim_test` | The fabricator making spares kits from feedstock |
| `habitat_alerts_test` (8) | Voice lines and the Mission Control alert log for bunks and wear (voices were pulled back on 7 Nov) |
| `habitat_monitor_test` | The console's E opening the monitor |
| `cabin_night_test` (2) | Collapsing at zero health, and coming round weak |
| `survival_core_test` | The sun powering and warming the cabin by noon |
| `weather_test` | A card for every save slot |

The old habitat simulation predates "power + hull only" (21 Nov). Each test must be either moved to the power-and-hull model or retired.

### Phase 9 (outposts as bases: building and interiors)

| Test | What fails |
|---|---|
| `base_site_test` | The plains zone reads as a cave site |
| `zone_builder_test`, `trench_test` (2), `corridor_drawing_test` (2), `outline_airlock_attachment_test` (2), `wall_upgrades_test` | Builder rules: footprints, the trench, hatches keeping air apart, angled connectors, wall insulation numbers |
| `batch3_furniture_test` (6), `batch_b_test`, `batch_g_test`, `build_bar_context_test` (7), `recreation_reassign_test`, `room_model_test` (2), `equipment_inventory_test` (4) | Which room each item fits in, cargo costs, door automation |
| `eva_storage_assets_test` (2), `general_ops_assets_test` (3), `hydro_life_support_assets_test` (5), `science_assets_test` (3), `living_quarters_assets_test` (2), `final_assets_test` (6) | Asset-pack membership lists and model swaps have drifted from the packs |

### Missions-mode removal (whenever it's scheduled; memory: "Missions to be removed later")

| Test | What fails |
|---|---|
| `mc_threads_test` | Settings' Mission Control row (Mission Control's people were pulled back to letters on 7 Nov) |
| `gar_y_orders_test` | The outside order list, and the Mission 2/6 counters |

### Terrain (when the region is reshaped for the outposts)

| Test | What fails |
|---|---|
| `region_terrain_test` | The west mesa ramp route meets a 1.10 grade |
| `vehicles_test` | The buggy's Quick speed (3.4 vs 3.7 m/s): range-ladder pacing |
