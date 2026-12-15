# Current-build playtest — 12 November 2026

## Scope and confidence

Three deliberately different passes were run against the current Godot project (4.7.2):

| Persona | Route | Result |
| --- | --- | --- |
| New, impatient survivor | `opening_playthrough.gd`: touchdown → slate → first radio reply → hatch → first cargo route | Reached the opening route and logged its state changes, dialogue, notices and player choices. |
| Systems-minded builder | `build_keys_rover_test.gd` | Passed (exit 0): catalogue keys 1–9, GAR-Y and debug-weather controls. |
| Narrative listener | `descent_radio_test.gd`, plus a read-through of the shipped Day 1 radio script | Passed (exit 0) for descent-radio sequencing. |

The Windows game window itself could not be surfaced to the desktop test controller in this environment, so this is not a substitute for a screen-and-input usability pass. The opening route is an integrated, live game simulation; its transcript is in `.opening-playthrough.log` locally (not a project deliverable).

## Findings

### P1 — The first minute overloads a new player with competing text

**Seen in the opening run.** Between 06:13 and 06:30 game time, the player receives: a Castellanos choice, the touchdown notice, a chosen reply, a new *parachute* thought/objective, ARDEN's long lander/base explanation, then a new *air* thought/objective. The player is also told to open the hatch at 06:26.

This is all good material, but it arrives before the player has acted outside the lander. An impatient player is likely to follow the latest top-of-screen instruction and lose the prior objective; a narrative player is forced to read a stack rather than inhabit the landing.

**Recommendation:** make the first spoken exchange do one job: establish the broken link and give the physical next action. Defer ARDEN's lander-versus-base explanation until the hatch has opened (or after the player has stepped onto the ramp), and turn the second thought into a quiet slate/log update rather than another prominent notice. Keep the parachute objective as the only active goal until it is reached.

**Success measure:** in a fresh playtest, a player can repeat their next action after the first 45 seconds without opening the log, and can hear the first radio exchange without reading three unrelated notices.

### P2 — The opening asks for too much route planning before the player has learned the travel loop

**Seen in the opening run.** At the ridge, the player is shown two more parachutes; soon after reaching Pallet 1 they are sent 1,028 m to Pallet 2. The suit's half-oxygen warning occurs during that long walk, before the player has made a comfortable first out-and-back trip.

The design does state “one at a time,” but the first playable route still makes the distance/air relationship feel punitive rather than learned. The transcript records the warning at 10:26, shortly before Pallet 2 is opened at 10:34.

**Recommendation:** after Pallet 1, explicitly stage a return-to-lander beat: show the air cartridge's purpose, refill/confirm the suit, then make Pallet 2 the next objective. If retaining the direct route is important, add a single, clear route card saying *Pallet 2: 1.0 km — safe only if you return after opening Pallet 1*.

**Success measure:** first-time players learn why a turn-back matters through one safe loop, rather than discovering it from a half-air warning.

### P2 — The radio regression test is stale and currently fails

`tests/radio_test.gd` exits 1 with 12 failures. It hard-codes only three valid radio cues (`bed`, `gary_out`, `sunset_view`), while the live opening-day setup registers additional valid cues such as `think`, `parachute`, `sunset_spot`, `photo_ask`, `walker_tracks`, `ice_spot` and `owner_notes` in `scripts/opening_days.gd`.

This is not evidence that those player-facing cues are broken—the handlers are present—but it means the test suite reports a false regression and can no longer protect the radio scripts reliably.

**Recommendation:** have the test derive its valid cue names from the opening-day handler registration, or maintain one shared cue registry used by both production code and the test. Add a small check that every `do` cue in the radio files resolves to that registry.

## What is working

- Descent-radio sequencing passed its focused automated run.
- Builder/rover key routing passed its focused automated run.
- The opening playthrough correctly advanced through touchdown, slate pickup, radio choice, hatch opening, cargo discovery, suit-air reminder and pallet objectives.

## Next pass

Run this again through the visible Windows game window with a mouse/keyboard session and test three choices deliberately: ignore the slate at first, choose the sarcastic/curious replies, and attempt the second pallet without returning. That will validate whether the two onboarding findings are felt as confusion in the real UI or merely look dense in the simulation transcript.
