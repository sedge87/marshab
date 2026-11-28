# NASA technology inspiration register

*A living reference, started 28 Nov 2026 (rebuild brief §36). For each entry: what NASA is really doing, what we take, what we change, and why that makes the game better. "Checked" is the date the status was last confirmed against the linked sources. Statuses change, so re-check before quoting one in game text or marketing.*

**Status words:**
- **Flight-proven:** has worked on another world.
- **Operating:** working now.
- **Built, awaiting flight.**
- **Planned mission.**
- **Ground prototype:** field-tested on Earth.
- **Research concept.**
- **Ours:** fictional extrapolation.

**Priority:**
- **Prototype:** the Pit prototype.
- **Opening:** the first chapter.
- **Later.**
- **Rejected / postponed.**

---

## Robotics and GAR-Y

### RIMFAX: Radar Imager for Mars' Subsurface Experiment (Perseverance)
1. **Who:** FFI (Norway), on NASA's Mars 2020 / JPL.
2. **Status:** **flight-proven / operating** on Mars since 2021. Checked 28 Nov 2026.
3. **What it does:** ground-penetrating radar (150–1200 MHz) that profiles the layers under the rover's path.
4. **Limits:**
   - it sees to about 10 m at best, with 15–30 cm vertical resolution, and how deep depends on the ground;
   - it shows *reflections*, not what caused them;
   - it does not identify minerals or life.
