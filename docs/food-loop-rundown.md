# Food loop rundown (6 Dec, before building F1–F3)

**Goal.** Food works like Subnautica's: you start on packs, find more, and grow and cook your own until you never run short. It fits Mars: nothing grows wild, so "the planet's food" is what the robots left and what you grow.

## What's in the game today
- **Hunger:** peckish at 12 h, hungry at 24 h (slower), harm from 72 h. A hot meal keeps you fed 1.5× as long.
- **Rations:** 2 in the lander's crate, the kit's on the shelf, then the hab's rations crate (30 in all). A ration pack can ride in the pack (W5b) and is eaten inside only.
- **Grow cabinet** in the hab: slow greens, one meal every 20 h, up to 2 waiting. Fertiliser doubles it for 3 sols. "Hot meal" = greens + a ration.
- **Suit food bar**, the **HabRover's** meals, water and snacks drawers, and the **buggy's** glove box.
- **Gap:** grow trays, the Greenhouse planter (scanned at the Greenhouse) and the galley feed only the old crew stores (`food_kg`). **You never eat what they grow.** That's the main thing to fix.

## How it would play
1. **Sols 1–10:** rations and the cabinet's greens. The Base page shows "Rations 26 · greens 60%". When fewer than 6 packs are left, a note and a Castle call: "there'll be crew food at the outposts".
2. **Finding food (F1):** every outpost with a hab module (Depot, Greenhouse, Vehicle Yard, Fuel Plant) has a sealed **crew food locker**, stocked for a crew that never came: 6–10 packs. E takes what fits in your pack. Some wrecks have a few. It's finite, like Subnautica's supply crates.
3. **Growing (F2):**
   - Grow trays (printed) grow **greens** (8 sols) in any room. **Potatoes** (20 sols, filling) need seed tubers from the Greenhouse's frozen seed store (pick one up there) and washed regolith from the washer.
   - Ripe trays: E harvests into the **galley's store** (fresh, keeps 10 sols, 60 with a freezer).
