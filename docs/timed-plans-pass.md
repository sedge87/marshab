# Mission Control sends nothing: where every "sent" plan comes from instead (6 Dec)

**Why:** the item review (docs/item-review-2026-12-05.md) found 14 plans in data/plans.json with `source "sent"`. Mission Control gives them on a timer or after a milestone. The user's rule: "mission control isn't sending shit". Every plan is earned by finding, scanning or doing.

## Already settled by what's built (the timer just comes off)

| Plan | Today | Becomes |
|---|---|---|
| Medical cabinet | sent on sol 10 | **Fragments only:** 2 pieces, at stops s01 and s03 |
| Core shielding | sent on sol 10 | **Fragments only:** 3 pieces, at s03, s05 and s07 |
| Surface reactor | sent on sol 30 | **Fragments only:** 3 pieces, at s08, s09 and s11 (the far south) |
| Core heavy power | sent after the first print, or from the pad library | **Pad library only:** you download it on day 1 |
| Core lab services | sent once science opens, or from the pad library | **Pad library only** |

Today the timer usually wins, so the fragments for these plans end up as bare salvage. Taking the timer off makes the fragments matter.

## Earned by doing already; only the voice changes

| Plan | Today | Question |
|---|---|---|
| Microscope station | Tupou sends it after a partial read | Q1 |
| Spectrometer | Tupou, after a partial read | Q1 |
| Bake oven | Tupou, after a partial read | Q1 |
| Smelter | Achterberg sends it after a hematite, meteorite or iron dust discovery | Q1 |

## Needs a place

| Plan | What it does | Today | Question |
|---|---|---|---|
| Stores locker | More storage | sent after the first print | Q2 |
| EVA tool station | Suit-up and tool rack | sent after the first walk | Q2 |
| Spare parts rack | Holds spares kits for worn machines | sent after the first print | Q2 |
| Camera mast | Watch a site from the slate | sent after the first print | Q3 |
| Core vehicle charging (the Garage, then the trike) | Your first vehicle | sent once the loop runs (decided 5 Dec) | Q4 |

## Answers (6 Dec)

1. **The Lab tools and the smelter** are your own idea. Each plan unlocks as a discovery, with a first-person note ("Maybe bake a pinch slowly and catch what comes off?"). The notice reads "An idea: …". No owner, no Tupou or Achterberg.
2. **The stores locker, EVA tool station and spare parts rack** are known from day one.
3. **The camera mast** is known from day one.
4. **The Garage** is a data drive at hauler s01: the first stop, about 450 m east of the pad, the opposite way from the Vehicle Yard, so the trike almost always comes before the buggy. You asked whether the yard's buggy might come first. It can still be woken early, but with no dock it has 20% charge and nowhere to recharge.

## Then a bigger change: free rooms, found machines (6 Dec)

You asked: "allow the player to build every room type but they have to find the equipment". That's Subnautica's real rule: the shell is cheap and known, and the function inside is found (the Moonpool and Scanner Room are fragments, as are the bioreactor and the modification station).

Before this, a room took three locks and then a gift:
1. find a core upgrade plan;
2. fit it at the core's rack, which opened the room type;
3. the room's key machine then came free when you placed the room.

**Your answers:**
- **Every room type can be planned from day one.** A room does nothing until its key machine is in it.
- **The core upgrades are cut.** Their fragments, drive and library entries teach the key machine instead.
- **Only felt-need rooms bring their machine:** Quarters (bunk) and Storage (rack). The Workshop's Print Shop is in Walker 1's kit.
- **An empty room says so:** on its card, on its Site plan label, and as a faint footprint inside.

| Room | Key machine | Where it comes from |
|---|---|---|
| Quarters | Sleep Station (bunk) | Comes with the room |
| Storage | Cargo Rack | Comes with the room |
| Workshop | Print Shop | In Walker 1's kit; more can be printed |
| Lab | Science Workbench | The pad's library (day 1) |
| Galley | Galley Kitchenette | Your own idea once you have water |
| Greenhouse | Greenhouse Planter | Your own idea once you can grow food (as before) |
| Garage | GAR-Y Dock (charger + trike bench) | Data drive at hauler s01 |
| Shelter | Storm Shelter Locker | 3 fragments at s03, s05 and s07 |

## As built (6 Dec, uncommitted)

**Data**
- **data/plans.json**
  - No "sent" plans.
  - The `core_*` upgrade plans are gone.
  - Four new plans: `science_workbench` (after `depot_library`), `galley_kitchenette` (discovered after `water`, with a note), `rover_charger` (found) and `storm_shelter_locker` (found).
  - The four day-one plans are brought.
  - The Lab tools and the smelter are discovered, each with a note.
- **data/outposts.json:**
  - s01 holds `drive:rover_charger`, and its log mentions the charger spec.
  - The shielding fragments are now `storm_shelter_locker`.
  - The library list is the workbench and the grow cabinet.
- **data/fragments.json:** `storm_shelter_locker`, need 3.