5. **Sources:** [JPL: Perseverance will peer beneath the surface](https://www.jpl.nasa.gov/news/nasas-perseverance-rover-will-peer-beneath-mars-surface/) · [Space Science Reviews paper (2020)](https://link.springer.com/doi/10.1007/s11214-020-00740-4)
6. **We take:** a radar profile along a driven line.
7. **We change:** it is on GAR-Y's mast and the survey sled, and the player picks the line with two stakes. The display is simplified to solid / faint / void, and unreached ground is hatched.
8. **Why it's better:** the player chooses *where* to look, and the result is evidence they interpret. The survey line (`scripts/survey_line.gd`) is already this.
9. **Godot:** existing. Readings come from authored void models plus noise.
10. **Priority: Prototype.**

### DuAxel / Axel: tethered extreme-terrain rover (JPL)
1. **Who:** JPL Robotics.
2. **Status:** **ground prototype.** Mojave field test 2020; awaiting a mission. Checked 28 Nov 2026.
3. **What it does:** one half anchors; the other unspools a tether and rappels down slopes steeper than the ~30° that Curiosity and Perseverance are designed for. The tether carries power and data.
4. **Limits:**
   - a split two-rover design;
   - not flown;
   - it anchors itself.
5. **Sources:** [JPL: this transforming rover can explore the toughest terrain](https://www.jpl.nasa.gov/news/this-transforming-rover-can-explore-the-toughest-terrain) · [PIA24109](https://www.jpl.nasa.gov/images/pia24109-duaxel-undocks-a-tethered-axel-to-explore-a-steep-slope/)
6. **We take:** a robot winching itself on an anchored line.
7. **We change:** GAR-Y clips onto a rope *the Pathfinder* anchored, and winches with a front-bar fitting. There is no split body.
8. **Why it's better:** the human builds the route and the robot uses it, which makes it a true partnership. The route stays in the world.
9. **Godot:** a route edge in GAR-Y's pathfinding graph, a winch animation and a new front fitting asset.
10. **Priority: Prototype.**

### CADRE: Cooperative Autonomous Distributed Robotic Exploration (JPL)
1. **Who:** JPL, for NASA STMD.
2. **Status:** **built, awaiting flight.** Delivered to Intuitive Machines in Feb 2025, to fly on IM-3, which was planned for 2026. Not flown as of the last check (28 Nov 2026).
3. **What it does:** three small lunar rovers that plan and carry out tasks as a team, with little ground input. They map together and decide with their communication links in mind.
4. **Limits:** a lunar tech demo; small rovers; a short mission.
5. **Sources:** [JPL CADRE mission page](https://www.jpl.nasa.gov/missions/cadre) · [NASA: mini rover team packed for lunar journey](https://www.nasa.gov/technology/nasas-mini-rover-team-is-packed-for-lunar-journey)
6. **We take:** task-level autonomy, and behaving sensibly when the link is lost.
7. **We change:** one robot paired with one human. Out of contact, GAR-Y finishes his last task within its limits, then goes back to the last place he had a link.
8. **Why it's better:** separation without contrived blackouts. GAR-Y's behaviour is predictable.
9. **Godot:** a line-of-sight raycast on the heightmap and a task policy in `companion_rover.gd`.
10. **Priority: Prototype.**

### ERNEST: Exploration Rover for Navigating Extreme Sloped Terrain (JPL)
1. **Who:** JPL (internal funding since 2022).
2. **Status:** **ground prototype.** Colorado Desert test in Mar 2026: about 16 miles in about 37 h of driving, mostly autonomous. Checked 28 Nov 2026.
3. **What it does:**
   - active suspension;
   - wheel-walking, obstacle-climbing and sideways driving;
   - autonomy trained with reinforcement learning.
4. **Limits:** a prototype for a possible lunar mission.
5. **Sources:** [NASA/JPL: testing advanced capabilities for Moon and Mars rovers](https://www.jpl.nasa.gov/news/nasa-testing-advanced-capabilities-for-moon-mars-rovers/)
6. **We take:** telling passable ground from unsafe ground; a gait change on hard ground.
7. **We change:** GAR-Y's pathfinding costs (slope, rock, loose ground), and a visible "careful" crawl on rough ground.
8. **Why it's better:** players can read why GAR-Y takes a longer way round.
9. **Godot:** slope and rock costs in the grid search (reuse `rover_route.gd`), plus animation.
10. **Priority: Prototype (costs only).**

### LEMUR / FreeClimber: microspine climbing (JPL)
1. **Who:** JPL Robotics.
2. **Status:** **research.** LEMUR's last reported field test was in Death Valley in 2019; the project has since concluded. FreeClimber is listed "In development". Checked 28 Nov 2026.
3. **What it does:** thousands of small hooks grip rough rock. A 10 kg robot can hang from a single gripper on rough rock.
4. **Limits:** grip depends heavily on the surface; there is no rating for human or rescue loads.
5. **Sources:** [JPL FreeClimber / LEMUR 3](https://www.jpl.nasa.gov/robotics-at-jpl/freeclimber-lemur-3/) · [JPL: for climbing robots the sky's the limit](https://www.jpl.nasa.gov/news/for-climbing-robots-the-skys-the-limit/)
6. **We take:** "the surface decides whether it holds."
7. **We change:** the anchor rules. Bolts only go into competent rock (the hammer test rings). Loose regolith and the undercut lip never take an anchor.
8. **Why it's better:** the rules are readable, so players choose where to anchor instead of finding a set spot.
9. **Godot:** the geology map plus an authored outcrop check, and an anchor placement preview.
10. **Priority: Prototype (rules only, no robot).**

### PROMISE: Polar Rover for Observation, Mapping and In-Situ Exploration
1. **Who:** NASA / JPL, Moon Base programme; Blue Origin delivers.
2. **Status:** **planned mission.** Announced 30 Jun 2026, targeting the lunar south pole, launching late 2028, with an 18-month primary mission. Checked 28 Nov 2026.
3. **What it does:**
   - power from a flight-spare MMRTG (reported);
   - a ~1 m drill, spectrometers, a stereo camera suite, and temperature and radiation sensors;
   - instruments inherited from VIPER (TRIDENT, MSOLO, NIRVSS, NSS).
4. **Limits:**
   - a lunar, car-sized, nuclear-powered rover;
   - **no radar payload has been announced;**
   - the mission is not yet fully defined.
5. **Sources:** [NASA PROMISE](https://www.nasa.gov/mission/promise/) · [Planetary Society: The cost of a PROMISE](https://www.planetary.org/articles/the-cost-of-a-promise-lunar-rover)
6. **We take:** a robot that characterises its surroundings as it goes.
7. **We change:** GAR-Y's terrain map builds up from where he has driven. That comes from PROMISE's attitude, not its payload.
8. **Why it's better:** the map shows what you and GAR-Y have actually learned.
9. **Godot:** a "known ground" layer on the slate map.
10. **Priority: Opening (flavour).** Never say PROMISE carries radar.

### ATHLETE: All-Terrain Hex-Limbed Extra-Terrestrial Explorer (JPL)
1. **Who:** JPL, Human-Robot Systems project (NASA JSC).
2. **Status:** **ground prototype**, never flown.
   - First-generation units 2005; field tests at Dumont Dunes and near Meteor Crater in 2006 (one carried a mock crew cabin).
   - Tri-ATHLETE pallet carriers 2009–10 (D-RATS 2010, with a mock habitat).
   - Top speed about 2 km/h.
   - Checked 28 Nov 2026.
3. **What it does:** a wheel-on-leg robot that walks, rolls, docks to cargo pallets and sets loads down.
4. **Limits:** a prototype; it carries a habitat but does not become one.
5. **Sources:** [JPL ATHLETE](https://www-robotics.jpl.nasa.gov/how-we-do-it/systems/the-athlete-rover/) · [JPL: ATHLETE warms up for high desert run](https://www.jpl.nasa.gov/news/nasas-athlete-warms-up-for-high-desert-run/)
6. **We take:** a legged carrier that places a base core.
7. **We change:** the walker folds into the core and becomes the base. **That part is ours.**
8. **Why it's better:** choosing home is a physical, visible act.
9. **Godot:** existing (`walker.gd`).
10. **Priority: Opening (existing).**

### Ingenuity: Mars helicopter
1. **Who:** JPL.
2. **Status:** **flight-proven, ended.** 72 flights; the last was on 18 Jan 2024 (rotor damage). Checked 28 Nov 2026.
3. **What it does:** powered flight on Mars, used for scouting.
4. **Limits:** short flights; a tech demo.
5. **Sources:** [NASA Ingenuity](https://science.nasa.gov/mission/mars-2020-perseverance/ingenuity-mars-helicopter/)
6. **We take:** scouting from the air.
7. **We change:** —
8. **Why:** it would compete with GAR-Y's scouting job in the first chapter.
9. **Godot:** the drone code exists (A7) and stays parked.
10. **Priority: Postponed.** It comes back only if it does something GAR-Y can't, such as route views over cliffs.

---

## Landing and mission logic

### Lander Vision System / Terrain-Relative Navigation (Mars 2020) and SPLICE
1. **Who:** JPL (LVS); NASA STMD SPLICE (JSC, Goddard, Langley, Draper).
2. **Status:**
   - **LVS: flight-proven.** It steered Perseverance into Jezero on 18 Feb 2021. Map-relative knowledge was under 40 m; the final targeting error was about 5 m against a 60 m requirement.
   - **SPLICE hazard-detection lidar: ground and flight testing.** Helicopter test at KSC in Mar 2025. I found no confirmation of a suborbital test.
   - Checked 28 Nov 2026.
3. **What it does:** a modern lander matches camera images to an onboard map, and lidar picks out rocks and slopes to choose a safe spot in the last seconds.
4. **Limits:** **it sees the surface only.** It can't judge how firm the ground is, find a buried void, or spot ice-cemented ground that a big lander's plume could dig into.
5. **Sources:** [NASA: Terrain-Relative Navigation](https://science.nasa.gov/technology/technology-highlights/terrain-relative-navigation-landing-between-the-hazards) · [NASA: precision landing field test at Kennedy](https://www.nasa.gov/centers-and-facilities/johnson/nasa-advances-precision-landing-technology-with-field-test-at-kennedy/)
6. **We take:** the crew lander handles rocks and slopes by itself.
7. **We change:** the Pathfinder certifies what lies **under** the pad. The beacon is a surveyed reference point and pad sensor (tilt, settlement, local wind), not a crutch the lander needs.
8. **Why it's better:** the player's survey work is the real reason a crew waits on the ground. The landing abort can't be waved away with "just land 200 m over".
9. **Godot:** story logic. The beacon's pad sensors are a small feature.
10. **Priority: Opening (logic) and the rehearsal.**

### InSight: marsquakes
1. **Who:** JPL, CNES, ETH Zurich Marsquake Service.
2. **Status:** **flight-proven, ended.** 1,319 marsquakes detected; the largest was about magnitude 5 (May 2022). Retired 21 Dec 2022. Checked 28 Nov 2026.
3. **What it does:** a seismometer on the surface.
4. **Limits:** one station; most quakes were small.
5. **Sources:** [JPL: NASA retires InSight](https://www.jpl.nasa.gov/news/nasa-retires-insight-mars-lander-mission-after-years-of-science)
6. **We take:** Mars is seismically active.
7. **We change:** one local quake disturbs a lava-tube roof under the plain. **The local event is ours.**
8. **Why it's better:** it gives the rehearsal a reason that is *new*, not "you missed it". Earlier work stays right; the ground changed.
9. **Godot:** one authored event, a fresh pit set piece, and changes between repeat survey lines.
10. **Priority: The rehearsal (not built until agreed).**

---

## Water

### SWIM: Subsurface Water Ice Mapping
1. **Who:** NASA-funded, led by the Planetary Science Institute, managed by JPL.
2. **Status:** **operating research.** Maps from the equator to 60°N; the latest public map was in 2023–24. Checked 28 Nov 2026.
3. **What it does:** combines MRO, Odyssey and MGS data to map buried mid-latitude ice, *to help choose human landing sites*. Ice exposed by fresh impacts, seen by HiRISE, confirms it.
4. **Limits:** from orbit, it gives likelihood, not depth or purity at a specific spot.
5. **Sources:** [NASA: locating ice on Mars with this new map](https://www.nasa.gov/solar-system/nasa-is-locating-ice-on-mars-with-this-new-map/) · [JPL: where should astronauts land? Follow the water](https://www.nasa.gov/centers-and-facilities/jpl/where-should-future-astronauts-land-on-mars-follow-the-water)
6. **We take:** orbital "likely ice" zones, and the need for ground proof.
7. **We change:** the Pathfinder turns likely zones into proven deposits with a survey line and a core.
8. **Why it's better:** proving ice *is* landing preparation. That makes ice-hunting part of the main purpose, not a side chore.
9. **Godot:** existing (`ice_knowledge.gd`, the corer, survey stakes).
10. **Priority: Opening.**

### M-WIP study and the Rodwell
1. **Who:** NASA SMD and HEOMD study (Apr 2016); the Rodwell, a Rodriguez well, from the US Army CRREL.
2. **Status:** **research concept.** Testing a Rodwell under Mars conditions is listed as future work. Checked 28 Nov 2026.
3. **What it does:**
   - The study sized water for human bases (about 100 t over five crews).
   - It found buried glacial ice "may represent the most concentrated source of water". Digging up ice-bearing regolith and heating it was also assessed.
   - A Rodwell drills through the overburden, melts a pool in the ice and pumps it up.
4. **Limits:** concepts only; overburden, power and contamination are open questions.
5. **Sources:** [M-WIP report (NASA NTRS)](https://ntrs.nasa.gov/citations/20160012749) · [NASA Mars ice drilling assessment](https://www.nasa.gov/sites/default/files/atoms/files/mars_ice_drilling_assessment_v6_for_public_release.pdf)
6. **We take:**
   - early on: dig ice-cemented regolith and heat it;
   - later: an ice well at a buried glacier.
7. **We change:**
   - early water: the existing regolith intake, sited on ground you proved is ice-rich, also gives water;
   - later: one ice well at the buried glacier (#16).
8. **Why it's better:** water depends on where you choose to build and on what you proved. There is no separate machine to babysit.
9. **Godot:** the intake gets a water yield by site; the ice well is a later build.
10. **Priority: Opening (intake); Later (ice well).**

### ISS water recovery (ECLSS)
1. **Who:** NASA (ISS).
2. **Status:** **operating.** 98% water recovery shown in June 2023, after the Brine Processor Assembly was added. Checked 28 Nov 2026.
3. **What it does:** recycles urine, sweat and humidity into drinking water.
4. **Limits:** it needs power and maintenance; 2% is still lost.
5. **Sources:** [NASA: water recovery milestone on the ISS](https://www.nasa.gov/missions/station/iss-research/nasa-achieves-water-recovery-milestone-on-international-space-station)
6. **We take:** one person's water mostly recycles.
7. **We change:** the core's life support covers your own water, with no meter. Local water is for the crew, the greenhouse and later propellant.
8. **Why it's better:** it removes a meter chore and gives ice a larger purpose.
9. **Godot:** retire the water-loop pressure in `habitat_sim` during the rebuild.
10. **Priority: Opening.**

### MOXIE (Perseverance)
1. **Who:** MIT, JPL.
2. **Status:** **flight-proven, ended** (2021–23). From memory, not re-checked here: 122 g of O₂ in total.
3. **What it does:** makes oxygen from atmospheric CO₂, not from water.
4. **Limits:** a small demo.
5. **Sources:** to add.
6. **We take:** oxygen can come from the air.
7. **We change:** nothing; it already fits power + hull (the core makes your air).
8. **Why:** —
9. **Godot:** —
10. **Priority: Background.**

---

## Rescue, habitat and construction

### NASA Lunar Rescue System Challenge (South Pole Safety)
1. **Who:** NASA EVA and Human Surface Mobility programme, on HeroX (CoECI).
2. **Status:** **design challenge**; submissions closed 23 Jan 2025. Checked 28 Nov 2026 (the winners were not looked up).
3. **What it does:** sought ways for one crewmember to move an incapacitated, suited partner (up to 755 lb Earth weight) about 2 km on the Moon without a rover.
4. **Limits:** lunar; designs only; a human doing the pulling.
5. **Sources:** [NASA: Lunar Rescue System Challenge](https://www.nasa.gov/directorates/stmd/prizes-challenges-crowdsourcing-program/center-of-excellence-for-collaborative-innovation-coeci/coeci-news/nasas-lunar-rescue-system-challenge-supports-astronaut-safety/)
6. **We take:** how heavy a suited body is, and the need for a sled or harness.
7. **We change:** GAR-Y does the pulling in Mars gravity:
   - he drags a sled on gentle ground (up to about 12°);
   - steeper ground needs an anchor and winch;
   - vertical rescue only on rescue-rated routes.
8. **Why it's better:** rescue has visible, learnable limits, not an unlimited safety net.
9. **Godot:** a reachability check before the rescue starts; a rescue sled asset later.
10. **Priority: Prototype (rule); Opening (asset).**

### CHAPEA: Crew Health and Performance Exploration Analog
1. **Who:** NASA JSC.
2. **Status:** **operating analog.** Mission 1 ended 6 Jul 2024; mission 2 ran from 19 Oct 2025 to 31 Oct 2026 (378 days; the end date is from a NASA article). Checked 28 Nov 2026.
3. **What it does:** a crew of four lives in 3D-printed Mars Dune Alpha, with simulated Marswalks, robot operations, maintenance, crops and comms delays (mission 2 included a two-week blackout).
4. **Limits:** on Earth; a fixed habitat.
5. **Sources:** [NASA CHAPEA mission 2](https://www.nasa.gov/missions/analog-field-testing/chapea/chapea-mission-2/)
6. **We take:** room roles, routines and maintenance as work.
7. **We change:** a habitat grown by the player, for five incoming crew.
8. **Why it's better:** "is the hab ready for five?" is a goal you can actually read.
9. **Godot:** existing rooms.
10. **Priority: Later.**

### MMPACT: Moon-to-Mars Planetary Autonomous Construction Technology
1. **Who:** NASA MSFC, Game Changing Development; ICON (Olympus).
2. **Status:** **research and development.** ICON presented to the National Academies in Aug 2025; the current 2026 status is not confirmed. Checked 28 Nov 2026.
3. **What it does:** printing and building with local regolith (laser and microwave approaches; landing pad designs).
4. **Limits:** not demonstrated off Earth. Printed regolith is a **shield, not a pressure vessel.**
5. **Sources:** [NASA: construction technology for Moon and Mars](https://www.nasa.gov/directorates/stmd/nasa-enables-construction-technology-for-moon-and-mars-exploration/)
6. **We take:** robots build protective shells from regolith.
7. **We change:** inflatable liners hold the air; printed shells protect them (existing design).
8. **Why it's better:** the base grows from Mars itself, without hauling chores.
9. **Godot:** existing (Print Shop, regolith rooms).
10. **Priority: Later.**

---

## Rejected or postponed

### QuERI: Quantitative Elemental Reconnaissance Instrument (handheld XRF)
1. **Who:** NASA Goddard (it grew out of the NICER X-ray source).
2. **Status:** **research concept.** Flight status not found. Checked 28 Nov 2026.
3. **What it does:** handheld XRF to sort lunar samples by elements from Na to Zn.
4. **Limits:** handheld XRF struggles with light elements such as Mg and Na. It gives elements, not minerals or biology.
5. **Sources:** [NASA HEASARC: XRF and XRD spinoffs](https://heasarc.gsfc.nasa.gov/docs/nicer/technology/spinoffs/materials-analysis.html)
6. **We take:** nothing for chapter one.
7. **We change:** —
8. **Why:** it would add a separate scan step that overlaps the Lab and GAR-Y. If it comes back, it is an XRF window built into the corer that gives element hints only.
9. **Godot:** —
10. **Priority: Rejected for chapter one.**
