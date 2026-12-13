# Issue register — open unless explicitly verified
| ID | Finding | Route |
|---|---|---|
| S1 | Duplicate legacy save migration when user:// flag absent; observed | M2.1 P0. **Accepted D-119; consolidated into main (D-120)**: fingerprint marks carried through later saves and renames; fixture tests and a copy probe pass; creator in-session save and same-profile restart pass. See final report §2. |
| S2 | Tests can write real saves | M2.1 P0. **Accepted D-119; consolidated (D-120)**: automation guard fails closed, runner isolates each test, real-save hashes unchanged on every run. One unisolated probe during development rewrote how_it_works.cfg with identical bytes (disclosed, M2.1 report §2). |
| S3–S5 | Compatibility surface, missing v5 mid-opening roundtrip, save shortcuts | S4 **covered and accepted D-119** (opening_save_roundtrip_test, three points); creator F5 save and restart pass. S3 and S5 unchanged; compatibility fixtures preserved; adverse recovery remains future. |
| Q1 | 33 failures + 9 timeout tests; 11 originally unclassified, phase3 now passes | M2.1 triage accepted D-119: all 42 classified individually (M2.1 report §4). 8 obsolete tests updated with citations and now pass; 34 remain failing, each routed (final_assets updated, still fails on Q3). No timeouts remain. |
| Q2 | Survey mast wrong About text; final_assets path expectation; heater/camera actions; vehicle bench failure | M2.1: mast text **corrected, accepted D-119, creator confirmed**. Path check, camera check and vehicle bench were obsolete tests (updated). The heater finding became Q3. |
| T1 | First print guidance contradicts 300m gate | M2.4; **reproduced in M2.1** (report §5): printer empty before 300 m despite Castle's advice; guidance only, nothing blocks progress. Not fixed. |
| Q3 | Heaters draw +2/+3 kW, and their card promises +8/+14 °C, but no code reads heat_levels_c; room temperatures follow the single habitat temperature. Reproduction: final_assets_test "the room warms with the setting" | M2.2 (survival authority); design decision needed, not fixed |
| Q4 | Planned rover route to the west mesa (−2050, 1650) meets a 2.2 m rise over 2 m (grade 1.10) at about (−1360, 1376), plus 0.8–0.93 grades at about (−1670, 1660). Known since the 1 Dec triage. Reproduction: region_terrain_test:56 | M2.5 (exploration/terrain); not fixed |
| Q5 | trench_test: a room up top is no longer refused while the base is in the trench (`_invalid_reason` returns ""). Possible lost rule, intent uncertain | M2.3; not fixed |
| Q6 | Intermittent tests: tube_test (wall-clock waits) and outposts_opening_test (Walker set-down). tube_test fails 2/4 on both 165adcf and the branch (pre-existing); outposts_opening_test failed twice on the branch under load and not on the baseline in 7 runs, with identical walk timing (30 s wall-clock budget for a ~20 s walk; M2.1 report §6) | Open; stabilise when their systems are next touched. Regression not conclusively excluded (D-119 review limitation) |
| Q7 | tests/interior_asset_gallery.gd is a render tool, not a test; it fails headless (save_png on a null image) | D-121: future relocation approved only within a separately authorised brief, preserving the 145/147 inventory comparisons. **Not moved**; open until implemented and verified |
| T2 | 400 kg kit minus 250 intake and 120 solar leaves 30; spending trap | M2.2/3 |
| T3 | Greenhouse planter legacy dependency possible block | M2.2 |
| T4 | First bunk may add 1800 L water and other stores | M2.2 |
| T5 | Legacy emergency lander contradicts newer direction | M2.2; check canon before changing |
| T6 | Intake relies on old power | M2.2 |
| T7 | Necessary outposts not proven reachable | M2.2/5 |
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
