# Outpost One: Mars — final baseline consolidation (13 Dec 2026)

**main = `165adcf`**, fast-forwarded from `45bf976` (13 commits). **Not pushed:** origin/main is still `45bf976`.
Kept: the tag `m1-baseline` (`45bf976`), `quarantine/dec-playtest-review` (`8c6af8d`), and this backup folder. `wip/dec-playtest` = main.

## Decisions carried out
- **Cargo trike accepted** (`9fbc314`).
  - Materials: all 14 names map to house palette roles.
  - Geometry: 29k triangles in 17 meshes, against 15.6k in 104 before, so fewer draw calls. Three 2048² textures, compressed on import.
  - Every part the code finds by name is present. The trike tests give the same results as before.
- **Original suit locker, stores locker and lander bench kept.** The re-exports are on the quarantine branch, checked byte for byte, and the originals are restored in the folder.
- **Survey mast rig** (`c3b8c12`). The mast now loads through the standard equipment rig with no actions: name and About card only, no new function.
- **Teardown refund test** moved to quarantine (`165adcf`); an identical copy is on the quarantine branch.
- **Site cells test** updated to the free-placement rule (`905ac1f`). It checks:
  - no cell snapping;
  - machines go exactly where aimed;
  - free turning;
  - never two machines in one spot;
  - solid lander legs.

## Full regression suite (145 tests, clean copy of `165adcf`, isolated saves)

|  | M1 `45bf976` | Now `165adcf` |
|---|---|---|
| Pass | 101 | **103** |
| Fail | 34 | **33** |
| Assert, then timeout | 9 | 9 (same tests) |

**Changes against M1:**
- `machine_placement_test` is new and passes.
- `phase3_test` now passes (fixed by the scanning change).
- `site_cells_lander_test` passes after its update.
- `final_assets_test` still fails, now with 7 failures (M1: 6). The extra line is "survey_mast uses the new exterior model": a file-path check that `camera_mast` has also failed since M1. The mast's rig and interaction checks pass.

Every other failing test fails on exactly the same lines as at M1. **No new unexplained regressions.**

## Saves and working tree
- **Saves:** Documents (81 files) and AppData (834 files) are identical to the 12 Dec backup by SHA-256.
- **Working tree,** intended leftovers only:
  - `export_presets.cfg`: local export path, machine-specific, uncommitted.
  - The quarantined items, all also on the quarantine branch: `addons/dialogue_manager/`, `scenes/surface_rover_bench.tscn`, `athlete_walker`, the `source_blender/Lockers` and `source_blender/Lander_Bench` folders, and one stale `.uid`.

## Known issues left for M2.1
- `final_assets_test`: the old "mars_exterior" path expectation (survey mast and camera mast), the heater failures, and the camera mast action.
- `vehicle_bench_test`'s one failure.
- The other 30 failing tests and 9 timeouts from M1, unchanged.
- The survey mast's info card text is copied from the camera mast (catalogue data).
- The M1 findings T1–T7 and S1–S2, and the unbuilt endgame: all unchanged.

## Push status
Not pushed. A push would upload about **432 MB of Git LFS** (407 MB for the current files) plus about 360 MB of ordinary git data for the new game models. Confirm GitHub's LFS storage and bandwidth allowance first, in GitHub Settings → Billing and plans → Git LFS. LFS hooks are installed, so a normal `git push` will upload the LFS files.
