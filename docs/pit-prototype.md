# Pit prototype design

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
