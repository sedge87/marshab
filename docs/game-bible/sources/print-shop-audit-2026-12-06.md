# Print Shop audit (6 Dec)

**Why:** the Print Shop offers about 93 plans on sol 1, and most do nothing you can feel. This audit goes through every Print Shop item one by one and gives each a call and, where it fits, a job. Your 6 Dec answers set the frame:
- About 15 basics on sol 1.
- Retire most of the old-sim machines, but keep some as decoration and suggest jobs.
- Decor gives small effects and is found in themed sets.
- Check the old sim before deciding its future.

## 1. What went wrong

1. **Anything missing from `data/plans.json` counts as "brought from Earth"**, so it's known from the start (`chapter_one.gd` `plan_source()` defaults to `"brought"`). 87 catalogue items have no plan entry. When we stripped things back, we gated the *machines* but never touched this default.
2. **Two plans show twice.** Ice Extractor and Regolith Intake are in both `ZONE_STOCK_LABELS` and the catalogue, and `fabricable()` adds both. This is a bug.
3. **The "Lab" rail is really "everything else".** Its 12 tiles are desks, screens, the radio, the EVA station and the site-plan terminal. The real lab machines are gated, so none of them show.

## 2. The old room sim: what it still does

`habitat_sim.gd` runs in Survival and Freedom (`simulation: true`), and 36 scripts read it. It's no longer the survival model; `survival_core.gd` is. But it's still the base's **hub**:
- **It holds things that matter.** Base food and water stores (`food_kg`, `water_l`, the Rodwell), machine wear and spares kits (`habitat_wear.gd`), storms, room lights and temperatures, the room list and the clock (`hours_run`).
- **It overlaps the core here.** Its own air (CO₂/O₂ from recyclers), its own room heat (thermal unit, heaters) and its power-shedding tiers. The core already does all three, and these are the parts section B's machines feed.
- **Some of it is dormant.** The crew-life parts (`habitat_life.gd`) all turn on the crew count: hygiene, fitness, morale, the med bay. The crew are in orbit, so these never fire.

**Recommendation:** keep the sim as the store and clock hub. Later, remove its air, heat and power-tier side and the dormant crew-life side, so there is one survival model: the core. That's its own small job, after the item list is settled. Nothing gets switched off in this pass.

## 3. Calls and the two small decor effects

| Call | Meaning |
|---|---|
| **KEEP** | Works today; plan gating as now |
| **SOL 1** | Works and is known from the start (the ~15 basics) |
| **JOB** | Gets a new, small, felt job (suggested below) |
| **COMFORT** | Decor that makes a room homely (see below); found in a set |
| **PASTIME** | Decor you can use to wind down (see below); found in a set |
| **DECOR** | Looks only; found in a set |
| **MERGE → x** | Folded into another item |
| **RETIRE** | Off the Print Shop (`retired: true`); model and saves still load |

**Comfort (no meter):** a room with **3 or more comfort pieces** is *homely*. Sleeping in a homely room rests you **10 % longer**, on top of Quarters' 1.5×. The build wheel tile says "Comfort", and the room's name on the Base page gets a small home mark. Plain lights, rugs, plants, soft seats and posters count.

**Pastime (no meter):** use one (E) and you wind down for **30 game minutes**. It takes the edge off tiredness (a small rest), **once per sol per piece**. A short sound or animation and a Notes thought now and then ("Lost to the arcade again. Worth it."). You want a few in the base, but it never becomes a chore.

Both effects hook into **rest**, which already exists and is felt. There's no happiness meter and no crew: you're alone, so it's *your* comfort.

**Found sets** (data drives at outposts, wrecks and crates; one drive unlocks a set): **Lounge, Games, Galley, Med bay, Office, Greenhouse, Fittings** (corridor and airlock dressing).

## 4. Every item

### Life support (Print Shop rail: 16)

