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

Do not interpret pass count as game quality. Full reports retain test method and caveats. M3–5 and all later contracts unchanged.
