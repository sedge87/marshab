# Outpost One: Phase 0 assessment and first prototype

> **1 Dec 2026: §2 (the first hour) is replaced by `docs/silent-outposts.md` §9.** The pit loop (§3), GAR-Y's spec (§4), ropes (§6) and the rehearsal ideas (§9) still stand where they don't disagree with it.

*28 Nov 2026. Measured against the Master Rebuild Brief (27 Nov). Approved by the user on 28 Nov as the direction for the rebuild. This is an assessment only: no code, assets, terrain or missions have been changed. Where this doc disagrees with an older design doc about the opening, GAR-Y, kit, water or the rehearsal, this doc wins until the rebuild docs replace it. Real-technology claims are in `docs/nasa-technology-inspiration.md`.*

---

## Context

The brief asks for a critical audit of the real project and a redesign proposal before any rebuild starts.

**The most important finding comes first. The `Documents\MarsHabitat` folder is not the current game.**

- `Documents\MarsHabitat` is on branch `implementing-gameplay-loop`.
  - That branch is v0.3.0 (3 Nov) plus five design-doc commits.
  - It also holds someone else's uncommitted work:
    - `project.godot` now launches `scenes/rock_sampling_test.tscn`;
    - there are music-palette changes;
    - `CODEX_INTERIOR_HANDOFF/` and `trailer*/` have been deleted.
- The live game is at **`Documents\MarsHabitat-revamp`**, branch `survival-revamp`.
  - It is 297 commits ahead of main; the latest commit is 26 Nov.
  - It holds the opening slice (chunks 1–4), terrain B2/B5, vehicles, power + hull, the EVA station and save v3.
- Everything below is about **MarsHabitat-revamp**. A first pass that read the stale folder was thrown away.

The labels below follow brief §46:
- **Verified** = I read the code and a headless test covers it.
- **Built** = the code exists, but nobody has hand-played it.
- **Stand-in** = it works, but with a placeholder model or numbers.
- **Doc-only** = described in a design doc, with no code.
- **Brief** = new in this brief.

Nothing has been hand-played to the end. Every chunk commit says "not hand-played". The 24 Nov playtest fixes show that parts of chunk 1 were played.

---

## 1. Current project audit

### 1a. Worth keeping (the foundations are good)

| Feature | Status | Evidence | Verdict |
|---|---|---|---|
| Lope and Mars movement | Built (since 11 Nov, players liked it) | `scripts/player.gd`: `_lope`, `_bound`, flow levels, gravity 5.5 | **Keep.** This is the best "feel" asset in the project. |
| Survey line (two stakes, GAR-Y drives the profile, reads solid/faint/void, unreached ground hatched) | Verified | `scripts/survey_line.gd`; `opening_slice_test.gd` | **Keep and promote** to the core science mechanic (§5). It is already a game version of RIMFAX. |
| Hand corer, stroke by stroke | Verified | `scripts/hand_corer.gd` (431 lines) | Keep. Fold the scoop into it. |
| GAR-Y radial orders (hold G) | Verified | `scripts/gar_y_orders.gd`, `companion_rover.gd: available_orders()` (l.997) | Keep the interaction; rebuild what sits behind it (§4). |
| GAR-Y personality: moods, eyes, naps, the snag meeting, airlock self-cycling | Built | `companion_rover.gd: _think`, `MOODS`, `_start_trip` (l.1748) | Keep. |
| Power + hull life support, seam leaks | Built | `scripts/survival_core.gd`, `module_leak.gd` | Keep. It matches "work, don't watch meters". |
| Walker 1: deck ride, deck screen readings, kneel and fold into the core | Built | `walker.gd` (1554), `walker_deck.gd:165–171` | Keep. The deck readings currently feed nothing (§2). |
| Site plan, regolith-paid rooms, store caps | Built | `build_controller.gd` (7379), `stores.gd:12–13` | Keep. |
| Print Shop with an output drawer, ore to iron | Verified | `fabricator.gd`, `chapter_one.gd HAND` | Keep. It is the right place to make rope, anchors and upgrades. |
| EVA station: your kit plus GAR-Y's fittings, applied at the airlock | Verified | `eva_station_screen.gd`, `chunk_three.gd` (l.42–43) | Keep. It is the natural loadout screen for expeditions. |
| Suit: air against the way home (the wrist ring) | Built | `suit.gd` (MARGIN 1.6), `wrist_pad.gd` | Keep. It is already the return-margin decision. |
| Saves v3: named files, 5 backups, slice state included | Verified | `scripts/saves.gd` | Keep, but it has gaps (below). |
| Region: 6.14 × 6.14 km, Terrain3D, 3 caves, 164 anchors | Built | `assets/terrain/test_region/region.json` (size 3072, spacing 2.0) | Keep the 6 km map. Reject the 12 km in `systems-and-items.md` §9.2. |
| B5 sculpt tools (land delta format, sculpt scene) | Built, **never used** | `tools/sculpt_region.gd`, `land_delta.gd`; `data/region_sculpt.landdelta` does not exist | The prototype is the first use. |
| Vehicle recovery | Verified | `crew_rover.gd`, `vehicle_recovery_test.gd` | Keep. It is out of scope for the first chapter. |
| Crew calls: radio script format with replies, voiced through chunk 3 | Built | `radio.gd`, `data/radio/slice/*.txt`, `crew_presence.gd` | Keep the system. Rewrite most of the content. |
| Lab, discoveries (29), leads, Journal | Built, **unused by the slice** | `samples.gd`, `lab_screen.gd`, `data/discoveries.json` | **Reconnect it.** It is the missing "Understand → go further" link. |

