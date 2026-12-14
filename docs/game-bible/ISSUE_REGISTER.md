# Issue register — open unless explicitly verified
| ID | Finding | Route |
|---|---|---|
| S1 | Duplicate legacy save migration when user:// flag absent; observed | M2.1 P0. **Accepted D-119; consolidated into main (D-120)**: fingerprint marks carried through later saves and renames; fixture tests and a copy probe pass; creator in-session save and same-profile restart pass. See final report §2. |
| S2 | Tests can write real saves | M2.1 P0. **Accepted D-119; consolidated (D-120)**: automation guard fails closed, runner isolates each test, real-save hashes unchanged on every run. One unisolated probe during development rewrote how_it_works.cfg with identical bytes (disclosed, M2.1 report §2). |
| S3–S5 | Compatibility surface, missing v5 mid-opening roundtrip, save shortcuts | S4 **covered and accepted D-119** (opening_save_roundtrip_test, three points); creator F5 save and restart pass. S3 and S5 unchanged; compatibility fixtures preserved; adverse recovery remains future. |
| Q1 | 33 failures + 9 timeout tests; 11 originally unclassified, phase3 now passes | M2.1 triage accepted D-119: all 42 classified individually (M2.1 report §4). 8 obsolete tests updated with citations and now pass; 34 remain failing, each routed (final_assets updated, still fails on Q3). No timeouts remain. |
| Q2 | Survey mast wrong About text; final_assets path expectation; heater/camera actions; vehicle bench failure | M2.1: mast text **corrected, accepted D-119, creator confirmed**. Path check, camera check and vehicle bench were obsolete tests (updated). The heater finding became Q3. |
| T1 | First print guidance contradicts 300m gate | M2.4; **reproduced in M2.1** (report §5): printer empty before 300 m despite Castle's advice; guidance only, nothing blocks progress. Not fixed. |
| Q3 | Heaters draw +2/+3 kW, and their card promises +8/+14 °C, but no code reads heat_levels_c; room temperatures follow the single habitat temperature. Reproduction: final_assets_test "the room warms with the setting" | M2.2 (survival authority); design decision needed, not fixed. M2.2a (D-129, branch m2.2a/survival-ownership, **not accepted**; reports/M2.2a-implementation-report.md): heaters no longer charged at a core (no non-beneficial draw), still no effect; functional heating M2.2b (D-123). **Open** |
| Q4 | Planned rover route to the west mesa (−2050, 1650) meets a 2.2 m rise over 2 m (grade 1.10) at about (−1360, 1376), plus 0.8–0.93 grades at about (−1670, 1660). Known since the 1 Dec triage. Reproduction: region_terrain_test:56 | M2.5 (exploration/terrain); not fixed |
| Q5 | trench_test: a room up top is no longer refused while the base is in the trench (`_invalid_reason` returns ""). Possible lost rule, intent uncertain | M2.3; not fixed |
| Q6 | Intermittent tests: tube_test (wall-clock waits) and outposts_opening_test (Walker set-down). tube_test fails 2/4 on both 165adcf and the branch (pre-existing); outposts_opening_test failed twice on the branch under load and not on the baseline in 7 runs, with identical walk timing (30 s wall-clock budget for a ~20 s walk; M2.1 report §6) | Open; stabilise when their systems are next touched. Regression not conclusively excluded (D-119 review limitation) |
| Q7 | tests/interior_asset_gallery.gd is a render tool, not a test; it fails headless (save_png on a null image) | D-121: future relocation approved only within a separately authorised brief, preserving the 145/147 inventory comparisons. **Not moved**; open until implemented and verified |
| T2 | 400 kg kit minus 250 intake and 120 solar leaves 30; spending trap | M2.2/3; M2.2c with M2.2-INV-01 (D-126). Unchanged by M2.2a |
| T3 | Greenhouse planter legacy dependency possible block | M2.2. M2.2a (D-129, branch m2.2a/survival-ownership, **not accepted**; reports/M2.2a-implementation-report.md): trays/planter follow core-derived tiers; not separately validated. Open |
| T4 | First bunk may add 1800 L water and other stores | M2.2 (measured 900 L, M2.2-I). M2.2a (D-129, branch m2.2a/survival-ownership, **not accepted**; reports/M2.2a-implementation-report.md): at a core pre-landing a bunk is a bed (D-124), no stores; evidence report §5–6. Candidate for closure on review; open |
| T5 | Legacy emergency lander contradicts newer direction | M2.2; check canon before changing. M2.2a (D-129, branch m2.2a/survival-ownership, **not accepted**; reports/M2.2a-implementation-report.md): unchanged; unreachable pre-landing at a core on both commits (report §7). **Corrected 13 Dec (reports/M2.2a-evidence-completion.md §3):** at baseline a one-off contingency reserve could open in the 30–36 h window after the first bunk if a store was emptied; its emergency lander never lands. The branch removes both, with the hidden crew member (F-11). D-125 assessment for the reviewer. M2.2d (D-125). Open |
| T6 | Intake relies on old power | M2.2. M2.2a (D-129, branch m2.2a/survival-ownership, **not accepted**; reports/M2.2a-implementation-report.md): runs on the core's spare power, charged once, outdoor draw; evidence report §5–6. Candidate for closure on review; open |
| T7 | Necessary outposts not proven reachable | M2.2/5 |
| F-1 | Core has no heat rejection: indoor machine draw warms the cabin without limit (25.5 °C at noon with a water processor) | M2.2b (D-123); found in M2.2a validation |
| F-2 | Walker core alone loses about 7 kWh per 72 h clear weather; long-duration survival unproven | M2.2b |
| F-3 | M2.2a spare-power band FULL_BAND_KWH 1.0 is a tuning value | M2.2b power review |
| F-4 | Several bases: legacy tiers global, conservative all-cores rule; services at a base without a running core do not run | M2.3/A4 |
| F-5 | Uncharged legacy items (galley, dispenser, comms, exercise, medical) follow tiers, not charged to the core | M2.2b |
| F-6 | After crew landing the core models only the player's air and heat | M7–8 |
| F-7 | Chapter oxygen/food steps still need a bunk (one person); at baseline satisfiable only before the hidden crew's evacuation; kept, flagged | Creator / M2.2d guidance |
| F-8 | Water processor runs only on spare power: fewer hours than baseline's uncharged running | M2.2b/c |
| F-9 | (See F-13, 14 Dec: in a grown base it does not run at all.) Regolith intake now runs with no solar array, on the core's spare roof solar (+46 kg in 48 h, about 7 h on; the feedstock step completes). Contradicts the 5 Dec as-built note "the core's own power doesn't run it… that's why the solar array is in the crate" (silent-outposts §18). The opening's reason for the array weakens | Reviewer / M2.2c with M2.2-INV-01; evidence-completion §3 case G |
| F-10 | A placed battery bank (old-sim 50 kWh; a "later" plan, reachable in Creative and older saves) powers nothing at a core base. Baseline: it ran the intake 20.6 h at night (+100 kg / 48 h). Branch: +59 kg by day only; its stored energy is kept but unused | M2.2b power review; evidence-completion §3 case H |
| F-11 | D-125: the branch removes the baseline's one-off window reserve (tank refilled to the 100 L cap, +18 kg food, +8.4 kg O₂) together with the hidden crew member. At baseline it was reachable only by emptying the bunk's 900 L within about 30 h, and its emergency lander never landed | Reviewer (D-125) / M2.2d; evidence-completion §3 |
| F-12 | Older chapter saves (`solo = false`) with a core: the bunk crew still lands stores and now survives (no freezing), drawing about 7 L/sol. Probably unreachable in real saves (solo arrived 2 Nov, cores 7 Nov); not verified against real saves | Reviewer; evidence-completion §3 case E |
| F-13 | **M2.2a defect (creator playtest 14 Dec):** at a core the regolith intake runs only while the core battery is within 1 kWh of full (FULL_BAND_KWH). In the creator's base (16 added cells) it never ran: 0 kg over the session and 0 kg in a reproduced 24 h sleep; baseline on the same save +63 kg (+74 kg with the added rooms removed; branch +9 kg). The placed array no longer powers the intake directly, contrary to the opening text. Extends F-9 | Reviewer + creator before M2.2a acceptance; recommended correction R1 (D-130 candidate); `reports/M2.2a-creator-playtest-findings.md` §1 |
| F-14 | Pre-existing (both commits): the intake's 150 kg a sol is shown as if it were output: slate "150.0 kg a sol from 1 regolith intake", the "Regolith is coming in" notice (fires on any generation, not on output) and the build-bar card. Real baseline output 63–74 kg a sol from a double-counted array. No text says "overnight" | R2; figure with M2.2-INV-01; `reports/M2.2a-creator-playtest-findings.md` §1.3 |
| F-15 | Pre-existing (both commits), survival-critical: added rooms' night heat loss (base_power.gd, 0.0025 kW/°C per cell) drains the core battery; the creator's base goes flat at about 23:00, below 0 °C by 00:45, critical alert, sleep refused; the real playtest save shows 8.5 °C at dawn. Nothing warns at plan time | Q3 / M2.2b or the Habitation and Construction Review; R3; `reports/M2.2a-creator-playtest-findings.md` §2 |
| F-16 | Tutorials reappear in playtests: seen cards are per profile, the isolated launcher (13 Dec) starts fresh; not a regression (card code identical on both commits). Content out of date: `crew` (fires on the first bunk), `power` (old shedding order), `gar_y` ("Find ice"), `hint_alerts` (habitat voice); all cards carry Missions-mode fields | M2.2-INV-03; R4; `reports/M2.2a-creator-playtest-findings.md` §3 |
| PX-001 | Landing positive | Retain |
| PX-002 | GAR-Y interrupting/unclear | M2.4 |
| PX-003 | Walker and core restrict freedom | M2.3/4 |
| PX-004 | Essential equipment unclear | M2.2/3 |
| PX-005 | Catalogue overwhelming | M2.3 |
| PX-006 | Materials access limits expression | M2.2/3 |
| PX-007 | Travel boring | M2.5 |
| PX-008 | Discovery payoff weak | M2.5 |
| PX-009 | Disconnected environmental storytelling | M2.5 |
| M1-001 | Potential science gate too late | M2.5 |
| M1-002 | Direct fabrication legacy code and print timing | M2.2/3 |
| M1-003 | Distant resource prerequisites | T7 |
| M1-004 | Home-site viability/ownership | PX-003 |
| M1-005 | Crew held and missing mission outcomes | M2.6 feasibility/M7–8 |

Do not close issues merely because code changes or tests pass. Require evidence suitable to the issue. Full failure lines and original test names preserved in audit reports.

M2.1 acceptance (D-119) does not close Q3–Q7, T1–T7 or the 34 remaining failing tests; see final report §4 for individual routes. Engine warnings, the disclosed 13 Dec how_it_works.cfg incident and all prior investigations retained.

M2.2 investigation accepted for direction only (D-122). M2.2a authorised conditionally (D-129) and implemented on branch m2.2a/survival-ownership for review; it closes nothing. F-1–F-8 are M2.2a findings (report §8).