| Item | Today | Call | Suggested job / note |
|---|---|---|---|
| Ice Extractor | Water from ice | KEEP | Fix the double tile |
| Water Processor | Water loop backbone | SOL 1 | |
| Oxygen Generator | O₂ from water | KEEP | |
| Air Recycler | Old-sim CO₂ only | JOB | **Power saver:** halves the core's life-support draw in this base. Felt on the power bar. Found. |
| Thermal Control Unit | Old-sim heat | JOB | **Heat pump:** the night heating for rooms beyond the core costs half the power. Found. |
| Wall Cabin Heater | Old-sim heat | RETIRE | The thermal unit does this job |
| Portable Utility Heater | Old-sim heat | JOB | **Carry-in heater:** keeps one room warm with no power at all for one night, from a charged cell. Cheap early. |
| Oxygen Reserve | Nothing | MERGE → Air Reserve | |
| Air Reserve Rack | Nothing | JOB | **Air Reserve:** when the base battery dies, the base stays breathable for 12 more hours, and you can top up the suit here. The "reserve before blackout" rule. |
| Sabatier Reactor | Dropped methane chain | RETIRE | |
| Methane Tank | Dropped methane chain | RETIRE | |
| Urine Processor | Old-sim water | MERGE → Toilet | |
| Atmosphere Processor | Outdoor O₂ from CO₂ | KEEP (found) | O₂ without water: slower, but needs no ice |
| Fire Safety Station | Nothing | DECOR | Fittings set |
| Emergency Supply Locker | Nothing | JOB | **Grab locker:** a small locker whose food, water and air bottle can't be used for anything else. A last stash. Safety set. |
| Medical Exam Cot | Dormant crew-life | JOB | Only if harm stays: **rest here heals harm 2× faster**. Med bay set. |
| First Aid Kit | Nothing | JOB | Only if harm stays: **one kit = one injury mended**, carried in the pack |
| Wall First Aid Kit | Nothing | MERGE → First Aid Kit | |
| IV Drip Stand | Nothing | DECOR | Med bay set |
| Crew Vitals Monitor | Nothing | DECOR | Med bay set |
| Surgery Cart | Nothing | DECOR | Med bay set |
| Exam Light | Nothing | DECOR | Med bay set |
| Hull Patch Kit | Mends the hull | SOL 1 | |
| Medical Supply Cabinet | Dormant crew-life | MERGE → First Aid Kit | It becomes where kits are stored |
| Storm Shelter Locker | Shelter room key | KEEP | |

### Power (3)

| Item | Today | Call | Suggested job / note |
|---|---|---|---|
| Solar Array | Charges the battery | SOL 1 | |
| Compact Reactor | 10 kW steady | KEEP (found) | |
| Battery Bank | Nothing | JOB | **+20 kWh** to the base battery. Felt on the power bar's "time to flat". Found. |
| Power Distribution Cabinet | Old-sim tiers | DECOR | Fittings set |

### Food (5)

| Item | Today | Call | Suggested job / note |
|---|---|---|---|
| Grow Tray | Food | KEEP | Food loop F1–F3 decides its final form |
| Large Planter | Greenhouse key | KEEP | |
| Seedling Station | Old-sim food | MERGE → Grow Tray | |
| Nutrient Mixer | Old-sim food | RETIRE | |
| Harvest Cart | Nothing | DECOR | Greenhouse set |
| Regolith Washer | Clears perchlorate | KEEP | |
| Galley Kitchenette | Galley key, no bonus | JOB | **Hot meal:** eating at the galley fills you longer and rests you a little. That gives the Galley its bonus. |
| Galley Freezer | Old-sim food | JOB | **Food store:** raises the base food store cap, like Storage cells do for materials. Galley set. |
| Pantry Cabinet | Nothing | MERGE → Freezer | |
| Galley Bench Unit | Nothing | DECOR | Galley set |
| Coffee Bar | Nothing | PASTIME | Uses 0.3 L of water. Lounge set. |

### Living (33)

