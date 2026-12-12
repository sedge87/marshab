# Resources: too sparse? (6 Dec)

**Why:** in the 6 Dec playtest, resources felt too sparse. This compares how they're laid out now with Subnautica, and proposes changes. Nothing is built yet.

## 1. What we have now (`item_field.gd`, `outcrops.gd`, `materials.gd`)

**Near the lander** (within about 700 m, roughly 1.5 km²):
- **Loose finds, about 44:** basalt 16, copper scrap 8, haematite 8, salt 6, silica 6. The silica is all on one pale patch about 1 km out.
- **Outcrops, 27:** basalt 8, haematite 10, salt 5, silica 4. Each gives 3–5 chunks, then it's rubble for good.

**Far ground** (600 m – 2.7 km): gypsum, clay and magnetite, 6–7 loose and 4 outcrops each.

**What that adds up to:**
- **Spacing: about one thing every 145 m on average.** At a lope, that's 30–40 s of walking between pickups.
- **Nothing ever comes back.**
- **Iron is the squeeze.**
  - A 10 kg lump of haematite smelts to 5 kg of iron.
  - The pack carries 30 kg, so **one trip = 15 kg of iron**.
  - The smelter does at most 40 kg of ore a sol, so **20 kg of iron a sol**.
  - All the haematite near home makes about **240 kg of iron, ever** (plus 60 at the start).
- **A modest first base needs about 340 kg of iron.** That's Print Shop 30, airlock 60, intake 40, two solar 30, water 19, Rodwell 40, O₂ 20, lab about 60, dock 20, survey 10, bench 15. The reactor alone is 120 more. **The airlock alone is 4 trips and 3 sols of smelting.**
- **Salvage is finite as well:** debris 6 kg a piece, pallets 25, robot stops.

## 2. How Subnautica does it

- **The start is dense.** In the Safe Shallows, limestone, sandstone, quartz, salt and scrap metal lie every few metres. Your first fabricator trips take a minute, not a hike.
- **One break, one item, and basic pieces are cheap.** A limestone outcrop drops one titanium or copper. Base pieces cost about 2–4 titanium. A scrap-metal sheet turns into 4 titanium at the fabricator ([Shacknews](https://www.shacknews.com/article/149143/where-to-get-titanium-in-subnautica-2)). The basics are never the wall.
- **Big finds are gated by gear.** Large resource deposits can't be broken by hand; you need the Prawn suit's drill arm ([TheGamer](https://www.thegamer.com/subnautica-harvest-large-resource-deposits/)). Below Zero's titanium deposits give up to 16 at once ([wiki](https://subnautica.fandom.com/wiki/Large_Resource_Deposits_(Below_Zero))).
- **Respawning: in the first game, mostly not.** Most players say outcrops don't come back, and some report them returning after days ([Steam](https://steamcommunity.com/app/264710/discussions/0/1742231705660272542), [UW forum](https://forums.unknownworlds.com/discussion/comment/2300558)). Some kinds regenerate for sure, like the shale Sea Treaders kick up. Players do run short of titanium on big bases ([UW forum](https://forums.unknownworlds.com/discussion/comment/2292410)). **Subnautica 2 respawns resources** ([mein-mmo](https://mein-mmo.de/en/subnautica-2-finding-resources-respawn-tips-tricks-you-should-know,1567776/)).
- **The rule:** basics are plentiful and cheap. **Progress is gated by plans and rare materials, not by grinding iron.** You go further for *new* things, not for more of the same.

## 3. What to change (all tunable numbers, no new systems except 3e)

**a. Triple the near field, in clusters.** About 130 loose finds near home instead of 44, laid in **patches of 4–8** (a haematite field, a basalt scatter), so one find leads to the next. Spacing drops to about 40–60 m, and a patch is a few steps between pickups.

**b. Bigger outcrops.** 6–10 chunks instead of 3–5, and haematite outcrops 2× as many near home (20). Near-home iron rises to about 800 kg.

**c. Basic base pieces cost less iron.** Airlock 60 → 25, intake 40 → 20, Print Shop 30 → 20, solar 15 → 10. Machines found out there (Rodwell, reactor, lab) keep their costs: they're the earned things.

**d. Faster smelting.** 40 → 120 kg of ore a sol (60 kg of iron), and the hand-smelt first batch stays. Smelting stops being a wait of several sols.

**e. The weather turns up more (the one new rule).** After a dust storm or a quake, some fresh loose finds lie in the near field: wind strips the dust off, ground shifts. It's Mars-true. It's also Subnautica 2's respawn without a timer, and a reason to go out after a storm. Outcrops stay finite.

**f. Salvage:** debris 6 → 10 kg, and each robot stop's wreckage strips for a good haul (40–80 kg).

**Leave alone:** the far materials (gypsum, clay, magnetite) stay far and fewer. They're the rare ones that pull you out, like Subnautica's deeper materials.

## 4. Order

1. (a), (b), (c), (d) are numbers in `item_field.gd`, `outcrops.gd`, `materials.gd` and `plans.json`, quick to try. Saves: new spot ids are appended, so old saves keep what was taken.
2. (e) needs storms and quakes to scatter finds, a small piece of its own.
3. (f) is numbers.

## 5. Decided and built (6 Dec)

You chose all four, and went further on the smelter: **"if the player has the material, they can build it; no waiting to process."**
- **Rock is iron at once.** Haematite brought into a base (walking in, Stow all, or the hopper) is iron in the store straight away, at 10 kg of rock → 5 kg of iron. Rock that won't fit a full iron store waits and goes in once there's room. **The smelter is retired.** `materials.gd` `to_iron()`.
- **Prints take seconds:** 5–20 real seconds by size (`chapter_one.gd` `print_hours()`). The Print Shop shows "Prints in about 12 s".
- **Cheaper basics:** airlock 25 kg of iron, intake 20, Print Shop 20, solar 10.
- **Denser near field:**
  - 19 patches of loose finds (basalt, haematite, copper, salt) on top of the old spots: 153 near home, was 67;
  - 10 more haematite outcrops and 6 more basalt;
  - every outcrop gives 3 more chunks (6–8).
  - Old saves keep what was taken: the new spots come after the old ones.
- **Weather turns up more.** A cleared dust storm leaves 2 patches, a marsquake 1. They lie 150–600 m from the lander, saved, with at most about 40 left lying at once. The "Storm cleared" toast hints at it (`item_field.gd` `weather_uncovers`).
- **Salvage:** storm debris 10 kg (was 6), robot-stop wreckage 40–80 kg (was 6–30).
- **Test:** `tests/resources_pass_test.gd`.

**Not checked by hand yet:** how the patches look on the ground, and whether the new totals feel right in play.
