# Creative constitution

**Game Bible V1.0 — review draft | Authority: D-001–018**

Exploration is the primary fantasy; protect architectural expression, wonder and purposeful freedom. The five pillars and seven non-goals are design tests.

Source: [00A_Vision_v1.0.md](sources/00A_Vision_v1.0.md). The complete foundation follows, including acceptance contracts and open issues. Earlier stage instructions, pending questions and register-version labels inside preserved text are historical; D-001–115 and Final Canon Review govern. Candidate examples remain candidates. No current runtime verified.

# Outpost One: Mars — Vision and identity
**V1.0 · 11 December 2026 · Workshop 00A complete**

## One-page vision
**Go further. Make it home.**

Outpost One: Mars is a grounded first-person planetary exploration adventure for curious adventurers and creative builders. Become a pioneering explorer, establish a home on Mars, investigate the silent robotic outposts of Aeolis Reach and extend your capabilities as you uncover what happened and prepare for the crew waiting in orbit.

Exploration is the primary fantasy; habitation is a major complementary source of enjoyment. Engineering, science, survival and transport make the journey meaningful. The player chooses which leads to pursue within an overarching mission. Mars offers wonder and underlying tension, while home provides practical security and emotional attachment. Human solitude is balanced by companionship and a living robotic frontier. The adventure has a meaningful conclusion, with continued freedom afterwards.

### Five approved pillars
1. **Curiosity drives the journey:** Does this give the player a reason to explore?
2. **Ingenuity extends the frontier:** Does this create a meaningful new capability?
3. **Mars is beautiful but unforgiving:** Does this create meaningful exposure rather than inconvenience?
4. **Home is worth returning to:** Does this strengthen the relationship between home and adventure?
5. **Every expedition has a purpose:** Does this make the adventure more meaningful?

### Audience and tone
Primary: curious adventurers. Particularly important complementary audience: creative builders. Supporting appeal: engineering and survival enthusiasts. Grounded adventure with selective simulation; purposeful freedom; expedition-based survival with graduated pressure. The developer's original inspiration was a player who enjoyed Subnautica's base building but struggled to complete its deeper exploration. This motivates investigating accessible tension and satisfying architectural expression, without yet prescribing difficulty settings or construction mechanics.

### Formal non-goals
Not combat-led action, comprehensive engineering simulation, factory automation, colony management, terraforming, endless procedural sandbox or relentless survival. These are boundaries on dominant experience, not blanket bans on individual mechanics. Substantial exceptions require a recorded decision.

## Experience charter and editorial tests
- Exploration motivates the journey; supporting systems should provide satisfying activities rather than competing mandatory progression tracks.
- Authenticity is grounded and selectively simulated. Visual and tactile credibility before unnecessary calculations (editorial recommendation).
- Survival makes preparation and range meaningful; earned capability should make familiar journeys easier. Avoid automatically scaling away mastery (recommendation).
- Home is functional and emotional. Creative expression can justify furnishings without a statistical benefit (proposed evaluation criterion).
- Purposeful freedom means meaningful leads without prescribing every destination.
- Solitude and companionship coexist. Visible robot activity is desirable; comprehensive autonomous simulation is not yet authorised.
- A complete authored adventure precedes optional continued play. No separate endgame campaign is promised.
- Proposed accessibility target: fear should not be a mandatory barrier to completion. Exact assistance, failure and hazard rules remain open.

## Source authority and current state
Workshop approvals govern vision; prior explicit decisions remain unless displaced. Design approval and implementation evidence are independent. Use design statuses Approved / Proposed / Deferred / Superseded; implementation statuses Play-validated / Built unverified / Partial / Not built or unknown. Never infer implementation from approval.

Source map (repository-relative names as reported by kickoff):
- `docs/pillars.md`, opening notes, The heart, The three pillars: 14 Nov exploration-first direction and range progression; five workshop pillars now replace the earlier pillar formulation while retaining its intent.
- `docs/silent-outposts.md`, Decided so far (1 Dec), §§10–12, 15, 17–18: current premise, Mars danger, first-home rules and revised opening. The Heart and crew landing conditions are prior decisions, not final narrative specifications; exact content scale remains subject to scope review.
- `docs/playtest-2026-12-05.md`, The run and Known: documented build route, not a report of outcomes. Slices 1–5 were not hand-played when the guide was written; slice 6 absent from that export.
- `docs/resource-density-2026-12-06.md`, §5: no smelting delay, seconds-long prints, cheaper basics, denser near field and weather finds; reported built but balance not hand-checked.
- `docs/print-shop-audit-2026-12-06.md`, opening and §§1–2: about 93 initial plans and overlapping habitat/survival simulations; recommendations are not proof of removal.
- `docs/test-triage-2026-12-01.md`: dated test snapshot, not current test status.
- `docs/master-design.md`, supersession notes and §1: historical where displaced by pillars, phase 0 and silent-outposts decisions.
- `GAME_BIBLE_KICKOFF.md`, survey, authority and planning sequence: reports Dec 7 changes and uncommitted work; no direct executable verification. `docs/subnautica-loop-gap.md` and `docs/phase0-assessment-2026-11-28.md` referenced but not available directly in this package.

