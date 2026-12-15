# Outpost One: Mars | Development roadmap • 15 December 2026

## Where work actually stands

[Verified main](https://github.com/sedge87/marshab/commit/32a28eddd50dd55f909c5da5143e5b40dcdc90cf) ends at the D-140 records commit. Accepted gameplay baseline is 1fa18ee9ae4723b73a09879419be80b40ff4e3f0. The limited consolidation run stopped at 49/150 under D-140. Do not report this as a fresh full pass. No local build, Claude workspace, private backup or personal saves were inspected in this recovery.

| Stage | Position | What matters in play |
|---|---|---|
| M0 and M1 | Closed | V1.1 approved. Audit and creator feedback retained. |
| M2.1 | Closed | Protect save migration, isolated tests and the accepted baseline. |
| M2.2a | Accepted with limits and consolidated | Core governs air, heat and power where active. Intake reporting, reserve handling, bunk behaviour, tutorial retention option and Slate scroll fixes are recorded. Expanded homes can still fail overnight. |
| Habitation review | D-141 approved outside the GitHub snapshot | Player chooses the home and has a way to understand the consequences. |
| First Home | First implementation brief approved. Delivery and acceptance unverified | Two layouts, comparable conditions, visible forecast, a correctable shortfall and actual dawn outcomes. Confirm Claude status before duplicating work. |
| Remaining work | Design direction or planned work only | Reshaping and refunds, GAR-Y excursion, water and food path, adverse-save recovery. Retain heating, storms, economy, guidance and M2.3 obligations when sequencing. |
| M2.4–6 | Proposed | Companion and opening, travel and evidence, integrated foundations. D-111 author-side work starts early. |
| M3–5 | Three unpassed experience gates | Complete first loop, distinct second expedition, then the complementary option and both orders. |
| M6–9 | Later | Expand after all three gates, bring mission threads together, finish the adventure and continued play, prepare release. |

## First Home • evidence and creative review

The expanded-base failure F-15 matters because a reasonable personal design choice can cost the player a night of sleep. A warning helps only if the available remedy works. Preserve the comparison even if the two starter layouts both pass. The approved brief specifies a separate shortfall case.

**Creator playtest when a build is available.** Use an isolated profile. First build somewhere you would actually want to live, without following a developer script. Say when you think the home is ready and why. Try the other layout under matched conditions. Before sleeping, predict what will happen and try one affordable change. At dawn, note what surprised you and what you feel like doing next. Claude supplies measurements, save checks and technical evidence. Your experience decides whether it feels like your home. A failed technical check and a dull experience are different findings.

**My recommendation for the following review.** Carry the home into one voluntary expedition as soon as its approved stage is reached. Track the reason for leaving, one decision along the way, what the player learns at the site and what changes back home. Keep the reshape step in D-141. Avoid expanding the catalogue just to fill a gap in the journey. No new work is authorised here.

## Outstanding design and production risks

- INV-01 and INV-02 have partial answers in D-141. Validate actual affordability, stock, shell handling, equipment constraints and the boundary between presentation and simulation. Protect D-126.
- INV-03 still needs the broader guidance review. Correct only affected prompts in the first pass. INV-04 Slate redesign remains deferred. Leave Q7 relocation out.
- Keep D-136 visible until recovery is credible in M2.2d. A forecast cannot prove recovery, storm resilience or long-term self-sufficiency.
- D-111 needs a coherent natural explanation for the silences, the evidence and the risk to landing, alongside a feasible fuel route and usable accommodation. Protect unknown discovery order and evidence recovery.
- Target small changes, regress affected systems, reserve broad testing for major integrated changes or release work. Keep human play and scripted checks distinct. No gameplay approval follows automatically from technical closure.

## Dated production evidence

These unchanged records preserve history, including superseded status sentences. Use the table above for current sequencing. Follow relative report paths from the [repository documentation](https://github.com/sedge87/marshab/tree/32a28eddd50dd55f909c5da5143e5b40dcdc90cf/docs/game-bible).

---

# Production roadmap — 14 December 2026
M0 closed; M1 closed D-117; M2.1 closed D-119 and consolidated into main under D-120. M2.2 investigation accepted for direction (D-122) and M2.2a authorised conditionally (D-129); M2.2b–d and later implementation not authorised; Q7 relocation approved for a future authorised brief only (D-121). 14 Dec: M2.2a corrective work authorised and delivered for review (D-130–D-133); M2.2a remains open. **D-134: after formal M2.2a closure, the Habitation and Construction Review is brought forward** (before further M2.2b–d implementation), preserving all M2.2b–d and M2.3 requirements, M2.2-INV-01/02/03 and later validation gates; it has not started. Original [roadmap](game-bible/sources/00F_Production_Roadmap_and_Risks_v0.4.md), [scope contract](game-bible/06_Scope_and_Production.md), [integrated proof](game-bible/sources/00F_Integrated_Playable_Proof_v0.3.md) remain binding. Subpackages are production proposals, not new mechanics or dates. **14 Dec: M2.2a accepted (D-135) and consolidated (D-139); proportionate testing (D-137); Slate redesign deferred as M2.2-INV-04 (D-138); next D-141 after D-140 test exception.** M2.4 onward and all three early gates unchanged.
| Stage | Outcome | Status |
|---|---|---|
| M2.1 | Safe saves, reliable test triage, genuine stability fixes | Closed D-119; consolidated D-120 |
| M2.2 | Consistent survival and resource ownership | Investigation accepted for direction D-122. **M2.2a accepted with documented outstanding requirements (D-135) and consolidated into main (D-139)**; D-136 temporary recovery exception (credible replacement mandatory in M2.2d). **Next: the Habitation and Construction Review (D-134/D-139), a design stage, no implementation authorised**; M2.2b heating/storms/power, M2.2c economy (INV-01), M2.2d recovery/guidance and M2.3 to be replanned after its design approval, all their requirements preserved |
| M2.3 | First home freedom, equipment clarity and access | Proposed |
| M2.4 | GAR-Y, Walker, opening guidance | Proposed |
| M2.5 | Meaningful travel, discoveries, accessible science | Proposed |
| M2.6 | Integrated foundations and credible mission route | Proposed |
| M3 | First satisfying integrated loop | Pending |
| M4 | Meaningfully different second expedition | Pending |
| M5 | Complementary direction and viable alternative order | Pending |
| M6 | Broad expansion after all three gates | Pending |
| M7 | Mission convergence | Pending |
| M8 | Complete adventure and post-ending freedom | Pending |
| M9 | Release readiness | Pending |

Early author-side Heart explanation and mission feasibility must not wait until M2.6. No implementation of later packages until explicitly authorised. No percentage claimed for game completion. Preserve original risk register and scope boundaries.


---

# Implementation register — baseline
Status is evidence-limited, not acceptance. References T = technical audit sections; F = final consolidation; P = creator evidence. See chapters 01–07 and full source contracts.
| System / experience | Evidence and status | Treatment / route |
|---|---|---|
| Descent, beacon | T §3 code and scripted opening pass; P positive | Reuse; manual verify M2.4 |
| GAR-Y | T §3 automatic arrival; follow/navigation tests pass; P interruption | Adapt M2.4; no chosen new introduction |
| Home/site/Walker | T §3 six-cell kit and four sites; P freedom concern; F free exterior placement test | Adapt M2.3/4; investigate viable sites, Walker alternatives |
| Survival and power | T §4 two models; night endurance unverified. M2.2-I accepted for direction (D-122). M2.2a on review branch: core authoritative for air, heat, power at a running core; legacy sim storage/service layer, mirrored; services on core spare power; bunks beds pre-landing; repair of hidden-crew evacuation. 72 h clear-weather only. 14 Dec corrective (D-130/D-131): outdoor kit on each base's own spare power after life support, with a night-reserve forecast on a copy of the core (counted once); intake output, made today/yesterday and running/paused reasons on slate, monitor, build card and notice; playtest launcher -KeepSeenCards (D-132). Creator passed the six corrective checks (14 Dec); Slate live refresh keeps each page's scroll place (F-17, `reports/M2.2a-closure-report.md` §3). Grown bases short at night (F-15) keep the intake paused (`reports/M2.2a-corrective-implementation-report.md`). **14 Dec accepted within evidence limits (D-135) and consolidated:** core-equipped habitat ownership, bunk correction, reserve-aware intake, actual production status, playtest launcher and Slate scroll correction. Legacy/non-core and landed-crew boundaries preserved; no integrated gameplay gate passed | M2.2a accepted with outstanding requirements (D-135), consolidated (D-139); Habitation and Construction Review next; M2.2b–d replanned after its design approval |
| Water/food | T §4 distant silica, gypsum, magnetite; legacy chain T3/T4 | Consolidate M2.2; validate range |
| Fabrication/economy | T §§3–5, T2/T6; materials.gd direct unload conversion and chapter_one print timer inspected at old main | Reuse/adapt M2.2/3; no mandatory processing waits D-005/051 |
| Architecture/interiors | T §5 plain hab, quarters, storage etc; F free placement; P catalogue confusion | Reuse/adapt M2.3 |
| Exploration/world | T §4 resource locations, P boring route and disconnected robot/terminal | Adapt M2.5; candidate atlas not final |
| Science/evidence | Earlier mars_world.gd science gate inspection at old main; field science accessibility unverified; T §6 thermal clues | Investigate M2.5, D-021/022/039/040 |
| Vehicles | T §2 mixed tests; F accepted trike. M2.1: vehicles_test and vehicle_bench_test pass after obsolete expectations were updated (7.5 m/s HabRover, four trike add-ons). Q4 route grade open | Reuse; range gates later; Q4 to M2.5 |
| Saves/recovery | T §9 S1–S5. M2.1 accepted D-119 and consolidated into main (D-120): repeat-safe migration (marks survive later saves), automation guard and isolated runner, live v5 opening round trip at three points, playtest-profile launch option; creator manual save and same-profile restart pass | Accepted; adverse recovery later |
| Heart | T §6 marker, thermal clues, no reveal found | Investigate early D-111; build later |
| Return fuel | T §6 stale methane text, no target/consumer | Build later; early feasibility D-083/111 |
| Crew landing | T §6 held in orbit; pad unavailable, no release found | Build later; four outcomes D-083 |
| Ending/persistent crew | T §6 no reachable ending; roster records only | Build M7–8; D-085; post-ending freedom unverified |


---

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
| T4 | First bunk may add 1800 L water and other stores | M2.2 (measured 900 L, M2.2-I). M2.2a (D-129, branch m2.2a/survival-ownership, **not accepted**; reports/M2.2a-implementation-report.md): at a core pre-landing a bunk is a bed (D-124), no stores; evidence report §5–6. Candidate for closure on review; open **14 Dec, M2.2a accepted with outstanding requirements (D-135):** corrected only within pre-landing solo core scope (bunks are beds, no landed stores or hidden crew); legacy/non-core and landed-crew paths keep their behaviour; parent issue open. |
| T5 | Legacy emergency lander contradicts newer direction | M2.2; check canon before changing. M2.2a (D-129, branch m2.2a/survival-ownership, **not accepted**; reports/M2.2a-implementation-report.md): unchanged; unreachable pre-landing at a core on both commits (report §7). **Corrected 13 Dec (reports/M2.2a-evidence-completion.md §3):** at baseline a one-off contingency reserve could open in the 30–36 h window after the first bunk if a store was emptied; its emergency lander never lands. The branch removes both, with the hidden crew member (F-11). D-125 assessment for the reviewer. M2.2d (D-125). Open |
| T6 | Intake relies on old power | M2.2. M2.2a (D-129, branch m2.2a/survival-ownership, **not accepted**; reports/M2.2a-implementation-report.md): runs on the core's spare power, charged once, outdoor draw; evidence report §5–6. Candidate for closure on review; open 14 Dec corrective (D-130): intake now allowed per base on that base's spare power after life support, with a night-reserve forecast; counted once; open pending review (`reports/M2.2a-corrective-implementation-report.md` §3). **14 Dec, M2.2a accepted with outstanding requirements (D-135):** intake power ownership corrected in viable bases (per-base spare power, night-reserve forecast, counted once); bases that cannot carry their own night stay paused (F-15); open for residual cases. |
| T7 | Necessary outposts not proven reachable | M2.2/5 |
| F-1 | Core has no heat rejection: indoor machine draw warms the cabin without limit (25.5 °C at noon with a water processor) | M2.2b (D-123); found in M2.2a validation |
| F-2 | Walker core alone loses about 7 kWh per 72 h clear weather; long-duration survival unproven | M2.2b |
| F-3 | M2.2a spare-power band FULL_BAND_KWH 1.0 is a tuning value | M2.2b power review |
| F-4 | Several bases: legacy tiers global, conservative all-cores rule; services at a base without a running core do not run | M2.3/A4 |
| F-5 | Uncharged legacy items (galley, dispenser, comms, exercise, medical) follow tiers, not charged to the core | M2.2b |
| F-6 | After crew landing the core models only the player's air and heat | M7–8 |
| F-7 | Chapter oxygen/food steps still need a bunk (one person); at baseline satisfiable only before the hidden crew's evacuation; kept, flagged | Creator / M2.2d guidance |
| F-8 | Water processor runs only on spare power: fewer hours than baseline's uncharged running | M2.2b/c |
| F-9 | (See F-13, 14 Dec: in a grown base it does not run at all.) Regolith intake now runs with no solar array, on the core's spare roof solar (+46 kg in 48 h, about 7 h on; the feedstock step completes). Contradicts the 5 Dec as-built note "the core's own power doesn't run it… that's why the solar array is in the crate" (silent-outposts §18). The opening's reason for the array weakens | Reviewer / M2.2c with M2.2-INV-01; evidence-completion §3 case G 14 Dec (D-130): with no array the intake still runs on spare roof solar (six cells: 71 kg in two sols); the opening's reason for the array stays weak; with M2.2-INV-01. |
| F-10 | A placed battery bank (old-sim 50 kWh; a "later" plan, reachable in Creative and older saves) powers nothing at a core base. Baseline: it ran the intake 20.6 h at night (+100 kg / 48 h). Branch: +59 kg by day only; its stored energy is kept but unused | M2.2b power review; evidence-completion §3 case H |
| F-11 | D-125: the branch removes the baseline's one-off window reserve (tank refilled to the 100 L cap, +18 kg food, +8.4 kg O₂) together with the hidden crew member. At baseline it was reachable only by emptying the bunk's 900 L within about 30 h, and its emergency lander never landed | Reviewer (D-125) / M2.2d; evidence-completion §3 14 Dec: unresolved, returns for review under D-125; not claimed satisfied (`reports/M2.2a-corrective-implementation-report.md` §8). **14 Dec, M2.2a accepted with outstanding requirements (D-135):** **D-136 temporary exception**: removal of the one-off window reserve accepted for now only; credible replacement recovery mandatory in M2.2d (incl. adverse save/load and viable fallbacks) before integrated survival acceptance. Recovery not passed. Original evidence kept (pre-evacuation availability, pending-delivery uncertainty). |
| F-12 | Older chapter saves (`solo = false`) with a core: the bunk crew still lands stores and now survives (no freezing), drawing about 7 L/sol. Probably unreachable in real saves (solo arrived 2 Nov, cores 7 Nov); not verified against real saves | Reviewer; evidence-completion §3 case E |
| F-13 | **M2.2a defect (creator playtest 14 Dec):** at a core the regolith intake runs only while the core battery is within 1 kWh of full (FULL_BAND_KWH). In the creator's base (16 added cells) it never ran: 0 kg over the session and 0 kg in a reproduced 24 h sleep; baseline on the same save +63 kg (+74 kg with the added rooms removed; branch +9 kg). The placed array no longer powers the intake directly, contrary to the opening text. Extends F-9 | Reviewer + creator before M2.2a acceptance; recommended correction R1 (D-130 candidate); `reports/M2.2a-creator-playtest-findings.md` §1 **14 Dec corrective code (D-130), open pending review and creator playtest:** FULL_BAND dependence removed; per-base reserve-aware allocation. Six cells 71 kg/2 sols (was ~46 kg/48 h); creator save with added rooms removed 111 kg/48 h (was 47.5). **Creator save as saved still 0 kg**: its night is already short (F-15), so the intake correctly waits; conflict reported, that portion stopped (`reports/M2.2a-corrective-implementation-report.md` §§3–4). **14 Dec, M2.2a accepted with outstanding requirements (D-135):** power ownership corrected in viable bases; creator checks passed; residual: grown bases short at night produce nothing (F-15). |
| F-14 | Pre-existing (both commits): the intake's 150 kg a sol is shown as if it were output: slate "150.0 kg a sol from 1 regolith intake", the "Regolith is coming in" notice (fires on any generation, not on output) and the build-bar card. Real baseline output 63–74 kg a sol from a double-counted array. No text says "overnight" | R2; figure with M2.2-INV-01; `reports/M2.2a-creator-playtest-findings.md` §1.3 **14 Dec corrective code (D-131), open pending review:** slate shows made today/yesterday and running/paused with a reason (now also at a core base), monitor PAUSED, build card and notice qualified, notice needs real output; 150 kg kept provisional (`reports/M2.2a-corrective-implementation-report.md` §6). **14 Dec, M2.2a accepted with outstanding requirements (D-135):** information corrected (actual output, made today/yesterday, pause reasons); creator checks passed; 150 kg rate provisional (INV-01). |
| F-15 | Pre-existing (both commits), survival-critical: added rooms' night heat loss (base_power.gd, 0.0025 kW/°C per cell) drains the core battery; the creator's base goes flat at about 23:00, below 0 °C by 00:45, critical alert, sleep refused; the real playtest save shows 8.5 °C at dawn. Nothing warns at plan time | Q3 / M2.2b or the Habitation and Construction Review; R3; `reports/M2.2a-creator-playtest-findings.md` §2 **14 Dec measured, unchanged (no thermal work authorised):** creator save as saved after the fix min −0.6 °C, 2.4 h unpowered, 3.0 h under 12 °C, sleep refused; rooms removed min 8.6 °C, never unpowered. Blocks intake output in grown bases (`reports/M2.2a-corrective-implementation-report.md` §4). High priority. **14 Dec, M2.2a accepted with outstanding requirements (D-135):** **survival-critical, open, high priority**; no home-sustainability claim; route Habitation and Construction Review (D-134/D-139) then M2.2b. |
| F-16 | Tutorials reappear in playtests: seen cards are per profile, the isolated launcher (13 Dec) starts fresh; not a regression (card code identical on both commits). Content out of date: `crew` (fires on the first bunk), `power` (old shedding order), `gar_y` ("Find ice"), `hint_alerts` (habitat voice); all cards carry Missions-mode fields | M2.2-INV-03; R4; `reports/M2.2a-creator-playtest-findings.md` §3 **14 Dec (D-132):** `tools/playtest.ps1 -KeepSeenCards` keeps seen cards (read only, [seen] only); default fresh. Content deferred (D-133). Open. **14 Dec, M2.2a accepted with outstanding requirements (D-135):** launcher option accepted (D-132); tutorial content deferred (D-133, INV-03); open. |
| F-17 | **Creator corrective playtest 14 Dec:** the slate's Base tab jumps back to the top while you scroll, every time something on it updates (the page is rebuilt with a new scroll at 0; same on Today, Map › Here and Radio pages, which share the live refresh). Exact feedback in `reports/M2.2a-corrective-playtest-feedback.md`. **Corrected on the review branch** (live refresh keeps each scroll's place, clamped; tabs, other pages and raising the slate open at the top); open until the M2.2a closure decision and creator confirmation | M2.2a closure; `reports/M2.2a-closure-report.md` §3 **14 Dec, M2.2a accepted with outstanding requirements (D-135):** technically validated (15/15 checks, rendered first frame); manual confirmation open, at the next ordinary playtest (no dedicated session). |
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

M2.2a corrective work (D-130–D-133, 14 Dec) is code on the review branch; it closes nothing. F-13, F-14, F-16 and T6 stay open pending review and the creator playtest; F-15 and F-11 unresolved.

14 Dec: creator passed all six corrective playtest checks (`reports/M2.2a-corrective-playtest-feedback.md`); F-17 opened and corrected on the branch. M2.2a prepared for closure, not closed (`reports/M2.2a-closure-report.md`). F-15 and F-11 (D-125) unresolved and carried for decision.

14 Dec: M2.2a accepted with documented outstanding requirements (D-135) and consolidated (D-139; `reports/M2.2a-consolidation-report.md`). No issue closed by acceptance; F-1–F-17 and all Q/T/PX/M1/S issues retained with their evidence. High-priority carry-forward: F-15, F-2, F-1, F-3, F-4, F-5, F-6, F-7, F-8, Q3, T2/T3/T5/T7, F-9–F-12; D-136 recovery obligation for M2.2d; D-111 feasibility obligations; Q7 unchanged (D-121 conditional).


---

# Validation register
| Evidence | Revision | Result / limitation |
|---|---|---|
| Original headless import/menu | 45bf976 | Pass with editor noise; no rendered gameplay |
| Original suite | 45bf976 | 101/144 pass, 34 failures, 9 assertion timeouts |
| Creator play | Unknown local/export SHA | Positive descent/beacon, issues PX-002–009; no full route or save proof |
| Rendered scripted smoke | Preservation branch, exact SHA not supplied | 10/10 reported; not manual input |
| Final suite | 165adcf | 103/145 pass, 33 failures, 9 timeouts; extra path assertion in existing failing test |
| Save hashes | Final consolidation | 81 Documents + 834 AppData files match backup per report |
| Remote and fresh clone | 165adcf | Remote SHA independently checked; clone and 161 LFS files reported verified |
| M1 acceptance | D-117 | Baseline accepted; no gameplay gate certified |
| M2.1 isolated suite | d223f26 | 113/147 pass, 34 fail, 0 timeout, 0 isolation; all 42 original non-passes classified (original 145: 111/34/0 vs M1 103/33/9; both new tests pass; no M1 pass now fails); real saves 915 files unchanged. See reports/M2.1-implementation-report.md §6 |
| M2.1 save safety | 02e8860–d223f26 | save_migration_test 21 checks (fixtures, incl. marks surviving resave and rename); copy probe 0 imported; opening_save_roundtrip_test 77 checks at three points; fresh-checkout guard exits 132 when unisolated or uncompiled |
| M2.1 real saves vs 12 Dec backup | after all M2.1 work | 81 + 834 hashed files match; only extra files are engine logs (5 from the disclosed 13 Dec incident) and pre-backup caches; how_it_works.cfg identical, timestamp restored |
| M2.1 rendered scripted smoke | 013f492 | 12/12 OK, windowed Vulkan; scripted, not manual input; predates the final code (d223f26); exported builds untested |
| M2.1 intermittent tests | 165adcf vs 013f492 | tube_test 2/4 fail on both (pre-existing); outposts_opening_test 0/4 fail on both side by side, 2 fails seen on the branch under load; walk time identical (~20 s of a 30 s wall-clock budget); load sensitivity likely, regression not conclusively excluded |
| M2.1 creator play | d223f26 via tools/playtest.ps1 (isolated profiles) | Initial six pass, first print pending; final first print, in-session save/reload and same-profile restart all pass; exact feedback in reports/M2.1-creator-feedback.md |
| M2.1 acceptance | D-119 | Closed; no later gameplay gate accepted; exported build checks outstanding |
| Consolidation | D-120 | main fast-forwarded fdf8428 → 39a43ba (reviewed tip; no merge commit, no history rewrite), then one docs-only closure commit; tree outside docs/ identical to d223f26. Final main SHA and remote/LFS checks are recorded in the consolidation report (a commit cannot name its own SHA) |
| M2.2 investigation probes | 5dfa199 (disposable copy) | Measurements only, no assertions; four sites 72 h clear weather; preserved with hashes (reports/M2.2-evidence) |
| M2.2a targeted test | m2.2a/survival-ownership | core_authority_test 57/57 (isolated) |
| M2.2a four-site probe | 5dfa199 vs branch | 72 h clear weather; branch margins ≥ baseline; first allocation rejected (night flat up to 7.2 h) and replaced; short runs, not long-duration proof (report §5) |
| M2.2a full suite | branch | 148 tests: 114/34/0, 0 isolation; same 34 failures as M2.1 (113/34/0 + new core_authority_test); real saves 915 files unchanged; 27 relevant tests identical before/after (report §6) |
| M2.2a rendered smoke | 5dfa199 vs 3b1c5a9 | Windowed, isolated, scripted (not hand-played). Branch: slate room 20 °C = core, power bar = monitor (3.7 kW made, 2.9 kW used, 100%), first bunk adds nothing, no evacuation. Baseline: room 12 °C and later −23 °C vs core 20 °C, monitor battery 0%, bunk +900 L, evacuation (evidence-completion §4.2) |
| M2.2a D-125 comparison probe | 5dfa199 vs 3b1c5a9 | Cases A–H incl. baseline states loaded on the branch; measurements only. Baseline window reserve existed, lander never landed; branch neither; stores kept on load (evidence-completion §3) |
| M2.2a playtest launcher | branch | tools/playtest.ps1 -NoCopy, headless quit-after 900: starts in a throwaway profile. Creator playtest not yet done |
| M2.2a creator playtest (hand-played) | branch 3b1c5a9 | Creator, 14 Dec, isolated launcher, new Survival game, about 2 sols. Feedback verbatim (`reports/M2.2a-creator-playtest-feedback.md`); power system understandable; intake made 0 kg; tutorials reappeared |
| M2.2a intake overnight probe | 5dfa199 vs 3b1c5a9 | The creator's save loaded in a throwaway profile, slept 24 h with the game's own sleep. As saved: baseline +63.1 kg, branch 0.0 kg; added rooms removed: baseline +74.4 kg, branch +9.4 kg; both commits flat battery 23:00 and module cold as saved (`reports/M2.2a-creator-playtest-findings.md` §1.2, §2) |
| M2.2a corrective (D-130–D-133) | corrected copy of the branch | New intake_power_test 24 checks PASS (six cells 71 kg/2 sols, made = store rise, charged exactly when running, night safe, save/load, sol boundary, two-base allocation); core_authority_test 57 checks, 3 assertions changed with justification; 28 relevant tests same verdicts (16/12); full suite 149: 114/35/0, 0 isolation, 915 real saves unchanged; extra failure tube_test intermittent on both commits (rerun fail then pass on each). Creator save probe 48 h: as saved 0 kg (F-15 conflict), rooms removed 111 kg (was 47.5); direct-array candidate worse for survival. Rendered smoke 8 shots; launcher 3 modes, 1,448 real files identical (`reports/M2.2a-corrective-implementation-report.md` §§3–7) |
| M2.2a corrective creator playtest + F-17 Slate scroll | corrected branch | Creator passed all six corrective checks (14 Dec). F-17 reproduced first (new slate_scroll_test: 4 FAIL before), PASS 15 checks after; rendered first frame after each redraw 942 px kept (before 0). Targeted by creator instruction: 23 slate-related tests + slate_scroll_test: 18/5/0, same 5 failures as before, 915 real saves unchanged; full run stopped at 117/150 (gar_y_nav_test intermittent). No fresh full baseline (`reports/M2.2a-closure-report.md` §§3, 5) |
| M2.2a acceptance and consolidation (D-135–D-139) | 1fa18ee code; main fast-forwarded | Creator passed six corrective checks; slate_scroll_test 15/15 checks with rendered first-frame evidence (Base and Log pages only directly tested). Targeted Slate run: **23 tests** 18 pass / 5 fail, all 5 failing before (closure report said 24: one counted twice; corrected visibly). Last complete full suite: corrective 149 tests 114/35/0/0 (35 incl. intermittent tube_test); stopped closure run 117/150 not a complete result (gar_y_nav_test intermittent, not excluded as regression). **D-140: creator exception, no consolidation full suite.** The post-merge run was stopped at 49/150 (33 pass / 16 fail, all verdicts matching the corrective run; real saves unchanged); a first attempt on a fresh checkout was invalid (import incomplete) and stopped. Details: `reports/M2.2a-consolidation-report.md` §3a. No gameplay gate accepted. |

Do not interpret pass count as game quality. Full reports retain test method and caveats. M3–5 and all later contracts unchanged.


---

# Development changelog
- 12 Dec: M0 approved D-116. M1 read-only audit at 45bf976; duplicate save side effect disclosed; no existing saves changed.
- 12–13 Dec: developer preserved December work, backup and rollback tag; free exterior machine placement, ladder and roof solar, scanning, rope and alert improvements, models and voice assets, survey mast. Trike accepted, original lockers/bench retained; alternatives, orphaned scene/addon and obsolete teardown test quarantined. Mast rig and site placement test corrected. Main fast-forward to 165adcf, LFS and clone verified per developer. No new M2 gameplay implemented. Full intermediate preservation report/sheets/logs not attached here; summary retained.
- 13 Dec: M1 closed, M2.1 authorised D-117; shared documentation D-118. Package created; repository installation pending. Next D-119.
- 13 Dec: living Game Bible installed in docs/game-bible/ (fdf8428 on main, pushed; checksums verified). M2.1 implemented on branch m2.1/technical-stability (base fdf8428, final code d223f26, pushed for read-only review, not merged): S1 repeat-safe migration, S2 automation guard and isolated runner, S4 v5 opening round trip, Q2 survey mast text, Q1 triage of all 42 (8 obsolete tests updated with citations and now passing, 34 routed; suite 113/147 pass, 0 timeouts), playtest-profile launcher. Evidence completion found and fixed two M2.1 defects (migration mark lost on resave; guard not failing closed without a class cache). Disclosed: one unisolated development run rewrote how_it_works.cfg with identical bytes. New issues Q3–Q7 routed, none fixed. No decisions taken; D-119 next. Gate: awaiting ChatGPT and creator review.

- 13 Dec (closure, ChatGPT record): living Game Bible installed on main fdf8428 (developer checksum report); M2.1 implemented at d223f26 and reported at 39a43ba. Save migration, isolation, opening roundtrip, mast text and test triage completed; two defects found in evidence completion corrected. Full suite 113/147, 34 failures, no timeouts. Historical safety incident retained. Creator initial and follow-up playtest accepted. D-119 closes M2.1; D-120 permits consolidation only; D-121 future Q7 relocation only. Next D-122. No M2.2 implementation. See final report and exact creator feedback.
- 13 Dec (consolidation, D-120): main fast-forwarded fdf8428 → 39a43ba, the reviewed tip (no merge commit, no force push, no history rewrite), then a docs-only closure commit. Code, tests and assets identical to accepted d223f26. Added Decision Register V10 (D-001–D-118 byte-identical to V9; D-119–D-121 appended), M2.1 approval, exact creator feedback, evidence index, consolidation brief, first report draft and the M1-closed originals of the seven changed registers. Branch register detail kept; closure authority appended. Game Bible V1.1 unchanged. Q7 not moved. Final main SHA, remote, LFS and backup checks are in the consolidation report. Next D-122; M2.2 not authorised.

- 13 Dec (M2.2a, D-122–D-129): creator approved D-122–D-129; Decision Register V11.0 (D-001–D-121 verbatim from V10, D-122–D-129 and the exact creator response appended verbatim); next D-130. M2.2-INV-01 construction material economy opened for M2.2c. M2.2a preflight completed before code (reports/M2.2a-preflight.md); original investigation and probe evidence preserved privately with hashes, redacted public copies. M2.2a implemented on review branch m2.2a/survival-ownership from 5dfa199: core authoritative for air, heat and power at a running base core; legacy sim mirrored and kept as store/service layer; services on core spare power charged once (intake as outdoor draw); bunks beds before landing; repeat-safe hidden-crew repair; screens agree. First allocation found to drain the battery at night in validation and replaced before results. New core_authority_test 57/57; four-site 72 h probe baseline vs branch; full suite in report §6.3. Nothing closed; T4/T6 candidates for review; F-1–F-8 new findings. Not merged; M2.2b–d not started; Q7 not moved.
- 13 Dec (M2.2a evidence completion, docs only; no code change after 3b1c5a9; not accepted): review branch pushed and SHAs given; outstanding source reading completed (00A/00B/00C full, 00F appendices A–C, pillars, resource-density, historical survival docs); D-125 reconciled by a baseline-vs-branch probe including baseline states loaded on the branch (report correction: a one-off window reserve existed at baseline); rendered smoke on both commits; creator playtest sheet; isolation kept (no further unisolated imports; real saves 915 files identical); new findings F-9–F-12; M2.2-INV-02 (habitat core, modules, room types) opened for review before M2.2b. D-130 unused. reports/M2.2a-evidence-completion.md.
- 14 Dec (M2.2a creator playtest follow-up, docs only; no code change after 3b1c5a9; not accepted): creator feedback kept verbatim with both screenshots; intake discrepancy reproduced by sleeping on the creator's save (branch 0 kg, baseline 63 kg) and traced (F-13 M2.2a defect, F-14 nominal rate shown as output); night power failure found on both commits (F-15); tutorials reappear because the isolated launcher starts a fresh profile, not a regression, inventory and stale cards (F-16); M2.2-INV-02 widened (Walker delivery, building experience, base essentials), M2.2-INV-03 opened, M2.2-INV-01 unchanged; corrections R1–R5 proposed, none implemented. D-130 unused.
- 14 Dec (M2.2a corrective work, D-130–D-134; not accepted, M2.2a open): Decision Register V12.0 (V11 verbatim, D-130–D-134 and the exact creator response appended); next D-135. Intake allowed on each base's spare power after life support with a night-reserve forecast, counted once (F-13, T6); actual production, made today/yesterday and pause reasons on slate (now also at core bases), monitor, build card and notice (F-14); playtest launcher -KeepSeenCards (F-16), default fresh; tutorials unchanged (D-133). Creator's 22-cell base still 0 kg because its own night is short (F-15): conflict reported, no thermal change. Full suite 149: 114/35/0 (tube_test intermittent on both commits), 915 real saves unchanged. Habitation and Construction Review after M2.2a closure (D-134), not started. `reports/M2.2a-corrective-implementation-report.md`
- 14 Dec (M2.2a closure preparation; not closed): creator passed all six corrective playtest checks, feedback verbatim (`reports/M2.2a-corrective-playtest-feedback.md`). F-17 Slate scroll reset on live updates fixed (`pda_screen.gd` live refresh keeps each scroll's place, clamped; tabs, pages and raising the slate open at the top) with new `tests/slate_scroll_test.gd`. Targeted testing on the creator's instruction; full-vs-targeted policy put to ChatGPT. D-125/F-11 and F-15 carried for decision; D-135 available. `reports/M2.2a-closure-report.md`

For each future package record date, base and result SHA, changed files, issue IDs, decision authority, tests, creator feedback, remaining risks and explicit gate decision.
- 14 Dec (M2.2a acceptance and consolidation, D-135–D-139, docs only): creator accepted M2.2a with documented outstanding requirements; D-136 temporary emergency-reserve removal (credible recovery mandatory in M2.2d); D-137 proportionate testing; D-138 Slate redesign deferred (M2.2-INV-04); D-139 consolidation and Habitation and Construction Review. Decision Register V13.0 (V12.0 verbatim + delta + exact approval + Slate reflection); next D-140. Closure package stored (one redacted file); prior living records archived in closure-history/M2.2a-closed. Accepted code 1fa18ee; main fast-forwarded from 5dfa199 to the closure commit (no merge commit, no force push); final SHAs, full-suite result (run after the merge by creator choice) and private backup verification in reports/M2.2a-consolidation-report.md. Open: F-15 (high), F-1–F-12, F-16 tutorials, F-17 manual confirmation, Q3, T2/T3/T5/T7, D-111 obligations; Q7 unchanged.
- 14 Dec (D-140, docs only): creator exception to the consolidation full suite; M2.2a consolidated on the existing automated, targeted, rendered and creator-playtest evidence with their limitations. Running suite stopped at 49/150, all verdicts matching the corrective run; real saves unchanged; partial results kept. Going forward, proportionate risk-based testing: full suites only for major architectural changes, substantial integrated milestones and release candidates. Next D-141.


---

# M2.2a consolidation report — 14 December 2026

Authority: D-135–D-139 (Decision Register V13.0). This consolidation is docs only. There is no gameplay implementation, no Q7 relocation and no unrelated change. D-140 (added later on 14 Dec): no consolidation full suite required. Next decision: D-141.

## 1. Preflight (verified before any change)

| Item | Expected | Found |
|---|---|---|
| main, local and remote | `5dfa199ccf8cfe4e49f0a0e5d8915b8aaf575b0c` | same (`git ls-remote`) |
| `m2.2a/survival-ownership`, local and remote | `b3dc500c354c2d9a92b48bc73787e448ccc6acee` | same |
| Accepted final code | `1fa18ee9ae4723b73a09879419be80b40ff4e3f0` | ancestor of b3dc500 |
| Earlier commits | 3b1c5a9, 3325a0c, fa0389b | all ancestors of b3dc500 |
| main → branch | fast-forward possible | yes (`merge-base --is-ancestor`) |
| 1fa18ee..b3dc500 outside `docs/` | none | none |

- **Code changes 5dfa199..1fa18ee:** 11 scripts, 3 tests and `tools/playtest.ps1` (listed in the implementation, corrective and closure reports).
- **Package:** `M2.2a-final-closure-package.zip`, SHA-256 `002c5f98…0e42`. All 15 entries in `SHA256SUMS.txt` matched.
- **Existing evidence checksums:** OK, as at closure preparation: M2.2a-evidence (7), completion (32), playtest-followup (8), corrective (31) and closure-scroll.
- **Pre-existing limitation (unchanged):** `approval-packages/M2.2a-approval/SHA256SUMS.txt` names the unredacted investigation file. Since c0b3d9b it has been stored as `.redacted.md`. The new closure package copy has the same limitation (its README explains).
- **LFS:** 161 files; none missing from the clean checkout of 1fa18ee; `git lfs fsck` OK. No LFS object changed since main.

## 2. Records consolidated (this commit, docs only)

- **Decision_Register_v13.0.md:** V12.0 verbatim (checked by exact substring), then:
  - the D-135–D-139 table;
  - the exact creator approval;
  - the earlier Slate reflection, verbatim;
  - the 14 Dec testing request.
  - V8–V12 are all kept.
- **approval-packages/M2.2a-closure/:** the package as supplied, plus a README.
  - One file is redacted (the user name in two paths). It is byte-identical to the earlier redacted copy.
  - The supplied implementation report is the 13 Dec original; the repository copy keeps its later correction notes.
  - The supplied `.webp` is a compressed copy of the PNG already preserved in the repository.
- **closure-history/M2.2a-closed/:** the nine living records exactly as at b3dc500, kept before this update.
- **Living records updated:**
  - M2_START_HERE and M2_HANDOVER;
  - PRODUCTION_ROADMAP;
  - IMPLEMENTATION_REGISTER;
  - ISSUE_REGISTER:
    - T4: corrected in pre-landing solo core scope only.
    - T6/F-13: corrected in viable bases.
    - F-14: information corrected.
    - F-16: launcher accepted, tutorial content deferred.
    - F-17: technically validated; manual confirmation open.
    - F-11: D-136 exception; recovery not passed.
    - F-15: survival-critical and open.
    - No issue is closed, and F-1–F-17 and every Q/T/PX/M1/S issue is kept.
  - INVESTIGATION_REGISTER: INV-01 to INV-03 routed into the Habitation and Construction Review; INV-04 added as deferred (D-138); all earlier investigations kept.
  - VALIDATION_REGISTER, DEVELOPMENT_CHANGELOG, M2.2a_APPROVAL (new header; earlier record kept below it).
- **Closure report count, corrected visibly:** the targeted Slate run was **23 tests**, not 24, because `slate_scroll_test` was counted twice. 22 earlier + 1 new = 23 = 18 pass + 5 fail. The original wording is kept, with a dated note (§5 there).

## 3. Final full suite (D-137): superseded by the D-140 exception

- **First attempt, invalid and stopped:**
  - Run on a clean `git worktree` of 1fa18ee, with the runner's own isolated first import.
  - That checkout has no `*.import` files, which git ignores. Headless `--import` stopped after the editor layout, with "Blender path is invalid" and 0 files imported, so models failed to load.
  - Example: `airlock_interlock_test` failed on "Preload … mh_airlock_surround.glb has no resource loaders" (it passed in the corrective run).
  - This is an environment fault, not a code result. The run was stopped after 6 tests; its partial result is not used.
- **Creator decision (14 Dec, while it ran):** asked whether to wait about an hour before merging, the creator chose "Merge now, test later". Main was therefore fast-forwarded before the final suite. This departs from the brief's order, by the creator's choice.
- **Final run setup:**
  - The same clean 1fa18ee checkout.
  - Its tracked files are unchanged (`git status` shows only 6 untracked `.uid` files made by the stopped import).
  - The import cache (8,554 files) and the 3,686 `*.import` settings were copied from the corrective test copy, which was imported from the same assets.
  - `tools/run_tests.sh --jobs 4 --timeout 600 --check-real-saves`; each test has throwaway APPDATA/LOCALAPPDATA and `OUTPOST_ONE_TEST_ROOT` (the M2.1 guard).
- **Result: stopped under D-140 (see §3a).**

### 3a. D-140: creator exception, run stopped safely
- **The instruction:** the creator ruled that no further full suite is required for M2.2a consolidation (exact words in Decision Register V13.0, D-140).
- **Stopped:** the runner and its Godot processes (only those started for this run).
- **Partial result:** 49 of 150 tests finished: 33 pass, 16 fail, 0 timeout, 0 isolation.
  - **All 49 verdicts match the corrective full run**, so there is no new failure.
  - Real saves: 915 files hashed read-only after the stop; identical to the run's starting hashes.
  - Evidence (sanitised): `M2.2a-evidence/consolidation/` (summaries, run output, first-attempt import errors, save check, `SHA256SUMS.txt`). Raw logs are in the private backup.
- **Accepted test basis (D-140):**
  - the corrective full suite (149 tests: 114/35/0/0);
  - targeted Slate run (23 tests: 18/5; all 5 failing before);
  - `slate_scroll_test` 15/15 and rendered first-frame evidence;
  - six creator corrective checks passed.
- **Limitations kept:**
  - no complete full run on 1fa18ee;
  - the stopped closure run (117/150) and this stopped run (49/150) are partial;
  - tube_test and gar_y_nav_test are intermittent, and gar_y_nav is not excluded as a regression;
  - Slate scroll directly tested on the Base and Log pages only;
  - no gameplay gate accepted.
- **No new material blocker found.**

## 4. Consolidation

- **First closure commit:** `11bba55f507ec3a5c4e68b4d72b2af60997d7559` (docs only). Its non-docs tree is identical to 1fa18ee: no non-docs file differs, `scripts`, `tests` and `assets` have the same tree ids, and every other top-level entry is identical.
- **main:** fast-forwarded `5dfa199` → `11bba55` (`git fetch . branch:main`; no merge commit), then pushed normally. `ls-remote` showed main and the review branch both at 11bba55. LFS dry-run: 0 objects to upload.
- **Second commit (this D-140 records commit):** docs only, also fast-forwarded and pushed. Its SHA is given in the confirmation returned to ChatGPT and in the private backup README; a commit cannot name its own SHA.
- **Kept:** the review branch (not deleted), `m1-baseline`, the earlier tags and all earlier backups.
- **Private backup:** `<home>\Backups\OutpostOne-2026-12-14-M2.2a-closed\`, holding:
  - the Game Bible at the final commit;
  - both received packages as zips;
  - patches 5dfa199..final, and the accepted-code diff (non-docs, 5dfa199→1fa18ee);
  - a refs bundle of main and the review branch, which needs 5dfa199 first;
  - unredacted evidence (the M2.2 investigation, M2.2a evidence, and raw corrective, closure and consolidation runs);
  - a manifest.
- **Recovery tested:** the bundle was fetched into an empty repository holding only 5dfa199. The resulting main tree equals 11bba55's tree (`7356c32…`), and fsck is clean.
- **LFS binaries** are not in bundles: they are on GitHub (verified by the dry-run) and in the working copy.

## 5. Preservation

- **Never staged, stashed, reset or cleaned:**
  - the working tree's `export_presets.cfg` and `project.godot` modifications;
  - the quarantined untracked files (addons/dialogue_manager, athlete_walker assets, surface_rover_bench, Lander_Bench, Lockers);
  - the `.uid` files.
- **Personal saves and settings:** not opened. Hashed read-only by the runner (§3a).
- No branch was deleted, no history rewritten and nothing force-pushed. The review branch, `m1-baseline` and earlier backups are kept.
