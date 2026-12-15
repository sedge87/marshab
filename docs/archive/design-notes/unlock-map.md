# Unlock map: what's open on day one, and what should unlock it (6 Dec)

**The rule (6 Dec):**
- The first hab is about **survival**. You build up and out from there as you uncover things.
- Mechanics **unlock organically** as the player finds them, as in Subnautica: no blueprint, tool or menu shows until you've found what it's for.
- Survival basics never wait on exploring.

**Done already today:**
- Rooms appear on the Site plan when you find their key machine ("New room: Lab").
- Key machines are scanned at outposts.
- Mission Control sends nothing.

**Subnautica's three unlock triggers, which we copy:**
1. **Pick up a new material** → the recipes that use it appear.
2. **Scan or find** a thing → its blueprint.
3. **Meet the need** → the tool for it, through story or a prompt.

Key: ✔ already organic · ◐ partly · ✖ open on day one with no reason yet.

## 1. The slate

| Thing | Today | Proposed unlock | Check |
|---|---|---|---|
| Photo lens | Day one | Day one | ✔ |
| Scan lens | Day one | The first time a scannable is in front of you: a fragment, a kit find or the yard lamp. "Hold C, Scan" | ✖ |
| Signal lens | Day one | When the pad wakes and the first locator pings | ✖ |
| Spectrum lens | Day one | Your first sample bagged, or your first outcrop broken | ✖ |
| Pages: Today, Map, Radio, Camera, Pack | Day one | Day one, because they're your basics | ✔ |
| Base page | Day one | Once the hab is built (until then it has nothing to show) | ◐ |
| Discoveries tab | When science opens | Your first sample bagged (it's the list of what you've found) | ◐ |

## 2. The lander's suit printer (recipes from your pack)

| Thing | Today | Proposed unlock | Check |
|---|---|---|---|
| Air pack, boots, heater, beacon stakes | Day one | **Subnautica's material rule:** a recipe appears once you've held every material in it. The air pack shows after your first iron-rich rock and copper | ✖ |
| Big bottle, scrubber, cape, fertiliser, filter | Day one if you have the far materials | The same rule. These already need far materials, so they come out naturally | ◐ |
| Pick, bladder, battery | Data drives at robot stops | Already found | ✔ |

## 3. The Print Shop (known plans)

| Thing | Today | Proposed unlock | Check |
|---|---|---|---|
| Solar array, regolith intake, airlock, Print Shop, Site terminal | Day one | Day one: survival and making things | ✔ |
| Suit and stores lockers | Day one | The first time your pack is full | ✖ |
| EVA tool station | Day one | After your first walk outside | ✖ |
| Spare parts rack, spares kits | Day one | The first time a machine wears | ✖ |
| Camera mast | Day one | Your first outpost visit (you see the robots' mast) | ✖ |
| Rock saw, sample display case | Day one | With the Lab: the saw with the workbench scan, the case with your first discovery | ✖ |
| Line kit (rope and anchors) | Day one | At the first drop you can't climb (a pit edge or a cave mouth), or the first cave | ✖ |
| Guitar | Day one | Keep. It's comfort, and a reason to sit in the hab | ✔ |
| Ice extractor, water, oxygen, food chain | The survival steps | Already organic, and the first copy arrives printed | ✔ |
| Smelter, Lab stations | Discoveries and partial reads | Already organic | ✔ |

## 4. Tools and helpers

| Thing | Today | Proposed unlock | Check |
|---|---|---|---|
| Rock hammer, corer, belt jump pack, helmet lamp | Day one | Day one: your basic kit | ✔ |
| Crew jump pack, neutron counter | Robot stops s02 and s05 | Already found | ✔ |
| GAR-Y's rock survey (hold G) | Day one | Your first outcrop broken: "GAR-Y could find more of these" | ✖ |
| GAR-Y's tow and fetch | Day one | Your first vehicle, or the first wreck seen | ◐ |
| Survey stakes and trails | Day one | Your first walk past about 300 m from home, or the first time you're lost | ◐ |

## 5. Building

| Thing | Today | Proposed unlock | Check |
|---|---|---|---|
| Hab, airlock, Quarters, Storage, Workshop, corridors | Day one | Day one | ✔ |
| Lab, Galley, Greenhouse, Garage, Shelter | When their machine is found | Done today | ✔ |
| The Site plan's Resources tab (extractor, intake) | Day one | Day one, because power and feedstock are survival | ✔ |
| More bases (a second walker) | Check how it opens today | When you find and wake a second walker (story) | ? |
| Vehicles: trike, buggy | The Garage dock scan, the Yard's buggy | Already organic | ✔ |

## How it would be told

The same voice everywhere: one line in your own thoughts (notes = inner voice), and a quiet "New: …" notice. For example, "New lens: Spectrum. Hold C to see what the ground's made of."

Nothing changes until you've picked.

## Your picks (6 Dec)

1. **Lenses: stage them.**
   - Photo on day one.
   - Signal when the pad wakes and the first locator pings.
   - Scan the first time a scannable is in front of you.
   - Spectrum with your first sample or outcrop.
   - Each comes with one inner-voice line and a "New lens" notice.
2. **Suit printer: the material rule.** A recipe appears once you've held every material in it, with a "New recipes: …" notice.
3. **Print Shop: trim only the Lab gear.** The rock saw comes with the workbench scan, and the display case with your first discovery. Everything else stays on day one.
4. **Helpers: on first need.**
   - GAR-Y's rock survey after your first outcrop is broken.
   - Tow and fetch with your first vehicle or the first wreck you see.
   - Survey stakes and trails the first time you walk past about 300 m from home.

**Not decided yet:** the Base page and the Discoveries tab (§1), and more bases (§5). They're left as they are.

## As built (6 Dec, uncommitted)

- **Rooms:** `build_rules.gd offered` hides a room type until `MHRoomTypes.found(kind)`: the felt-need rooms, any room whose machine plan is known, or a type you've already built. `chapter_one.gd learn_after` posts "New room: Lab…" through `MHRoomTypes.opened_by(plan)`.
- **Lenses (`slate_lens.gd`):**
  - `unlocked` is saved. Photo is open from the start. Old saves get all four.
  - Every 3 s `_check_unlocks` opens Signal (a locator in range), Scan (a scannable within 15 m) and Spectrum (rock in your pack, or a sample).
  - Each lens gets a "New lens" notice and a `lens_*` thought.
  - Locked lenses show "· · ·" on the wheel and the strip. R skips them.
- **Suit printer (`lifepod.gd`):**
  - `held` records the materials you've ever had in your pack.
  - `recipe_known` hides a recipe until you've held every material in it.
  - `_note_held` announces "New recipes at the suit printer: …" once per recipe.
  - Beacon stakes also wait for your first walk 300 m from the lander (`far_walked`, the `far_walk` thought).
  - Old saves know everything.
- **Print Shop:** the rock saw is learned with the bench scan (`after scan:kit_science_workbench`). The display case is learned at your first discovery (`samples.gd discover` → `learn_after("first_discovery")`).
- **GAR-Y:** the rock survey is offered once you've broken into an outcrop (`companion_rover.gd available_orders`). Tow already appears only with a vehicle.
- **Not changed:** the Base page, the Discoveries tab and more bases (not decided), and survey_stakes.gd (the robots' site stakes).