**Rooms and the Site plan**
- **scripts/room_types.gd**
  - No `UPGRADES`.
  - `locked_reason` always returns "".
  - New: `free_key(kind)` and `missing_key(kind, builder, zone)`.
  - The Shelter's key is the storm shelter locker.
  - Old saves' `fitted` loads and is saved again, but nothing reads it.
- **scripts/build_controller.gd**
  - `_place_key_piece` runs only for free-key rooms.
  - A card for a room whose machine you haven't found reads "NO … YET" in amber, with the reason as a chip.
  - A Site plan room label gets a third line in amber.
  - `_add_key_outlines` draws a faint blue footprint at the spot the machine would go. It's refreshed on rebuild and whenever interior kit is placed or removed.
  - The room descriptions say where each key machine comes from.
- **The core's upgrade panel is gone:** `core_panel.gd` and `core_upgrades_screen.gd` are deleted, with their mount in `module_life.gd` and `mars_world.open_core_upgrades`.

**Plans and wording**
- **scripts/chapter_one.gd:**
  - `plan_hint` names the real source.
  - `_plan_message` gives your idea or "The plan's on your slate".
  - The upgrade branch is gone.
- **scripts/robot_stops.gd** `pull_drive` → `outposts_opening.garage_found()`, which posts a notice and Castle's `oo_garage_plan` once.
- **Castle:** `oo_garage_plan_01` and `oo_ask_lab_01` are rewritten and re-voiced.
- **Notes and replies:** notes.json, discoveries.json and tutorial.json no longer say a plan was sent or mention the core's rack.

**Tests**
- Passing: plans_reachable (fails on any "sent" plan, and counts stop drives), vehicle_bench, robot_stops, outposts_opening, bases.
- room_model passes its new checks:
  - every room can be planned;
  - Quarters and Storage bring their machine, the rest warn;
  - the library gives the workbench;
  - water gives the kitchenette as an idea;
  - an empty Lab warns until its workbench is in;
  - old saves load.
- One room_model check still fails, and did before this change: "base_radio no longer lists communications" (base_radio came in with e1eb5dc).

**Not checked:** nothing has been hand-played. The amber card line, the label and the floor footprint haven't been seen on screen.

## Third round: scan the robots' machines, no free copy (6 Dec)

Your answers:
- Room types stay.
- Key machines are learned by **scanning the robots' own machines** at the outposts.
- **No free first copy**, "so long as the player has the basics they need to survive".
- The Lab comes **once you're holding samples you can't test**.
- Basic and better tiers wait until after a playtest.

| Machine | Scan it at | Distance from the pad |
|---|---|---|
| Greenhouse planter | Beside the robots' Greenhouse dome | ~1.6 km NE |
| Science Workbench | The north scarp weather mast | ~1.2 km N |
| GAR-Y Dock | Beside hauler H-4 (stop s01) | ~450 m E |
| Storm shelter locker | The Fuel Plant | ~2.9 km, a trike run |

The galley stays your own idea once you have water: robots don't cook.

**As built**
- **Where the machines stand:** `data/outposts.json kit_finds` lists them; `scripts/outposts_opening.gd _build_kit_finds` places them. Each is the catalogue model, with a collision box, in the `scannable` group.
- **What a scan teaches:** `data/scannables.json` has four `kit_*` objects, each with a `where` line that the plan hint uses ("Plan: scan the bench at the north scarp weather mast…"). In `data/plans.json` those four plans are `source scanned`, `after scan:kit_*`.
- **Taken out:** the s01 drive, the shelter-locker fragments (s03, s05, s07), and the workbench in the pad library. s01's log now mentions the dock beside it.
- **No free copy:** `chapter_one.gd learn_after` only prints a first copy for `SURVIVAL_FIRST` (ice extractor, water processor, oxygen generator, grow tray). That keeps the basics to survive in reach. Everything else you print. Survival never needs a room's key machine: the grow tray, water processor and oxygen generator all fit in the hab itself.
- **Wording:**
  - Plan notices end "print it at the Print Shop".
  - The food step names grow trays and points at the robots' dome for planters.
- **The Lab thought:** `lab_idea` now fires once a sample or core is in your pack or store and you don't know the workbench yet. "I've got samples in my pack and nothing to read them with…" points at the weather mast. Before, it fired when the intake ran.
- **Castle:** `oo_garage_plan_01` (on scanning the dock, `slate_lens.gd`) and `oo_ask_lab_01` are rewritten and re-voiced.
- **Tests:**
  - Pass: plans_reachable (every kit find teaches its plan), vehicle_bench (the scan teaches the dock with no free copy), robot_stops (now 11 fragment pieces), outposts_opening (4 kit finds placed), bases.
  - room_model passes its new checks (where each machine is, no free copy, survival basics still printed) and still fails only the older base_radio check.

**Not checked:** nothing has been hand-played. I haven't seen the four machines out there or checked that the models sit on the ground.