### 1b. Weak foundations (these block the brief)

1. **GAR-Y has no outdoor pathfinding.**
   - He steers in a straight line with `move_and_slide` (`companion_rover.gd` l.274–300).
   - He teleports to you once he is more than 70 m away (l.322–326).
   - He gives up after 2 s stuck.
   - There is no navmesh, and no `NavigationLink3D` anywhere.
   - **Separation, investigation, winch routes and physical rescue cannot work on this.** This is the number one technical dependency.
2. **GAR-Y has no battery.** "charging N%" is a cosmetic display tied to the clock. He also has **no comms or line-of-sight model**; the only limits are fixed 30 and 60 m checks.
3. **The rescue is a cutscene.**
   - It places GAR-Y along a line and fast-forwards 1.5–20 h (`gar_y_rescue.gd: _gary_at` l.198).
   - Reachability, slope and towing limits are never checked.
   - The Collapse pit fall in chunk 2 "rescues" you out of a 10 m hole that GAR-Y cannot get into. The 15 Nov landmark review already flagged this.
4. **There are no ropes, anchors, winch, stake trails or route persistence at all.**
   - `region.json` has `kit_places` (rope at the pit) that no script reads.
   - `traversal.md` phases 3–5 are doc-only.
5. **Gravity is inconsistent.** GAR-Y falls at Godot's default 9.8 (l.297), the player at 5.5, and real Mars is 3.71.
6. **GAR-Y's position and task are not saved** (`export_state` l.1370). He respawns near you.
7. **Some outputs feed nothing:**
   - the wind logger's traces;
   - the walker deck's site readings;
   - the radar head fitting, which is cosmetic (the reading is `_ice_richness_at_point` plus noise).
   - Several "science" actions are flavour with no decision behind them.
8. **The scoop does nothing.** "Field repair kit" is a placeholder box.

### 1c. Finish before the redesign (small, cheap, removes risk)

1. **Pick a baseline.** Tag `survival-revamp` as `v0.4-slice` and branch the rebuild from it. Leave the stale `implementing-gameplay-loop` folder and its uncommitted work alone.
2. **Commit the ~50 untracked `.uid` files** in the revamp worktree.
3. **Fix the pallet 6 data bug.** `data/cargo_manifest.json` has no `name_v3`/`holds_v3`, so the Cargo page says "Print Shop" for the survey sled.
4. **Gravity:** use one constant for GAR-Y and the player.
5. **Save GAR-Y's position, task and staying state.**
6. ~~Hand-play chunks 1–4 once, timed.~~ **Baseline from the user's play (28 Nov): over an hour of walking back and forth, and 5–10 minutes of decisions, and even those only if you know what you're supposed to be doing.** That's more than 85% walking, worse than my estimate from the code (about 8–10 km, over 60%). No replay is needed.
7. **Do not build chunk 5.** Its cause is being re-decided (§9).

### 1d. Retire or replace

These pieces of the opening go:
- storm-scattered pallets 1–3 and 6;
- the snag rescue as GAR-Y's introduction;
- Walker 1 stalled for want of a power module;
- the sheared beacon connector;
- the leaning pad mast;
- "Call Castle: I'm ready" refused without the sled;
- the beacon carried on the hitch;
- the logger as a kit slot.

