# Outpost One: Mars — M1 technical baseline

*Read-only assessment of committed `main`, 12 Dec 2026. No project code, assets, configuration, tests or branches were edited and nothing was committed. See §0 for the one side effect outside the project.*

**Evidence labels used throughout**

| Label | Meaning |
|---|---|
| **[CODE]** | Read in the source at the commit below. Not run. |
| **[TEST-PASS]** | An existing automated test ran and passed on a clean copy of the commit. |
| **[TEST-FAIL]** | An existing automated test ran and failed (or crashed or timed out). |
| **[UNVERIFIED]** | Not observed. Nobody hand-played it for this report. Code reading suggests it, but nothing ran it. |
| **[DOC]** | Stated in a design or as-built document, not checked against code. |

## Headline findings

1. **Commit `45bf976`, Godot 4.7.2.** The project imports, and its main menu runs headless. **[TEST-PASS]** Nothing was hand-played.
2. **Tests: 101 of 144 pass and 43 fail.** 9 of the failures are failed asserts that then hang. 26 failures are new since the 1 Dec triage. Most look obsolete, but 11 are unclassified and may be real regressions (§2.2 C).
3. **The opening runs:** lander, then pad repair, then Walker 1, then a home site, then a 6-cell hab, then an array and intake, then free. Only the pad, the site choice and drawing the hab are mandatory. The first step's guidance contradicts the suit printer's own gate (T1).
4. **Two survival models coexist.** The survival core runs air, heat and power. The old habitat sim still holds the base water tank, regolith income, the four chapter steps, the "landed stores" and the emergency lander. That overlap causes the most serious suspected problems: T3 (Greenhouse planter chain), T4 (about 1,800 L of free water at the first bunk), T5 (emergency resupply despite "Mission Control sends nothing") and T6.
5. **The endgame isn't built.** The Heart exists as a map marker and thermal clues only. Return fuel is cut by design. The crew are held in orbit with no code that releases them. The crew landing pad is never offered. Landed crew are records with no bodies. No ending is reachable.
6. **Save hygiene.** The one-time save migration repeats whenever `user://` is fresh, and writes duplicates into Documents (S1). This audit's launch did that once (§0). Tests aren't isolated from the real saves folder by default (S2).

---

## 0. How this was done

- **Commit assessed:** `45bf97623b24ceb5170725360f4a06226423ce8c` on `main` (7 Dec 2026 22:55 +11:00, "A plain Hab room you can build"). `origin/main` was at the same commit when the work started; it was pushed earlier in this session.
- **Working tree (shared folder, not assessed):** 28 tracked files modified, 272 untracked entries. The modified files are 16 model files (`assets/equipment/outpost_lockers_v1/…`, `assets/models/field/cargo_trike*`, `assets/models/loop/lander_bench*`), `data/tutorial.json`, `export_presets.cfg`, 10 scripts (`build_controller`, `build_wheel`, `chapter_one`, `habitat_alerts`, `interior_build_controller`, `rope_routes`, `slate_lens`, `slate_lens_page`, `surface_build_controller`, `tools/generate_voice.py`). Untracked items include `addons/dialogue_manager/`, new voice lines, new chunk and outcrop models and `docs/GAME_BIBLE_KICKOFF.md`. Another session shares this folder, so none of this was touched. **All results here are for the commit only.**
- **Engine:** Godot `4.7.2.stable.official.ed1daf0bf`, at `C:\Tools\Godot\godot.exe`. `project.godot` declares features `4.7`, `Forward Plus`. Its main scene is `res://scenes/main_menu.tscn`. The only enabled editor plugin is Terrain3D. No autoloads.
- **Isolation:**
  1. The commit was exported with `git archive HEAD` into a scratch folder, along with copies of the ignored `.import` files and `.godot/` import cache.
  2. Godot ran against that copy, with `APPDATA` and `LOCALAPPDATA` pointed at throwaway folders, so `user://` never reached the real profile.
  3. Named saves are a separate case. They go to `OS.get_system_dir(DOCUMENTS)/Outpost One/Saves` (`scripts/saves.gd:47-51`), which `APPDATA` doesn't redirect. For the test run, the **scratch copy only** got a one-line startup script (`_m1_isolation.gd`, autoload). It sets `MHSaves.directory_override` to a `user://` folder before any test code runs. Each test also started with a pre-seeded `saves_v2_migrated` flag.
  4. A before-and-after listing of the real `Documents\Outpost One` folder was compared after the run (§2.4).
- **Side effect (disclosed):** The first headless launch of the main menu ran before the save isolation was in place. Its user data folder was empty, so `MHSaves.migrate_once()` (`scripts/saves.gd:291-311`, called at `scripts/main_menu.gd:67`) found no "already migrated" flag. It re-imported the October library file `Documents\Outpost One\Habitats\Habitat One.habitat` as a **new** save, `Documents\Outpost One\Saves\Habitat One · CU87.save` (12 Dec 21:18:01). No existing save or backup changed. The file is left in place for the developer to keep or delete. This is also a real defect: see §9, S1.