| Item | Today | Call | Suggested job / note |
|---|---|---|---|
| Sleep Station | Quarters key | SOL 1 | |
| Personal Locker | Storage | SOL 1 | |
| Task Light | Nothing | COMFORT | Plain light; SOL 1 so new rooms aren't bare |
| Crew Chair | Nothing | COMFORT | SOL 1 |
| Low-Water Shower | Dormant crew-life | JOB | **Wash the dust off:** after EVA, a shower rests you a little. Its grey water goes back to the Water Processor (most of it returns). |
| Vacuum Toilet | Dormant crew-life | JOB | **Water back:** with the toilet, the Water Processor recovers more (the urine processor folds in here). |
| Exercise Station | Dormant fitness | MERGE → Treadmill | |
| Treadmill with Harness | Dormant fitness | JOB | **Workout:** once a sol, exercise before bed and that night's rest lasts longer. Lounge set. |
| Exercise Bike | Dormant fitness | MERGE → Treadmill | |
| Climbing Wall | Dormant fitness | PASTIME | Counts as the workout too. Games set. |
| Utility Rack | General Module's rack | KEEP | Comes with the module; not printable |
| Wall Cabin Heater, Portable Heater | See Life support | | |
| Retro Mars Poster | Nothing | COMFORT | Office set |
| Printed Guitar | Nothing | PASTIME | Merge with the odds & ends Guitar. Play a few chords. |
| Lounge Sofa | Nothing | COMFORT | Lounge set |
| Corner Sofa | Nothing | COMFORT | Lounge set |
| Bean Bag | Nothing | COMFORT | Lounge set |
| Floor Cushions | Nothing | COMFORT | Lounge set |
| Window Seat | Nothing | COMFORT | Lounge set; only by a window |
| Rug | Nothing | COMFORT | Lounge set |
| Plant Wall | Nothing | COMFORT | Uses a little water. Greenhouse set. |
| Arcade Cabinet | Nothing | PASTIME | Games set |
| VR Station | Nothing | PASTIME | Games set |
| Table Football | Nothing | PASTIME | Games set |
| Table Tennis | Nothing | PASTIME | Games set |
| Magnetic Dartboard | Nothing | PASTIME | Games set |
| Games Shelf | Nothing | PASTIME | Games set |
| Movie Screen | Nothing | PASTIME | Lounge set |
| Music Corner | Nothing | PASTIME | **Plays Sunny's drive show or your score in the base.** Lounge set. |
| Telescope | Nothing | JOB | **Sky watch:** at night, it warns of a dust storm a sol ahead and shows when the orbiter passes over. Found alone, not in a set. |
| Bar Stool | Nothing | DECOR | Lounge set |

### Lab (12)

| Item | Today | Call | Suggested job / note |
|---|---|---|---|
| Science Workbench, Microscope, Rock Saw, Spectrometer, Bake-Out Oven | Lab workflows | KEEP | Gated today, so they don't show |
| Sample Storage Cabinet | Holds samples | KEEP | Gate it with the workbench |
| Sample Display Case | Shows your finds | COMFORT | Earned with the first discovery |
| Site Plan Terminal | Draws the base | SOL 1 | Move it to Parts & upkeep |
| EVA Station | Suit air and power | SOL 1 | Move it to Outside |
| Base Radio | Calls orbit | SOL 1 | Move it to Outside |
| Communications Data Rack | Old sim only | MERGE → Base Radio | |
| Mars Survey Board | Nothing | JOB | **Wall map:** your map, finds and beacons on a big screen in the base. Office set. |
| Mission Planning | Nothing | MERGE → Survey Board | |
| Wall Screen | Nothing | JOB | **Base screen:** shows the base page (power, water, food) on the wall. Office set. |
| Whiteboard | Nothing | DECOR | Office set |
| Work Desk | Nothing | COMFORT | Office set |
| Work Desk (clear) | Nothing | MERGE → Work Desk | |
| Portable Work Light | Nothing | MERGE → Task Light | |

### Outside (13)