The docs to retire are `companion-rover.md`, `equipment-audit.md`, `moment-to-moment-gameplay.md` and `gameplay-loop-brief.md`, all stale October docs. 19 doc conflicts were found. The biggest three:
1. The beacon is "fried and re-sited by the Heart" (`pillars.md:121`, master-design §7) in some docs; in others it is "working, moved to the bench" (opening-slice).
2. Resupply: "no resupply" versus every 25 sols.
3. GAR-Y "doesn't ferry" versus "hauls bulk".

---

## 2. Why the current opening doesn't work, and a stronger first hour

**The diagnosis, from the code (`opening_slice.gd` BEATS/FREE_BEATS, 32 steps to `beacon_lit`):**
- **About 11 of the 32 steps are fetch, carry or tow.** Another 5–6 are "go to X and stand there". Another 6 are hold-E timers.
- **The real decisions are few:**
  - where home goes (the readings have no consequence);
  - where the stakes go (this is the good one);
  - which crossing;
  - where the logger stands (no consequence);
  - the Quarters size.
- **Guidance is heavily marker-driven.** Pallets go on the map and compass; there are 11 hint cards, Today thoughts that are instructions, and stall hints at 180 s.
- **The mission starts out broken:**
  - the storm scattered the cargo;
  - GAR-Y is snagged;
  - the walker is stalled;
  - the connector is sheared;
  - the mast leans;
  - the crew lander has "no diversion" because of a leak.

  That contradicts brief §4.
- **The Sunbeam moment happens twice, and too early.** The sol-2 pad hold ("Thursday's off. We hold.") fires before you have built anything. Chunk 5 then plans a second hold, caused by *the same void*. The brief is right: the hold must come after you have invested in the place. **I recommend cutting the sol-2 hold completely,** so the void reveal is used once, at the rehearsal.

**Proposed first hour.** The mission is proceeding normally, and every step is a decision, not a fetch.

| Minutes | What happens | Mechanics taught (and reused for the whole game) |
|---|---|---|
| 0–3 | Touchdown and the slate. Step out. GAR-Y unfolds from his lander cradle (the existing `set_fold`) and does a first lap, mapping the area round the lander as he goes. Castle has one line, then quiet. Walker 1 stands ready beside the cargo lander. | Lope; GAR-Y's follow; the map fills in from what GAR-Y and you have seen. |
| 3–15 | **Choose home.** Three natural candidate areas are visible within about 400 m: a sunny flat by the channel, a sheltered lee under a wrinkle ridge, and a higher, firmer bench. You walk them, and GAR-Y runs a **survey line** on any spot you pick (the same mechanic as the pad survey). One candidate has a hidden soft patch. The walker deck readings now **matter**: they set solar yield, how fast dust settles, the regolith intake rate and how far ice is. | Survey line; reading a profile; trade-offs. |
| 15–25 | The walker kneels and folds. The fit-out is one placement pass (the existing kit box, without the gating). Plan the Quarters, take the helmet off, and Castle asks "what's the view like?" This moment is earned by a choice the player made. | Site plan; power + hull. |
| 25–60 | **Free.** From the core window and the ridge you can see three leads, with no markers: dawn frost glinting in **Frost hollow**, banded walls in the **Dry channel**, and the dark mouth of the **Collapse pit**. The crew remark on what you mention, not what they want. Each place teaches a different verb (§3, §6). | Notice; investigate; rope; core; return margin. |

- **Cargo:** precision-landed cargo stands as a short row of pallets on legs beside the cargo lander. No hunt. Materials still come from the land (hematite, regolith) and from stripping empty pallets, which the code already supports.

---

## 3. The core loop: a 15-minute expedition to the Collapse pit

The expedition assumes:
- the base exists;
- the Print Shop has made one **line kit** (30 m rope and 3 anchors);
- GAR-Y has his winch front fitting.

1. **Leave (0:00).**
   - **Do:** at the EVA station, put the line kit in your kit and the winch on GAR-Y, then step out.
   - **Why it's fun:** a quick loadout decision. It is the one thing that changes the trip.
2. **Notice (1:00).**
   - **Do:** about 600 m out, from the channel rim, you see a dark gap and a dust skirt. Aim and tap G: GAR-Y goes ahead to look. His lamp and mast swing to the rim and a slate pin drops: "Sharp edge, drop about 10 m, rim overhangs."
   - **Why:** you spotted it and he extended your reach. Both directions of discovery are used.