---

## 1. Does the project launch?

| Check | Result |
|---|---|
| Headless import of the clean copy (`--headless --import`) | Exit 0, 100 s. One script error during plugin start-up, in `res://addons/terrain_3d/src/double_slider.gd:25` (assigning Nil to an int while building the editor's tool settings); this is editor-only. Four engine `get_multiple_md5` errors while reimporting Terrain3D textures. **[TEST-PASS, with editor noise]** |
| Headless run of the main scene for 600 frames (`--headless --quit-after 600`) | Exit 0. The only output was the engine's shutdown leak report (13 ObjectDB instances, 5 resources still in use). **[TEST-PASS]** |
| Rendered launch, a new game started from the menu, the descent, play | Not done. Headless runs draw nothing, and a windowed run wasn't attempted, so nothing visual or input-driven was observed. **[UNVERIFIED]** |
| New game into the world | Partly covered by tests that build the world in code (§2). Those tests set up the world by script and don't go through the menu. |

---

## 2. Automated tests

### 2.1 The run

- **What ran:** every `tests/*.gd` at the commit, 145 files, run one by one with `godot --headless --path <copy> --script res://tests/<file>`.
- **Set-up:** five at a time. Each test got its own throwaway `APPDATA` and the save isolation in §0. The cap was 600 s for the first 8 tests and 240 s for the rest (no passing test took longer than 135 s).
- **How results were read:** exit code 0 with no `FAIL` line counts as a pass. Many tests use `assert()`. In headless mode a failed assert prints the failure and the process never quits, so those tests show up as **timeouts**. All 9 timeouts printed a failed assertion or script error first. They are failures, not slow tests.
- **Not a test:** `tests/resources_pass_world.gd` is a helper scene for `resources_pass_test` (it "doesn't inherit from SceneTree"), so it's left out.
- **Real saves:** after the run, the listing of `Documents\Outpost One` matched the listing taken before it. **The tests changed no real saves.**

| Result | Count |
|---|---|
| **Passed [TEST-PASS]** | **101** |
| **Failed: exit 1 or a FAIL line [TEST-FAIL]** | **34** |
| **Failed: assert, then hung until the timeout [TEST-FAIL]** | **9** |
| Total | 144 |

**Engine noise in passing tests.** Many passing tests also log engine errors: `!is_inside_tree()` transform reads, `add_child()` while the parent is busy, and leaks at exit. One example is 3,490 such lines in `angled_room_connections_test`. These don't fail the tests, but they hide real errors in the logs.

**Opening and loop tests that pass:**

- `outposts_opening_test` (135 s, the real version 5 opening, built in code)
- `new_game_test`, `arrival_test`, `descent_radio_test`
- `repair_kit_test`, `loop_items_test`, `loop_three_test`
- `water_loop_test`, `food_loop_test`, `start_and_chapter_one_test`
- `plans_reachable_test`, `saves_test`, `save_day_cycle_test`
- `equipment_bench_test`, `weak_start_test`, `pit_escape_test`, `tube_test`
- `base_power_test`, `bases_test`

Caveats on what those passes prove:

- **`outposts_opening_test`** forces `far_walked = true` before the first print (see T1).
- **`start_and_chapter_one_test:126`** asserts that "the landed stores arrive with the crew". So the mechanism behind T4 runs and passes, at least in that test's set-up.
- **`plans_reachable_test`** treats the `oxygen` and `food` events as firing by definition (`tests/plans_reachable_test.gd:8`). It doesn't show that they can fire in a walker base (T3).

**Full pass list:**

> airlock_interlock, angled_room_connections, arrival, audio, base_finds, base_power, base_site_world, bases, build_keys_rover, camera_mast, cargo_supply, caves, challenge_options, construction_repair, crew_bunk, crew_rover, descent_radio, equipment_bench, far_places, food_loop, footprints, game_modes, gar_y_follow, gar_y_link, gar_y_nav, gar_y, gary_snap, geology_library, hab_supply, hand_corer, hatch_breach, hatch_seal, heating_coverage, house_style, how_it_works, hull_windows, ice_hunt, interior_asset_loading, interior_free_placement, jump_and_frames, known_things, lab_minigames, ladder_carry, land_delta, living_on_mars, loop_items, loop_three, med_hyg_galley_assets, named_beacons, new_game, opening_devices, opens_places, orbiter_sky, outcrops, outline_wall_layout, outposts_opening, pack, pit_escape, pit_site, plans_reachable, power_engineering_assets, qa_panel, radiation_shelter, radio, region_anchors, region_map, repair_kit, replies, resources_pass, room_changes, room_joining, room_lights, rope_sim, rover_route, save_day_cycle, saves, score, sculpt_region, showcase_asset, showcase, signal_lens, site_cells_lander, site_maps, sleep, stacking, start_and_chapter_one, surface_cost, thermal_lens, tube, tutorial, undo_steps, vehicle_bay_corridor_door, vehicle_bay_doors, vehicle_bay_interlock, vehicle_board, vehicle_recovery, voices, water_loop, weak_start, weather_wear, zone_outline_self (all `_test`)

### 2.2 Failures, grouped

The grouping is a judgement from each failure message against dated decisions in the docs and commit log. **No test was debugged.**

**A. Likely obsolete: the test expects a design that was later retired.**

| Test | First failure | Retired by |
|---|---|---|
| `partition_walls_test` | "a wall first aid kit hangs on a partition: Retired 6 Dec: one first aid kit" | The message itself |
| `vehicle_bay_furnishing_test` | "eva_tool_station places in the vehicle bay: Retired 6 Dec" | The message itself |
| `habitat_alerts_test` (8) | Voice lines for bunk and wear alerts | Voices pulled back, 7 Nov |
| `room_workflows_test` (9) | Smelter and Lab chain costs | Smelter retired; "no processing waits", 6 Dec |
| `habitat_sim_test` | "the fabricator makes spares kits from feedstock" | Prints cost iron and salvage, 23 Nov |
| `dock_wreck_test` (3) | The spares-kit fix prompt | Repair kit and tow, 24 Nov and 1 Dec |
| `gar_y_orders_test` | Expects survey, find-ice and core orders | Water loop W3, 6 Dec: GAR-Y no longer surveys for ice |
| `weather_test` | "a card for every save slot" | Numbered slots replaced by named saves, 27 Oct |
| `equipment_inventory_test` (5) | Cargo cost and room for the site terminal and guitar | Cargo costs dropped under the chapter rules |
| `room_model_test` (3) | The galley waits for its machine; printed basics | The galley is known from the start (F2, 7 Dec). The 7 Dec commit calls these "already there" |
| `notes_test` | "the slate has four pages, Today first" | The slate now has 6 pages |
| `suit_test` | "no free slot: the lamp waits" | Helmet lamp built in, 5 Dec. The 7 Dec commit calls it "already there" |
| `samples_lab_test` (3) | A seventh sample doesn't fit; unloading the case | Shaped pack inventory, 5 Dec |
| `vehicle_bench_test` | Trike add-ons list now has `solar_wing` | Later add-on |
| `robot_stops_test` | Strip yield `(2, 45.0)`, not 15 kg salvage | Salvage pass, 7 Dec (`164c24e`) |
| `crew_lander_test`, `base_site_test`, `cabin_night_test` (2), `survival_core_test`, `habitat_monitor_test` | As listed | Already filed as failing in `docs/test-triage-2026-12-01.md` |

**B. Asset and catalogue list tests: the expected lists are out of date.**

- `eva_storage_assets_test`
- `general_ops_assets_test`
- `hydro_life_support_assets_test`
- `science_assets_test`
- `living_quarters_assets_test`
- `final_assets_test` (6, including heater settings: power and room temperature not rising with the setting)
- `batch3_furniture_test` (6, including "the room door is automatic")
- `batch_b_test` (assert: "A plush toy can sit on the bunk")
- `batch_g_test` (assert: "A station outside Mission Operations doesn't count")
- `recreation_reassign_test`
- `interior_asset_gallery` (calls `save_png` on a null image: it needs a renderer, so it can't pass headless)
- `locker_test` ("the sample and the rock in the base's stores")

**C. Unclassified: these may be real regressions and need a look before M1 work touches these systems.**

| Test | First failure |
|---|---|
| `corridor_drawing_test` (2) | "the hatches keep the two rooms' air apart ({0:1, 1:1, 2:1})" and 11,280 errors |
| `zone_builder_test` | Assert: "A clear room footprint should be valid" (`tests/zone_builder_test.gd:15`) |
| `wall_upgrades_test` | Assert: habitat-wide shielding 23.0, not 17 (`:44`) |
| `outline_airlock_attachment_test` | Self-test "corner mount rejected: FAIL" |
| `build_bar_context_test` (7) | Greyed cards, room tab dimming and the "This room" list |
| `trench_test` | "a room up top is refused while the base is in the trench" |
| `region_terrain_test` | Assert: "Its route never meets a cliff (worst grade 1.10)" (`:56`) |
| `vehicles_test` | Assert: rover "Slow: about 3 m/s" measured 6.0 (`:144`) |
| `phase3_test` | "the noise falls away as it averages (0.00 → 0.00)" |
| `needs_test` | "not peckish 11 h after eating" |
| `mc_threads_test` | Assert: "Settings has the Mission Control row" (`:108`) |

**Compared with the 1 Dec triage** (`docs/test-triage-2026-12-01.md`): `start_and_chapter_one_test`, `tutorial_test` and `gar_y_nav_test` now pass. The other 17 tests that triage listed still fail: base_site, batch3_furniture, cabin_night, crew_lander, dock_wreck, eva_storage_assets, gar_y_orders, habitat_alerts, habitat_monitor, habitat_sim, mc_threads, region_terrain, room_workflows, survival_core, vehicles, weather and zone_builder (all `_test`). The other **26 failures are new** since 1 Dec.

---

## 3. The opening as it plays today

### 3.1 How a new game is started  **[CODE]**

1. The main menu asks for a mode: Survival, Freedom, Creative or Custom (`scripts/mh_game.gd:95-107`). "Land at …" calls `MHChapterOne.reset()` (`scripts/main_menu.gd:1196`), which turns on the chapter rules (`older_rules = false`).
2. A descent follows. The menu has a "Skip the descent" tick box (`scripts/main_menu.gd:1236-1255`).
3. Loading the world sets `new_game_opening = OUTPOSTS_OPENING (5)` whenever `MHChapterOne.new_rules()` is true (`scripts/main_menu.gd:1410`). The world builds the lifepod, the item field and `scripts/outposts_opening.gd` (`scripts/mars_world.gd:342-356`).
4. **Tests don't run this opening by default.** `new_game_opening` defaults to `NO_OPENING (4)`, "land, then free" (`scripts/mars_world.gd:136-149`). Only tests that set version 5 themselves exercise the real opening.

### 3.2 The beats, and which are mandatory  **[CODE]**

Castle's "Ask" order (`scripts/outposts_opening.gd:1537-1563`) is the opening's de facto state machine:

| # | Beat | Mandatory? | Code |
|---|---|---|---|
| 1 | Wake in the lander. Castle's line and the `suit_printer` thought point you at the suit printer: "beacon stakes from copper and basalt by the hatch". | **Not mandatory.** `oo_ask_print` gives way to `oo_ask_cable` once the cable joint is reseated (`outposts_opening.gd:1540`). **But see trap T1:** the stakes recipe is hidden until you've walked 300 m from the lander. | `outposts_opening.gd:252-259, 311`; `data/notes.json:345-350`; `scripts/lifepod.gd:497-509, 570` |
| 2 | GAR-Y drives in, about 22 s after your first step, from about 180 m away. | Automatic | `outposts_opening.gd:52-55, 378-452` |
| 3 | The landing pad: reseat its loose cable joint (marked from the start), then light the beacon. No jump and no screen wake. | **Mandatory.** Walker 1 is only called from `_pad_running()`. | `data/machines/pad_power.json`; `outposts_opening.gd:461-474` |
| 4 | The lit beacon downloads the pad's library and calls Walker 1, 3 s later, to kneel by the pad. | Automatic | `outposts_opening.gd:263-276, 291-296, 547-554` |
| 5 | Choose a home site (A–D) on the pad's screen. The screen opens on the "robots' pick", site C. You can redirect until the hab's built. | **Mandatory** | `outposts_opening.gd:576-629, 856-927` |
| 6 | Walker 1 kneels at the site's edge. Press E or B and draw the hab: up to `KIT_CELLS = 6` cells plus one airlock. The build stage offers only `general` and `airlock`. | **Mandatory** | `outposts_opening.gd:929-935`; `scripts/build_rules.gd:98, 166, 223-232` |
| 7 | Hab down. The Site terminal and the Print Shop stand inside, pre-installed. The kit adds 400 kg regolith, Walker 1's 20 L jerrycan and 10 rations (on top of the lander's 4). The grow cabinet is placed. No crate is left to open. | Automatic | `outposts_opening.gd:940-956, 987-1023`; `scripts/base_water.gd:14, 101-105` |
| 8 | The guided build: a Solar Array **and** a Regolith Intake placed on the site plan. Then `oo_ask_free`. | Soft-mandatory. Castle's nudges stop only then. Nothing else is gated on it. | `outposts_opening.gd:1554-1570` |
| 9 | Free play. On the sol-2 morning there's a call, and GAR-Y waits outside. No gate. | Story beat | `outposts_opening.gd:1525-1535` |

**Materials needed to finish the guided build** **[CODE]**:

- **Solar array:** 120 kg regolith, 10 kg iron and 25 kg salvage (`data/plans.json:30`).
- **Regolith intake:** 250 kg regolith, 20 kg iron and 15 kg salvage (`data/plans.json:29`).
- **What a new game has:** 400 kg regolith from the kit (`outposts_opening.gd:1007, 1015`), and 60 kg iron and 60 kg salvage to start (`scripts/materials.gd:18-19, 58`).
- **Result:** both can be printed without gathering anything. Each "brought" site item must be printed once before it can be placed: `chapter_one.gd item_reason`, "Print the first one at the Print Shop".
- **The hab-down notice disagrees:** it says "once you've stripped some salvage" (`outposts_opening.gd:947`).
- **Dead code in the kit path:** the old "Print Shop crate", which gave a free solar array, is never taken in the kit path. `_unpack_kit` marks every crate opened without running its effects (`outposts_opening.gd:1009-1023` against `1107-1111`).

---

## 4. Sustainable oxygen, water, food and power

### 4.1 Two models coexist  **[CODE]**

- **The survival core** (`scripts/survival_core.gd`, run per base by `scripts/module_life.gd` from `mars_world.gd:1776-1784`) is what keeps you alive. Air and heat are "power + hull" only: one life-support switch runs scrubbing, oxygen and heat (`survival_core.gd:8-14`). Each base has one battery (`scripts/base_power.gd:1-10`). The lander's cabin has its own radioisotope power and runs on its own (`survival_core.gd:34-37`).
- **The old habitat sim** (`scripts/habitat_sim.gd`) still holds the base water tank (`water_l`). It also runs the regolith intake's output (`habitat_sim.gd:689`), the four chapter "self-sufficiency" steps (`chapter_one.gd:868-910`), the old stores and the emergency lander (`chapter_one.gd:971-998`).
- **Per commit `794e31b`, the old sim's battery and reserve sit empty in a walker-built base.** Several unlock chains still read the old sim's flows (`last.o2_in`, `crew`).

### 4.2 Requirements and unlock conditions

| Need | What sustains it | Plan unlock | Materials | Where materials are | Evidence |
|---|---|---|---|---|---|
| **Oxygen (to breathe)** | The core's life support, while powered and the hull is sound. No oxygen machine needed. | None. Built into the core. | Power (below) and hull repairs | n/a | **[CODE]** `survival_core.gd:8-14`; `module_life.gd:1-13` |
| **Oxygen generator** (old sim, unlock chain only) | Counts toward the old "Oxygen self-sufficient" step | `after: oxygen`, learned once the water step is met (`chapter_one.gd:892-894`) | 150 regolith, 20 iron, 20 salvage, clay ×2, copper ×2 | Clay is "far ground", 600 m – 2.7 km (`docs/resource-density-2026-12-06.md:11`) | **[CODE]** `plans.json:23` |
| **Power** | Solar arrays at 2 kW peak each, by sun angle. A surface reactor gives 10 kW steady. The core also has a roof solar strip and an 8 kWh battery. | Solar: brought (known day one). Reactor: fragments at robot stops s08, s09 and s11 (see 4.3). | Solar: 120 regolith, 10 iron, 25 salvage | Starting stock covers one | **[CODE]** `base_power.gd:16-19`; `plans.json:30, 33`; `data/resources.json:881-898` |
| **Water (drinking)** | The base tank (`habitat_sim.water_l`), filled by melting carried ice in the dispenser, by the Rodwell's hose or tank, or by a HabRover. A Water Processor recycles "most" of the grey water (`base_water.gd:1-8`). | Dispenser: brought. Water Processor: brought. Rodwell: scanned at the **Ice Mine** (`scan:kit_rodwell`). | Processor: 150 regolith, 15 iron, 10 salvage, **silica ×2**. Rodwell: 200 regolith, 40 iron, 10 salvage, **magnetite ×1**. | Silica: one pale patch about 1 km out, plus 4 outcrops. Magnetite: far ground. Finding ice needs the corer's **neutron counter**, from robot stop s05 (`docs/water-loop.md` W3). The kit path no longer gives the counter from a crate. | **[CODE]** `plans.json:20-22`; `base_water.gd`; **[DOC]** water-loop.md |
| **"Water in hand" step** | A placed Water Processor and at least 30 L in the base tank | n/a | n/a | n/a | **[CODE]** `chapter_one.gd:878-880` |
| **Food (to eat)** | 4 lander rations plus 10 kit rations (in Survival). The hab's grow cabinet (greens every 20 h). Grow trays: greens, plus potatoes once you have seed tubers. The galley's hot and packed meals. The algae tank. Crew food lockers at the Greenhouse (10), Vehicle Yard (8) and Fuel Plant (8). | Grow tray and galley: known from the start when needs are on (`chapter_one.gd:33, 487`). Planter: scan at the Greenhouse. Algae tank: scan at the Greenhouse. | Grow tray: 60 regolith, 5 iron, **gypsum ×1**. Algae tank: 10 iron, 8 salvage, silica ×1. | Gypsum: far ground. Tubers and culture: the Greenhouse outpost. | **[CODE]** `plans.json:24-25, 48-49`; `outposts_opening.gd:26, 1008`; **[DOC]** food-loop-rundown.md F1–F3 |
| **Regolith (building)** | Only the running Regolith Intake makes regolith over time. Also recycling (`habitat_waste.gd:76`) and unused kit shell (`build_rules.gd:314`). | Brought | See §3 | n/a | **[CODE]** `habitat_sim.gd:689` (needs the **old sim's** tier power) |

### 4.3 Unlock gaps found in code  **[CODE]**

- **Surface reactor:** its plan is `found` (`plans.json:33`), pieced together from fragments held at robot stops s08, s09 and s11 (`data/outposts.json:63-66`; `data/fragments.json:8`). Until then, steady night power at a base is only the core's battery. Its cost (600 regolith, 120 iron, 80 salvage) is well beyond day-one stock. Whether a base gets through a night on solar and battery alone is **[UNVERIFIED]**.
- **Greenhouse planter:** needs washed soil from a **regolith washer** (`scripts/greenhouse.gd:51-62`; `habitat_food.gd:92-102, 356`).
  - The washer's plan is `after: food` (`plans.json:60`), and `learn_after("food")` is called in exactly one place: the soil test at `chapter_one.gd:899-901`.
  - The chain to reach it is:
    1. Water step.
    2. Oxygen generator plan.
    3. Old-sim `o2_in` covers `crew × 0.84` (needs a bunk for `crew > 0`).
    4. `soil_due()`.
    5. Bag regolith with the corer.
    6. Wash with 20 L at the Workshop bench.
    7. Wait 24 h.
  - Whether step 3 can happen in a walker base, given the old sim's empty battery, is **[UNVERIFIED]**. It may block the planter, and so the Greenhouse room's key machine (trap T3).

---

## 5. Building and furnishing before the first major expedition

"First major expedition" is taken to mean the first trip beyond the home site and the landing pad: robot stop s01 or any outpost. **[CODE]** unless marked.

**Site plan (room shapes and site parts)**

- **Before the hab is down:** only the core (`general`, up to 6 cells) and its airlock (`build_rules.gd:98`).
- **After it's down:**

| Room type | Day one? | Why | Code |
|---|---|---|---|
| Core | One per walker | Walker 1's kit | `build_rules.gd:99-101` |
| Hab (plain room, new 7 Dec) | Yes | No key machine | commit `45bf976` |
| Airlock, corridors | Yes | Not gated | `build_rules.gd:97-108` |
| Quarters (`living`) | Yes | `free_key`: its bunk comes with it | `room_types.gd:20, 65` |
| Storage | Yes | `free_key`: its rack comes with it | `room_types.gd:23` |
| Workshop (`engineering`) | Yes | The Print Shop is brought | `room_types.gd:18`; `plans.json` `fabricator` brought |
| Galley | Yes, in Survival or Custom with needs | The kitchenette is in `FOOD_LOOP_KNOWN` | `chapter_one.gd:33, 487` |
| Lab, Greenhouse, Garage, medical (storm shelter), Survey | No | Key machines are scanned at outposts | `room_types.gd:19-26, 71-77`; `plans.json:47, 25, 50, 51, 52` |
| Crew landing pad | **Never, in the story game** | "Until that's built, it isn't offered." | `build_rules.gd:102-105` |
| Solar array, regolith intake | Yes, after the first print | Brought | `plans.json:29-30` |

- **Regolith cost:** room cells take about 25 kg each (`build_controller.gd:6214-6221`). Site parts from stock aren't charged (`build_controller.gd:6393-6407`).

**Print Shop (furniture and machines), known on day one** (`"source": "brought"` in `data/plans.json`, plus the two food-loop plans):

- crew bunk, locker, task light, crew chair
- EVA station, base radio, salvage tub
- hull patch kit, tool bench, docking port
- site plan terminal, Print Shop (`fabricator`), airlock, solar array, regolith intake
- water processor, water dispenser
- EVA tool station, spare parts rack
- suit locker, stores locker
- camera mast
- grow tray and galley kitchenette (needs on)
- spares kit and line kit (`chapter_one.gd:46`; always brought)

The free groups `odds_and_ends`, `exterior` and `lander` need no plan (`plans.json` `free_groups`). The guitar is `found`, despite `docs/unlock-map.md` §3 "Keep".

**Lander suit printer, by the material rule** (`scripts/lifepod.gd:37-67, 511-515, 556-575`):

- **Shown day one:** nothing, until a material has been held.
- **With near materials:**
  - beacon stakes: basalt + copper, and **only after a 300 m walk**
  - air bottle: iron-rich rock + copper
  - lope boots: 2 basalt + iron-rich rock
  - heater: salt + 2 copper
- **Cut:** ice pick, water bladder and spare suit battery.
- **Moved to the Workshop's equipment bench:** lamp, big bottle, scrubber and cape (that bench is scanned at an outpost, `plans.json:54`).

---

## 6. The Heart, return fuel, crew landing readiness and crew after landing

| Item | Status | Evidence |
|---|---|---|
| **The Heart: place** | **Exists as data.** A map marker "The heart" at region (2895, 225) (`data/region_layout.json:845-849`). A deep cave carries a `heart_point` (`scripts/caves.gd:97-98`). | **[CODE]** |
| **The Heart: clues** | **Partly built.** The Thermal lens shows six warm cracks laid out round the heart point (`scripts/thermal.gd:12, 39, 85-120`; `scripts/slate_lens.gd:944, 988`). A walker log mentions "bearing to heart" (`data/outposts.json:59`). Sulfur lies in the deep by the heart (`data/outposts.json:77`). A warm vein lies in the tube (`region_layout.json:1243`). | **[CODE]** Clue order, a magnetic map layer, a "discover the Heart" event and the reveal weren't found. **[UNVERIFIED]** |
| **The Heart: discovery or reveal, and the Heart's map** | **Not implemented.** No code was found for a discovery state, a magnetic map that re-sites the beacon, or crew navigation loading it (`docs/master-design.md` §7). | **[CODE]**, searched for `heart` across `scripts/` and `data/` |
| **Return fuel** | **Not implemented, and cut by design.** "'Go home' is cut" (`docs/master-design.md` §7). The old sim can store Sabatier methane (`habitat_sim.gd:622-640`), and `habitat_chains.gd:20` still describes the methane tank as "fuel for the trip home": stale text. No ascent vehicle, no fuel target, no consumer. | **[CODE]** |
| **Crew landing readiness** | **Partly built, not reachable.** `MHCrewPlan.checklist()` scores bunks, chains and stores against the planned head count (`scripts/crew_plan.gd:100-112`). But a new game sets `held = true` (`crew_plan.gd:35-41`), `tick()` returns at once while held (`crew_plan.gd:114-116`), and **nothing sets `held = false`** (searched across `scripts/`). The crew's landing pad is never offered in the story game (`build_rules.gd:102-105`). The beacon re-site isn't built. | **[CODE]** |
| **Crew after landing** | **Records only.** Landed crew are roster entries that count in the old sim and join the crew list. "The crew are unseen for now (visible NPCs are benched)" (`crew_plan.gd:14-17`). In a new game no one lands (above). | **[CODE]** |
| **Ending** | **None reachable.** No finale or end-state code was found. | **[CODE]** |

---

## 7. Progression traps and circular dependencies

| ID | Severity | Finding | Evidence |
|---|---|---|---|
| **T1** | Medium (contradictory guidance, not a hard block) | **First print versus the beacon-stakes gate.** The opening's first step (Castle's `oo_wake_print`, the `suit_printer` thought, Ask `oo_ask_print`) tells you to print beacon stakes from the copper and basalt 12–35 m from the hatch. The suit printer hides the stakes recipe until `far_walked` (300 m from the lander). The opening test hides this by setting `world.lifepod.far_walked = true` before printing. A new player is told to make something the printer won't show. It self-resolves only when Ask moves on, after the cable is reseated. | **[CODE]** `lifepod.gd:497-509, 570`; `outposts_opening.gd:311, 1540`; `data/notes.json:347`; `tests/outposts_opening_test.gd:106` |
| **T2** | Medium (soft lock, recoverable) | **Regolith spent before the intake.** The intake is the only steady regolith source, and it costs 250 of the kit's 400 kg. Rooms (about 25 kg a cell) and prints draw on the same store. Spend more than 30 kg before printing the array and intake and both can't be afforded. Removing rooms refunds their regolith (`chapter_one.gd:416-423`), so it's recoverable if the player realises. Prints aren't refunded unless the item is removed. Recycling trickles in. | **[CODE]** `plans.json:29-30`; `outposts_opening.gd:1007`; `build_controller.gd:6214-6221`; play **[UNVERIFIED]** |
| **T3** | High if confirmed | **Greenhouse planter depends on a legacy chain.** See §4.3. The washed-soil washer is learned only through the old oxygen and soil steps, which read old-sim flows. A walker base's old sim is known to have an empty battery (commit `794e31b`). Reaching it in play is unverified. | **[CODE]** `chapter_one.gd:892-904`; `plans.json:60`; `greenhouse.gd:51-62` |
| **T4** | High (economy bypass) | **A first bunk drops 90 sols of landed stores into the base.** In the chapter rules, the first time `crew_count > 0` (any crew bunk, including the one a Quarters room brings), `_take_landed_stores` adds `store_crew (2) × 90 sols` of stores: about **1,800 L of water**, 151 kg of O₂ and 324 kg of food into the old sim. It also raises the tank cap to match. `reset()` leaves `stores_landed` false, and nothing in the outposts opening sets it. The base tank is the same `water_l` the water loop drinks from, so this would void the water need. | **[CODE]** `habitat_sim.gd:423-450`; `chapter_one.gd:135, 161, 788-799`; `room_types.gd:20`; `tests/start_and_chapter_one_test.gd:126` (expects it); play **[UNVERIFIED]** |
| **T5** | Medium (design contradiction) | **Emergency resupply still runs.** When old-sim food, water or O₂ hit zero with `crew > 0`, a "Contingency reserve" (10 sols) opens and Mission Control sends an emergency lander (30 sols, in 72 h). This contradicts "Mission Control sends nothing" (6 Dec) and the loop's "every limit beatable by you" framing. | **[CODE]** `chapter_one.gd:971-998` |
| **T6** | Low or medium | **Regolith income depends on old-sim power.** The intake adds regolith only while the old sim's `powered.tiers[TIER_OTHER]` is true (`habitat_sim.gd:689`), while the base battery is in the survival core (`base_power.gd`). Whether the intake runs through a walker base's night is **[UNVERIFIED]**. | **[CODE]** |
| **T7** | Low | **Outposts the loop needs aren't proven reachable.** Sustainable water needs silica (about 1 km out), the neutron counter (s05) and the Rodwell scan (Ice Mine). Food growth needs gypsum (far ground). This is intended pull-outward design. Nothing has confirmed that the route is reachable with day-one air and range. | **[DOC]** `docs/subnautica-loop-gap.md` "Air range tuning"; **[UNVERIFIED]** |
| — | — | **No circular dependency was found** in which A needs B and B needs A. The nearest is T2, where the intake is needed to make the regolith that pays for it. The kit's stock breaks that loop unless the player spends it first. | **[CODE]** |

---

## 8. Mismatches between code, documents and tests

- **`MHRoomTypes` header versus behaviour.** The header says "Every room type can be planned from day one". `found()` and `build_rules.offered()` hide types until their key machine is known (`room_types.gd:6-11` against `71-77`; `build_rules.gd:107`).
- **`plans.json` galley entry versus the food loop.** The entry says `after: water`, but the food loop treats it as known from the start (`plans.json:49`; `chapter_one.gd:487`).
- **The opening script's header** (`outposts_opening.gd:1-13`) still describes the jump, four crates and choosing between four site cards. The code has a marked joint, no jump, a kit drop with no crates, and site C chosen first.
- **`chapter_one.gd:8-24` and the `ice_found` messages** still describe the old crates, an Earth budget and "Mission Control" steps.

---

## 9. Save and load

| ID | Finding | Evidence |
|---|---|---|
| **S1** | **The one-time migration repeats whenever its flag is missing, and it writes outside `user://`.** The "already migrated" flag lives at `user://saves_v2_migrated`, but the migration writes new named saves into `Documents\Outpost One\Saves`. Anything that resets the user folder repeats it and adds a duplicate save each time: a new machine, a fresh `user://`, an exported build with a different user folder, or this audit's launch. Proof: `Habitat One · RUAN.save` (1 Dec) and `Habitat One · CU87.save` (made today) are both re-imports of the same October file, at the same size (164,220 bytes). | **[CODE]** `saves.gd:291-311`; `main_menu.gd:67`; **observed today** |
| **S2** | **Tests can reach the real saves folder.** `MHSaves.directory()` falls back to Documents unless a test sets `directory_override` or `MHGame.save_directory`. Most tests set neither. Autosave (`mars_world.gd:529-533`) and "safe place" saves (`rescue_reach.gd:72-80`) both call `save_current`, which creates a new file when no colony file is current. Any test that runs the world long enough with those settings would write to the real folder. | **[CODE]** |
| **S3** | **The save format is version 3** (`saves.gd:33`). It carries many per-system "old save" fallbacks: `older_rules`, `first_printed` defaulting from a non-empty save, Rodwell plan clean-up on load (`outposts_opening.gd:91-95`), pad relevel (`230-245`) and opening versions 1–5. That's a large compatibility surface without a single migration table. | **[CODE]** |
| **S4** | **Saves tests pass.** `saves_test` covers named saves, copies, import, migration and Showcase, and `save_day_cycle_test` also passes. Neither saves a live **version 5 opening** mid-way and reloads it: walker heading, crates and first print. `weather_test` still expects numbered save slots. | **[TEST-PASS]**, **[TEST-FAIL]** |
| **S5** | **Quicksave and quickload** are F5 and F9. F8 was moved off because it is the Godot editor's stop key (commit `8222bb2`). | **[CODE]** commit log |

---

## 10. What was not checked

- No hand-play. No rendered or windowed launch. Nothing about feel, pacing, balance, legibility or performance.
- No check of the uncommitted working-tree changes.
- The real opening (version 5) from the main menu through the descent was not run end to end. Tests build the world in code.
- No balance check of night power, air range or how far materials are, beyond the constants quoted.
- No comparison against Game Bible V1.1, which wasn't in the repository (only `docs/GAME_BIBLE_KICKOFF.md`, untracked, 11 Dec).
