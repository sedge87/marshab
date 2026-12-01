# Stock-take, 30 Nov: what stands between New Game and the meat of the game

Read against `docs/phase0-assessment-2026-11-28.md` (its §10 order: prove the mechanics in the Pit prototype, then the new opening, then landing prep, then the rehearsal) and the code on `main` at `a7e958c`.

## Where it stands

- **New Game still plays the old opening.** `opening_slice.gd` runs chunks 1–4 (canopy snag, walker wheel seal, pad reseat, the sol-2 hold, sled, beacon tow to the bench) and stops at `beacon_lit`, with nothing after. The assessment's §1d retires most of these beats, and the user's 28 Nov baseline was over an hour of walking for 5–10 minutes of decisions.
- **The good new play lives only in the Pit prototype.** It is a separate menu entry that loads `data/pit_start.state`. Its rules are switched on by `MHGame.pit_prototype` (26 checks in 14 scripts):
  - rescue by reachability and hard falls;
  - the line kit known from the start;
  - the modelled caves;
  - the Lab and Print Shop counting as powered.
  - GAR-Y's pathfinding, ropes, Look there, the tube, the vein, the night quake and the lab minigames are in the code for everyone, but the opening never leads to them.
- **Not built yet from the assessment:**
  - choosing home from three candidates whose readings matter (§2);
  - precision-landed pallets in a row (§2);
  - the intake drawing water from ice you proved, which retires the ice extractor (§7);
  - relay stakes (§3 step 9);
  - GAR-Y flagging a change between repeated survey lines (§9, the rehearsal);
  - Frost hollow and the Dry channel as leads with their own verbs (§2–3).

## Tests (30 Nov, run headless; results are the same with the geology library on and off)

| Test | Result |
|---|---|
| `pit_prototype_test` | 6 fails: tube profile and its lead, deep radar spend, GAR-Y coming down to you (27 m off), saving, rescue-rated anchors |
| `pit_escape_test` | 2 fails: the ramp walk-out tops out at −18 m with the rim at −6.3 m |
| `gar_y_follow_test` | 1 fail: sent to the pit floor, he should stop at the edge or refuse |
| `opening_slice_test` | 1 fail: no fifth kit slot for the logger (the logger-as-slot is retired in §1d) |
| `region_terrain_test` | 1 fail: the west mesa ramp route meets a 1.10 grade |
| `tube_test`, `saves_test`, `lab_minigames_test`, `caves_test`, `base_site_world_test` | pass |

The pit failures most likely date from the 29 Nov full pit model swap (§12: new ramp and floor), which the older tests don't know about. The causes are not yet checked.

## Gaps, in order

**Must-fix to play from the start**
1. **Make the pit loop pass its own tests again** (small to medium). Fix whichever is wrong, the tests or the code, after the full pit swap. Until then we don't know the loop works end to end.
2. **Make the pit mechanics part of the real game** (medium). Retire the `pit_prototype` gates. That covers the rescue rules, hard falls, the line kit from a recipe, the cave art, and real power for the Lab and Print Shop instead of pretending.
3. **The new opening** (large). Following §2:
   - touchdown, GAR-Y unfolds;
   - choose home from three candidates, using the survey line and walker readings that now matter;
   - the walker folds, one fit-out pass, helmet off;
   - then free, with three leads visible and no markers.

   The pallets stand in a row. Retire the old beats (keep the code until they're replaced).
4. **Water from proven ice** (medium). Site the regolith intake on ice you cored, and retire the extractor and the water-loop pressure.
5. **Your hand-play** of 1–4 from New Game.

**The meat of the loop**

6. **Frost hollow and the Dry channel as real leads** (medium each). Each teaches its own verb (a core alone; reading the layers from a rope).
7. **Relay stakes** from the Print Shop (small to medium), so GAR-Y keeps his link deep in the tube.
8. **Landing prep, then the rehearsal** (large). GAR-Y's repeat-survey change flag, then rehearsal option A (a quake disturbs the tube roof). The cause still needs your yes.

## Decided with the user (30 Nov)

- **Order:** the pit loop first (items 1–2), then the new opening (3–4).
- **The old opening:** archived on GitHub as its own version, the tag `v0.4-old-opening`. Its beats and radio lines are then removed from the code to clean up before the new opening is built.

**Polish (later)**
- Lab tuning after hand-play.
- Region identity's next phases.
- More minerals and finds (its own design session, 30 Nov).
- The landmark and cave kits.

## Done since

- **1 (30 Nov):** the pit tests pass again. The cause was physics, not the pit: on Godot's default engine the floor over Terrain3D's holes ran at about 1 fps, so Jolt is on now. The ropes were rebuilt as real ropes (pit-prototype §13).
- **2 (1 Dec):** the pit rules run in the real game. `MHGame.pit_prototype` now only marks the menu's Pit prototype start (its save flag and the playtest checklist). For everyone:
  - the full pit model, its rock faces and the overhang;
  - the cave art;
  - the line kit in the Print Shop from the start;
  - GAR-Y's Look there prompt;
  - rescue by reach, once you've met GAR-Y;
  - hard falls;
  - no suit leak after a rescue;
  - the Lab bench's built-in instruments.

  The Lab and the Print Shop now run on real power: the old habitat sim, or any base core's battery (`MHChapterOne.cores_powered`), instead of "always powered".
- **3 (1 Dec):** the old opening is gone (archived as tag `v0.4-old-opening`). A new game is "land, then free": you start in the lander with no story beats; GAR-Y is met and beside the ramp; Walker 1 stands ready on the flattest ground about 16 m out, off the ramp; your field kit holds the corer, hammer, survey stakes and patch kit; you have one line kit; and the survey lines read the real pit and caves (`tests/new_game_test.gd`). Removed:
  - the slice, the guided days and chunks 3–4;
  - the storm drop and drop field (pallets, parachute, field tools);
  - the GAR-Y snag and meeting, pad site, hitch bracket, spares crate, crew presence, wake-up and stake bundle;
  - their radio days, notes, tests and look tools.

  Kept: the lander and descent, the lifepod cabin, the Walker fold and fit-out, the cargo pallet model, GAR-Y unfolding, Castle's radio and orbiter texts, and the survey line. New games save `opening_version` 4 (`NO_OPENING`); older saves keep their own version.
  - The patch kit no longer waits on pallet 3, so hull leaks and the HabRover's cab can be patched again.
  - The slate's Cargo tab is hidden until the new opening brings the pallets back.
  - The 8 tests this broke are updated. The baseline run showed the other failures were already there (asset packs, build bar, Freedom landing, the start-and-chapter-one costs and others).

- **4 (1 Dec):** the reason for coming is redesigned: the silent outposts (`docs/silent-outposts.md`, rounds 1–6 with the user). It replaces this stock-take's remaining order. Clean-up (phase 0) done:
  - the old opening's leftovers in about fifteen scripts are gone;
  - so are the slate's Cargo tab and the manifest data, and two orphan scripts;
  - the old-environment tests are deleted;
  - the remaining failures are filed by phase in `docs/test-triage-2026-12-01.md`.