3. **Investigate (3:00).**
   - **Do:** stake a survey line along the lip. The profile shows **undercut**: the lip is hollow for 2–3 m. The other side of the lip reads solid.
   - **Why:** a safety judgement you make from evidence. The next step depends on it.
4. **Decide the anchor (5:00).**
   - **Do:** on the solid side, find rock. The hammer test gives **rings** (bedrock, anchor here) or **thuds** (loose, no). The anchor goes anywhere valid, not on prescribed spots. Validity is visible: exposed layered rock, within rope length of the shelf.
   - **Why:** readable rules and player choice. No "the one correct dot".
5. **Rig and descend (6:30).**
   - **Do:** hold E to set the bolt; a short animation the first time, about 1 s after that. Then rappel to a 6 m shelf (scripted). GAR-Y clips on and winches down on the same line.
   - **Why:** the first time is satisfying, repeats are quick, and the route now exists.
6. **Separate (8:00).**
   - **Do:** a low tube mouth runs off the shelf: too tight and loose for you, fine for GAR-Y. Send him in. His radar profile runs up the tube; the link drops after 40 m (line of sight). He follows his last instruction, profiles 60 m, and comes back to the last spot with a link.
   - **Why:** real separation, a predictable autonomy policy, and he does what you can't.
7. **Understand (10:00).**
   - **Do:** while he's in, core the pale band in the shelf wall (a hand corer stroke game). Back home the Lab reads it as an **ice-cemented layer at 6 m**. GAR-Y's profile shows that **the tube carries on north-east, under the plain.**
   - **Why:** two pieces of evidence that add up. A small result (ice) and a question you can't answer yet (where does the tube go?).
8. **Return (12:00).**
   - **Do:** ascend (scripted). The wrist ring says you're inside margin. Lope home.
   - **Why:** the return-margin decision you've been making all along.
9. **Improve (15:00).**
   - **Do:** the Lab result puts a lead on the map (the existing `discoveries.json` lead mechanic). The ice-cemented layer counts as a proven deposit toward crew readiness. Kai and Tamsin want to know where the tube goes, which unlocks the Print Shop's **relay stakes**: next trip GAR-Y keeps his link deep in the tube. The rope route stays on the map, and GAR-Y paths through it from now on.
   - **Why:** the world keeps the mark. The next trip is shorter and goes further.

**Why it holds up on repeat:**
- the same 4 verbs (survey line, hammer test, rig, core) meet different ground;
- anchors are placed by rules, not by points;
- GAR-Y's separation varies with the terrain's line of sight;
- results point to new places.

**The checklist-creep guard:** no investigation *requires* all of the tools.
- At the Frost hollow, a core alone is enough.
- At the Dry channel, reading the layers by eye from a rope is enough.
- At the pit, the survey line plus GAR-Y's run decides it.

---

## 4. GAR-Y specification

**Body.**
- **Keep the current model for now:** six wheels, collider 0.9 × 1.0 × 0.52 m, arm, mast.
- **Challenge, rescue physics.** NASA's lunar rescue challenge sets a suited crewmember at up to 755 lb (Earth weight). On Mars a suited Pathfinder is roughly 150–180 kg of mass, about 600 N of weight. A rover of about 70 kg on regolith gets very roughly 0.5 × its weight in drawbar pull, about 130 N: enough to tow a sled on the flat, not up slopes.
- **So the rule:**
  - GAR-Y drags a rescue sled on ground up to about 12°;
  - on anything steeper he must **anchor and winch**;
  - vertical recovery only works on routes rated for rescue (double anchor).
- That gives a visible, learnable rescue limit. It also argues for a heavier GAR-Y, about 150 kg and about 1.2 m long, *once the prototype proves the role*. No model change yet.

**States and commands.** Keep hold-G radial; add a quick aim-and-tap.

| Input | Behaviour |
|---|---|
| Nothing | **Accompany**: path-following 3–6 m off your shoulder, keeping out of your line of sight. No more 90 s escort timer: following is the default outdoors. |
| Aim + tap G | **Investigate there**: he goes, looks with the lamp and mast, and drops an *observation pin* saying what his sensors saw: edge, drop, slope, loose ground, radar return. Never an interpretation. |
| Hold G radial | Stay or hold here · Come (regroup) · Survey line · Clip to the route · Home. Context options: Tow, Winch. |
| Automatic | **Emergency**: an SOS from the suit, or a collapse he can detect. He only acts if he can physically reach you. |

