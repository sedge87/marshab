# The water loop (6 Dec 2026, as built)

**Why.** In the 6 Dec playtest, water wasn't a real need:
- the lander's tank refilled itself;
- the ice extractor's water fed nothing you drank;
- GAR-Y found ice in silly spots.

**The decision:** recycle, topped up with ice, as close to Subnautica as suits a suit. The design rundown lives in the 6 Dec plan; this is what's in the game.

**When it's on:** under the new rules with needs on (Survival, or Custom with Food and water). It's `survival_core.gd water_loop()`, also `base_water.gd on()`. Freedom and Creative are unchanged.

## W1 The lander (`scripts/survival_core.gd`)
- The cabin tank starts full (12 L) and **no longer refills itself** (`water_recycled()` is false in the loop).
- You drink about 3 L a sol from it while you're in the lander. The printed water filter (`recovers .4`) cuts that.
- Ice chipped at the ice wall, carried in or towed on GAR-Y's sled, melts at the bench's melter (0.9 L per kg).
- When the tank first drops below half, the slate's water note opens and Castle calls (`oo_water_low`).

## W2 A base (`scripts/base_water.gd`)
- Inside a base you drink from the base tank (`habitat_sim.water_l`); the lander isn't drunk.
- What you drink goes to the grey tank. A **Water Processor** (now a known plan) gets most of it back; with none, it's lost.
- Walker 1 brings a 20 L jerrycan.
- The **Water Dispenser** is printed (known plan, 4 kg iron and 2 kg salvage). With one in the base:
  - E drinks and fills the suit's bag, and the bag also tops up while you're inside;
  - once the bag's full, E fills a water pouch;
  - its hopper melts ice you carry in (E while carrying);
  - E also pumps a parked HabRover's water (within 60 m) into the tank.
- Dry for 12 h inside a base: thirst, as outside.
- The slate's Base page shows the tank, whether anything recycles, and whether you have a dispenser.

## W3 Finding ice (`scripts/hand_corer.gd`, `scripts/companion_rover.gd`)
- GAR-Y no longer surveys for ice (no Survey, Survey zone or Core orders) and its survey doesn't open ground to the corer.
- Only the neutron counter's dips (or the bench line) do.
- A good core puts **"Ice · N% pure"** on your map: the record of where a Rodwell can go.

## W4 The Rodwell (`scripts/rodwell.gd`, `scripts/rodwell_body.gd`)
- In the loop, the ice extractor *is* the Rodwell. Saves and the site plan carry over:
  - zone kind `ice_extractor`;
  - stock and plan id `ice_drill`.
- **The plan:** scanned at the Ice Mine (scannable `kit_rodwell`, next to the Mk II one).
- **Where it goes:** within 5 m of a good core.
- **Output:** it pumps 40 L a sol × that core's purity on its own panel. The Mk II doubles it.
- **Close to the base:** within 150 m of the base's rooms, a hose is laid on the ground and the water runs into the base tank through the Rodwell's own filter.
- **Further out:** it fills its own 200 L tank. With the HabRover within 20 m, E fills the rover's tank; at a base, the dispenser takes it.
- The site plan's ghost shows the purity, the litres a sol and "hose to the base" or "its own tank".

## W5 The extractor's chapter steps (`scripts/chapter_one.gd`)
- The first good core no longer hands out a drill plan. Its message points at chipping ice and the Ice Mine's Rodwell.
- "Water in hand": a placed Water Processor and 30 L in the base tank. This opens the oxygen generator, as the old water step did.
- The site plan's ice heatmap is off in the loop. The core's description no longer claims a melter.

## W5b Carrying (`scripts/carry_food.gd`, `scripts/items.gd`, `scripts/pack_page.gd`)
- **Water pouch** (1 L, 1×2 slots):
  - filled at the lander's cabin dispenser (E) or at a base dispenser (E once the bag's full);
  - outside, E on it in the pack tops up the drink bag through the suit's fill port; inside, you drink it.
- **Ration pack** (1×1): packed at the lander's ration crate (F). E in the pack eats it inside only; outside the helmet stays on.

## Not built yet (next)
- The HabRover as a full pantry: a food locker, and filling pouches in its cabin. The rover's water and glove box exist already.
- The hose is laid by hand now (7 Dec): E at a Rodwell within 150 m of the base, 1 kg of iron per 10 m, in a straight line. Drawing its route click by click isn't built.
- Model briefs: the Rodwell's well head (it uses the ice drill model), the water pouch and the ration pack.
- **Food F1–F3:** rations found in caches; grow trays and potatoes in washed regolith; the galley's meal or packed food; the algae tank, with its plan and a live culture from the Greenhouse outpost.

## Tests
`tests/water_loop_test.gd` covers W1–W5b.
