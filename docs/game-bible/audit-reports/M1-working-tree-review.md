# Outpost One: Mars — uncommitted work review

*Read-only, 12 Dec 2026, against committed `main` `45bf976`. Nothing was modified, deleted, staged, stashed, committed or pushed. No tests were run on the working copy: test effects below are inferred from the code, not run.*

## 1. What's in progress

The uncommitted work is mostly **finished but uncommitted work from 5–7 Dec**. The newest file was saved 7 Dec 22:54, a minute before the HEAD commit. Nothing points to a half-written feature. There are four strands.

| Strand | Files | State |
|---|---|---|
| **A. Builder rework**, from the 6 Dec playtest decision "site plan = hab shape only" | `scripts/build_controller.gd` (+158), `scripts/surface_build_controller.gd` (+156), `scripts/build_wheel.gd`, `scripts/interior_build_controller.gd`, `data/tutorial.json` (one line), untracked `tests/machine_placement_test.gd` | A complete feature. See below. |
| **B. Small 6 Dec playtest fixes** | `scripts/slate_lens.gd`, `scripts/slate_lens_page.gd`, `scripts/rope_routes.gd`, `scripts/habitat_alerts.gd` | Complete, each with a dated comment |
| **C. Model deliveries** from an external modelling workflow (`source_blender/PRODUCTION_QUEUE.md`) | Untracked: 111 files in `assets/models/loop/` (8 chunk and 9 outcrop models, equipment bench, survey console, survey mast). 20 in `assets/models/outposts/` (`kit_*` scan targets). `assets/vehicles/athlete_walker.glb`. 13 `source_blender/` folders and files. Modified: 4 re-exported models. Supporting code: `scripts/chapter_one.gd` (survey mast stock), part of A. | Installed, with the queue recording render and placement checks |
| **D. Voice** | `tools/generate_voice.py` fixes a bug where `--only` wiped the whole voice folder. 12 new `orb_oo_*.wav` lines (lessons, low air, low water, lost drone). | Complete |

What strand A changes:

- The site plan keeps only the **Rooms** and **Structure** tabs.
- Machines (solar, intake, Rodwell, reactor, atmosphere processor) are placed outside in first person from the B wheel, anywhere and at any angle, with a live readout (solar % at noon, Rodwell purity and L/sol).
- A **roof ladder** (paid in regolith) lets you put **solar arrays on roofs**.
- The **Remove** tool becomes its own button under the build wheel.
- The **survey mast** becomes a printed, stock-counted part.

The small fixes in strand B:

- Scanning by looking at an object, with no walking round it.
- Any rock except dune sand holds a rope anchor, and the line kit reads the rock itself.
- No red pulse round the screen edge for critical alerts.

## 2. Classification