**Navigation (the number one dependency).**
- **Reuse `rover_route.gd`'s `AStarGrid2D`** (already slope- and rock-costed for the crew rover), at a 2 m cell in a moving window of about 250 m round GAR-Y, with local steering on top.
- **Rope routes are graph edges** between otherwise separate cells.
- The 70 m teleport goes. It survives only as a logged safety net: off-screen and stuck for more than 20 s. Pathfinding failures are bugs, not drama (brief §18).
- I recommend this over a runtime navmesh bake through Terrain3D because it is lighter and already proven in this code.

**Energy.**
- A real battery: about 6 game hours of driving, with solar trickle by day.
- Winching, towing and radar cost extra.
- Shown on his body (a status light) and on the slate. Low charge sends him to Regroup, and he says so.

**Comms.**
- Line of sight is a raycast against the heightmap. Caves and the pit floor break it.
- Out of contact he finishes his last task within its limits, then returns to the last point he had a link.
- Printed **relay stakes** (an upgrade) extend it. No scripted blackouts.

**Diegetic marking.**
- The lamp points at the feature, the mast swivels, and he drops a slate pin.
- He flags *changes* between repeat surveys of the same line. This becomes the rehearsal clue (§9).
- He doesn't constantly announce things; observations reach the slate quietly.

**Physical help.**
- Hitch: one load (existing).
- Winch on the front bar: the "winch later" slot already exists.
- Stabilising a load during repairs.
- He doesn't ferry bulk; hauler carts do that later. This settles the pillars versus systems-and-items conflict in favour of pillars.

**Upgrades** (each adds a new use; none restores a missing basic):
- deeper radar (sled mode, existing);
- magnetometer layer;
- relay stakes;
- a bigger battery;
- a second arm for sampling where you can't go.

---

## 5. Equipment audit: the smallest loadout

| Slot | Tool | Decision |
|---|---|---|
| 1 | **Field hammer** (hammer, pry and anchor driver in one; your 28 Nov suggestion) | Keep it as one tool for all hand work. The head chips samples and tests rock (rings or thuds). The pick end levers and prises (the existing sunk-foot lever and panel access). The handle drives anchor bolts. Repairs stay as contextual E actions done with it, with diagnosis, not bolt-turning. This replaces the multitool. **My view: merge them.** It is real practice: the Apollo geology hammer was also used to drive core tubes. It frees a slot and gives one familiar tool for all hand work. |
| 2 | **Corer** | Keep. **Absorb the scoop** as its regolith shoe (the scoop does nothing today). |
| 3 | **Stakes** | Keep. Survey-line ends, and later trail markers (traversal phase 3). |
| 4 | **Line kit** (rope plus anchors) | New. Carried when you choose to; it is the one expedition-specific item. |
| — | Wind logger | **Cut as a kit tool.** Its output fed nothing. Weather readings become a placeable station later, or GAR-Y's mast. |
| — | Handheld analyser (QuERI-style) | **Reject for chapter one.** It would duplicate the Lab and GAR-Y's role and add a scan step. Earliest return: an XRF window built into the corer, as an upgrade, giving only elemental hints. |
| — | Multitool | **Merged into the field hammer.** No separate model or slot. The patch kit stays a consumable. |
| Suit | Lamp, comms, nav, slate, wrist ring | No slots (already true). |

**What GAR-Y automates:** walking survey lines, profiling, reaching tight or unsafe places, winching. **What stays with you:** choosing the line, judging the rock, coring, deciding.

---

## 6. Terrain and traversal: the first permanent rope route

**Minimal rope system:**
- **Route record** (`MHRoutes`, saved):
  - top and bottom points, anchors, and length;
  - a state from *identified* → *rigged* → *usable by GAR-Y* (automatic when the slope and length fit his winch);
  - a separate rating, **rescue-rated**, requiring a second anchor.
- **Anchor validity, readable:**
  - the surface is rock in `geology.png`, or a sculpted outcrop;
  - you're within 1.5 m of the edge;
  - the drop is no more than the rope's 30 m;
  - the hammer test says *rings*.
  - The ghost turns green or red.
- **Moving on the rope:**
  - the Pathfinder: a scripted rappel and ascend;
  - GAR-Y: clips on, a winch animation, then pathfinding continues on the far side;
  - both use the same graph edge.
- Top-down and bottom-up differ: from below you can only rig if a route already exists, or with a scramble line within 25°.

