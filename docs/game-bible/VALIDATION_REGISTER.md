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
| M2.1 isolated suite | d223f26 (branch) | 113/147 pass, 34 fail, 0 timeout, 0 isolation (original 145: 111/34/0 vs M1 103/33/9; both new tests pass; no M1 pass now fails); real saves 915 files unchanged. See reports/M2.1-implementation-report.md §6 |
| M2.1 save safety | 02e8860–d223f26 | save_migration_test 21 checks (fixtures, incl. marks surviving resave and rename); copy probe 0 imported; opening_save_roundtrip_test 77 checks at three points; fresh-checkout guard exits 132 when unisolated or uncompiled |
| M2.1 real saves vs 12 Dec backup | after all M2.1 work | 81 + 834 hashed files match; only extra files are engine logs (5 from the disclosed 13 Dec incident) and pre-backup caches; how_it_works.cfg identical, timestamp restored |
| M2.1 rendered scripted smoke | 013f492 | 12/12 OK, windowed Vulkan; scripted, not manual input |
| M2.1 intermittent tests | 165adcf vs 013f492 | tube_test 2/4 fail on both (pre-existing); outposts_opening_test 0/4 fail on both side by side, 2 fails seen on the branch under load; walk time identical (~20 s of a 30 s wall-clock budget) |
| M2.1 creator play | Not yet | tools/playtest.ps1 isolated profile; checklist in report §10 |

Do not interpret pass count as game quality. Full reports retain test method and caveats. M3–5 and all later contracts unchanged.