| Kind | Items |
|---|---|
| **Substantial game changes** | Strand A (the build flow) and the survey mast. Strand B is smaller but player-facing. |
| **Generated assets** | Strand C models and textures, about 500 MB of GLB and PNG. The 12 voice WAVs. The Blender sources (Lockers alone is 231 MB). 98 `.uid` sidecar files that Godot wrote for committed scripts and tests (the repo already tracks 462). |
| **Needs a look before keeping** | **The 4 re-exported models** (suit locker, stores locker, cargo trike, lander bench). Each is now about 20 MB, up from about 7 MB. **All four share one byte-identical set of 2048² textures**, a generic tiled colour swatch, where each had its own baked detail before. This may be the intended house-style role-material export, or a regression. Check them visually. |
| **Unfinished or orphaned** | `scenes/surface_rover_bench.tscn` points to `scripts/surface_rover_bench.gd`, which doesn't exist, and nothing references the scene. `tests/teardown_refund_test.gd` (5 Dec) is untracked, and its subject may already be committed. |
| **Local, temporary or reference: keep out of git** | `Builds/` (18 GB of playtest exports and zips). `.claude_tmp/` (1.2 GB of probes and screenshots). `.build_tools/` (a copy of the Godot exe). `.build_runtime/`. `deliverables/` (454 MB of review zips and HTML). `named/` (one save). `libterrain.windows.debug.x86_64.dll` at the root (byte-identical to the addon's copy). `Game Design Documents/` (reference books as PDF, copyrighted). `export_presets.cfg` (only the local export path changed). |
| **Unused addon** | `addons/dialogue_manager/` isn't referenced by `project.godot` or any script, and the export filter already leaves it out. |
| **Docs** | `docs/GAME_BIBLE_KICKOFF.md` (11 Dec), `docs/playtest-current-build-2026-11-12.md`, `docs/screens/…` |

## 3. Effect on the M1 findings

The files behind most M1 findings are **unchanged**: `outposts_opening.gd`, `lifepod.gd`, `habitat_sim.gd`, `crew_plan.gd`, `saves.gd`, `main_menu.gd` and `build_rules.gd`.

| M1 finding | Affected? |
|---|---|
| T1 (first print against the 300 m gate), T3 (Greenhouse planter chain), T4 (1,800 L at the first bunk), T5 (emergency lander), T6 (regolith income runs off old-sim power) | **No** |
| Endgame: Heart, fuel, crew held, no crew pad, no ending | **No** |
| S1 and S2 (save migration duplicates, test isolation) | **No** |
| §3 opening beat 8 (array and intake) | **How**, not **whether**. They're placed with B outside, not on the site plan. `intake_running()` still counts the same zones, and costs are unchanged. So T2 (regolith spent before the intake) still holds. |
| §5 pre-expedition building | **Yes.** The site plan loses its Resources and Surface gear tabs. New: the roof ladder, roof solar, and the survey mast as a printed part. |
| §2 tests | **Probably.** The test run was on clean main, where these models were missing and stand-ins loaded. In the working copy, builder and asset tests (`build_bar_context`, the `*_assets` tests, possibly `zone_builder`) may pass or fail differently, and two extra tests exist. **Not run.** |
| Playtest evidence | **Important.** The 6 Dec playtest build (`Builds/OutpostOne-Playtest-6Dec`, exported 6 Dec 16:40) was very likely made from this working copy, not from a commit. Playtest feedback since then therefore describes a game that is **not** main. |

## 4. How far the working copy is from main

**Significantly**, for playtesters:

- The build flow is different: machines placed outside, a roof ladder, roof solar.
- Committed code already points at the real models for outcrops, chunks, kit scan targets, the equipment bench, the survey console and the survey mast. It falls back to stand-in lumps when a file is missing. **A clean checkout of main looks and plays visibly rougher than the builds playtesters had.**

**Not significantly** for survival rules, the opening's logic, the story and saves, which are untouched.

## 5. Recommendation: preserve before M1

Do these in order. Each step is the developer's call to run.

1. **Pause other sessions on this folder.** A second session shares the folder, and the builder files were last saved at the moment of the last commit. Confirm none is mid-edit.
2. **Back up outside git.** Copy the working folder, excluding `Builds/`, `.claude_tmp/`, `.build_runtime/` and `.build_tools/`, to another drive. That's about 3 GB. This is the cheapest insurance against a bad commit or checkout.
3. **Tag the baseline:** `m1-baseline` on `45bf976`, the audited commit, as the rollback point.
4. **Commit the work on its own branch** (for example `wip/dec-playtest`), not on main, in reviewable groups:

   | Group | Contents |
   |---|---|
   | (a) Builder rework | Strand A, plus `tutorial.json` and `machine_placement_test.gd` |
   | (b) Playtest fixes | Strand B |
   | (c) Survey mast | `chapter_one.gd` and its assets |
   | (d) Voice tool | The fix and the 12 lines |
   | (e) New models and sources | Strand C, without the 4 re-exports |
   | (f) The 4 re-exported models | **Only after a visual check** in game |
   | (g) `.uid` sidecars | All 98, plus `teardown_refund_test.gd` |
   | (h) Docs | The three doc items in §2 |

5. **Verify the branch:** run the whole test suite on it with the M1 save-isolation harness, then compare with the M1 baseline of 101 of 144 passing. Merge into main only once nothing has got worse. Main then matches what playtesters saw, and M1 starts from it.
6. **Keep out of git:**
   - `Builds/`, `.claude_tmp/`, `.build_*/`, `deliverables/` and `named/`. Add them to `.gitignore` when convenient.
   - The root DLL copy and `Game Design Documents/`.
   - The local export path, unless the team wants it shared.
   - Decide separately about `addons/dialogue_manager/`, and discard or repair `scenes/surface_rover_bench.tscn`.
7. **Watch repo size.** The model groups add about 0.5 GB of binaries with no Git LFS. Each file is under GitHub's 100 MB limit, but clone size grows fast. Decide on LFS before many more model deliveries.
8. **Back up the playtest builds separately.** The 18 GB in `Builds/` doesn't belong in git, so copy it to a drive or cloud folder.