**First landmarks to adapt** (the rest stay as they are; no full rebuild):
1. **Collapse pit (#7)** (-1050, 1340), the rope prototype. Using the first B5 sculpt, add:
   - a 6 m shelf;
   - a solid side with rock and an undercut side;
   - a tube mouth that GAR-Y can enter.
   - An undercut can't be made from a heightmap, so use a mesh overlay, the method `caves.gd` already uses.
2. **Dry channel (#3)**: the natural alternative.
   - The 14 m banks with their two crossings (145–250 m away) versus a rope shortcut down the bank.
   - Add the tributaries from the landmark review.
   - This is the first "long walk or quick rope" choice.
3. **Home plain (#1)**: author the three home candidates and the hidden soft patch.
4. **Frost hollow (#2)**: keep. Ice by corer only, as the counterweight trip with no rope.
5. Later: **Far mesa (#14)**, a 58 m face, the first big route (with two-rope stages). Make the **Yardang maze (#12)** knobby, per the review.

---

## 7. Habitat progression (the smallest set for the first chapter)

| Room or upgrade | What it changes outside |
|---|---|
| **Core + Quarters** (start) | Shelter, sleep, a save point. |
| **Print Shop** (start, in the core) | Prints line kits, anchors, stakes, relay stakes and GAR-Y fittings. It **is** the progression bench. |
| **Lab** (the first real build) | Turns samples into findings that put **leads on the map**. Reconnects the existing `samples.gd`, `lab_screen.gd` and discoveries. |
| **Water from proven ice** (replaces the ice extractor, see "Water" below) | Early on, the existing regolith intake sited on ice-rich ground. Later, an ice well at the buried glacier. |
| **Suit-port airlock** | Faster in and out, more trips per sol. |
| Garage | Later. It comes with the buggy, not in the first chapter. |

**Water (your 28 Nov question): change it.** The ice extractor as built has two problems:
- After the first placement it is a water meter to keep up, which goes against power + hull, "no stores to top up".
- It is a short walk-and-place step that gives exploration no lasting reason.

**How NASA hopes to get water on Mars** (sources in the NASA register):
- **Buried mid-latitude ice is the main hope.** The Subsurface Water Ice Mapping project (SWIM) maps it from orbit *so that human landing sites can be chosen near it*. A crew still needs **ground truth**: depth, purity, overburden.
- The joint NASA/ESA Mars water ISRU study (M-WIP, 2016) compared mining ice deposits with baking water out of hydrated minerals in regolith. **Ice won by a wide margin.** Regolith with ice in it, dug and heated, was a workable option. For thick, clean glacier ice, the **Rodriguez well (Rodwell)** used at the South Pole was considered.
- MOXIE (Perseverance, 2021–23) made oxygen from CO₂, not water. Pulling water from the air yields very little.
- Life support recycles most water. The ISS recovers about 98% (NASA, 2023).

**What that means for the game: proving ice is the Pathfinder's real job.** It is literally landing-site certification, and it uses the survey line and corer you already have. The extraction machine is the dull part, so it should cost a decision, not upkeep.

1. **Your own water is recycled by the core,** with no meter. Thirst stays only as the suit drink bag on long trips (pillars).
2. **Early water reuses the regolith intake you already have.** Site it on ground *you proved* is ice-rich, and its 150 kg/sol of regolith also yields water, more for a better core. No new machine type. Base build radius is 60 m and Frost hollow is about 700 m from home, so this creates a **real trade-off when choosing home**: sunny and firm, or near ice. It also gives a reason for a second walker or outpost at Frost hollow.
3. **Later: an ice well at the buried glacier (#16).** A one-off build after you prove thick clean ice (radar plus a deep core). It gives a large yield for the greenhouse, the five crew and eventually propellant. It is the range reward of chapter two.
4. **Local water is for the crew, the greenhouse and later propellant, not for your survival.** So every ice proof counts toward crew readiness (Joseph) and the life thread (Kai).

**Cost:** retire the separate ice extractor, the `habitat_sim` water-loop pressure and the chapter-one water step in the rebuild. Keep the code until it is replaced.

**Rule:** a plan comes from a discovery or a crew request, and the price is materials only. No plan plus core upgrade plus cartridge plus kit chains. The A3 core-upgrade layer goes.

---

## 8. NASA register

*Summary only. Statuses, limits and sources are in `docs/nasa-technology-inspiration.md` (checked 28 Nov 2026).*

| Technology | Real status | Take | Change or extrapolate | Priority |
|---|---|---|---|---|
| **RIMFAX** (Perseverance) | Operating on Mars since 2021. Ground-penetrating radar to about 10 m at most, with 15–30 cm vertical resolution | Profiles of layers and gaps along a drive | GAR-Y's mast radar and survey line. It shows *returns*, not causes. | **Prototype** |
| **DuAxel / Axel** (JPL) ✔ | Technology demo; Mojave field test 2020, anchored, rappelling a tethered rover down slopes steeper than Curiosity's 30°. Awaiting a mission | Anchor, then a winch descent on a tether | GAR-Y uses *your* rope, not his own split body | **Prototype** |
| **CADRE** (JPL) ✔ | Rovers delivered to Intuitive Machines Feb 2025; to fly on IM-3, planned for 2026, not yet flown | Task-level autonomy; comms-aware behaviour | One partner, not a swarm; the line-of-sight policy | **Prototype** |
| **LEMUR / microspines** | Lab and field research | Rock grip depends on the surface | The anchor validity rules | Prototype (rules only) |
| **SPLICE / Lander Vision System** ✔ | TRN flew on Mars 2020 (2021). Hazard-detection lidar helicopter test, Mar 2025; suborbital test not confirmed | A modern lander sees **surface** hazards on its own | That is the argument *for* surface work: no lander sensor sees **under** the ground | **Story logic** |
| **PROMISE** ✔ | Announced 30 Jun 2026; lunar south pole; late 2028; RTG; drill, spectrometers, cameras. **No radar** | A rover mapping and characterising as it goes | GAR-Y's attitude, not his payload. Never claim it has radar | Opening (flavour) |
| **NASA Lunar Rescue Challenge** ✔ | HeroX design challenge, closed Jan 2025: move a crewmember up to 755 lb about 2 km without a rover | Sled and harness constraints | Mars gravity; a robot doing the pulling, not a crewmate | Opening |
| **ATHLETE** | JPL prototypes, never flown | A legged cargo walker | Folding into a base is ours | Keep (existing) |
| **QuERI** ✔ | Goddard handheld XRF concept for the Moon, Na to Zn; flight status not found | Quick elemental triage | — | **Reject for now** |
| **Ingenuity** | 72 flights; ended Jan 2024 | Aerial scouting | — | **Postpone** the drone |
| **MMPACT, CHAPEA** | Research; CHAPEA mission 1 completed 2024 | Regolith shells; the human factors of a habitat | Liner plus shell (existing) | Later |

---

## 9. The landing rehearsal (Sunbeam)

**Challenges to the current logic:**
1. **The crew lander's "one descent, no diversion" leak** is a contrived early fault. Replace it with a normal margin. A heavy crew lander can shift its touchdown a few hundred metres, but must land **within walking distance of the hab** (Joseph's rule). So every alternative site needs the same ground proof.
2. **Why the surface Pathfinder matters:** terrain-relative navigation and hazard lidar clear rocks and slopes, but cannot see **under** the ground: a void, a weak roof, ice-cemented ground under a 20 t lander's plume. **Only ground truth certifies bearing.** This is credible and it is our whole job.
3. **The beacon's role:**
   - a surveyed reference point;
   - pad sensors (tilt, settlement, local wind);
   - live telemetry for the rehearsal.
   - Not a crutch for "the crew can't land without it". Its old story ("fried by the Heart") retires.
4. **Orbit time:** a vehicle for the trip to Mars carries months of margin. The hold is about *the window and the friends*, not starvation. Say so; don't fake urgency.
5. **The reveal must not be the same void twice,** and must not be "your first survey was too shallow" (brief §41).

**Alternatives:**

| | Cause | How you find out | Strength | Weakness |
|---|---|---|---|---|
| **A (recommended)** | **A marsquake disturbs a lava-tube roof** under the plain. InSight recorded more than 1,300 marsquakes; tube-roof collapse makes the pit chains already in `region.json`. | During the rehearsal's final certification pass, GAR-Y re-runs a pad survey line you ran days earlier. He flags a **change**: a new return, and a few centimetres of settling on the pad sensors. You go out and find a **fresh collapse** 300 m along the line of the tube you mapped at the Collapse pit. | Earlier work was right; the world changed; you verify it with familiar tools; it points along the tube toward the caves, and so the Heart, without forcing it. | Needs one authored quake event and a fresh-pit set piece. |
| B | The plume digs into ice-cemented regolith (plume–surface interaction is real NASA research) | A cored ground-truth sample at the pad shows an ice lens; the crew's plume model says erosion and tilt | Real; ties to the ice science | Less surprising; it's a lab result, not a place |
| C | A regional dust storm in the window | Devan's forecast | Easy | You'd just wait. Weak. |
| D | Seismometer readings reveal a hollow | Placed instrument | Educational | Adds an instrument just for the plot |

**Recommendation: A**, with B's plume model as Tamsin's supporting argument for why "slightly settled" means "don't". Castle asks, you say "Don't land", and she cancels. The next chapter is finding ground off the tube and finding out where the tube goes. **Not to be built until agreed.**

---

## 10. Roadmap and the first vertical slice

**Step 0: housekeeping** (§1c): baseline tag, `.uid` commit, pallet 6 data, gravity, saving GAR-Y, your timed hand-play.

**Step 1: the "Pit prototype"**, an isolated test scene.
- **Setting:** the real region near (-1050, 1340), with Home plain and the Dry channel cut down to about 1.2 × 1 km; the existing core stands in for home.
- **To build:**
  1. GAR-Y: grid A* pathfinding with route edges; accompany by default; aim and tap to investigate with observation pins; regroup; real battery; line-of-sight link and its policy.
  2. Survey line, reused as is; GAR-Y flags changes between repeated lines.
  3. Hammer test (rings or thuds) plus the anchor validity ghost.
  4. `MHRoutes`: rig, rappel and ascend, GAR-Y clips and winches; saved; pathfinding uses it.
  5. The first B5 sculpt: the pit's shelf and tube mouth, plus the undercut as a mesh overlay.
  6. A Print Shop recipe for a line kit; the Lab result puts a lead on the map.
  7. Rescue gated by reachability. Failure reloads the last save.
- **Dependencies:** 1 → 4 → 7. 5 can run in parallel with 1. 2, 3 and 6 are small.
- **Risks:**
  - GAR-Y's CharacterBody on Terrain3D slopes, with its 0.34 m step;
  - the undercut overlay seams;
  - A* window cost;
  - save compatibility (bump to v4 with migration).
- **Assets** (ChatGPT; spec before commissioning):
  - a rock anchor bolt and hanger plate (2 states);
  - a winch fitting for GAR-Y's front bar (clip arm, drum);
  - the line bag on the suit;
  - the rescue sled (later).
  - The rope itself is procedural.
- **Acceptance** (from brief §44, cut to this slice):
  - [ ] the pit is found without a marker;
  - [ ] GAR-Y follows 10 minutes without blocking you or teleporting;
  - [ ] aim and tap investigation works on 5 of 5 kinds of feature;
  - [ ] the anchor rules read without explanation;
  - [ ] the route survives save and load, and GAR-Y uses it unprompted;
  - [ ] GAR-Y separates out of line of sight and comes back;
  - [ ] rescue succeeds on the plain, refuses honestly in the pit, and failure reloads;
  - [ ] a Lab result puts a lead on the map;
  - [ ] **pace, against the 28 Nov baseline (over an hour walking to 5–10 minutes deciding):** in the 15-minute pit trip, at most about a third of the time is plain travel. There's never more than about 90 s on foot without something to notice or decide.
  - [ ] **always a next move:** at any point a new player can say what they could do next and why, without a marker, a hint card or the Today note telling them;
  - [ ] you want a second trip.

**Then:** the new opening (§2) on proven mechanics. Then landing prep (repeat surveys of candidate pads with the same line). Then the agreed rehearsal.

---

## Decided with you (28 Nov)
- **Baseline:** the rebuild branches from `survival-revamp` (MarsHabitat-revamp), tagged `v0.4-slice`. The stale folder is left untouched.
- **The sol-2 pad hold is cut.** There is one Sunbeam moment, at the rehearsal. The void and tube geology becomes discovery at the Collapse pit.

## Next steps

1. ~~This assessment~~ and ~~`docs/nasa-technology-inspiration.md`~~ are written. The conflicting docs carry a pointer here.
2. Step 0 housekeeping waits for its own go-ahead.
3. Then the Pit prototype design talk: the GAR-Y pathfinding approach first, then the rope rules.

## Verification

- Every claim above cites a file or function in MarsHabitat-revamp. Spot-check any of them before approving.
- The doc-only tasks are checked by reading them. The step 0 code fixes are checked by `godot --headless --path . --script res://tests/opening_slice_test.gd` and `tests/saves_test.gd`.