| Item | Today | Call | Suggested job / note |
|---|---|---|---|
| Airlock | The way out | SOL 1 | |
| Docking Port | HabRover | KEEP | Gate it with the HabRover |
| Regolith Intake | Base regolith | SOL 1 | Fix the double tile |
| Regolith Printer | Old-sim printer | RETIRE | The Print Shop and intake cover it |
| EVA Tool Station | Nothing | MERGE → EVA Station | |
| Suit Rack | Nothing | DECOR | Fittings set (suits hang there; looks only) |
| Suit Service Panel | Nothing | MERGE → EVA Station | |
| Airlock Control Panel | Old sim only | DECOR | Fittings set; or simply comes built into airlocks |
| Dust Grate | Nothing | JOB | **Dust off:** with one in the airlock, suit and gear wear a little slower. Fittings set. |
| Corridor Light Strip | Old-sim light | COMFORT | Fittings set |
| Wayfinding Panel | Nothing | DECOR | Fittings set |
| Utility Conduit | Nothing | DECOR | Fittings set |

### Parts & upkeep (11)

| Item | Today | Call | Suggested job / note |
|---|---|---|---|
| Spares kit | Mends wear | SOL 1 | |
| Suit Locker, Stores Locker | Storage | SOL 1 | |
| Salvage Tub | Salvage store | SOL 1 | |
| Spare Parts Rack | Nothing | JOB | **Spares shelf:** holds spares kits, and repairs nearby take one from it without asking |
| Engineering Bench | Repair bench (`habitat_wear` BENCHES) | KEEP | Gate it (found) |
| Equipment Bench | Suit upgrades | KEEP | |
| Smelter | Iron | KEEP | |
| Trash Compactor | Old-sim waste | RETIRE | Or decor |
| Plastics / Metals / Compost Hopper | Old-sim waste | JOB (one) | Merge into one **Salvage Sorter**: emptying a full salvage tub through it gives +10 % salvage back. The other two retire. |
| Print Shop | Prints | SOL 1 | |

**Not covered here:** odds & ends (the mug, books and so on), outdoor props and lander items. They aren't in the Print Shop; they're placed straight from the builder wheel. Odds & ends could join the sets later.

## 5. What the counts come to

- **Sol 1:** about 17 plans (the SOL 1 rows).
- **Kept or given a job:** about 45 machines over a playthrough.
- **Found in sets:** about 40 decor pieces in seven sets.
- **Merged:** 15 entries fold into others.
- **Retired:** 7.

## 6. Build order (once you've agreed the calls)

1. Fix the double tiles. Add a plan entry for every kept item; `plan_source()` defaults to `"found"`.
2. Retire and merge (the catalogue's `retired` flag, plus save aliases so merged ids map to their survivor).
3. Fix the rail: Lab holds lab machines; site plan, radio and EVA station move.
4. Found sets: a `sets` table in `data/plans.json`, data drives placed at outposts, wrecks and crates.
5. Comfort and pastime: the two small rest hooks.
6. The JOB items, one by one, each a small piece. Phase rundowns before each.
7. Later, on its own: thin the old sim down to stores and clock.

## 6a. Built (6 Dec, steps 1–3 and the menu)

- **The defaults.** `plan_source()` now defaults to "found". `plans.json` lists the sol-1 basics as brought: Survival opens with **20 plans** (it was ~93).
- **Fixes.** The double tiles are gone. 21 items are retired (§4 RETIRE and MERGE rows); the Medical Supply Cabinet stays "later" because a fragment teaches it.
- **`data/print_shop.json`.** Each plan's kind (machine, decor, later, fixture) and its "does" and "why" lines. "Later" plans (the JOB rows) and fixtures aren't listed until their jobs are built.
- **Rails.** Lab holds lab machines only, and decor has its own Decor rail. The site plan terminal, radio and EVA station moved.
- **The menu, Subnautica-style:**
  - each tile shows its cost (red where you're short);
  - hovering a tile shows it in the panel;
  - the panel leads with **What it does** and **Why build one**, then cost chips (icon, amount, what you have);
  - decor says plainly that it doesn't change power, air or water.
- **Not yet built:** found decor sets (decor is invisible in Survival until then), the comfort and pastime hooks, and the JOB items.

## 7. Still open

- **Does harm stay in Survival?** It's on in the rules. If it stays, the med kit, cot and cabinet get jobs. If not, they're all med-bay decor.
- **Any jobs above you don't want?** Or decor you'd rather cut outright?
- **Is 10 % comfort rest enough to notice**, or should it be bigger?