4. **Cooking (F2):** the **galley** (printed once you've got water in) has two choices:
   - **Cook a meal:** eat it now. Hot, so well fed (1.5×).
   - **Pack food:** a sealed packed meal in your pack. It keeps about 30 sols. It's your trip food, like Subnautica's cured fish; it fills like a ration, and you eat it inside, or in the HabRover's cabin.
5. **The algae tank (F3):**
   - Scan the robots' algae tank at the Greenhouse, and take a **live culture** bag from it (1×1 in the pack).
   - Print the tank at home, then E with the culture to seed it.
   - It needs light, about 0.3 kW and 2 L of water a sol. It gives a protein paste every 12 h (up to 3 waiting) and a little oxygen.
   - When the tank's thick, E "take a culture" to seed a second tank.
   - Paste + greens or potatoes at the galley = a hot meal. Paste alone fills you like a ration.
6. **The HabRover as pantry** (left over from water): its meals drawer takes packed meals and rations you put in. Its water drawer fills pouches.

## Pieces (built in order, tested after each)
- **F1, rations:**
  - a ration count on the Base page;
  - the low-rations note and a Castle line;
  - crew food lockers at the 4 hab outposts and a few wrecks (`data/outposts.json`);
  - the HabRover's drawers take packs and fill pouches.
- **F2, grow and cook:**
  - trays and the planter harvest into a galley store you eat from (`habitat_food.gd`);
  - a seed tuber find at the Greenhouse unlocks potatoes;
  - galley actions Cook a meal and Pack food;
  - a new pack item `packed_meal` that spoils after 30 sols.
- **F3, algae:**
  - the scannable tank and the culture pickup at the Greenhouse;
  - a printed `algae_tank` with seeding, growing (power, water, light), harvest and split;
  - paste in galley recipes.
- **F4, docs + tests:** `docs/food-loop.md` and `tests/food_loop_test.gd`.
- **Model briefs:** crew food locker, packed meal, culture bag, algae tank (stand-ins until then).

## Things you could try
- Live on rations and greens. Watch the count fall and the hint arrive.
- Raid the Depot's food locker and fill your pack.
- Plant potatoes from the Greenhouse tubers. Cook a hot meal, then pack three for a long drive and eat one in the HabRover.
- Carry a culture home, seed a tank, then split it into a second.

## Choices (all four agreed 6 Dec)
1. **Where finds are:** crew food lockers at hab outposts, plus a few packs in wrecks.
2. **Spoiling:** fresh produce spoils (10 sols, already in), packed meals keep 30 sols, and rations never spoil. Survival, not a sim: the counts are shown on the item.
3. **The algae with no power:** it goes **dormant** and wakes when power's back. It never dies, so the limit is beatable.
4. **Potatoes:** they need the Greenhouse's seed tubers, a reason to go there before the algae.

## F1 as built (6 Dec)
- **Crew food lockers** (`scripts/food_locker.gd`, `data/outposts.json` food_lockers): Greenhouse 10 packs, Vehicle Yard 8, Fuel Plant 8, beside each outpost's kit find. E takes what fits in the pack; what's left is saved. The outpost stores locker model stands in.
- **Wrecks:** a found buggy holds 2 packs and a HabRover wreck 3 (`crew_rover.gd wreck_packs`). G ("Take its N ration packs") puts them in the pack. A wreck from your own crash has none.
- **HabRover pantry:** the meals drawer stows the packs you carry (up to 6 meals); with your bag full, the water drawer fills a pouch.
- **Low rations:** 5 or fewer packs (shelf + pack) opens the note and Castle calls (`oo_rations_low`). It lets go once you have food again.
- **Base page:** a FOOD block with the pack count, about how many sols that is, and the grow cabinet's greens.
- Test: `tests/food_loop_test.gd`. The Castle lines have no recorded voice yet (`tools/generate_voice.py`).

## F2 as built (7 Dec)
- **Known from the start in the loop:** grow trays and the galley (`chapter_one.gd FOOD_LOOP_KNOWN`). There's no soil-test chain first.
- **Harvests** go into the galley's fresh store (`habitat_food.gd fresh_kg / take_fresh`; keeps 10 sols, 60 with a freezer). In the loop the sim no longer feeds you from the store. You eat by hand.
- **The galley:**
  - **E** cooks a hot meal: 0.5 kg fresh, well fed (1.5×).
  - **F** packs a meal: 0.5 kg fresh becomes a `packed_meal` in the pack (`scripts/carry_food.gd cook / pack_meal`).
  - The galley's oven-door animations are skipped for these two in the loop; its cupboard (G) still opens.
- **Packed meal** (1×1): eaten inside like a ration (E in the pack). It keeps 30 sols; `items.gd packed_left` counts down from `body.tick_needs`, and one that's gone off is thrown out with a notice. One stored in a locker and brought back starts fresh.
- **Potatoes:** need seed tubers in the loop. The Greenhouse's **frozen seed store** (3, beside its food locker) gives them. G on a tray to potatoes uses one the first time; after that, trays keep their own seed (`habitat_food.gd seeds`, saved).
- **Base page:** the galley's fresh kilos (and how many hot meals that is) and the packed meals you carry, with the oldest's days left.
- **Numbers:** a greens tray gives 2.4 kg every 8 sols (about 0.6 meals a sol); a potato tray gives 9 kg every 20 (about 0.9). Two or three trays plus the cabinet keep you fed.

## F3 as built (7 Dec)
- **At the Greenhouse:** the robots' **algae tank** to scan (`kit_algae_tank`, giving the `algae_tank` plan: 10 kg iron, 8 kg salvage, 1 silica), and the **culture bank** beside it (2 live cultures, 1×1 `algae_culture` in the pack).
- **The printed tank** (Food rail; 1×1 floor; the water wall panel's model stands in):
  - E with a culture seeds it.
  - Under power, with water in the base tank, it makes a 0.5 kg paste every 12 h, up to 3 waiting. It drinks 2 L a sol and gives 0.1 kg of oxygen a sol.
  - E harvests the paste into the galley's fresh store.
  - After 3 sols, F draws off a culture to seed another tank, which thins this one back to 0 sols.
  - With no power or no water it goes **dormant** and wakes when they're back. It never dies.
- **The galley:** a meal with at least half its fresh food from greens or potatoes is hot (well fed). Algae paste alone fills you like a ration.
- **Base page:** tanks growing and pastes ready.
- State lives in `habitat_food.gd algae` (saved); the actions are in `equipment_rig.gd`.

## Still to do
- Model briefs: the algae tank, culture bag, crew food locker, packed meal, seed tubers.
- Recorded voice for Castle's `oo_rations_low` lines.