### Current documented route (not approved playable spine)
Land; meet GAR-Y; collect copper/basalt and print stakes; reseat pad cable and light beacon; choose surveyed home site; Walker 1 carries habitat; place habitat; install intake and solar; obtain suit gear; reach farther materials; build garage/trike; locate and recover buggy; unlock machines; scan, sample and analyse. Dec 7 changes reported by kickoff include plain Hab room, indoor suit refill, tube escape and equipment bench recipes. Actual current route and enjoyment remain unverified.

## Decision register V1.0
All entries below are design decisions, not implementation certification. Dates for D-001–006 are historical source dates; D-007–018 are workshop approvals dated 11 Dec 2026.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-001 / 14 Nov | Exploration is the heart; range is progression | Unifies systems; displaces equally weighted design/live/work/survive | Vision, pillars, loop, progression | pillars.md, The heart |
| D-002 / 1 Dec | Silent-outposts premise | Destinations and mystery; displaces scattered cargo motivation | Premise, timeline, opening, atlas | silent-outposts.md, Decided so far, §§1–2 |
| D-003 / 1 Dec | Mars is principal danger | Grounded exposure; robot threats parked | Hazards, survival, encounters | silent-outposts.md §11 |
| D-004 / 2 Dec | Simplify opening repair | Reduce unclear repairs; displaces Depot shelter and Walker repair | Opening, engineering, Walker 1 | silent-outposts.md §17; later §18 further simplifies pad |
| D-005 / 6 Dec | Remove material processing waits | Material availability should enable building; displaces smelting and lengthy printing | Crafting, resources, Print Shop | resource-density §5 |
| D-006 / 6 Dec | Increase basic resource access | Reduce early scarcity; displaces sparse near-field economy | Resources, economy, progression | resource-density §5 |
| D-007 / 11 Dec | Pioneering explorer primary fantasy | Clear identity; displaces competing primary fantasies | Vision, pillars, loop, progression | 00A.1 Q1 |
| D-008 / 11 Dec | Exploration-led combination | Interconnected variety; displaces equally weighted independent loops | Loop, systems, crafting, science, construction | 00A.1 Q2 |
| D-009 / 11 Dec | Wonder with underlying tension | Beauty and vulnerability; displaces horror-led or consequence-free default | Tone, survival, world, audio | 00A.1 Q3 |
| D-010 / 11 Dec | Grounded adventure with selective simulation | Credibility without needless complexity; displaces comprehensive simulation default | Authenticity, systems, scope | 00A.2 Q1 |
| D-011 / 11 Dec | Purposeful freedom | Agency with direction; displaces rigid linear or unguided default | Opening, guidance, world, narrative | 00A.2 Q2 |
| D-012 / 11 Dec | Functional and emotional home | Security and attachment; displaces purely transactional base or colony focus | Habitation, construction, loop | 00A.2 Q3 |
| D-013 / 11 Dec | Expedition survival with graduated pressure | Preparation and mastery; displaces constant maintenance or cosmetic survival | Survival, hazards, range, equipment | 00A.3 Q1 |
| D-014 / 11 Dec | Solitude with companionship and living robotic frontier | Connection and visible change; displaces total isolation or human social simulation focus | GAR-Y, robots, restoration, narrative | 00A.3 Q2 |
| D-015 / 11 Dec | Complete adventure with continued freedom | Finishable product and preserved investment; displaces forced termination or endless-only sandbox | Ending, postgame, scope | 00A.3 Q3 |
| D-016 / 11 Dec | Five design pillars | Consistent feature tests; displaces provisional pillar wording | Vision, pillars, contracts, scope | 00A.4 Q1 |
| D-017 / 11 Dec | Curious adventurers primary; creative builders major complementary audience | Original inspiration and exploration focus; displaces technical-first and incidental building appeal | Audience, accessibility, construction, testing | 00A.4 Q2 |
| D-018 / 11 Dec | Formal seven-part non-goal charter | Prevent drift; displaces informal genre boundaries | Non-goals, contracts, cuts, change control | 00A.4 Q3 |

## Outstanding decisions and risks
Opening versus mystery timing; actual enjoyable repeatable loop; travel density and pacing; construction freedom and optionality; survival resource selection and failure/recovery; accessibility and dread; progression rewards; outpost scope and restoration complexity; GAR-Y behaviour; crew arrival and postgame; overlapping simulations; minimum complete game and vertical slice acceptance. No new feature cuts or implementation work authorised.

## Next stage
See [Workshop 00B continuation](00B_Continuation.md). This document is the approved vision consolidation, not the full GDD or a frozen production specification.

