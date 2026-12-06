# Pit prototype design

> **6 Dec: the Pit prototype mode is removed.** The menu entry, start file and playtest checklist are gone; the pit itself is part of the survival region. See docs/subnautica-loop-gap.md.

*Started 28 Nov 2026, from `docs/phase0-assessment-2026-11-28.md` §10. This is the first build of the opening rebuild: an isolated test scene around the Collapse pit (#7, region -1050, 1340), with the Dry channel and part of Home plain, about 1.2 × 1 km. Decided one topic at a time with the user. Nothing here is built yet.*

**What it must prove** (assessment §10 acceptance list):
- GAR-Y is a partner you enjoy controlling;
- a rope route you build stays and gets used;
- science you do changes where you go next.

It also has to beat the 28 Nov baseline (over an hour of walking to 5–10 minutes of decisions):
- plain travel is at most about a third of a trip;
- there's never more than about 90 s on foot without something to notice or decide;
- you always know a next move without markers.

---

## 1. How GAR-Y moves outdoors (decided 28 Nov)

**Pathfinding: reuse the crew rover's planner.**
- `scripts/rover_route.gd` runs A* on the real heightmap with slope costs, no cliffs and no big rocks. GAR-Y gets his own call into it:
  - a **2 m** cell, matching the heightmap's spacing;
  - a moving **window of about 256 m** round him (about 16k cells), replanned when the goal or you move far enough.
- **His limits are not the rover's.** GAR-Y is small and six-wheeled, so:
  - his own gentle, steep and cliff angles, set in prototype tuning;
  - his rock clearance (smaller than the rover's 0.45 m);
  - his habitat `blocked` test.
- **Rope routes** (§ to come) are extra links between cells that aren't otherwise joined, so the same search uses them.
- **Indoors is unchanged:** room-to-room door routing (`_plan_route`, `_door_links`).
- **Local steering** follows the waypoints, with today's 0.34 m step-over for small lips.

**Following: by default, outdoors.**
- Outside, with no order, he **accompanies** you:
  - 3–6 m off your shoulder;
  - kept out of your forward view and your path.
- When you stop he drifts to look at the nearest interesting feature, then comes back to your side.
- **Stay** and **Investigate** are the only exceptions, and they're orders you give.
- This replaces the outdoor roam (3–9 m round you) and the 90 s escort after a ping. The ping stays as affection and a "come here now".

**Teleport: a safety net only.**
- In normal play he pathfinds back.
- He reappears only if **all** of these hold:
  - he's out of your sight;
  - he hasn't made progress for over 20 s;
  - he can't find a path.
- Then he reappears on known ground near you, and the game **logs it as a pathfinding bug** to fix.
- You never see him pop. The 70 m rule goes.

**Out of radio link: finish, then return.**
- **Link** means line of sight on the heightmap between his mast and your suit, or a relay stake later. Caves and pit floors break it.
- Out of link he carries on with his last order **within its limits** (distance, battery), then drives back to **the last point where he had a link** and reports.
- He never goes silent by script. The upgrade is relay stakes.

**Code touched:** `scripts/companion_rover.gd`:
- `_follow_point`;
- `_physics_process` steering;
- the outdoor branch of `_outdoor_point`;
- the 70 m block (l.322–326);
- plus a new GAR-Y planner wrapper around `rover_route.gd`.

**As built (28 Nov, not hand-played).** Following, pathfinding, the safety net, the radio link and the out-of-link rule are all in.
- **Link:** `line_of_sight()` samples the heightmap every 2 m between his mast (1 m up) and your helmet. It's checked every 0.5 s. When either of you is indoors, the habitat's network counts as a link.
  - From the Collapse pit floor there's no line to you 40 m away. Standing at the lip, you can see him down there.
  - `_last_link` is where he last had a link, and it's saved.
- **Out of link:**
  - orders are refused, with the reason;
  - his status reads "out of link · …";
  - his reports are held (up to 6).
  - An errand still finishes. Then `returning` drives him back to `_last_link`, and when the link is back the held reports come through.
  - A Go there out of link doesn't leave him waiting out there.
  - There's no body cue yet (lamp or eyes). It goes in with the observation work in §2.
- **Test:** `tests/gar_y_link_test.gd`.
- **Planner:** `scripts/gar_y_route.gd`.
  - A* on a 2 m grid, at most 256 m across. A further goal is planned part of the way and planned again as he goes.
  - Over about 37° is a wall; steep ground costs more.
  - Rocks of 0.3 m radius or more are walls, plus half his width.
  - The habitat's rooms are walls, plus 2.5 m.
  - A goal he can't reach (a cliff, the pit floor) takes him to the nearest point within 10 m; otherwise there is no route.
  - Legs are pulled straight and can't clip a blocked corner.
- **Following:** he sits still while he's 3–6 m off your shoulder and not in front of you. Otherwise he heads for a point behind your shoulder, on the side he's on. He plans again at most every 1.5 s, and the last leg tracks you live.
- **Speed (new, not discussed before):** your lope is 7 m/s and his sprint was 3.65. Outdoors, when he's more than 6 m from you or more than 10 m from where he's going, he dashes at 2.1 × his sprint (about 7.7 m/s). At a full lope he holds about 9 m behind. Without the dash he could never keep up, and the old 70 m teleport was hiding that.
- **Snags:** when he's stuck for 2 s on something the map doesn't know about, he marks the spot as an obstacle for 90 s and plans round it. An errand gives up after 3 snags.
- **Safety net:** it replaces the 70 m teleport. It fires only when he is out of your sight (camera view, then a ray) and has got no closer for 20 s. If you're indoors, it also needs him more than 70 m away. It puts him back behind you and logs a warning with the details; `safety_net_uses` counts the times.
- It doesn't count time while he's leading you and has stopped for you to catch up.
- **Known case:** in the old chunk 2 mast pull, the dropped pad slabs are solid bodies that the heightmap doesn't know about. He can't get across them, and the net fires once or twice there. That set piece is being retired. Anywhere it stays, the planner needs those bodies.
- **Test:** `tests/gar_y_follow_test.gd`. `gar_y_test`, `gar_y_nav_test`, `gar_y_orders_test`, `gary_snap_test`, `saves_test` and `opening_slice_test` all pass.

---

## 2. Commanding GAR-Y and what he tells you (decided 28 Nov)

**Tap G, by context.**
- On an item within reach (about 3 m), tap G still runs the item's action (`interact_tertiary`).
- Aimed anywhere further (ground, rock, an edge, up to about 60 m), it sends GAR-Y to **investigate** there.
- Hold G keeps the radial: Stay · Come · Survey line · Clip to route · Home, plus Tow or Winch when they apply.
- No new keys.

**How he tells you: his body, then the slate.**
- He shows it physically: the lamp on it, the mast turned, a chirp in his mood.
- An **observation card** drops onto the slate map at the spot.
- Only important or dangerous finds also put one line on the notice strip. He doesn't interrupt otherwise.

**What he says: sensor facts only.**
- For example: "Edge. Drop about 10 m. Rim overhangs 2 m." · "Loose ground." · "Radar: strong return at 3 m."
- What it means is the player's to work out, with the crew if asked. He never interprets.

**Battery:** none for driving (§3).

## 3. What limits GAR-Y (decided 28 Nov)

*The user, 28 Nov: a battery may be realism rather than fun. "It'd be terrible if you're out there and suddenly can't proceed because GAR-Y's battery is dead."* So no limit may ever stop a trip. Every limit is a choice.

1. **Terrain.** He can't climb or descend steep ground alone; past his limits he needs a rope route you built.
2. **Radio line of sight** (§1): out of link he finishes and comes back.
3. **One job at a time.** Sending him off means he isn't beside you. While he's away, rescue isn't available, and his status shows that.
4. **The work reserve.**
   - Driving and following never cost anything.
   - **Heavy jobs** (winching, towing, deep radar) draw a small reserve. It shows on his body (a light bar) and on the slate, and refills in sunlight over a few game hours.
   - He always keeps a **rescue share** he won't spend. If a job would eat into it he says so ("keeping enough to get you home") and won't do it. That way you're never stranded.
   - The decision is whether to spend the winch getting down now, or keep it for the tube or a tow.

**Tuning rule (the user):** if the reserve feels limiting in playtest, free it up. A later GAR-Y upgrade (bigger cells) can make it trivial, so it doubles as a satisfying upgrade.

**Code:**
- Replaces the fake clock-based "charging N%" in `companion_rover.gd` `status_text` (l.~1164).
- The dock and nap keep their look; docking at home tops the reserve up quickly.

## 4. Rope routes (decided 28 Nov)

**Will the rock hold? Tap it with the hammer.**
- The field hammer rings on solid rock (anchor here) and thuds on loose rock (no), with sound, dust and a hand jolt.
- Players learn to read rock by eye over time: dark layered outcrops ring, crumbly pale crust thuds.
- The anchor preview shows only the **geometry**: within 1.5 m of the edge, and the rope reaches the next standing place.
- Loose regolith and an undercut lip never take an anchor.

**On the rope: hold to move.**
- Scripted, with no rope physics or knots. Hold W/S to go down or up at a steady pace.
- Stop anywhere to look at the wall; step off at a ledge or the foot.
- A short clip-in animation the first time, about 1 s after that.
- GAR-Y clips onto the same route and winches, drawing on his work reserve (§3).

**A rigged route stays for good.**
- It uses one line kit and stays on the map.
- GAR-Y paths through it from then on (a link in his planner, §1).
- Saved with the world. No pulling ropes back.
- Every rope is a mark you left on Mars, and the network grows.

**Line kit: one 40 m rope and 2 anchors.**
- Printed at the Print Shop from iron and salvage (cost set in tuning).
- 40 m covers any single drop in the game with slack:

  | Drop | Height |
  |---|---|
  | Pit | 10 m |
  | Dry channel banks | about 14 m |
  | Lava tube pitches (`region.json` caves.lava_tube.deep) | 26 / 30 / 26 m |

- **One anchor** holds you. **Two** make the route **rescue-rated**: GAR-Y can then bring an unconscious Pathfinder up it.
- **Taller faces go in stages:** re-anchor at a ledge and start a new rope, as cavers do.
  - Far mesa (58 m) is two kits via a mid ledge, or the walk round to the ramp.
  - The deep cave is three kits, one per pitch. Going deep means planning and carrying kit, which is meant as a late expedition.
- **Later upgrade:** a printed 80 m long line that cuts the stages.

**Route states** (saved):
1. identified;
2. rigged (Pathfinder can use it);
3. GAR-Y can use it (automatic when the drop and slope fit his winch);
4. rescue-rated (two anchors).

## 5. The pit site (decided 28 Nov)

**Shape.** A real lava-tube skylight, made bigger: about **26 m across and 12 m deep** (was 14 × 10, `data/region_layout.json` `collapse_pit`). It keeps its place at region (-1050, 1340).

| Part | What it is | What it's for |
|---|---|---|
| **West lip** | Solid dark layered rock right to the edge | Anchors ring here. The obvious, safe place to rig. |
| **East lip** | Overhangs by 2–3 m over an undercut, with fine cracks and grit at the edge | Reads hollow on a survey line (the existing undercut model in `survey_line.gd`). |
| **South ledge** | A 6 m-down ledge, about 4 m deep, under the layered south wall | Where the pale band is. A rope from the west lip reaches it. |
| **North rubble slope** | An old collapse, about 35°, from the floor up to the lip | The way out on foot: slow and tiring, but it never traps you. Too steep and loose for GAR-Y's wheels, so he needs the rope. |
| **Tube mouth** | Off the floor's north-west side, low and loose: too tight for you, fine for GAR-Y | Runs on north-west under the plain. It reuses the buried-tube model (`survey_line.gd` `void_at`), which already runs that way. |

**Seeing it coming (no marker):**
- a dark gap in the plain;
- a pale dust skirt round the rim;
- a sag in the ground line, visible from the Dry channel's west rim about 300 m off;
- at dawn and dusk, a long shadow inside.

**The undercut lip: warned, then you slide.**
- Within about 3 m of the east edge it tells you first: cracks open, grit trickles, a creak comes through your boots, and the suit's ground sensor ticks.
- Carry on and the lip breaks. You slide down the rubble to the floor: shaken, the suit scuffed, **no blackout**.
- You're inside, and you can scramble out or rope out. A mistake costs time and a scare, never the save.

**What you get there:**
1. **A pale band in the ledge wall.** It cores as ice-cemented ground, counts as **proven ice**, and goes to the Lab.
2. **The tube.**
   - Send GAR-Y in. His radar profiles about **60 m** before the link breaks (§1), then he comes back.
   - The profile shows the tube running on north-west under the plain, with its end hatched as unresolved.
   - A small result and an open question that points you on.
3. No story beat in the test scene.

**Build notes:**
- **Bowl, ledge floor and rubble slope:** the first real use of the B5 sculpt layer (`data/region_sculpt.landdelta`).
- **East overhang, the ledge's roof and the tube mouth:** these can't be heightmap. They're mesh pieces over sunk terrain, the way `caves.gd` already handles caves.
- **The 35° slope:** check `player.gd`'s climb stride and floor angle so you can scramble it. GAR-Y's own steep limit (§1) is set below it.

## 6. Rescue (decided 28 Nov)

**One rule for being down.**
- Running out of suit air or collapsing at zero health both put you **down**, and both call GAR-Y.
- This replaces `body.gd`'s "wake 4 h later where you fell", which ignored the air you'd need.

**Can he reach you? He checks before he comes.**
- His own planner (§1) works out a route from him to you and from you to the nearest safe place:
  - **dragging a rescue sled:** ground up to about 12°;
  - **steeper ground:** only by a **rescue-rated** route (two anchors, §4);
  - he must be **in link**, or able to come back into it (§1), and **not mid-job**;
  - his rescue share of the work reserve (§3) is always there for this.
- **If he can reach you:** a short cutscene (he finds you, clips on the sled, drags you to the safe place). Game time passes by the real route length, and you wake in the safe place.
- **If he can't:** the game **reloads the latest save**.

**Saving.**
- The 10-minute autosave timer stays, along with manual saves.
- **New: a Settings toggle, "Autosave at safe places"** (user, 28 Nov). It saves when you come into safety: cycling in through an airlock, entering the lander or a sealed rover cab, and sleeping. **Off by default; to confirm in playtest.**
- **Fix:** today the timer only runs once the base has been saved by hand (`mars_world.gd:432`). A new game now makes its first save at landing, so a failed rescue always has something to reload.

**What a rescue costs** (user: equipment is never lost).
- **Time:** hours pass, by route length.
- **What you picked up on the trip stays where you fell,** marked on the map to go back for: samples, cores, ore and salvage.
- **Equipment comes home with you:** tools, the line kit, the logger.
- **No suit seal leak.** It was a chore, not a lesson, so `gar_y_rescue.gd`'s leak goes.

**Knowing in advance: a GAR-Y mark on the wrist.**
- A small GAR-Y mark beside the air ring on your wrist (`wrist_pad.gd`, the visual from `docs/wrist-screen-visual`):
  - **lit:** he could reach you right now;
  - **dim:** he couldn't, because he's out of link, away on a job, or you're past a rope that isn't rescue-rated.
- Glance at it before a risky step. A failed rescue is always fair: you could have known.

**Code touched:**
- `suit.gd: pass_out`;
- `body.gd`'s collapse;
- `gar_y_rescue.gd` (keep the cutscene, add the reach check, change the costs);
- `saves.gd` / `mars_world.gd` autosave;
- `wrist_pad.gd`.

## 7. As built (28 Nov, §2–6; not hand-played)

**Playing it:** main menu → **Pit prototype · the Collapse pit**. It loads `data/pit_start.state` (the end of the opening slice plus a small Lab, written by `MH_EXPORT_PIT_START=1` on `tests/opening_slice_test.gd`), then puts you suited on the plain about 70 m west of the pit at 09:00, GAR-Y beside you, one line kit, and saves once. `MHGame.pit_prototype` is saved with the game; the old chunk 2 pit fall (`pad_site.gd`) is off in it, and the overhang, rescue rules and wrist mark are on only in it.

**The pit** (`tools/generate_region.py` collapse-pit recipe, `data/region_layout.json` `collapse_pit`, `scripts/pit_site.gd`):
- 26 × 20 m, floor 11.7 m below the rim; ledge about 5–6 m down under the south wall; 35° rubble gully to the north; `caves.natural` `pit_tube` (0.95 m high, 60 m) off the north-west floor.
- `zone_at` / `rock_at`: west lip solid (rings), ledge solid; east lip, rim, slope, floor loose (thuds).
- East overhang: a crust slab over the undercut. Within about 3 m: a ground note, creaks, grit, the wrist flicker; on the slab it breaks and slides you to the floor (no blackout, saved as broken).
- The ice band is a pale strip over the ledge; with the hammer it cuts as an ice core (`unit` `pit_ice_band`, 6 m). The Lab reads it as `ice_cemented_ground` and marks "Proven ice · 6 m down" on the map (`discoveries.json` `mark`).
- A pale dust skirt round the rim.
- Side effect of regenerating: `check_routes` re-graded ramps near region (850–950, 1850–2000) and (400–500, 700–800) by up to about 10 m.

**GAR-Y:**
- **Look there** (`gar_y_look.gd`): tap G aimed past arm's reach outside. He stops 2.5 m short of the first edge on the line, lamp and mast on the spot, and pins facts (map kind `observation`). A toast only for edges, openings and voids.
- **Work reserve:** `reserve` (saved), `RESCUE_SHARE` 0.3, costs winch 0.2, tow 0.25, deep radar 0.15. Sun refills empty to full in 4 game hours; the dock in 0.75. Four lights on his deck, the last one amber; shown in his status and on the slate's Kit page.
- **Winching:** an ordered trip (Come here on another level, Look there, the tube) or a return to link plans to a rope's end and winches along it. Following you never winches: he waits at the top.
- **Tube:** Look there at the mouth gets him down, spends deep radar, drives about 60 m in (scripted), back out, and draws a dashed trace ending "Tube runs on · unresolved" (map kind `trace`).

**Ropes** (`rope_routes.gd`):
- Hammer in hand at the pit: tap E to test (rings or thuds, remembered per metre), hold E 1.4 s to set an anchor.
- The preview is green or red on the geometry only: within 1.5 m of the edge, not on the wall face, and the rope reaching ground you can stand on.
- A line kit (Print Shop, repeatable: 8 kg iron, 4 kg salvage, 15 min) is a rope and two anchors. A second anchor within 2.5 m makes the route rescue-rated.
- Clip on with E at either end; W down, S up; you step off at the ends. Routes are saved and shown on the map (kind `rope`).
- **Decision taken while building (to confirm):** each anchor carries a small radio relay, so a rope carries GAR-Y's link over its edge. Without it you can't call him down into the pit.

**Rescue** (`rescue_reach.gd`):
- Out of air or at zero health, `on_down` checks:
  - he must be in link, not on a job, not on a rope;
  - below the pit rim, a rescue-rated rope must come down to your level;
  - elsewhere, some way out no steeper than 12° for 30 m.
- If any check fails, the screen goes dark with the reason and the latest save loads. If they pass, the usual rescue runs with no suit leak, and your samples and rock stay where you fell as a bag marked on the map (E picks it up).
- Settings → **Autosave at safe places** (off by default) saves when you come in from outside or fall asleep.
- The wrist shows a small GAR-Y mark, teal when `check()` passes and dim when it doesn't.

## 8. The tube skylight (28 Nov playtest)

Playtest note: sending GAR-Y into the tube felt pointless, because nothing used his profile. Now it points somewhere.

- **Where:** `data/region_layout.json`, landform `tube_skylight`, at region (-1220, 1173).
  - About 230 m along the pit tube's heading (north-west), about 195 m short of the home base.
  - A hole in the same tube's roof: about 10 × 8 m and 8 m deep.
  - Cut by `tools/generate_region.py` with the pit's own recipe, without the ledge or ramp.
- **How you find it:** when GAR-Y finishes the tube profile, the trace on your map runs on to the skylight. A lead, "Where the tube opens", goes on the map and the compass, with his radar fact: the roof thins to nothing.
- **What's there** (`scripts/pit_site.gd`):
  - a dust skirt round it, so you can see it coming;
  - a lip of roof rock that rings all round, so anchors hold;
  - glassy ice low in the floor's north side.
- **The ice:** cutting it with the hammer gives unit `tube_ice` (purity 0.9). The Lab names it "Clean ice in the tube" (`data/discoveries.json` `clean_tube_ice`). Unlike the pit's band, which is grit held together by ice, this is ice you could mine.
- **Rope and rescue:** both treat it like the pit. Ropes rig toward whichever hole you're at (`pit_site.hole_at`). Below either rim, a rescue needs a two-anchor rope (`below_rim`).
- **The story:** the tube runs on past the skylight, under the home plain, about 65 m from the base. That is the thread the landing rehearsal's reveal (Phase 0 §9, option A) can pick up later.
- **Also from this playtest:**
  - the pit's ice band moved low on the south wall, reachable from the floor;
  - the rope drapes down the wall;
  - the line kit (key 6) sets anchors, and the hammer only tests rock;
  - Look there is in the hold-G wheel.

## 9. Into the tube (decided and built 29 Nov; not hand-played)

The skylight's floor opens into the lava tube it fell through. This is the prototype's first walk into the unknown: the payoff for the rope, and a first taste of the deep game.

- **Shape:** `skylight_tube` in `data/region_layout.json`. You rope down the skylight, and a mouth in the south-east wall (`mouth_at` 4.5 m) opens into a tube about 6 m wide and 5 m high. It runs about 150 m toward home, falling gently, and ends at a rubble **choke** (`tube_choke`, a gate that opens on a marsquake later, with fallen roof heaped in front that goes with it). Cold air comes through the gaps: you can see it goes on, but you can't get through yet. Toward the pit the tube is too low for you (GAR-Y only, as before).
- **Dark:** past about 12 m from the light it is fully dark (`MHCaves.darkness`), so the lamp is needed.
- **Cold:** underground it is night-cold whatever the hour. `suit.underground()` drives the heater up to its night draw, `cold()` is true, and the wrist says "CAVE COLD". The battery sets how far you go.
- **No link:** deep in, GAR-Y can't hear you. He only reaches you down the same passage within 32 m (`CAVE_LINK_M`), or through a rope-anchor relay within 32 m of you and in sight of his mast. Near the mouth or under the skylight the sky still counts. The radio and slate were already cut off in caves.
- **The vein:** about 125 m in, a dark, glassy seam wanders along the right-hand wall for about 12 m (`magnetic_vein`, a find in `region.json`, drawn by `caves.gd _add_vein`). From about 45 m off the compass strip starts to swing and won't settle (`MHCaves.magnetism` → `explore_hud`). Chip the wall there and you get a `magnetic_vein` rock. The Lab reads glass, pyroxene and plagioclase: "glassy lava thick with magnetite, and still faintly warm: nothing in it explains the warmth". It proves the **warm_magnetic_vein** discovery. Tamsin's reply won't guess yet. This is the first quiet thread toward the buried heart, and it is not named.
- **Thoughts:** `tube_dark` (and its "deep" stage, past the link), `tube_compass` (with the "vein" stage once you're beside it; answered once you've chipped it) and `tube_choke`. Walking back out into the light settles the dark and the choke into Journal lines. The choke also shows a "Suit: ground" note.
- **Skylight walls:** the rock faces leave a gap where the mouth is (`pit_walls.build` gaps, `pit_site._tube_gaps`). The generator cuts no walk-in notch for a cave with `mouth_at` (the hole is the way in), and the cave carries the skylight (`"rubble": false`) so the ground laid over it stays out of the hole.
- **The night quake (decided 29 Nov):** a scripted marsquake opens the choke.
  - **When:** once you've reached the choke and chipped the vein, the first time it's dark while you're out of every cave (`pit_site.quake_armed` / `night_quake`).
  - **What happens:** the ground shakes (the existing `site_weather.marsquake`), the plug and its heaped rubble go (`caves.open_gate`), and a thought follows ("I wonder if the choke moved"). If you're asleep it wakes you: "Woken by a marsquake".
  - **Saving:** the opened gates are saved with the pit site (`open_gates`, `choke_seen`, `quake_done`).
  - **Later:** a tool you make will clear other chokes (the lava tube's plugs, future caves). Its design is parked.
- **Past the choke:** about 40 m more, to rock that won't move.
  - **A thicker vein** at 172 m (a second `magnetic_vein` find, drawn 1.4× wider), which you can sample.
  - **A warm floor** at 182 m (`deep_pull`, `MHCaves.warmth`). The heater eases right off, the wrist's drain drops and it isn't "CAVE COLD".
  - **The compass:** it stops swinging and its letters fade, because the pull is straight down and there's no north to read (`MHCaves.dip`, `compass.lost`).
  - **Nothing through the rubble:** neither the pull nor the warmth is felt through a shut gate (`MHCaves._walled_off`).
  - **Thoughts:** `tube_open` and `tube_deep` ("Something down there"), settled when you walk out.
- **Tests and looks:** `tests/tube_test.gd`. Screenshots from `tools/tube_look.gd`: the mouth, 30 m in, the vein, the choke, the opened choke, the thick vein and the warm floor.

## 10. Playtest checklist (29 Nov)

The Pit prototype shows the loop as a checklist down the right of the screen (`scripts/playtest_checklist.gd`, steps in `data/pit_checklist.json`). It is a playtest aid, only in the Pit prototype.

- **The steps:** pit → GAR-Y looks at the edge → rope → down → pit ice → GAR-Y into the little tube → the skylight → skylight ice → into the tube → the vein → the choke → Lab read → a discovery → a night out → past the choke.
- **Ticking:** each step ticks itself from the game's own state, in any order. The first unticked step shows how to do it, with its keys.
- **Keys:** H cycles the checklist full, folded (the next step only) and hidden.
- **Saving:** ticks and view are saved with the game (`playtest_checklist`).
- **Changing it:** edit the JSON to reword or reorder. A new step id also needs a line in `met()`.

**29 Nov playtest fixes:**
- **Falling in trapped you.** The generator cut the rubble slope with a minimum, so it could only dig down; it began at the foot of a 5 m wall. Inside the pit it's now a fan built up off the floor, 35° to the rim, with no rock face over it. `tests/pit_escape_test.gd` walks out. GAR-Y is kept off it (`companion_rover._hull_blocks`, zone "slope"), so he still needs the rope.
- **The little tube's mouth was hidden** behind the rock faces. They now leave a gap there (`_tube_gaps("pit_tube", centre)`).
- **Carried samples didn't count.** The checklist and the night quake only looked at samples unloaded at base; they now use `MHSamples.has_sample`, which counts carried ones too.
- **Ice labels:** an ice core's label names its ice ("from the pit's pale band", "clean ice from the skylight").
- **Checklist:** each step says why, as well as how.

## 11. Modelled tubes (29 Nov, from the ChatGPT art handoff; not hand-played)

The handoff (docs/pit-art-handoff/, sources in source_blender/caves/) gave three models. Two are in here; the full pit followed the same day (§12).

- **Skylight tube** (`assets/models/caves/skylight_lava_tube.glb`): replaces the generated tunnel's look *and* collision. It sits at the cave's first point with no rotation; its floor matches the generated route to the centimetre (tools/cave_art_fit.gd). It is wider and taller than the old tunnel in places (walls up to 5.6 m off the centreline, roof up to 6.1 m), so `MHCaves.cave_at` allows 2.6 m of slack and the choke's plug is lengthened to fill it. The landmark slabs got collision hulls. The open far end has a rough rock cap. The warm vein is laid onto the model's wall. Any part of a model that rose above the ground is pressed to 0.3 m under it.
- **GAR-Y's scout reach** (`pit_tube_scout_reach.glb`): look only. The generated tunnel keeps the collision, and GAR-Y's profile drive is unchanged (60 m, the skylight found from his profile as before). The generated rocks are left out of it.
- **Kept:** the generated portals, the ground laid over the caves, the gate and quake, the finds and the saves.
- **Off switch:** `MH_CAVE_ART=0` builds the old tunnels. It applies to the Pit prototype only; the main game is untouched.
- **The full collapse pit** went in later the same day (§12). The GAR-Y-to-skylight layout (237 m, a physical passage to the skylight) is not in the repo yet.
- **Screenshots:** `godot --path . --script res://tools/cave_art_look.gd -- <dir>` (set `MH_CAVE_ART=0` to compare).

## 12. The full collapse pit (29 Nov, built in; not hand-played)

The user's call: the pit's switchback ramp stays open, so **the rope is optional at the pit**. Roping in becomes the skylight's job, and the checklist's "anchor" step moves there.

**Placement**
- The model (`assets/models/caves/volcanic_collapse_pit.glb`, 46 x 34 m, 12 m deep) is placed by `data/region_layout.json` collapse_pit `model`: origin, a 45° turn and its middle. GAR-Y's tube mouth stays where it was.
- `tools/pit_model_bake.gd` reads the model's surface from above into `data/collapse_pit_model.json` (0.5 m grid, plus its markers). Rerun it if the model changes.
- `tools/generate_region.py` `cut_model_pit` presses the ground 0.2 m under the model (lowest point within 1.5 m, so the 2 m grid stays under it). It levels the plain round it to the rim and writes the placement into region.json `home_ground.pit_model`.
- Where the model is only its flat skirt, or its bank's top within 30 cm of the rim, the ground runs 8 cm over it. The skirt had stood proud of the plain with a shadow under its edge. It now lies flush and is tinted to the plain (see Known). Hiding the skirt was tried and was worse: it bared the bank's edge over the ground.

**In the game** (`scripts/pit_site.gd`, `model_mode`; Pit prototype only)
- The model is the pit's look and collision.
- The scarp's faces in front of GAR-Y's tube are cut out, so the tube's portal shows.
- Zones come from the baked surface: floor, ramp (gentle enough for wheels), slope, rim, west_lip and overhang/east_lip.
  - west_lip is behind the scarp's top over the basalt buttress: solid, where a rope goes.
  - overhang/east_lip is the crust over the scarp's east end. It still gives way and drops you to the floor by the ramp's foot.
- The pale ice band is low in the scarp, east of the tube mouth.
- GAR-Y drives the ramp to the tube (`has_ramp`); no rope is needed.

**Tests**
- `tests/pit_prototype_test.gd` passes in model mode.
- `tests/pit_escape_test.gd` walks the ramp from the floor to the rim with the real controller.
- `tools/pit_model_fit.gd` checks ground against the model. `tools/cave_art_look.gd` takes the pit shots.

**Known**
- Ropes follow the model: `PIT_WALLS.ground` takes the model's surface where it stands (`PIT_WALLS.model_pit`). Anchors go at the scarp's edge, and the rope lies on its rock and is ridden down it.
- The model's floor and ramp mix pale dust with cracked crust (as authored). Its pale dust and talus (skirt, banks, ramp) are tinted towards the plain in the game (`pit_site.M_TINT`).
- The old generated pit (ledge, rubble fan, RockWalls) is still the fallback when the bake or placement is missing.

**29 Nov playtest: the crumbling lip is out.** The user fell in when the lip gave way. `pit_site.CRUMBLING_LIP` is false, so the edge holds: there's no crust slab, no warning or give-way, and no "Cracked lip" or "Overhang" for GAR-Y. This applies to the full pit and the old one. Set it true to bring the lip back. Next: the gaps round the pit and matching it to the ground round it.

## 13. Rope as a real rope (decided 30 Nov; built on Jolt)

The old rope was a stiff orange tube drawn along the taut line, and you slid along that line with nothing hanging from anything. What we have now:

- **What it is:** a 40 m rope of short links (about 0.25 m each) on Mars gravity. It hangs from the anchor, drapes over the lip, and lies on the rock and the pit's model, never through them. Whatever it doesn't need for the drop lies coiled in a heap at the foot.
- **How it moves:** it sways a little in the wind and moves aside when you brush past it. When you load it, the rope above you goes taut over the lip and the rope below you hangs slack.
- **Its look:** a round rope about 1 cm thick. Its sheath is woven orange with darker flecks in a twist, so it reads as a climbing rope, not a pipe.
- **Climbing (guided, with real swing):**
  - W/S still pay rope out and take it in at the same speed as before, so the route is exactly as safe as it was.
  - On a wall steeper than about 55° you hang. Your body is a weight on the rope below the last rock it touches, so you swing like one. You come to rest against the wall where the old guided line put you.
  - Space pushes off the wall: you swing out and back in.
  - A/D run you sideways across a wall you're touching.
  - On a slope gentler than that you walk up it holding the rope, as before.
- **No hazards:** ropes and anchors never fail, fray or slip. A scripted event somewhere later may break that rule once, on purpose.
- **Unchanged:** the anchor rules (§4), saved routes, rescue-rated pairs, the relay on each hanger, GAR-Y's winching (he still follows the taut line, `path_of`) and the map marks.
- **Not done yet:** a route can't be rigged off the fall line, because `plan()` drops straight in from the anchor. Swinging back to the fall line therefore only happens after a push-off or a run across the wall.
- **As built (30 Nov; not hand-played):**
  - `scripts/rope_sim.gd`: 0.25 m links, 10 passes a step. It keeps a hand's width (0.3 m) off a wall because the modelled face stands in front of the ground samples, and caches the rock under each link. A step costs about 0.8 ms, and the rope sleeps when you're far and it's still.
  - `shaders/rope_braid.gdshader`: the woven sheath.
  - `rope_routes.gd`: `_climb`, and `_swing` for the hanging. GAR-Y loads the rope while he winches.
  - Tests: `tests/rope_sim_test.gd`. Screenshots: `tools/rope_look.gd`.
