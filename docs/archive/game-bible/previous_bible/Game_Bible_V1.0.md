# Outpost One: Mars — Game Bible V1.0

**Review draft · 12 December 2026 · M0 in progress**

Go further. Make it home.

## How to use this Bible
Start with the chapter summaries, then consult the complete contracts embedded below them. The approved foundations and D-001–115 remain authoritative. This editorial edition adds navigation, not design decisions. D-116 is reserved for explicit creator approval. No implementation authorised.

Approved = binding design; candidate = possible solution; historical = prior plan; reported implementation = dated claim; verified evidence = evidence limited to its recorded test conditions. No current runtime or gate certified.

## Chapters
- [Creative constitution](01_Creative_Constitution.md) — D-001–018
- [Player experience](02_Player_Experience.md) — D-019–034, D-107–109
- [Seven systems and progression](03_Systems_and_Progression.md) — D-035–058, D-105, D-110
- [World and destinations](04_World_and_Destinations.md) — D-059–073, D-105
- [Narrative and mission](05_Narrative_and_Mission.md) — D-074–088, D-108–111
- [Scope, production and validation](06_Scope_and_Production.md) — D-089–103, D-112–115
- [Canon, dependencies and investigations](07_Canon_and_Investigations.md) — D-104–115
- [Complete Decision Register V7.0](sources/Decision_Register_v7.0.md)
- [Source archive and design history](Source_Index.md)
- [Review and next-stage handover](REVIEW_AND_HANDOVER.md)

## Quick production reference
M0 Bible consolidation and review → M1 audit → M2 critical foundations → M3 first loop → M4 different second expedition → M5 complementary direction and viable order → M6 broad expansion → M7 mission convergence → M8 complete adventure → M9 release readiness. All three early gates must be accepted before broad expansion. See chapter 06 for full checks, scope ledger, risks and AI-assisted asset strategy (ChatGPT, Codex, Blender; optional later Meshy evaluation).

## Review priorities
The final canon paper review found no irreconcilable experience-level conflict. This edition does not independently certify that conclusion. Review the full CL-001–025 ledger and dependency review in chapter 07. Critical unresolved issues include sustainable home, early expression, both branch orders, recoverable evidence, Heart causal explanation, fuel and accommodation. Missing original references remain missing. No new decisions assigned.


---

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



---

# Player experience

**Game Bible V1.0 — review draft | Authority: D-019–034, D-107–109**

The player observes, decides, interacts and understands. Expeditions follow choose, prepare, explore, discover, return and improve. The representative journey is not a fixed quest order.

Source: [00B_Playable_Spine_v1.0.md](sources/00B_Playable_Spine_v1.0.md). The complete foundation follows, including acceptance contracts and open issues. Earlier stage instructions, pending questions and register-version labels inside preserved text are historical; D-001–115 and Final Canon Review govern. Candidate examples remain candidates. No current runtime verified.

# Outpost One: Mars — The playable spine
**V1.0 · Approved 11 December 2026 · Workshop 00B complete**

## Authority and purpose
Vision V1.0 remains authoritative. The creator approved 00B.5 option A with B/B/C on mode, convergence and validation. This is an experience charter, not implementation authorisation or a full Game Bible. Read the complete register alongside it. Earlier explicit decisions survive unless displaced. Design and implementation status are independent.

## Core experience
**Go further. Make it home.** Exploration leads; habitation is a major complementary experience. Science, engineering, survival and transport support the adventure. The macro loop investigates the silent robotic outposts and prepares for the crew in orbit. The expedition loop is choose → prepare → explore → discover → return → improve. Moment-to-moment play is observe → decide → interact → understand. These are flexible structures, not mandatory stages for every outing. Creative sessions need not include an expedition.

## Player journey
| Stage | Intended experience | Authority |
|---|---|---|
| Arrival | Wonder, companionship and a concrete mystery alongside foothold setup | D-002, D-014, D-019 |
| Establishment | Guided viable site choice, ownership, security, early architectural expression | D-020, D-027 |
| First expedition | Voluntary near-field robotic and scientific investigation, manageable preparation, meaningful decision, discovery and return | D-021–024 |
| Frontier | Increasing range, competence, independence and understanding; authored variety; optional creative sessions | D-025–028 |
| Convergence | Multiple leads with meaningful dependencies and milestones; resolve central mystery and mission readiness | D-033, D-002 |
| Continued freedom | Meaningful authored conclusion; retain home and freedom to explore and build | D-015 |

Stages are an editorial synthesis, not fixed chapters or timed targets. First hour should demonstrate the promise; exact duration remains open. Existing opening should be evaluated before adding scripted content.

## Approved workshop outcomes
### D-019 — 00B.1 Q1
Intertwine mystery and first foothold.

Rationale: Integrated opening; displaces separate lengthy prologue or construction-only hook.

### D-020 — 00B.1 Q2
Guided choice among viable home sites with legible trade-offs and recommendation.

Rationale: Ownership without uninformed disadvantage; displaces fixed or unviable sites.

### D-021 — 00B.1 Q3
Curiosity and mystery lead voluntary expeditions, complemented by scientific, practical and creative rewards.

Rationale: Displaces survival urgency or recipe procurement as primary motivation.

### D-022 — 00B.2 Q1
First independent expedition combines small robotic mystery and meaningful science.

Rationale: Complete approachable adventure before major restoration or vehicle prerequisites.

### D-023 — 00B.2 Q2
Deliberate travel rhythm with quiet, observations, optional discoveries and proportionate route planning.

Rationale: Displaces empty travel, uniform encounter density and routine logistical overload.

### D-024 — 00B.2 Q3
Complementary knowledge, capability and creative rewards with player choice after return.

Rationale: Displaces compulsory single reward path and transactional home visits.

### D-025 — 00B.3 Q1
Range-based interconnected progression with increasing independence and ambition.

Rationale: Earned mastery; displaces distance-only progression and compulsory scaling.

### D-026 — 00B.3 Q2
Authored destinations using bounded shared mechanics, differentiated by context and outcome.

Rationale: Displaces bespoke mechanics everywhere, repetitive templates and endless procedural frontier.

### D-027 — 00B.3 Q3
Early meaningful architectural toolkit; functional progression and additional creative discoveries.

Rationale: Displaces universal exploration-gated construction and separate mandatory architecture economy.

### D-028 — 00B.3 Q4
Accessible basic materials and graduated reduction of routine work through capability and bounded automation; specialist discoveries remain meaningful.

Rationale: Displaces permanent manual grind and extensive factory management.

### D-029 — 00B.4 Q1
Legible environmental margins, occasional signalled complications and optional high-risk challenges; accessible core routes.

Rationale: Displaces arbitrary punishment and compulsory extreme tension.

### D-030 — 00B.4 Q2
Prefer in-world recovery, bounded expedition consequences, established achievement protection and configurable severity.

Rationale: Avoid recovery spirals and permanent major setbacks by default.

### D-031 — 00B.4 Q3
Standard adventure with targeted assistance and separate creative play; core adventure accessible with assistance.

Rationale: Displaces one inflexible experience; mode architecture clarified by D-032.

### D-032 — 00B.5 Q1
Adventure first; lightweight creative sandbox later using shared world, assets and construction; no independent campaign.

Rationale: Protects primary production priority; launch timing deferred.

### D-033 — 00B.5 Q2
Broad freedom with meaningful convergence milestones.

Rationale: Displaces rigid sequence, abstract completion checklist and comprehensive compulsory restoration.

### D-034 — 00B.5 Q3
Validate complete first loop, then meaningfully different second expedition before broad content expansion; isolated tests as needed.

Rationale: Displaces mechanics-only proof or broad world first.

## Experience boundaries and editorial tests
- Travel: alternate intentional quiet, observations, investigations and decisions. Planning scales with ambition, not routine checklist burden. Familiar journeys should become easier.
- Discovery: not every discovery needs a material reward or home processing. Scientific understanding and wonder can be rewards themselves.
- Home: both compact practical bases and expressive architectural homes are legitimate. Foundational creative pieces should be available early; exact catalogue deferred. Avoid punishing creative expenditure through essential equipment scarcity. Historical survival floor (silent-outposts.md §15): careful player can live indefinitely at home without outpost restoration.
- Variety: reuse mechanics, not identical experiences. Not every outpost needs restoration. Historical eight-outpost count is not a release commitment.
- Resources: preserve D-005/006; bounded automation serves reduced chores, not factory management. Test activities on first, fifth and twentieth use (editorial heuristic).
- Danger: confidence should grow faster than fear (editorial target). Recognisable risks, preparation, retreat and recovery. Optional extreme conditions must not block essential story outcomes.
- Recovery: protect established achievements by default; avoid circular recovery dependencies. Exact inventory, vehicle and rescue rules deferred. GAR-Y rescue is historical precedent, not verified implementation.
- Assistance: targeted adjustments within Adventure; no story exclusion for assistance. Candidate settings include pressure, navigation and recovery; accessibility candidates include FOV, motion, text, contrast, visual warnings and input alternatives. Exact settings not approved.
- Creative: shared systems, no independent campaign. Adventure first is production priority, not a launch-date commitment. Creative narrative presence and save/rule boundaries deferred.
- Ending: no compulsory 100% completion, elaborate home or universal restoration. Crew behaviour unresolved; no colony-management or separate postgame campaign commitment.

## Validation contract (D-034)
Gate 1: prove opening and first complete loop. Observe curiosity, viable home choice, manageable preparation, voluntary departure, meaningful route or investigation decision, worthwhile discovery, return or bounded recovery, and tangible opportunity.
Gate 2: prove initial repeatability with a meaningfully different second expedition. Observe self-selected objective with less guidance, use of prior knowledge/capability, easier familiar tasks, different discovery/outcome and voluntary choice of further exploration or building.
Use isolated technical tests as needed. Human observation is necessary; automated checks cannot prove enjoyment. Two loops do not prove long-term retention. No numerical thresholds or timing targets approved. Review evidence before broad content expansion.

| Pillar | Evidence to observe |
|---|---|
| Curiosity drives the journey | Voluntary departures and optional investigations |
| Ingenuity extends the frontier | New capabilities change attainable objectives or ease familiar journeys |
| Mars is beautiful but unforgiving | Wonder, informed preparation, retreat decisions and willingness to explore again |
| Home is worth returning to | Voluntary construction, personalisation and satisfaction on return |
| Every expedition has a purpose | Memorable discoveries and understandable next possibilities |

Test developer, curious adventurer and creative builder/cautious explorer perspectives where feasible. Observe confusion, frustration and behaviour without coaching; do not assume a specific fear trigger. Record evidence and limitations.

## Source authority and unresolved dependencies
See Vision V1.0 source map and preserved originals. Documented 5 Dec route (playtest guide, The run) is not a validated experience: land, GAR-Y, stakes, pad cable/beacon, site, Walker delivery, intake/solar, suit upgrades, materials, garage/trike, buggy, machines, science. Slices 1–5 not hand-played when written; slice 6 absent from export. Dec 6 resource changes reported built but balance unverified (resource-density §5). Print Shop audit §§1–2 reports catalogue overload and overlapping survival simulations; recommendations are not completed removals. Dec 7 changes and uncommitted work reported in kickoff, not independently inventoried. Historical master design is subordinate to later approvals.

Open: exact first mystery and destination; site viability (historical site C ice advantage); travel density and pacing; progression graph; reward economy; construction catalogue; survival rules and recovery; assistance implementation; vehicle roles; bounded automation; GAR-Y behaviour; final outpost count and restoration scope; Heart and crew narrative; creative mode timing; minimum complete game and numerical balance. Missing subnautica-loop-gap.md and phase0-assessment-2026-11-28.md. No executable verification. No feature cuts, code, assets or full GDD authorised.


---

Source: [00G_Player_Journey_v0.2.md](sources/00G_Player_Journey_v0.2.md) — retained in full; later approvals govern historical pending wording.

# Status update — D-107–109
Approved as representative design and acceptance reference, not fixed quest sequence. Introduce mission requirements progressively; preserve credible recovery and established investments. Candidate details and evidence limits below remain unchanged; previous pending questions answered C/C/C.

# 00G.2 — Walk the whole adventure (candidate review)
D-001–106 authoritative. Example, not mandatory task order. No runtime tested. Sources: 00B Player journey and Experience boundaries; 00C §§2–5; 00D §§4–8; 00E §§3–11; 00F §§2–8 and integrated proof V0.3.

| Stage | Actions and reason | Prerequisites and reward | Freedom, recovery and open issue |
|---|---|---|---|
| Arrival | Meet GAR-Y, hear Castle, observe silence, operate initial foothold | Basic arrival kit and guidance; purpose | Earlier cable/beacon steps reported only; no long prologue/countdown. CL-001,010,016 |
| Home | Compare sites, place habitat using Walker, arrange/furnish, establish essentials | Local sustainable supplies and early catalogue; security and ownership | Compact or expressive; no mandatory distant specialist material. CL-002–004,017 |
| First expedition | Notice nearby robot lead, check supplies, navigate, examine robot and geology, decide how to interact, return and interpret | Basic science and safe margins; knowledge and new options | No garage/vehicle/major restoration; credible retreat and alternative evidence. CL-005–006,009 |
| Different second | Candidate dry channel: compare water-story clues, sample/interpret | Prior knowledge/basic kit; changed understanding | Practical route may come first; no forced specialist tool. CL-006,015 |
| Complementary direction | Candidate Power Farm: inspect fault, choose meaningful intervention and restore if justified | Attainable equipment; capacity/charging | Vehicle Yard another candidate, not mandated; home already independent; both orders need proof. CL-007,015 |
| Open frontier | Explore distinct places, selectively salvage/restore, build, extend range, use bounded robotic services | Knowledge, reach, independence, creative options | Four science themes, optional specialist expeditions, no exhaustive checklist; accessible recovery if stranded. CL-007,009,013,017 |
| Mystery convergence | Compare chronology, unusual navigation and seismic/other readings, corroborate regional cause | Credible accessible evidence; understand anomaly | Exact evidence sets and causal science open; no quota, no destroyed sole clue. CL-008–009,013,018 |
| Physical Heart | Reach approachable revelation and interpret it in light of evidence | Prepared route, return and mitigation knowledge | Dramatic descent candidate; no mandatory extreme risk; deeper optional findings. CL-008,018 |
| Mission convergence | Secure safe landing/navigation, return fuel, accommodation, understand Heart and address relevant risks | Actual supplies, safe conditions, four outcomes together | Flexible order; credible route and promised alternatives unproven; protect private home. CL-010–012,019 |
| Landing | Experience authored crew arrival and meaningful encounter | Four verified-in-game outcomes; no exact trigger approved | Bounded crew presence, no full colony simulation; save transition open. CL-014,019 |
| Continued freedom | Return home, build, revisit, undertake remaining science and optional challenges with GAR-Y | Persisted home/equipment/knowledge/crew | No reset or mandatory upkeep; validate save/load and continued access. CL-014 |

Paper conclusion: experience-level sequence coherent, not proof of a playable dependency graph. Need sustainable shared foundation, recovery, science access, accessible evidence, credible fictional cause, risk mitigation, fuel inputs and accommodation; no current repository/executable. Keep all earlier investigations and three scope layers, M0–M9, AI-assisted asset preference and inherited acceptance criteria. No feature cuts or new mechanics approved.

## Pending 00G.2 questions (no IDs assigned yet)
1. Representative journey: A fixed chapter route; B broad goals only; C representative journey as an acceptance reference, not fixed quest order (recommended).
2. Convergence: A introduce all four requirements in detail at arrival; B reveal them only near the Heart; C communicate mission purpose early and progressively explain requirements as they become relevant, with clear final readiness (recommended).
3. Recovery and freedom: A let irreversible choices block completion; B make every choice consequence-free; C retain meaningful consequences while protecting credible core recovery and ownership, validate representative adverse paths (recommended).



---

# Seven systems and progression

**Game Bible V1.0 — review draft | Authority: D-035–058, D-105, D-110**

Protect the shared foundation and meaningful branches. Each system has a distinct purpose, boundaries, recovery rules and acceptance checks.

Source: [00C_Progression_and_Systems_Architecture_v1.0.md](sources/00C_Progression_and_Systems_Architecture_v1.0.md). The complete foundation follows, including acceptance contracts and open issues. Earlier stage instructions, pending questions and register-version labels inside preserved text are historical; D-001–115 and Final Canon Review govern. Candidate examples remain candidates. No current runtime verified.

# Outpost One: Mars — Progression and Systems Architecture
**V1.0 · Approved 11 December 2026 · Workshop 00C complete**

## 1. Authority and experience
Read Vision V1.0, Playable Spine V1.0 and Decision Register V3.0 together. D-001–058 govern design; D-056–058 approved by creator C/C/A. This document consolidates the approved architecture, not a full Game Bible, release scope, item specification or implementation contract. Earlier explicit decisions survive unless displaced. Design status: Approved / Proposed / Deferred / Superseded. Implementation status: Play-validated / Built unverified / Partial / Not built or unknown. No current runtime verification was performed. Examples and suggested tests below are editorial elaborations, not new feature commitments.

**Go further. Make it home.** Exploration leads; architecture is a major complementary experience. Science gives understanding; engineering and transport extend reach; survival establishes margins; robotics gives companionship and independence. Curiosity drives the journey; ingenuity extends the frontier; Mars is beautiful but unforgiving; home is worth returning to; every expedition has a purpose. Expedition loop: choose → prepare → explore → discover → return → improve. Moment loop: observe → decide → interact → understand. Creative sessions need not include expeditions. Adventure first; lightweight shared creative sandbox later, timing deferred (D-032). Preserve the seven non-goals in Vision V1.0: no combat-led game, comprehensive engineering simulation, factory automation, colony management, terraforming, endless procedural sandbox or relentless survival.

## 2. Seven approved system contracts

### 2.1 Progression
**Authority:** D-035–037, D-025, D-033, D-056.

- **Purpose and verbs:** Choose, discover, acquire, improve, revisit. Increase reach, understanding, ingenuity, independence and expression (descriptive dimensions, not currencies or skill trees).
- **Rules:** Shared minimum foundation, bounded parallel capability paths, credible selective hard prerequisites and meaningful convergence. Knowledge, capability and creative rewards differ; not every find unlocks gear.
- **Dependencies and progression:** Home and basic science precede the first approachable expedition; later discoveries open opportunities through knowledge, equipment or infrastructure. No universal fixed ladder.
- **Failure and recovery:** Essential evidence and capability routes recoverable; no circular prerequisites or compulsory extreme-risk route.
- **Scope boundary:** No separate compulsory campaigns, arbitrary locks or exhaustive restoration.
- **Evidence:** Documented route in playtest guide steps 1–12 is built unverified as reported, not a verified graph.
- **Acceptance criteria (not yet validated):** First expedition precedes major restoration/vehicle prerequisites; second expedition demonstrates a meaningful change in attainable objective or understanding.

### 2.2 Exploration and science
**Authority:** D-038–040, D-021–024, D-026.

- **Purpose and verbs:** Observe, navigate, investigate, document, interpret. Curiosity and scientific reasoning lead outward.
- **Rules:** Layered guidance: natural clues and approximate leads for unknown destinations, reliable return navigation for known ones, targeted assistance. Accessible routine science with selected deeper investigations. Four interconnected threads: life, climate, geology, preparing for humans; selected evidence converges.
- **Dependencies and progression:** Early meaningful investigation; specialist instruments and analysis introduced through purpose. Knowledge can be its own reward.
- **Failure and recovery:** Essential findings recoverable; guidance and interpretation accessible; optional specialist challenge.
- **Scope boundary:** No exhaustive collection, four mandatory campaigns or bespoke simulation for every tool.
- **Evidence:** Photo, Spectrum, Scan, corer and Lab documented in playtest step 12; exact gating and integration unverified. Historical threads in pillars and silent-outposts.
- **Acceptance criteria (not yet validated):** Player can explain why a destination matters, make a meaningful investigation decision and describe the finding; second outing uses prior understanding in a different context.

### 2.3 Habitation and construction
**Authority:** D-041–043, D-012, D-020, D-027, D-048.

- **Purpose and verbs:** Choose site, plan, place, expand, furnish, use, return. Secure functional home and architectural ownership.
- **Rules:** Bounded flexible floor plans, room arrangement and interior expression; consistent construction rules. Foundational creative catalogue early, distinctive additions discovered. Functional essentials and optional lightweight domestic life.
- **Dependencies and progression:** Viable site and local sustainable provisions; fabrication and engineering support expansion; Walker enables placement, player remains architect. Principal home with bounded secondary footholds.
- **Failure and recovery:** Protect established investments; placement, refunds and relocation rules deferred; no essential survival locked behind distant restoration.
- **Scope boundary:** No unrestricted CAD, compulsory furnishing optimisation, colony management or extensive domestic simulation.
- **Evidence:** Playtest steps 3–6 report player placement; print-shop audit §6a reports 20 initial plans and decor unavailable until unbuilt sets. Early expressive catalogue not verified.
- **Acceptance criteria (not yet validated):** Compact practical and expressive homes both viable; player can voluntarily build early without compromising essential survival.

### 2.4 Survival, recovery and assistance
**Authority:** D-044–046, D-029–031.

- **Purpose and verbs:** Prepare, monitor, adapt, retreat, recover. Danger is understandable and manageable through competence.
- **Rules:** Hierarchical pressure: primary expedition conditions, secondary preparation needs, contextual hazards and reliable home infrastructure. Signalled complications; optional high risk. Standard Adventure with targeted assistance and basic accessibility distinct from difficulty.
- **Dependencies and progression:** Habitat survival floor, equipment, transport and GAR-Y support operating margins. Improved capability reduces routine pressure.
- **Failure and recovery:** Graduated consequences, prefer in-world recovery, protect established achievements, viable fallback without circular dependency; core outcomes accessible with assistance.
- **Scope boundary:** No relentless upkeep, arbitrary punishment or mandatory extreme exposure; exact settings and severity deferred.
- **Evidence:** Playtest guide Things to watch identifies hunger/dryness and range as tuning questions; rescue reported historically in pillars, current integration unknown.
- **Acceptance criteria (not yet validated):** Player understands retreat margin, recovers from representative failure and can continue without losing established home or essential progression; assistance remains effective.

### 2.5 Transport and frontier logistics
**Authority:** D-047–049, D-025, D-028.

- **Purpose and verbs:** Prepare, travel, carry, recharge, recover, establish foothold. Expand attainable destinations.
- **Rules:** Small complementary fleet with distinct practical roles, no artificial obsolescence; principal home and bounded secondary footholds; proportionate preparation and bounded logistical automation.
- **Dependencies and progression:** Walking and suit capability support first expedition; vehicles and infrastructure expand later reach; restored working sites can support frontier independence.
- **Failure and recovery:** Viable vehicle recovery or replacement; no recovery dependent solely on lost vehicle; persistence and storage rules deferred.
- **Scope boundary:** No fleet management, mandatory hauling grind or unrestricted multi-base upkeep.
- **Evidence:** Playtest steps 7–10 report suit gear, cargo trike, buggy and recall; ranges are unverified estimates, not safe radii or approved tuning.
- **Acceptance criteria (not yet validated):** Each retained vehicle changes a meaningful expedition possibility; routine logistics decrease; stranded vehicle scenario remains recoverable.

### 2.6 Engineering and resources
**Authority:** D-050–052, D-005–006, D-028.

- **Purpose and verbs:** Gather, fabricate, inspect, diagnose, restore, establish, improve. Turn discovery into practical independence.
- **Rules:** Sustainable essentials and accessible basics; specialist resources retain geography and purpose. Direct fabrication; differentiated acquisition through knowledge, materials, salvage and restoration; fragments selective. Legible capacity, bounded simulation, delegated routine work.
- **Dependencies and progression:** Local foundation supports home and early tools; specialist finds unlock improvements, not basic viability. Shared restoration interactions preferred.
- **Failure and recovery:** Protect essential supply and capability recovery; communicate irreversible salvage consequences; no circular recipe or power dependencies.
- **Scope boundary:** No compulsory processing waits, extensive factory chains or redundant machine simulations.
- **Evidence:** Resource-density §5 reports immediate iron conversion, retired smelter, short prints, denser finds; balance unverified. Print-shop audit §§2,6a reports overlapping simulation and partial catalogue cleanup.
- **Acceptance criteria (not yet validated):** Basic construction and survival remain sustainable; specialist find creates a distinct opportunity; one automated service demonstrably reduces repetition.

### 2.7 Robots and companionship
**Authority:** D-053–055, D-014, D-003.

- **Purpose and verbs:** Accompany, request, inspect, restore, activate, upgrade. Companionship and visible world transformation.
- **Rules:** Characterful GAR-Y with reliable basic presence and bounded autonomy; player leads discovery. Visible reliable service automation; reusable encounters with selected meaningful restorations.
- **Dependencies and progression:** GAR-Y supports exploration and recovery; Walker supports habitation; engineering/logistics enable services. Character and upgrades introduced selectively.
- **Failure and recovery:** Companion navigation failure cannot block essential progress; services persist across travel/save-load; mandatory evidence and viable progression protected when salvaging.
- **Scope boundary:** No relationship grinding, compulsory companion upkeep, hostile patrol combat or universal recruitment/fleet management.
- **Evidence:** Pillars Robots and vehicles and silent-outposts §8 describe roles; playtest Known reports slice 6 built after export. Current behaviour and persistence unverified.
- **Acceptance criteria (not yet validated):** GAR-Y remains accessible without taking over discovery; first encounter is meaningful; restored service visibly changes world and reduces repetitive work.

## 3. Capability dependency architecture
Approved macro architecture; arrows denote experience dependencies, not a verified recipe graph. Parallel categories are not compulsory tracks. Exact item dependencies and milestone requirements deferred.

```mermaid
flowchart TD
 A[Arrival: lander, GAR-Y, mystery] --> F[Minimum shared foundation]
 F --> E[First independent expedition: robotic mystery and early science]
 F --> H[Creative expression throughout]
 E --> R[Reach: suit and transport]
 E --> U[Understanding: evidence and investigations]
 E --> I[Independence: engineering and restoration]
 R <--> U
 U <--> I
 R <--> I
 R --> X[Expanding frontier]
 U --> X
 I --> X
 H -. supports .-> X
 X --> C[Selected convergence: mystery and mission readiness]
 C --> Z[Authored conclusion]
 Z --> P[Continued exploration and building]
```

| Dependency | Required relationship | Boundary |
|---|---|---|
| Local basics → home | Air, water, food, power, rest, basic fabrication and meaningful construction | No distant specialist material or outpost required for sustainable essentials |
| Home + basic tools + legible margins → first expedition | Approachable robotic mystery and scientific interaction | No compulsory garage, vehicle or major restoration |
| Clues → investigation → knowledge | Unknown locations remain discoverable; known return routes reliable | No compulsory advanced instrument for early science |
| Discovery + credible prerequisite → capability | Knowledge, materials, salvage or restoration as appropriate | No universal fragment grind or arbitrary gate |
| Capability → wider reach and independence | Suit, transport, infrastructure and robotic services | Each retained function distinct; no compulsory exhaustive acquisition |
| Discovery → expression | Additional architectural options | Early creative toolkit independent of specialist expeditions |
| Selected evidence + readiness → conclusion | Meaningful convergence | No 100% completion; exact narrative milestones deferred |
| Failure → viable fallback | Recover essential access and continue | No circular recovery or default permanent major setback |

### 3.1 Responsibility boundaries
| Responsibility | Primary design owner | Support |
|---|---|---|
| Destination discovery | Exploration | Science, GAR-Y, navigation |
| Evidence interpretation | Science | Narrative, journal |
| Operating limits | Survival | Weather, equipment, transport |
| Physical reach | Transport and equipment | Engineering, habitation |
| Secure home | Habitation | Engineering, survival |
| Capability acquisition | Progression | Discovery, engineering |
| Reduced repetition | Engineering and logistics | Robotics |
| Companionship | GAR-Y | Narrative, habitation |
| World transformation | Restoration | Robotics, engineering, narrative |
| Central mystery | Narrative | Science, exploration |

These are design responsibilities, not software architecture. Proposed instrument distinction: signal lens locates transmissions; science instruments interpret evidence; GAR-Y assists; navigation records and returns. Scout drone role unresolved. Proposed reusable restoration sequence: inspect → diagnose → resolve; vary context and outcome rather than require bespoke minigames. D-057 review: identify distinct value, consider reuse/merge, justify specialist depth, evaluate cost and evidence. No cuts authorised.

## 4. Documented route and dependency audit
Source: playtest-2026-12-05.md, The run steps 1–12 and Known. Sequence is a guide, not proven prerequisites.

| Documented route | Design assessment / audit |
|---|---|
| Copper/basalt, stakes, cable, beacon | Simplified onboarding; test time to meaningful mystery |
| Site choice, Walker delivery, player placement | Preserve ownership; verify every offered site viable |
| Intake, solar, Garage plan | Verify survival floor; garage timing not compulsory first expedition |
| Air pack, lamp, boots, heater, scrubber, cape, big bottle | Verify distinct purposes and credible gates |
| Gypsum dry channel, silica ~1 km, clay raised riverbeds, magnetite ~2.5 km | Specialist geography; verify no basic survival dependency |
| Garage, cargo trike, signal lens, buggy recovery | Distinct roles and recovery; later reach, not first-loop prerequisites |
| Grow tray gypsum; oxygen generator clay+copper; ice drill magnetite; hydroponics 4 silica | Determine whether these supplement or replace foundational provisions |
| Photo, Spectrum, Scan, corer, Lab | Science listed late; verify early access, not infer mechanical gate |

Historical range estimates: bare suit 1.2 km out/back, air pack 1.9, big bottle 2.6; trike charge 4 km, buggy 8 km. Different measures, not comparable safe radii or approved values.

### 4.1 Priority contradictions
- Survival floor: silent-outposts §15 requires indefinite careful home survival without outposts. Later specialist machines may conflict. Verify air, water, food, power and rest at all viable sites; no finding of actual defect yet.
- Early creativity: print-shop audit §6a reports 20 initial plans, 21 retired, decor invisible until unbuilt sets. D-027/042 require meaningful early expression. Audit actual catalogue before deciding changes; do not automatically restore all retired items.
- Science timing: guide step 12 versus D-022/039. Establish early meaningful science without assuming current unlock order.
- Simulation overlap: print-shop audit §2 describes old room simulation; §6a cleanup does not prove simulation consolidation. Establish ownership before further work.
- GAR-Y power: pillars proposes longer battery; silent-outposts §8 nuclear battery. Reliable companionship approved, exact architecture deferred. Deep Station origin is historical proposal, not final canon.
- Acquisition: silent-outposts §15 clean files/backups versus later fragment/data-drive route in playtest Known. D-051 permits selective fragments; exact rules unresolved.
- Walker placement: historical pillars versus playtest steps 3–4; player placement aligns with D-041, current runtime unverified.

## 5. Cross-system validation gates
D-034 and D-058 approve design criteria, not test results or numerical thresholds. Representative functionality only; isolated tests may precede integrated proof. No broad content expansion before both gates are proven.

**Gate 1 — Promise:** arrival creates wonder and mystery; viable chosen home and early expression; sustainable essentials; legible preparation; voluntary departure; approachable robotic and scientific discovery; return or bounded recovery; understandable improvement opportunity.

**Gate 2 — Repeatability:** player chooses a subsequent objective; prior discovery/capability changes possibilities; different investigation, decision or outcome; familiar work becomes easier; complementary rewards; motivation to continue exploring or building.

Test curious adventurer, creative builder and cautious explorer perspectives where feasible. Observe uncoached behaviour, confusion, retreat, recovery and save/load; record evidence and limitations. No current play-validation claimed. Prioritise survival floor, early science, early catalogue, recovery and distinct instrument/vehicle roles. One reliable automated service before broad robotic workforce is a proposed production recommendation, not a release commitment.

## 6. Unresolved issues and audit queue
All open entries in Register V3.0 and earlier approved documents remain live. Consolidated grouping below does not close any issue.

| Area | Deferred / verification required | Suggested stage |
|---|---|---|
| World | Geography, regions, landing site viability, exact first and second destinations, travel rhythm, distance, density, outpost and robot distribution, regional resources, hazard routes, secondary footholds | 00D |
| Narrative | Heart, crew in orbit, GAR-Y origin/personality, mandatory evidence, restore/strip consequences, convergence and ending | 00E |
| Progression | Item-level graph, exact gates, reward economy, acquisition sources, file/fragment backups, first investigation | 00D–F and authorised audit |
| Construction | Exact early and later catalogue, geometry, placement, refunds, relocation, comfort, crew accommodation, secondary limits, creative mode timing | 00F / audit |
| Science | Instrument overlap, accuracy, sample handling, journal/map, repeat sampling, station counts, evidence recovery | 00D–F |
| Survival | Sustainable provisions at all sites, consumption, weather/radiation, wear, simulation ownership, assistance limits, rescue, inventory loss and critical saves | Audit / 00F |
| Transport | Fleet roles, add-ons, acquisition, safe ranges, fuel/charge, suit interactions, recall/replacement, shared storage, rover priority | 00D–F |
| Engineering | Resource density/supply, exact recipes, machine functions, energy, storage, extraction, haulers, JOB proposals, wear, refunds | Audit / 00F |
| Robotics | Power, upgrades, survey overlap, navigation, habitat/vehicle presence, service delivery/persistence, Walker availability, animation/dialogue, slice 6 validation | 00D–F / audit |
| Production | Minimum complete game, release scope, assets, numerical targets, implementation sequencing, actual runtime inventory | 00F |

## 7. Evidence ledger and source authority
- Vision V1.0 and Playable Spine V1.0: approved design authority; Register V3.0 authoritative decisions. Historical handovers superseded for workshop status only.
- pillars.md, The heart, The three pillars, Robots and vehicles: historical exploration/range and robotic roles; exact ladder and upgrades not approved wholesale.
- silent-outposts.md §§8,11–12,15,17–18: premise, encounters, survival floor, historical soft order, opening revisions. Exact destinations and narrative details not final specifications.
- playtest-2026-12-05.md, The run and Known: slices 1–5 not hand-played when written; slice 6 built after export. Built unverified as reported, not current test results.
- resource-density-2026-12-06.md §5: reported built, hand balance check outstanding.
- print-shop-audit-2026-12-06.md §§1–2,6a,7: catalogue cleanup reported built; decor sets, comfort hooks and JOB items not built at report date; remaining simulation unresolved.
- GAME_BIBLE_KICKOFF.md, What the survey found: Dec 7 changes and uncommitted work reported; no current inventory. test-triage-2026-12-01.md is dated evidence. master-design.md historical where displaced.
- Missing referenced range-ladder.md, subnautica-loop-gap.md, phase0-assessment-2026-11-28.md and systems-and-items.md. Obtain if available; do not reconstruct as source facts.

No code, assets, original sources or game implementation changed. No full Game Bible drafted. Editorial synthesis includes dependency categories, responsibility boundaries and audit priorities; exact mechanics and production scope remain deferred. Next: Workshop 00D, D-059.



---

# World and destinations

**Game Bible V1.0 — review draft | Authority: D-059–073, D-105**

The atlas is a candidate, not a mandatory roster. Every offered home site must be viable; travel margins and meaningful alternatives need evidence.

Source: [00D_World_and_Destination_Architecture_v1.0.md](sources/00D_World_and_Destination_Architecture_v1.0.md). The complete foundation follows, including acceptance contracts and open issues. Earlier stage instructions, pending questions and register-version labels inside preserved text are historical; D-001–115 and Final Canon Review govern. Candidate examples remain candidates. No current runtime verified.

# Outpost One: Mars — World and Destination Architecture
**V1.0 · 12 December 2026 · Workshop 00D approved**

## 1. Purpose and authority
**Mars becomes larger through discovery and smaller through familiarity and mastery.**

Outpost One is an exploration-first adventure in a grounded, interconnected Martian landscape. Home is a sustainable, expressive place to live and a launch point for voluntary expeditions. Interesting places, scientific evidence and robotic mysteries lead the player outward. Knowledge, equipment and working infrastructure increase confidence and independence. The core adventure remains approachable; specialist challenges are optional. Adventure comes first in production.

This is the fourth approved design document, alongside `00A_Vision_v1.0.md`, `00B_Playable_Spine_v1.0.md` and `00C_Progression_and_Systems_Architecture_v1.0.md`. `Decision_Register_v4.0.md` records D-001–073. Prior approvals remain authoritative. D-071 establishes two layers: approved rules and a living candidate atlas. The atlas below is not a release list, a surveyed map, or an approved item-level unlock graph. No current executable or terrain was examined; reported implementation is dated evidence only. Narrative dependencies belong to 00E, release quantities to 00F, final canon review to 00G.

## 2. Approved decisions
| Decision | Rule | Practical implication |
|---|---|---|
| D-059 | Compact interconnected frontier | Continuous-feeling geography, composed regional clusters, credible approaches; no technical streaming commitment. |
| D-060 | Shared mechanics, distinctive places | Terrain, science, resources, traversal and pressure vary; selected authored interactions, not bespoke systems everywhere. |
| D-061 | Deliberate compression and earned mobility | Variable discovery density, quiet stretches and reduced familiar travel effort. Exact distances and times open. |
| D-062 | Viable homes with site identity | Every offered site supports the survival floor, early expression and first expedition. Fewer sites may be validated first. |
| D-063 | Connected first discovery | Near-field robotic mystery and geological science; no compulsory vehicle or major restoration. |
| D-064 | Complementary early directions | Scientific and practical leads; prove one second expedition with internal choice, then validate the alternative. |
| D-065 | Layered destinations | Landmarks, substantial sites, focused investigations, small discoveries; combine compatible functions selectively. |
| D-066 | Composed shared interactions | Each important site has a distinct question; extra signature depth needs a strong player-value and cost case. |
| D-067 | Purpose-led outcomes | Investigate, restore, salvage or revisit as appropriate. Selective consequential choices and progressive restoration; protect essentials and avoid repeated upkeep. |
| D-068 | Credible access and earned routes | Knowledge, equipment, geography, preparation and infrastructure; selective shortcuts and justified hard gates, not a universal ladder. |
| D-069 | Graduated pressure | Manageable prepared core routes, legible danger, optional specialist environments, investigation and retreat margins. |
| D-070 | Purposeful frontier network | Principal home, bounded footholds, complementary vehicles and working sites; reduced logistics, no settlement management. |
| D-071 | Two layers of world design | Architecture approved; candidate locations, tiers, exact routes and quantities evolve through design, evidence and scope review. |
| D-072 | Evidence-led geographical validation | Adopt §8 checks; measure representative routes and observe players before establishing numerical targets. |
| D-073 | Formal approval | Consolidate 00D including the atlas, dependency review, acceptance contract and open issues. |

Authority: creator responses to 00D.1–00D.5; full wording, rationales and provenance in Register V4.0.

## 3. World structure and travel
Five overlapping roles, not compulsory concentric zones or level bands:

1. **Home and familiar ground:** sustainable essentials, local materials, creative construction, landmarks and preparation.
2. **Near-field discoveries:** short, approachable robotic and scientific investigations that reward curiosity.
3. **Interconnected regions:** different terrain identities, meaningful journeys and larger discoveries.
4. **Established frontier network:** useful fixed services, bounded shelters, improved transport and earned routes.
5. **Specialist environments:** optional concentrated challenge and additional evidence, not mandatory extreme exposure.

Regional identity uses landscape, traversal, scientific significance, practical opportunities and environmental pressure in different proportions. Quiet travel and views are part of the experience; density is deliberately variable. A new vehicle must change attainable opportunities or reduce familiar effort, not justify empty kilometres. Not every site needs multiple entrances. Test route length, visibility, consumption, time to investigate and return, and player motivation together. No approved map dimensions, density values or numerical safety margins.

## 4. Landing region and expedition architecture
### 4.1 Home-site candidates
Historical proposals from `silent-outposts.md` §14, beat 6. Distances are from the proposed Depot, not verified current geography.

| Site | Historical position | Attraction | Trade-off / unresolved check |
|---|---|---|---|
| A — Ridge | 400 m west | Sunlight, view | Wind/cold; sustainable water and power. |
| B — Hollow | 140 m north-east | Sheltered, warmer | Shade and changed ground; understandable survey and building stability. |
| C — Ice edge | 500 m north | Recommended, nearby ice | Rough terrain; verify water chain and accessible routes. |
| D — Far view | 570 m south-east | Scenery, nearby pit/scarp | Longer journeys; sustainable essentials and accessible first discovery. |

Every offered site must support sustainable air, water, food, power and rest without distant specialist resources or mandatory outpost restoration; local building materials, a meaningful early catalogue and space, understandable trade-offs, approachable scientific and robotic leads, and return/recovery. Survey readings and a recommendation support the choice without prescribing it. Validate fewer sites if necessary; do not require separate campaigns. Reported 60×60 m graded pads and self-placement (silent-outposts §§17–18) are historical implementation reports, not certified building areas. §18 specifically reports water-chain concerns outside C. Later resource changes do not prove they were resolved.

### 4.2 First expedition
Approved role: voluntary near-field robotic/geological encounter, reachable with the shared foundation and basic tools. A signal, landmark or observation draws the player out; they plan, navigate, investigate, interpret something meaningful and return (or recover within approved limits). Findings create understandable next possibilities for learning, building or capability. Laboratory work may deepen findings, not defer all meaning. No compulsory garage, vehicle, advanced instrument or major facility. Exact encounter and reward are open. Existing lost drone, geological exposures and smaller robot stops are candidates, not assigned content. `silent-outposts.md` §16 reports the lost drone about 2 km away and gypsum about 40 m from the Depot; do not assume the entire trail fits early suit range.

### 4.3 Second expedition
Intended experience: a choice of complementary science and practical leads. Candidate science direction: Dry channel; candidate practical direction: Vehicle Yard or Power Farm. First prove a representative second destination with meaningful internal choices; then validate the alternative before claiming branching works. Increase ambition, not automatically danger or distance. Previous learning or capability changes options; familiar work becomes easier. Exact assignment, prerequisites, outcome and return route remain open. A restored working site may serve this proof if justified; no extra mandatory milestone is created.

## 5. Candidate atlas and destination catalogue
### 5.1 Regional identities (editorial candidates)
| Region | Main reason to explore | Candidate sites / terrain |
|---|---|---|
| Plains/home ground | Confidence, architecture, early engineering | Landing field, pads, Power Farm, Vehicle Yard |
| Ancient waterways | Interpret evidence of water | Dry channel, exposures, Lakebed investigation |
| Mesa country | Navigation, views and traversal | Relay Mast |
| Ice scarp/northern terrain | Climate, prospecting, water abundance | Ice Mine, weather masts |
| Dark dune sea | Route planning and mobility | Magnetite, lost hauler |
| Craters/sheltered terrain | Habitation, biological investigation | Greenhouse |
| Eastern volcanic plain | Extended expeditions and independence | Fuel Plant |
| Fissures and underground | Geological investigation and optional concentrated tension | Seismic Station, Deep Station, historical Lakebed cave |

Source: `silent-outposts.md` §§8, 10–12, 14 Step 0, 16; `playtest-2026-12-05.md` step 8. Boundaries, region count and assignments are provisional.

### 5.2 Historical site proposal (not approved coordinates)
Source: `silent-outposts.md` §14 Step 0. World metres, original source says north is up; original `docs/terrain/outpost-sites-proposal.png` is absent. Do not infer terrain topology or safe travel from coordinate separation. Earlier descriptions in §8 differ in some distances and settings; retain both in source. Pads are listed above.

| Site | Proposed (x,z) / location | Historical access description |
|---|---|---|
| Depot | (−1350, 950) | Arrival |
| Power Farm | (−550, 850) | Open plain about 800 m east, past dry channel |
| Relay Mast | (300, 1500) | Far mesa, 100 m up, about 1.8 km; cliff or ramp |
| Ice Mine | (−1450, −1240) | Ice scarp, about 2.2 km north, near cave mouth |
| Vehicle Yard | (−2300, 900) | West ridge pass |
| Greenhouse | (−380, 2180) | Fresh crater, over rim |
| Fuel Plant | (1500, 1500) | East lava plain, about 2.9 km; historical rover requirement |
| Deep Station | (2895, 225); tube mouth (1850, 1800) | Underground |
| Seismic Station | (2165, 355) | Fissure ledge, rope descent |
| Weather masts | Glacier mesa top, lone pinnacle, north scarp | Three climbs |
| Lakebed Station | (−1200, −2294) | Canyon cave, about 170 m below plain, faint ping |
| Medical monitor | Integrated with Depot | No separate site in proposal |

### 5.3 Destination hierarchy and register
Landmarks: exceptional significance. Substantial destinations: complete expeditions. Focused investigations: smaller purposeful places. Small discoveries: short encounters along travel routes. Opening infrastructure is a special functional role. Tiers below are editorial candidates, not fixed assignments or release promises. The fourteen records are planning categories; some contain several encounters. Combine functions where the fiction and player value support it, e.g. climate work with ice prospecting; preserve isolation where it enhances discovery.

| Candidate / provisional tier | Provenance and status | Primary question, interactions and reward | Boundary / unresolved design and validation |
|---|---|---|---|
| Landing field / Depot — opening | Revised pad reported built; silent-outposts §§17–18; playtest 1–4 | Arrival, beacon, orientation; inspect/reseat/activate | Preserve simplified opening; no obligation to reconstruct original yard; verify route and setup. |
| Near-field encounter — focused | D-063 approved experience; exact location open; §16 reports lenses/exposures | Why did this robot stop, and what does the rock tell us? Observe, investigate, interpret; evidence/lead | Basic tools, meaningful margins, return. Existing drone not automatically first. |
| Power Farm — substantial | Historical §§8,13–15 | Why did power fail? Diagnose dust/iced cooling, repair, activate; greater capacity/charging | Home power independent; readable fault and durable benefit, no upkeep loop. |
| Vehicle Yard — substantial | Historical §8, buggy recovery documented playtest 9–10 | How to recover transport? Locate, assess, recover; greater reach | Test recovery with pre-existing capabilities, not the vehicle being recovered. Distinct transport roles. |
| Relay Mast — substantial | Historical §§8,11–12,14–15 | How to reach and reconnect it? Navigation, ascent, activation; advanced comms | Basic guidance before relay; credible core approach; shortcuts optional. |
| Ice Mine — substantial | Historical §§8,14–15 | Where is usable ice? Prospect, track hauler, investigate; climate knowledge/water abundance | Independent home water; no mandatory industrial chain for essentials. |
| Greenhouse — substantial | Historical §§8,12,14–15 | How can life thrive here? Investigate seeds, restore selected services; abundance/expression | Independent basic food; bounded secondary functions; avoid mandatory repeated servicing. |
| Fuel Plant — landmark | Historical §§8,12,14–15 | How can the mission obtain fuel? Engineering and linked services; possible convergence | Power/water dependency and ending requirement deferred to 00E; scope to 00F. |
| Deep Station — landmark | Historical §§8,11,14,17 | What caused the silence? Scientific evidence and possible convergence | No exclusive compulsory extreme exposure. Manageable approach or alternative evidence to be designed in 00E. |
| Lakebed Station — focused | Historical §§8,14 | What does the former lake reveal? Observe/sample/interpret; life thread | Historical cave depth cannot automatically gate essential science. |
| Weather network — focused | Historical §§8,14 | How do conditions change? Observe/compare; better forecasting | Basic hazard awareness independent of three mast climbs. |
| Seismic Station — focused | Historical §§8,14 | What do the quakes reveal? Investigate logs/measurements; geology and mystery | Review rope access, retreat, essential evidence alternatives. |
| Radiation/medical monitor — integrated focused | Historical §§8,14 | What does Mars demand of humans? Environmental evidence | Avoid redundant survival simulation; integration and reward open. |
| Small robots/geological finds — small | Historical §§8,11; reported exposures §16; playtest Known (slice 6 after export) | Short observation, investigation, salvage or selective restoration; clues/resources | Avoid universal repair/fragment collection; distribution, status and persistence unverified. |

All references to numbered sections in this table are `silent-outposts.md` unless otherwise stated. Historical source-specific failure stories, team ownership, print files and precise clues remain in §§8,14–17; they are not new approvals here.

### 5.4 Reusable destination record (planning template)
For each future detailed destination: identity and evidence status; motivation/lead; location and approach; credible prerequisites and alternatives; hazards, warnings, assistance, retreat and recovery; primary question; shared interactions and justified signature depth; evidence/reward; outcome/persistence and revisit value; optionality/essential evidence protection; production reuse/cost; technical, dependency and human validation. Detail proportional to scale. Do not require all verbs or outcomes at every site.

Shared vocabulary from approved systems: navigate, observe, investigate, interpret, diagnose, restore, salvage, recover, document. Rewards may be understanding, reach, independence or creative expression; no requirement for blueprint drops at every destination. Progressive restoration is selective, delivers distinct benefits and protects prior investments; consequences must be clear and core evidence recoverable. No universal strip-or-restore binary or industrial maintenance mandate.

## 6. Access and capability architecture
The macro graph extends 00C §3 without changing its seven system contracts. Arrows describe intended experience relationships, not item-level unlocks. Parallel directions are not mandatory tracks.

```mermaid
flowchart TD
 A[Arrival and mystery] --> B[Sustainable home and basic kit]
 B --> E[First robotic and geological expedition]
 B --> H[Creative expression throughout]
 E --> S[Scientific lead]
 E --> P[Practical lead]
 S <--> P
 S --> U[Understanding]
 P --> R[Reach and independence]
 U <--> R
 U --> F[Interconnected frontier]
 R --> F
 H -. supports .-> F
 F --> C[Selected core convergence]
 F -. optional .-> O[Specialist discoveries]
 O -. enrich .-> C
 C --> Z[Conclusion and continued freedom]
```

| Access dependency | Requirement / safeguard |
|---|---|
| Local basics → home | Sustainable essentials, basic fabrication and creative building before remote gates. |
| Home + basic kit → first expedition | Basic navigation and science available; meaningful safe operating margin. |
| Evidence → new leads | Discoverable through curiosity; reliable return routes and targeted assistance. |
| Knowledge/kit/preparation → access | Obtain prerequisites without circular dependencies. Hard barriers only when credible; alternatives where meaningful. |
| Transport → expanded reach | Walking stays useful; each retained vehicle has distinct value, charging/recovery and safe return. |
| Restoration → services | Charging, comms, water or other net benefits; no mandatory upkeep or loss of essentials. |
| Footholds → wider operation | Principal home stays the architectural anchor; fixed refuge/storage/replenishment where justified, bounded construction. Mobile shelter and industrial sites serve different roles. |
| Familiarity and shortcuts → less friction | Selected learned or established routes, not construction projects everywhere. |
| Advanced gear → specialist environments | Optional intensity and additional discovery; essential evidence available via manageable conditions. |
| Selected evidence + mission readiness → ending | No full atlas or exhaustive restoration; specifics for 00E. |
| Failure → fallback | Viable retreat, retrieval/replacement and bounded recovery; no circular stranded-vehicle dependency. |

### 6.1 Historical gate and range audit
`silent-outposts.md` §17, Gear that opens places, proposes glove heater for frozen components, rope/anchors for pits and cliffs, jump pack for heavy equipment, cutter for jammed hatches/wrecks, floodlamp for lava tubes. The heading says only the heater gate was built then. `playtest-2026-12-05.md` steps 7–10 describes suit kit at the lander printer, garage/trike and buggy recovery; proposed outpost acquisition sources may conflict. Advanced instruments must deepen, not gate basic investigation. Do not combine historical paths into a single assumed graph. Exact gear and gate list open.

Historical estimates in the 5 Dec guide: bare suit 1.2 km out-and-back, air pack 1.9 km, big bottle 2.6 km; cargo trike 4 km and buggy 8 km charge range. These are not equivalent safe radii; allow for investigation, reserves, conditions, terrain and recovery. Older `pillars.md`, Robots and vehicles, gives a different buggy range. Pressurised rover/HabRover, haulers and Walkers are historical capability candidates; their precise functionality, roles and release priority are not approved here. `silent-outposts.md` rounds 7–12 replace Walker-as-core with a carrier and revise the landing pad. No unrestricted base replication.

### 6.2 Environmental margins
Four descriptive planning categories, not difficulty settings: familiar ground (confidence); ordinary expeditions (manageable vulnerability); prepared frontier (greater commitment and mastery); optional specialist environments (concentrated challenge). Distance and intensity separate. Existing historical pressures include oxygen, power, temperature, dust, ice, unstable ground, darkness, radiation, quake/rockfall and equipment hazards (`silent-outposts.md` §§10–11; `pillars.md`, Mars sets the margin; `master-design.md` §6). No new hazards mandated. Provide warnings, preparation, reserve for meaningful work and return, retreat and bounded recovery; targeted assistance must preserve core outcomes. No guarantee of universal access to every individual place, but no compulsory extreme exposure for core completion.

## 7. Contradiction and verification ledger
These are source-grounded risks, not confirmed current bugs. They supplement rather than replace the existing 00A–00C audit queues and all register open entries.

| Risk and source | Required reconciliation | Priority / stage |
|---|---|---|
| §18 of silent-outposts reports only C has ice within building reach | Prove sustainable water at every offered site before specialist expeditions | Gate 1 / authorised audit |
| Playtest steps 8,11: gypsum for grow tray, clay/copper for oxygen generator, magnetite for ice drill, silica for hydroponics | Establish whether each enhances or is required for sustainable essentials; reconcile actual starter catalogue | Gate 1 / audit |
| §16 lost drone about 2 km; playtest step 8 bare suit about 1.2 km return trip | Select a truly approachable first encounter with investigation time and reserves | Gate 1 / detailed design |
| §§8,11,15 historical relay benefits | Basic navigation, signals and guidance must precede relay restoration | Gate 1 / audit |
| §17 gear gate table vs playtest step 7 lander printer | Verify actual item acquisition, avoid circular prerequisites | Gate 1 where relevant; wider graph later |
| §14 Lakebed cave, Seismic fissure, weather climbs, Deep Station; §8 essential evidence proposals | Decide essential evidence and manageable acquisition paths; no obligatory extreme exposure | 00E / detailed design |
| §§8,12,15 Fuel Plant industrial dependencies, restoration and bases | Identify actual necessary services vs optional improvements; prevent management sprawl and preserve home independence | 00E–F |
| Playtest step 8 and Things to watch; pillars vehicle estimates | Measure actual routes, costs, reserves, retreat, recovery and safe ranges | Gates 1–2 / later frontier audit |

Additional displaced assumptions: Power Farm as compulsory first substantial outpost; universal restore-or-strip choice; repeated maintenance; Walker-as-core; obligatory full atlas completion. Historical story closure ending play is superseded by D-015 and D-033. Exact consequences, clue paths, equipment, scope and endings are not resolved by this document.

## 8. World-design acceptance contract (D-072)
These checks extend 00B Validation contract and 00C §5, not a new testing programme. All are untested here. Record pass/fail/not tested, build/version, site/route, conditions, equipment, observation and limitations. Set numerical targets after representative evidence; no arbitrary fixed dimensions or timing thresholds.

### Gate 1 — Landing region and first complete loop
- [ ] Player understands relationship between lander, landing field and home.
- [ ] Every offered site supports sustainable essentials and meaningful early construction.
- [ ] Recognisable landmarks and reliable navigation home.
- [ ] Nearby discovery produces understood, voluntary motivation to depart.
- [ ] First expedition combines meaningful robotic and scientific investigation, including a route or investigation decision.
- [ ] Preparation, travel, investigation and return fit manageable margins.
- [ ] Failure or disorientation has viable bounded recovery; critical progression preserved.
- [ ] Return provides a worthwhile new opportunity; home remains worth developing.

### Gate 2 — Meaningfully different second expedition
- [ ] Player selects another objective; experience differs in question, decision or outcome.
- [ ] Previous knowledge or capability changes options.
- [ ] Travel balances observations, decisions and quiet.
- [ ] Familiar tasks become easier, not just repeated at greater distance.
- [ ] Outcome increases understanding, reach, independence or creative opportunity.
- [ ] Representative second expedition works without a large unfinished network.
- [ ] Complementary direction subsequently validated before claiming early branching proof.

### Frontier expansion checks
- [ ] Essential destinations have credible, reachable prerequisites with no circular gates.
- [ ] Each substantial destination justifies its development effort through distinct player value.
- [ ] Pressure is legible; preparation, retreat and targeted assistance are available.
- [ ] Specialist high-risk experiences are optional for core outcomes.
- [ ] New mobility and established routes reduce travel friction.
- [ ] Fixed footholds, mobile shelters and working sites have distinct benefits.
- [ ] Restoration does not multiply compulsory maintenance; protected essential evidence remains obtainable.
- [ ] Geography preserves wonder without depending on empty travel.

### Evidence method
Technical tests establish reachability, interactions, recovery and save/load. Dependency tests establish viability using intended prior tools, materials and knowledge. Human observation establishes motivation, confidence, understanding, frustration and willingness to continue. Test developer, curious adventurer, creative builder and cautious explorer perspectives where feasible; observe without coaching and do not assume a specific fear trigger. For each expedition record departure motivation, route/time/observations, investigation decisions, limiting resources and reserves, return/recovery and perceived outcome. Two loops do not prove long-term retention. Review evidence before broad expansion.

Recommended order (not implementation authorisation): verify actual state; prove landing region; prove representative second expedition; review evidence; validate complementary route; expand selectively according to 00F.

## 9. Open issues and handover
All unresolved entries in Register V4.0 and earlier approved documents remain live; the following grouping does not silently close them.

| Stage | Matters carried forward |
|---|---|
| 00E Narrative and mission | Heart and scientific truth, silence timeline, GAR-Y origin/personality/memory, crew in orbit/Castle, mission goals, indispensable vs optional evidence, clue distribution/recovery, restoration consequences, convergence conditions, Deep/Lakebed/Seismic access, ending and continued play. |
| 00F Scope and production | Minimum complete adventure, destination and site counts, vehicle roster, representative slice, early catalogue, unique mechanics, secondary habitation limits, assets, cuts, milestones, creative mode timing, numerical targets and cost. |
| Authorised current-state audit | Terrain and routes, site viability and resource density, actual equipment/recipe graph, early science, survival/simulation ownership, transport and recovery, saves, warnings, accessibility, reported robot/Walker services and current implementation inventory. |
| Detailed destination design | Exact atlas placement, content inclusion/tier/co-location, primary interactions, evidence and rewards, restoration phases/persistence, compensation and recovery, access and shortcut conditions, operational services, reserves and retreat. |

## 10. Evidence and preservation
- Approved: Vision V1.0, Playable Spine V1.0, Progression and Systems Architecture V1.0, this V1.0 and complete register V4.0. Older entries remain verbatim, including historical next-step notes; current status is the V4.0 header and final entry.
- Historical design: `silent-outposts.md` §§8,10–15,17; `pillars.md`; `master-design.md` where not superseded. Historical site map was explicitly for approval. Earlier narrative and Walker assumptions are retained in the originals, not automatically approved again.
- Reported implementation: `silent-outposts.md` §§14,16–18; 5 Dec playtest guide describes slices 1–5 not hand-played when written and slice 6 built after export. §16 reports passing tests but no hand-play. `resource-density-2026-12-06.md` §5 reports denser resources, cheaper basics and faster print/material handling; hand balance check outstanding. `print-shop-audit-2026-12-06.md` §§6a,7 reports partial catalogue work and remaining issues. `test-triage-2026-12-01.md` and kickoff are dated reports, not current runtime evidence.
- Missing referenced sources include original atlas image, range-ladder.md, subnautica-loop-gap.md, phase0-assessment-2026-11-28.md, systems-and-items.md, traversal.md, bases-and-vehicles.md and narrative-specific files referenced in the preserved originals. Obtain if available; do not invent their content.
- Editorial synthesis: overlapping world roles, regional identities, provisional tiers, access graph, candidate interaction examples and audit prioritisation. D-071 preserves these as adaptable atlas/plan material; D-072 approves acceptance method, not test results. No code, assets, implementation changes or full Game Bible drafting. No numerical balance or individual release destination commitments.

**Next:** Workshop 00E — Narrative and mission architecture; begin D-074. Use simpler workshop language, concrete player experiences and no more than three high-leverage questions per session.



---

# Narrative and mission

**Game Bible V1.0 — review draft | Authority: D-074–088, D-108–111**

The Heart must be physically discovered. Four flexible landing achievements converge on an earned ending; continued freedom and GAR-Y companionship persist.

Source: [00E_Narrative_and_Mission_Architecture_v1.0.md](sources/00E_Narrative_and_Mission_Architecture_v1.0.md). The complete foundation follows, including acceptance contracts and open issues. Earlier stage instructions, pending questions and register-version labels inside preserved text are historical; D-001–115 and Final Canon Review govern. Candidate examples remain candidates. No current runtime verified.

# Outpost One: Mars — Narrative and Mission Architecture
**V1.0 · Approved 12 December 2026 · Workshop 00E · D-074–D-088**

## 1. Purpose and authority
This is the fifth approved design architecture, not a script, production commitment or full Game Bible. Read with Vision V1.0, Playable Spine V1.0, Progression and Systems Architecture V1.0, World and Destination Architecture V1.0 and complete Decision Register V5.0. D-001–088 govern the design. The creator approved 00E.5 C, C, A. The earlier choices and their qualifications remain binding.

- **Approved:** the story foundation, character responsibilities, exploration-led investigation, four landing outcomes, accessible physical revelation, ceremonial arrival and continued freedom.
- **Candidate:** exact dates, detailed science, locations, evidence recipes, mission steps, dialogue, roster, fuel and accommodation thresholds, ending presentation and content counts. Examples in this document are not new approvals.
- **Historical:** preserved original plans, including superseded alternatives. They remain evidence of intent, not automatic canon.
- **Reported:** dated build or test claims in the sources. No current executable or repository inspected for this consolidation; no runtime certification.

The player fantasy remains pioneering explorer. Curiosity leads; ingenuity extends range; Mars is beautiful but unforgiving; home matters; expeditions have purpose. The core route is approachable, specialist challenges optional, and recovery bounded. No compulsory countdown, colony management, relationship grind or comprehensive scientific simulation. No implementation, assets, cuts or final Game Bible authorised. (D-007–018, D-029–034, D-056–058, D-069, D-074–088.)

## 2. Approved decision summary
| Decision | Approval | Meaning |
|---|---|---|
| D-074 | 00E.1 C | Personal adventure with a larger purpose; no compulsory crew countdown. |
| D-075 | 00E.1 C | Extraordinary natural Heart grounded in science; deeper investigations optional. |
| D-076 | 00E.1 C+D | Gradual, recoverable mystery with optional interpretation. |
| D-077 | 00E.2 C | GAR-Y is a Deep Station scout with damaged memory; discoveries recover his past, not compulsory restoration. |
| D-078 | 00E.2 C | Castle speaks at meaningful moments and on request. |
| D-079 | 00E.2 C | Small crew becomes familiar through selective expertise-linked contributions. |
| D-080 | 00E.3 C | Four interconnected scientific mysteries. |
| D-081 | 00E.3 C | Credible overlapping evidence and meaningful authored revelations. |
| D-082 | 00E.3 C | Natural guidance with increasingly specific requested help. |
| D-083 | 00E.4 C | Four meaningful landing achievements with flexible solutions. |
| D-084 | 00E.4 C+A | Physical core Heart revelation; dramatic underground expedition a strong candidate if approachable; specialist depth optional. |
| D-085 | 00E.4 C+A | Ceremonial landing and small persistent human presence, no colony upkeep. |
| D-086 | 00E.5 C | Two layers: approved story foundation and preserved candidate detail. |
| D-087 | 00E.5 C | Gradual evidence-led narrative validation alongside existing gates. |
| D-088 | 00E.5 A | Approve this architecture and proceed to scope and production. |

The full wording and reasons are in Register V5.0. Combined choices in D-084 and D-085 do not override earlier accessibility or persistence decisions.

## 3. Story foundation and player journey
Robots prepared Aeolis Reach for human habitation. The facilities fell silent before people arrived. The waiting crew cannot safely descend until the mystery and practical risks are addressed. The player goes down alone in Pathfinder, the first human on Mars, and encounters GAR-Y. The frontier feels eerie and hopeful, not like a human disaster site. Humanity's unfinished future becomes the player's home. (silent-outposts.md, Decided so far, §§1,8–9; master-design.md §§2,7; D-002, D-074–079.)

| Experience | What the player does | Narrative result |
|---|---|---|
| Arrival and first foothold | Establish sustainable essentials and choose a viable home; express an early design preference. | Understand the purpose, meet the companion, feel ownership. |
| First independent expedition | Notice a nearby robotic mystery and geological evidence; investigate and return or recover. | First meaningful unanswered question, useful discovery and next possibility. |
| Complementary second expedition | Choose a scientific or practical direction, applying earlier knowledge or capability. | The frontier opens; the player learns that actions and discoveries are linked. |
| Open adventure | Explore, build, investigate, selectively restore or salvage, extend reach. | Distinct failures and clues accumulate; crew become familiar. |
| Mystery convergence | Connect credible evidence; undertake an approachable physical Heart revelation. | Explain the silence and address relevant risks. |
| Mission convergence | Secure landing readiness, return fuel, accommodation and Heart understanding. | Crew can descend once all four outcomes are satisfied. |
| Arrival and life afterwards | Witness the landing, meet crew, retain home and explore further. | A complete adventure, with a lasting world change and no forced termination. |

These are overlapping experiences, not eight ordered quests. A player may build extensively before the next expedition or pursue a science lead before a practical project. The first two loops are validation gates, not proof of the complete game. (Playable Spine, Player journey and Validation contract; Systems §§2–5; World §§4,6,8; D-019–022, D-033–034, D-062–064.)

## 4. Author-only timeline and source reconciliation
The following preserves the 1 December candidate chronology; relative dates and detailed causal claims are not final canon (D-086). Do not reveal this table to players at the opening.

| Candidate time | Historical event | Status / work needed |
|---|---|---|
| Eight years before arrival | Robotic deployment and construction begins in waves. | Duration candidate; orbital/cargo schedule needs review. |
| About two years before arrival, day 0 | Solar storm, Deep Station goes silent, one scout escapes. | GAR-Y origin approved; surge mechanism unverified. |
| Day 2 | Seismic Station records odd quakes then fails. | Exact causal link and timing candidate. |
| Day 5 | Regional dust storm, declining solar generation. | Historical false or incomplete explanation. |
| Day 9 | Quake topples Relay Mast; network isolated. | Candidate event, validate geography and communications. |
| Days 9–20 | Outposts fail differently; magnetic navigation sends robots off course. | Preserve ripple as preferred candidate, test location/date consistency. |
| During silence | Lakebed Station caches samples and hibernates; GAR-Y continues patrol. | Historical candidates for evidence and robot survival. |
| Player arrival | Crew in orbit; Pathfinder descent; establish foothold. | Premise approved; staging and logistics open. |

Source: silent-outposts.md §§1,8 and Decided so far. The last-heard times may be available from day one as in §8; exact UI and spoiler timing remain open. The historical ripple is not a validated spatial pattern; compare atlas, chronology and physics before fixing it. No compulsory countdown; explain plausibly how the orbiting crew can wait. Five vs six references in the original story need reconciliation, including whether Castle and the player are counted. Do not lock capacity to a historical count. (master-design.md §§2,7; silent-outposts.md Decided so far.)

### Conflict ledger
| Earlier source or proposal | Current authority |
|---|---|
| Earlier cargo anomaly story (master-design §2) | Silent-outposts premise D-002; older clues may be reused if consistent. |
| 15 Nov beacon re-site/map and pad readiness (master-design §7) | D-083 four outcomes; re-site, shielding and map remain candidates. |
| 1 Dec four conditions, vital Fuel Plant and beacon (silent-outposts Decided so far, §8) | D-083 retains outcomes, not exhaustive facility prescriptions. |
| 5 Dec guide step 2 lights beacon during opening | Reported, not verified; operational beacon is distinct from safe landing outcome. |
| Restore every goal station, memory tied to restored outposts | D-055, D-067, D-077, D-080–081 protect selective restoration and equivalent evidence. |
| Deep Station as final key, possible barely surviving escape | D-069, D-084: physical revelation but no mandatory extreme challenge; storm/escape remains candidate only. |
| Earlier ending stops play (master-design §7) | D-015, D-085 preserve progress and freedom. |
| Eight major outposts, four stations, many robots | Candidate atlas under D-071; content quantities determined in 00F. |
| Historical timed threads, rigid no-marker Notes | D-074, D-076, D-082 allow recoverable help; no compulsory crew countdown. |

## 5. Heart: scientific and emotional contract
Approved: an extraordinary natural phenomenon, not adopted alien technology. The main adventure delivers a comprehensible explanation of the failures and risks. Further geological and biological discoveries can remain optional. The physical revelation must feel earned, not like a report-only finale. D-075–076, D-081, D-084.

Historical mechanism (master-design §§2,7; silent-outposts §8): ancient cold magnetised intrusion, younger deeper magma pocket, solar disturbance, anomalous navigation and electrical surges, seismic activity and old hydrothermal environments. These are fictional causal proposals. The surviving source's references to real phenomena do not establish that the full mechanism is scientifically plausible. Validate separately: magnitude and locality of crustal magnetism; instrument dependence on magnetic navigation; solar-particle coupling and equipment failure; volcanic/seismic connection; hydrothermal history; strength of evidence for past microbial life. Do not promise confirmed ancient life or claim these effects occur on real Mars. Missing interference-options.md and mars-science-goals.md limit provenance.

Candidate player-facing progression: ordinary failure -> conflicting timestamps -> unusual robot paths and readings -> common regional anomaly -> physical discovery -> practical safety response. Allow early inference without handing the player the solution or withholding essential evidence. Keep author truth, player observations, journal interpretation and verified readiness distinct. Deep Station is a strong candidate for the optional deeper investigation; whether the core route enters its region and how far underground it goes remain open. An approachable cave expedition can be dramatic without a timed escape, extreme exposure or specialist mastery.

## 6. Character responsibilities
| Character | Approved role | Boundaries and open details |
|---|---|---|
| Player | Explorer, investigator, builder and practical problem-solver | Player leads meaningful discoveries; no required social grind. |
| GAR-Y | Companion and survivor with Deep Station scout origin and damaged memory | Memories linked to discoveries, not compulsory restorations. Basic companionship lasts after resolution. Exact power source (historical nuclear battery), memory beats, communication, rescue, upgrades, navigation and instrument overlap open. |
| Castle | Primary familiar human voice from orbit | Meaningful moments and requested assistance; avoid intrusive repeated comments and automatic spoilers. Voice production, comms limits and dialogue open. |
| Waiting crew | Small recognisable group contributing expertise and reactions | No individual quest chains or relationship simulation required. Roster, number, roles, names and final presence details open. |
| Other robots | Reusable encounters, environmental storytelling and bounded visible service | Selective meaningful restoration, communicated consequences, protect essential evidence. No compulsory fleet management. |

Historical science team labels: Life—Tupou; Climate—Rao; Geology—Achterberg; Humans—Mwangi (silent-outposts §8). Preserve as candidate cast material, not final roster. Example: engineer comments on a recovered machine; GAR-Y recognises a patrol site; Castle asks about the view. These are possible low-cost moments, not required scripts. (master-design §§2–3,5,7; pillars, Robots and vehicles; silent-outposts §§8–9,14; D-014, D-053–055, D-077–079, D-085.)

## 7. Four scientific mysteries and investigation
| Goal | Player question | Historical opportunities (candidates) | Contribution |
|---|---|---|---|
| Life | Could Mars once support life? | Lakebed Station, samples, water-story finds, past hot springs | Past habitability; optional deeper biological evidence. |
| Climate | How did Mars change and what drives its weather? | Ice cores, Ice Ridge weather network, storm history | Environment and expedition understanding. |
| Geology | What shaped Mars and what lies beneath? | Seismic Station, mineral veins, magnetic surveys, Deep Station | Evidence for regional anomaly and geological history. |
| Preparing for humans | How can humans safely live here? | Depot, power, radiation/medical monitor, Greenhouse, Fuel Plant | Practical readiness and safe habitation. |

Use shared investigation actions: observe, photograph, scan/analyse, sample, follow signals, read records and confirm findings. Exact tool implementation and overlap governed by Systems §2.2 and audit. Prefer discoveries that change understanding or unlock meaningful next possibilities to scanning repetitive objects for points. Samples/data can contribute wherever acquired; cross-goal discoveries welcome. No four compulsory complete research campaigns. The historical station list is not a release commitment. (master-design §7; pillars Pillar 1; silent-outposts §§8,10,16; D-039–040, D-080.)

Example (candidate): notice pale mineral veins, analyse a sample, confirm evidence of past water in the lab, discover a lead to a nearby basin. This combines geology and life without new bespoke minigames.

## 8. Evidence and clue architecture
Approved rule D-081: several credible paths to essential understanding, not a fixed clue chain or collecting every item. Preserve selected authored revelations. The table is an editorial candidate mapping of source clues, not a sufficient-proof formula or new destination assignment.

| Candidate conclusion | Historical evidence and leads | Candidate backup / validation |
|---|---|---|
| Dust alone is insufficient | Last-heard dates; Deep and Seismic failures predate dust; GAR-Y's records | Independent local log or recovered mission record; check actual chronology. |
| Navigation was affected | Curved tracks, Ice Mine hauler, Walker nav logs with jumping fixes | Surface magnetic survey and corroborating equipment observations; validate instrument causality. |
| A regional underground phenomenon is involved | Seismic Station data, magnetic map, aurora/radio noise, initial failure pattern | Accessible sensor observations or recoverable records; avoid exclusive deep gate. |
| The Heart explains the relevant risks | Physical revelation supported by previous evidence, candidate Deep Station data | Approachably accessible core confirmation; optional deeper findings strengthen interpretation, not mandatory specialist gate. |
| Geological or biological history extends beyond the failure | Lakebed samples, minerals, hydrothermal clues | Optional regional evidence; avoid declaring life confirmed before the science review. |

Source: master-design §§2,7; silent-outposts §8. Distinguish leads (suggest where to look), evidence (supports a claim), corroboration (independent support), revelation (changes understanding), and readiness proof (justifies a safety outcome). Do not equate every clue with definitive proof. Exact minimum evidence, redundancy, unlock conditions and source placement remain open.

### Candidate evidence record for detailed design
For each clue record ID, source/location, observation, supported conclusion, reliability, prerequisite, backup, spoiler stage, restoration/salvage consequences, journal interpretation, persistent state and validation scenario. For each mandatory conclusion list credible complete alternative evidence sets and prove at least one accessible route remains under permitted choices. No numeric clue quota approved. Candidate backups must be tested, not assumed available. Prevent circular dependencies (e.g. needing Heart evidence to reach its only evidence source). Prior knowledge on replay may guide exploration but must not substitute for mission evidence. This is an editorial testing method, not a fixed unlock design.

### Guidance contract
Natural observations, landmarks, signals and personal Notes first. Help on request can move from recalling a lead to a direction and more specific search assistance. Maintain reliable return navigation; no loss of core outcomes for using assistance. Example: survey stakes -> journal reminder -> Castle direction -> optional marked search area. Exact UI, marker rules and completion tracker open. Preserve original Notes philosophy without rigid refusal of accessible help. (master-design §§3,5; silent-outposts §§13–14; D-038, D-046, D-076, D-078, D-082.)

## 9. Crew landing dependencies
All four outcomes must converge (D-083); no required order except genuine dependencies. Candidate routes are not verified alternatives or implementation requirements.

| Required outcome | Candidate path | Dependencies / failure checks |
|---|---|---|
| Safe landing/navigation | Operational beacon and suitable pad; magnetic survey, map, shielding or relocation as needed | Initial beacon operation alone is insufficient; Heart risk response must inform final safety. Determine exact pad, data and mitigation requirements. |
| Secured return fuel | Restore Fuel Plant (historical oxygen/methane from atmospheric resources and ice) | Reliable water, power, safe restart, adequate reserve. Validate sources and alternatives before making plant mandatory; no waiting grind or circular network. |
| Suitable accommodation | Build or prepare functional crew living capacity | Sustainable essentials, safe access, capacity for final roster; exact criteria open. Compact, elaborate or separate nearby habitat are candidate approaches, not required floor plans. Preserve player ownership. |
| Heart understood and risks addressed | Credible evidence plus approachable physical revelation and practical response | Essential evidence recoverable; specialist depth optional; address hazards relevant to landing. |

Source: silent-outposts Decided so far, §§8,15,17–18; master-design §7; playtest-2026-12-05 step 2 (reported). Systems §§2.3,2.6,3; World §§5–6. The historical Fuel Plant requires other outposts; D-083 requires a credible supply outcome, not restoring everything. Demonstrate one complete route and any promised alternatives. Preserve all required evidence and functional progression when players salvage or decline optional restorations (D-055, D-067). No claim that an alternative fuel source already exists.

Dependency outline: sustainable home -> approachable expeditions -> evidence and capability -> Heart revelation -> risk understanding -> landing safety. In parallel, practical capabilities support fuel and accommodation; all four ready -> crew descent -> persistent post-ending world. These are outcome relationships, not a scripted task order. Avoid requiring crew arrival to obtain pre-arrival capabilities. Candidate readiness summary late in adventure and player-controlled landing authorisation are not approved detailed rules; decide trigger and presentation later.

## 10. Ending and continued freedom
D-084: physically experience the Heart; preserve the creator's interest in a dramatic descent as a strong staging candidate, subject to D-069. No compulsory extreme route, timed escape or specialist depth. The optional deeper expedition may reveal extra geological/biological history before or after the ending where feasible; exact order open.

D-085: meaningful authored crew landing, then a small lasting human presence. The crew can be seen or encountered in modest ways; no mandatory colony upkeep or complex daily schedules. GAR-Y remains useful as a companion. Home, equipment, discoveries and remaining opportunities persist. The player can continue science, exploration and architectural projects. Landing presentation, interaction count, crew locations, save transition, character assets and animation are open. A purely vanishing ceremonial crew would not fulfil persistent presence; a full simulation is outside the approved direction. Protect the player's home from automatic takeover. (D-012, D-014–015, D-018, D-074, D-085.)

## 11. Narrative acceptance contract (D-087)
Approved gradual validation; these are acceptance criteria, not passed tests or numeric targets. Integrate with D-034, D-058, D-072. Technical verification and human observation are complementary. Do not expand broadly until the first two playable loops are proven; do not claim narrative proof from documents or automated tests alone.

| Criterion | Observable evidence / proposed test |
|---|---|
| Purpose | New player explains why they are on Mars and chooses a personal next goal. |
| Curiosity | Notices a lead and voluntarily investigates without coaching or compulsory marker. |
| Freedom | Different intended routes and orders remain meaningful; builders can defer expeditions. |
| Recoverability | Skip or salvage a clue source, reload and recover required understanding via credible alternatives. |
| Companionship | GAR-Y and selective crew messages feel useful and human without repeated interruptions. |
| Accessibility | Cautious player completes core revelation and all required routes without extreme exposure; requested help remains effective. |
| Convergence | All four achievements understandable and achievable; dependency audit finds no exclusive inaccessible gates or cycles; verify actual required inputs. |
| Payoff | Player can explain what the Heart means and why the crew landing is earned; observe emotional response without assuming it. |
| Continued freedom | Save/load around landing, retain home and progress, continue optional expedition/construction; persistent crew presence verified. |

Validation sequence (candidate test plan, not implementation schedule):
1. Gate 1: opening, home and first robotic/geological expedition. Check early mystery, preparation, return/recovery and motivation.
2. Gate 2: meaningful second expedition using prior capability; initially representative route, then complementary direction before claiming branching proof (D-064).
3. Investigation proof: different evidence orders, missed/stripped source, assistance levels, spoiler timing, memory events; review scientific credibility and atlas consistency.
4. Convergence proof: minimum complete route, actual fuel/water/power and accommodation, early beacon vs final readiness, approachable Heart, no circular dependencies. Test promised alternatives separately.
5. Ending proof: landing and post-ending persistence, remaining activity, no new compulsory management. Test representative curious explorer, creative builder and cautious explorer where feasible. Record build/version, route, prerequisites, observed decisions, confusion, assistance, evidence, outcomes, limitations and retest requirements. Two loops do not prove long-term retention; technical success does not establish emotional payoff.

## 12. Unresolved issues and scope handover
All open issues in Register V5.0 and earlier documents remain live unless explicitly resolved by an approved decision. This grouping does not silently close them.

| Area | Deferred question / work |
|---|---|
| Heart and timeline | Scientific mechanism, magnitude and causal chain, chronology/geography, ancient-life confirmation, orbital logistics without countdown. |
| Evidence | Minimum proof, independent corroboration, alternatives, spoiler order, journal and recovery, restore/strip consequences, exact stations and placements. |
| GAR-Y and crew | Power, memory events, communication and upgrades, character roster/count, Castle inclusion, personalities, voice/text scope and behaviours. |
| Landing and fuel | Beacon certification, map/shielding/pad, player authorisation, Fuel Plant inclusion, input supply and restart, reserve threshold, alternative viability. |
| Accommodation | Functional capacity, separate/shared habitat, protection of personal home and ongoing services. |
| Finale | Core route, optional specialist access, depth, possible storm, scene presentation and persistent crew behaviour. |
| Production | Minimum complete adventure, essential destinations, item and asset counts, vehicle roster, actual implementation inventory, early catalogue, cut/defer list, costs and milestones, creative mode timing. |

00F must resolve production boundaries rather than add features or turn historical candidates into a release checklist. Preserve the four outcomes even when consolidating destinations; scope alternatives by demonstrable player value. Separate dream game, minimum complete adventure and first integrated proof. No implementation authorised; 00G canon review follows 00F.

## 13. Source and preservation notes
Original sources retained unchanged in the continuation archive, including master-design.md (especially §§2–3,5,7), pillars.md (The heart, Pillar 1, The story), silent-outposts.md (Decided so far, §§1,8–12,14–18), playtest-2026-12-05.md, test-triage-2026-12-01.md, print-shop-audit-2026-12-06.md, resource-density-2026-12-06.md, GAME_BIBLE_KICKOFF.md and all four earlier architectures. Historical handovers and registers remain preserved but are not current instructions. Source archive includes nested earlier archives.

The 5 Dec playtest guide reports slices 1–5 had not been hand-played and slice 6 is absent from that export. Other reports describe earlier built features, automated tests and fixes, not current-state verification. Missing referenced documents include interference-options.md, opening-slice.md, mars-science-goals.md, range-ladder.md, mission-control-voice.md, systems-and-items.md, subnautica-loop-gap.md, phase0-assessment-2026-11-28.md and original atlas referenced in silent-outposts §14. This list is not an assertion about files outside the supplied archive. Do not reconstruct missing text as fact. No external scientific verification, runtime audit or new assets performed in this consolidation.



---

# Scope, production and validation

**Game Bible V1.0 — review draft | Authority: D-089–103, D-112–115**

Keep the three scope layers separate. Broad expansion follows acceptance of all three early gates. No implementation or gate acceptance is implied.

Source: [00F_Scope_and_Production_Architecture_v1.0.md](sources/00F_Scope_and_Production_Architecture_v1.0.md). The complete foundation follows, including acceptance contracts and open issues. Earlier stage instructions, pending questions and register-version labels inside preserved text are historical; D-001–115 and Final Canon Review govern. Candidate examples remain candidates. No current runtime verified.

# Outpost One: Mars — Scope and Production Architecture V1.0
**Approved 12 December 2026 · Workshop 00F closed · D-089–103 · Decision Register V6.0**

## 1. Authority and purpose
This is the sixth approved foundation. Read with 00A–00E V1.0 and Decision_Register_v6.0.md. D-001–103 govern design; explicitly superseded historical requirements are not current obligations. The creator approved C/C/C in 00F.1–4, then C/C/A in 00F.5. The architecture approves the scope model, experience commitments, evidence-led roadmap and production contract, not a fixed release roster, actual build state, budget or passed test. No implementation authorisation or full Game Bible drafting. Next: 00G, D-104.

Distinguish **approved design** (what the game must do), **candidate detail** (how it might do it), **historical plan** (earlier ideas and decisions subject to reconciliation), **reported implementation** (dated records) and **verified evidence** (actual test or inspection with conditions and version). A report of implementation is not a design approval or a current test. The working records in Appendices A–C are reproduced intact for traceability; their older status/next-step notes are historical. Sections 1–9 and D-101–103 establish their current authority. Individual content treatments and detailed tests remain candidates unless already expressly approved. No new cuts or commitments by implication.

## 2. Three layers of scope (D-089–091, D-101)
| Layer | Commitment | Boundary |
|---|---|---|
| Long-term vision | Rich Martian frontier, exploration, home creation, science, restoration and increasingly ambitious expeditions | Preserve historical atlas and opportunities; no automatic promise to ship all features |
| Minimum complete adventure | A satisfying arrival-to-ending adventure with creative and exploratory freedom | Minimum experience commitment, not minimum compulsory route or fixed asset list |
| Integrated playable proof | Representative home and first expedition; different second expedition; complementary direction | Prove integration and variety before broad expansion; not the entire game |

## 3. Minimum complete adventure (D-090, D-101)
| Required experience | What must remain |
|---|---|
| Arrival | Purpose, mystery, Castle and GAR-Y; viable home choice and early ownership |
| Habitation | Sustainable essentials, useful equipment, expressive architecture and furnishing; protect player ownership and modification/recovery |
| Exploration | Meaningful landmarks, discoveries, route choices and increasingly accessible distinct places; compact connected frontier |
| Progression | Reach, understanding, capabilities, independence and creative possibilities; no circular prerequisites |
| Science | Life, climate, geology and preparing for humans; meaningful questions and recoverable evidence; accessible core interpretation |
| Engineering | Gathering, fabrication and selective restoration with useful outcomes; no exhaustive checklist or needless processing waits |
| Robotics | GAR-Y companionship, bounded autonomy and visible useful robotic services |
| Survival, transport and recovery | Understandable expedition preparation, environmental margins, justified mobility, retreat and recovery; optional specialist difficulty |
| Convergence | Safe landing/navigation, secured return fuel, suitable crew accommodation, Heart understood and relevant risks addressed; outcomes mandatory, means flexible |
| Conclusion | Approachable physical Heart revelation, optional deeper expedition, earned ceremonial landing, bounded persistent crew presence |
| Continued freedom | Home, discoveries, equipment and remaining exploration, science and building opportunities persist; no mandatory colony upkeep |

All seven system contracts in 00C §2 remain authoritative. Protect exploration and architecture especially (D-093), without removing supporting contracts. Player-optional adventures still need meaningful representation in the release. Do not require extreme routes, exhaustive restoration/research, a fixed home floor plan or crew countdown. Adventure first, lightweight Creative later (D-032). Existing non-goals remain as approved in D-018 and related contracts; no new non-goals are introduced here. Source: 00A Experience charter; 00B Player journey and Validation contract; 00C §§2–5; 00D §§3–8; 00E §§5–11.

## 4. Scope ledger and change process (D-092–094, D-101)
Appendix A preserves the full candidate ledger. The method is approved: keep, simplify or merge, defer, cut. Judge distinct player value, affected commitments, dependency and evidence alternatives, reuse, effort and ongoing maintenance. Unknown costs remain unknown. Keep protected outcomes separate from particular content. Preserve source and candidate ideas even if later rejected. A scope treatment does not authorise deleting existing work. The original eight major outposts, science stations and individual machines/vehicles are not a compulsory roster. Combining Ice Mine and climate evidence, or reducing duplicate vehicle roles, are examples, not approvals.

Recommended response to production difficulty (editorial process consistent with D-094/D-100): look for reuse, simplify complexity, consolidate compatible content, defer added depth, then seek creator review if a protected experience would change. Record reason, affected decisions, displaced content, dependencies, alternatives, evidence and retest needs. No silent cuts. Preserve optional specialist experiences and all four landing outcomes.

## 5. Integrated playable proof and acceptance (D-095–097)
Appendix B retains full candidate scenario, 20 checks, inherited checks and evidence template. Gate 1: arrival, viable personal home, sustainable essentials, reason to leave, preparation, robotic/geological discovery, return and improvement. Demonstrate contrasting viable layouts with a limited catalogue. Gate 2: different decisions and outcomes in second expedition; candidate dry channel or Power Farm/Vehicle Yard. Gate 3: complementary direction and viable ordering. Neither exact destination nor reward is fixed. The gates do not require full later campaign or advanced specialist equipment.

Technical, progression and observed human proof are complementary. Record build/version, actual prerequisites, route, test conditions, player perspective, assistance, evidence, outcome, limitation, owner and retest. Distinguish passed, failed, not tested. Core failures and blocking dependencies prevent acceptance; minor limitations can be accepted explicitly. No broad expansion until all three early gates accepted. Small early feasibility tests permitted; review later ending dependencies before investment. No numerical test thresholds or tester counts approved. All 20 checks and later contracts remain unverified. Inherit 00B D-034, 00C D-058, 00D D-072 and 00E D-087; no shorter checklist waives them.

## 6. Production roadmap and dependency architecture (D-098, D-102)
M0 canon review and later authorised Bible consolidation; M1 actual current-state audit; M2 critical foundations; M3 home and first expedition; M4 repeatability; M5 early freedom; M6 expand frontier; M7 convergence; M8 complete adventure; M9 release readiness. Appendix C includes deliverables and dependencies. These milestone labels and evidence-led structure are approved, not a fixed schedule. Early bounded experiments may overlap. Broad expansion requires M3–M5 acceptance. Estimate the next milestone after audit rather than invent a project duration.

Dependency relationships: accessible materials/basic tools -> sustainable essentials and early construction -> viable home; viable home plus preparation/navigation and meaningful investigation -> first expedition -> return/recovery and improved opportunities -> second and complementary routes -> wider frontier. Persistence and recovery span all stages. Evidence and capability -> approachable physical Heart -> understanding and relevant risk response; early beacon activation is not final landing certification. In parallel, credible fuel supply/reserve and suitable accommodation; all four outcomes converge on landing -> persistent crew and continued freedom. These are outcome dependencies, not a required task order. Verify actual recipe/access graph, alternative evidence, fuel inputs, accommodation capacity and risks. Do not require landing to obtain pre-landing capabilities or a distant inaccessible material for the survival floor. Refer to 00C §§3–6, 00D §§6–8, 00E §9.

Current-state audit classifies reuse/adapt/consolidate/build/investigate independently of scope. Preserve uncommitted work. Investigate only what informs a decision or milestone. No repository inspection or build launch performed in 00F.

## 7. Assets, production budgets and risk register (D-099, D-102)
Creator workflow preference: “Assets will be created via chatgpt using codex and blender..we might improve later with meshy or something”. Preserve editable source, modular reuse and representative quality for home and wonder. Functional stand-ins -> representative quality -> release quality. Optional Meshy or equivalent only after evaluation; no purchase or vendor dependency. Candidate standards and representative trial in Appendix C; verify scale, pivots, interfaces, collisions, performance, materials, animation, provenance/usage rights and compatibility with saved worlds. Generated output must be reviewed, integrated and tested. Estimate total effort including rework, review, dialogue, animation, testing and creator capacity. No verified cost, asset count, licensing, tool automation or schedule.

Risk management structure approved; Appendix C retains 12 risk entries, including added editorial risks for AI asset integration and insufficient human evidence. Priorities are qualitative review priorities, not measured probabilities. Owners, mitigation status, effort and schedule effects remain open. Track risks at each milestone, escalate threats to protected experiences rather than silently reducing scope.

## 8. Implementation review contract (D-100, D-102)
Only after canon review and appropriate authorisation: issue bounded briefs stating purpose/player experience, applicable decisions, current verified state, allowed changes, non-goals, dependencies, acceptance criteria, affected assets/saves/tests and evidence expectations. Review before expanding. Record actual changes, tests, results and limitations. Protect existing work. Significant departures from canon require creator approval, reason, displaced rule and retest scope. Minor implementation choices may be made within authorised boundaries. No brief in this document authorises implementation. No full Game Bible drafted here.

## 9. Evidence limits, open issues and next stage
The 11 Dec read-only survey in GAME_BIBLE_KICKOFF.md (What the survey found) reports 239 GDScript files, 147 tests, 111 Markdown documents, 28 JSON files, Blender assets and uncommitted work; counts are not proof of quality or current state. The 5 Dec playtest guide (The run and Known) reports slices 1–5 not hand-played when written, slice 6 absent from that export. Print Shop audit §6a reports 20 starting plans instead of ~93, decor sets not yet built and decor unavailable in Survival then. Resource audit §5 reports 153 near-home finds instead of 67 and simplified processing; density not checked by hand. Test triage (Still failing) is a dated snapshot. Historical build sequence in master-design.md §§9–10 and silent-outposts.md §§8,12–18 informs reuse and dependencies, not mandatory roster. Missing referenced sources (including subnautica-loop-gap.md, range-ladder.md, systems-and-items.md, phase0-assessment-2026-11-28.md) remain missing. No substitute invented.

All previous unresolved issues remain in the complete register and original approved contracts. Priority queue for 00G and later audit: exact opening/home sites and sustainable essentials; recipe and access graphs, science instruments, construction catalogue and recovery; destination counts, regional routes, fleet and footholds; Heart mechanism, timeline, evidence sufficiency and recoverability, specialist route; GAR-Y memory/power, crew roster and Castle inclusion, orbital logistics; landing certification, fuel and reserve, accommodation and readiness trigger; ending staging and persistent behaviours; assets, workflow, cost, risk ownership, capacity, testing thresholds and Creative timing. No exact content commitments, new cuts or gate passes implied. 00G must check contradictions, complete player journey, dependency consistency and canon authority; resolve material design gaps only with explicit approval; preserve actual implementation questions for authorised audit. See 00G_Continuation.md.

---

# Appendix A — Scope ledger (preserved working record)

The following working record is reproduced unchanged; its earlier status and proposed details are interpreted under sections 1–9 above.

# Outpost One: Mars — Scope ledger V0.2
12 December 2026 · 00F.2 complete · D-089–094 approved

## Authority and status
D-001–094 authoritative; all earlier open issues survive. The creator approved the three-layer scope, minimum complete adventure, successive gates, selective consolidation, protection of exploration and architecture, and evidence-led classification. Individual treatments below are editorial candidates unless explicitly inherited from existing canon. No implementation authorisation, current runtime verification, numerical release targets or irreversible deletions.

## Scope layers
- Long-term vision: preserve historical atlas and feature ambitions without release commitment.
- Minimum complete adventure: sustainable home, early architecture, exploration, progression, all seven system contracts, science and selective restoration, approachable core, optional specialist challenges, four landing achievements, physical Heart revelation, landing and continued freedom.
- Integrated proof: arrival/home/first robotic-scientific loop; representative different second expedition; complementary direction before branching claim.

## Candidate content ledger (retained from 00F.2)
| Content | Treatment | Value / dependencies / evidence required |
|---|---|---|
| Progression | Keep contract; simplify overlapping upgrades | Range, knowledge, independence; audit actual capability graph |
| Exploration and science | Keep; share interactions | Four themes; distinct questions, evidence and rewards; instrument roles |
| Habitation and construction | Keep; protect depth | Early layouts, sustainable life support, windows/views, furniture, lighting, storage; site and catalogue checks |
| Survival and recovery | Keep; simplify upkeep | Legible preparation, pressure, recovery; overlapping sim and survival floor audit |
| Transport and logistics | Keep; validate fleet | Distinct mobility/logistics roles; range, terrain, charge, recovery |
| Engineering and resources | Keep; consolidate chains | Gathering, fabrication, diagnosis, restoration; recipe graph and balance |
| Robotics and companionship | Keep GAR-Y and bounded services; defer extra depth | Useful persistent services and companion; avoid complex fleet management |
| Landing field / Depot | Candidate keep revised opening | Viable choice and foothold, mystery, beacon distinction |
| Near-field robot | Candidate keep for proof | First robotic/geological encounter; basic-tool reachability |
| Power Farm | Strong engineering candidate | Practical restoration and reward |
| Vehicle Yard | Strong transport candidate | Mobility gain; avoid compulsory early vehicle |
| Relay Mast | Candidate simplify or optional | Navigation and evidence; no mandatory duplicate task |
| Ice Mine | Candidate combine climate/water | Resource and climate evidence; sustainable home not dependent on distant mine |
| Greenhouse | Candidate combine biology/seeds/creative rewards | Scientific and building value |
| Fuel Plant | Strong return-fuel candidate | Validate fuel inputs/reserve and alternative solutions |
| Deep Station / Heart | Protect physical revelation; simplify supporting infrastructure | Approachable core and optional specialist route; science and readiness unresolved |
| Lakebed Station | Retain scientific value; review facility scale | Evidence and access; no required extreme route |
| Weather network | Candidate reduce number of sites | Climate/environment readings |
| Seismic Station | Candidate integrate with other investigation | Essential evidence, alternatives and spoiler order |
| Radiation/medical monitor | Candidate integrate | Useful risk evidence; avoid standalone duplication |
| Robot/geological small encounters | Keep variety; reuse mechanics | Distinct questions/outcomes; avoid checklist repetition |
| Trike, buggy | Validate distinct roles before roster decision | Local hauling vs terrain/reach; actual handling and range |
| Pressurised rover | Strong extended-expedition candidate | Mobile shelter; distinct benefit and cost |
| Walker | Candidate retain as construction support | Delivery reliability; not another exploration vehicle |
| Architectural catalogue | Protect expressive variety; selective additions | Different layouts; furniture and decor accessible early; audit actual inventory |
| Machine catalogue | Candidate consolidate | Distinct functions; avoid overlapping simulation and processing |
| Advanced architecture, labs, footholds, power | Develop selectively | Additional player value, no mandatory duplicated maintenance |
| Comfort/domestic simulation, multi-base management | Candidate simplify/defer | Avoid chores; protect expressive building |
| Scientific instruments | Candidate consolidate; selected specialists | Observe/scan/sample/analyse/interpret; avoid shallow automatic answers |
| GAR-Y, Castle | Protect character responsibilities | Useful companionship and orbital connection; dialogue/asset requirements |
| Waiting crew and other robots | Selective character depth, shared behaviours | Recognisable contributions and persistent presence; roster unresolved |
| Heart and landing | Keep high priority | Physical core revelation, four achievements, earned ending |
| Post-ending crew | Keep bounded persistent presence | Continued freedom; no colony management |
| Full voice acting | Defer commitment | Text/voice trade-off and asset effort unresolved |
| Creative mode | Later per D-032 | Timing and minimum specification open |
| Colony management, relationship simulation, factory automation | Existing non-goals | No new cuts or deletion authorised |

## Classification rules
Keep / simplify or merge / defer / cut. Player-optional does not mean release-optional. Evaluate each candidate by unique player value, affected approved outcomes, dependencies and alternatives, verified reuse, effort and maintenance. Unknown cost/state must stay unknown pending audit. No destination consolidation can remove required evidence or make core outcomes inaccessible. No new content-specific cut/merge/defer approved in 00F.2.

## Sources and limitations
Approved 00A–00E architectures; Decision_Register_v5.2.md; 00F_Continuation.md; master-design.md §§4,9–10; silent-outposts.md §§8,10,12,14–18; playtest-2026-12-05.md steps 1–12 and Known; print-shop-audit-2026-12-06.md §§2–7; resource-density-2026-12-06.md §5; GAME_BIBLE_KICKOFF.md, The design problem to solve and Planning sequence before new implementation. Historical reports are not current implementation proof. No executable or repo snapshot. Preserve every unresolved issue in prior register entries, including exact geography, counts, fleet, catalogue, resource floor, recipe graph, Heart science, evidence recovery, fuel, accommodation, crew, specialist access, estimates and Creative timing. Original archive remains unchanged.


---

# Appendix B — Integrated playable proof (preserved working record)

The following working record is reproduced unchanged; its earlier status and proposed details are interpreted under sections 1–9 above.

# Outpost One: Mars — Integrated playable proof V0.3
12 December 2026 · 00F.3 approved · D-001–097 authoritative

## Status and boundaries
D-095–097 approve the representative home/expedition, three complementary forms of evidence and readiness gates. Scenario details and checklist below are preserved editorial candidates, not separate approvals or evidence of passed tests. Inherit all previous acceptance contracts, not replace them. This is design only. No implementation authorisation. The minimum complete adventure still includes optional specialist challenges, four crew landing outcomes, physical Heart revelation, crew landing and continued freedom (D-089–090, D-083–085). First proof is smaller than the complete adventure.

## Candidate Gate 1 scenario (00F.3)
| Stage | Player activity | Purpose |
|---|---|---|
| Arrival | Establish contact with Castle; meet GAR-Y; learn of silent frontier | Curiosity and purpose |
| Home choice | Compare viable sites and select one | Ownership without an unsustainable choice |
| Make it home | Establish sustainable essentials, arrange habitat and personalise | Functional shelter and expressive choice |
| Reason to leave | Signal, landmark or observation suggests nearby robot | Voluntary curiosity, not compulsory recipe grind |
| Prepare and explore | Check equipment and supplies, choose route and travel | Understandable limits and attainable expedition |
| Investigate | Examine robot and geological evidence; make meaningful decision | Shared science and engineering, unexpected discovery |
| Return and improve | Interpret evidence, gain opportunity for equipment, investigation or habitat | Worthwhile return and desire to continue |

No compulsory garage, vehicle, major restoration, advanced instrument or distant specialist material in first loop. No large outpost network, rover, complete science campaign, robotic workforce or Heart access needed for this gate. Test two noticeably different viable home designs with same small catalogue: layout, sustainable essentials, furniture/lighting/architecture, recoverable modification and voluntary building. Exact catalogue, site selection, recipes, signals, routes, evidence and rewards remain open. Illustrative floor plans from workshop are examples only.

## Candidate Gate 2 and complementary direction
- Scientific candidate: dry channel; investigate signs of ancient water and compare evidence; knowledge reward.
- Practical candidate: Power Farm or Vehicle Yard; diagnose infrastructure, select a solution; capability reward.
- Both may provide creative rewards and reuse navigation, scanning, preparation and recovery. First representative second expedition chosen after audit of reuse and player value, then complementary direction. D-064 and D-097 require both before branching claim/broad expansion; exact destinations remain candidates.
- Different questions, decisions or outcomes, not just the same fetch task farther away. Prior discovery changes possibilities and reduces familiar friction. Test both intended orders and recovery.

## Three forms of proof (D-096)
Technical: correct operation, interactions, construction, navigation, recovery, persistence/save-load. Progression: intended prerequisites, actual recipes and material access, margins, site viability, no dead ends. Experience: uncoached human observation of curiosity, confidence, motivation, frustration, home ownership and meaningful decisions. Developer, curious adventurer, creative/cautious perspectives where feasible; no fixed tester numbers or arbitrary timing thresholds. Do not infer long-term retention from two loops. Record coaching or assistance; do not assume a specific fear trigger.

## Preserved candidate acceptance checklist (20 checks)
All checks: NOT TESTED in this workshop. No current executable or repository snapshot.

### Gate 1 — The game's promise
- [ ] Opening establishes wonder, mystery and purpose.
- [ ] Every offered home site is viable.
- [ ] Early construction provides meaningful architectural choices.
- [ ] Home supports sustainable essentials.
- [ ] Player voluntarily chooses to explore.
- [ ] Preparation and environmental pressure are understandable.
- [ ] First expedition includes robotic and scientific discovery.
- [ ] Player returns safely or recovers within approved limits.
- [ ] Discovery creates a worthwhile new opportunity.
- [ ] Save/load preserves progress.

### Gate 2 — Repeatability
- [ ] Player selects another objective with less guidance.
- [ ] Previous knowledge or equipment changes possibilities.
- [ ] Second expedition offers meaningfully different decisions.
- [ ] Familiar tasks become easier rather than more repetitive.
- [ ] Outcome increases knowledge, reach or creative freedom.
- [ ] Player has reason to continue exploring or building.

### Complementary direction — Early freedom
- [ ] Scientific and practical directions both viable.
- [ ] Different objective orders do not create progression dead ends.
- [ ] Neither direction requires inaccessible specialist route.
- [ ] Creative players can temporarily defer exploration.

## Inherited checks (do not omit)
Read 00B_Playable_Spine_v1.0.md Validation contract; 00C_Progression_and_Systems_Architecture_v1.0.md §§3–6; 00D_World_and_Destination_Architecture_v1.0.md §8; 00E_Narrative_and_Mission_Architecture_v1.0.md §11 in full. Additional explicit checks include relationship between landing field and home, recognisable landmarks, reliable return navigation, meaningful route/investigation decision, operating reserves, viable retreat, critical progression persistence, balanced travel, evidence recovery after omission/salvage, guidance and companionship. Later gates check frontier dependencies, optional specialist intensity, differentiated services, clue orders and corroboration, Heart credibility, four achievements, ending and post-ending persistence. No inherited criteria waived by shorter checklist.

## Evidence record template
Build/commit and save version; gate and criterion; test type; player perspective and conditions; home/site/route; intended prerequisites and equipment; assistance/coaching; time/observations, preparation and reserves; outcome/recovery; evidence reference; pass/fail/not tested; limitations; blocker or accepted limitation; owner/next action and retest. Unknowns remain unknown. No numerical pass thresholds approved. Resolve core failures and blocking dependencies before gate acceptance; bounded experiments allowed; broad expansion requires first two loops and complementary direction proven. Review later mission dependencies early; no premature full ending build.

## Candidate sequence carried into 00F.4
Current-state audit -> first complete loop -> repeatability -> complementary direction -> investigation and frontier progression -> convergence (Heart and four outcomes) -> complete adventure (landing and continued freedom). Order within stages subject to actual dependencies; bounded experiments may precede integration. No schedule or effort estimate approved.

## Source and open-issue ledger
Original sources: GAME_BIBLE_KICKOFF.md, What the survey found / Design problem / Planning sequence; playtest-2026-12-05.md, The run and Known (guide, not outcomes; slices 1–5 not hand-played when written, slice 6 absent from export); resource-density-2026-12-06.md §5 (reported changes, balance not hand-checked); print-shop-audit-2026-12-06.md §6a (decor unavailable in Survival at that point); test-triage-2026-12-01.md, Still failing (dated snapshot). All original sources and five approved architectures remain in Outpost_One_00E_Continuation.zip. Preserve complete Decision_Register_v5.3.md and 00F_Scope_Ledger_v0.2.md. All earlier unresolved issues remain live, including exact home sites, catalogue, recovery, sustainable resources, actual recipe graph, destinations, vehicle roles, Heart science and timeline, evidence alternatives, fuel, accommodation, character scope, specialist access, production cost and Creative timing. No current-state audit or playtest performed. Referenced missing original documents remain missing; no invented contents.


---

# Appendix C — Production roadmap and risks (preserved working record)

The following working record is reproduced unchanged; its earlier status and proposed details are interpreted under sections 1–9 above.

# Outpost One: Mars — Production roadmap and risk register V0.4
12 December 2026 · 00F.4 approved · D-001–100 authoritative · awaiting 00F.5 consolidation

## Authority
D-098–100 approve audit-first playable milestones, representative quality with controlled budgets and controlled implementation with review checkpoints. The creator explicitly intends to create assets via ChatGPT using Codex and Blender, with possible later improvements via Meshy or similar tools. This is a working preference, not verified automation, a mandatory vendor, purchase approval, effort estimate or asset specification. The detailed roadmap, risks, asset standards and brief template below are editorial planning candidates for consolidation; no implementation authorised.

## Milestones (M0–M9)
| Milestone | Purpose / deliverable | Readiness evidence or dependency |
|---|---|---|
| M0 Canon review | Complete 00F, conduct 00G and prepare authoritative Game Bible | Approved architecture, decision register, contradiction pass and complete player journey; no silent changes |
| M1 Current-state audit | Inventory code, assets, tests, saves, dependencies, work in progress; compare with canon | Versioned evidence and reuse/adapt/consolidate/build/investigate classifications; protect uncommitted work; distinguish report from verified status |
| M2 Critical foundations | Resolve blockers to sustainable home, early expression, discovery and recovery | Actual recipe/access graph; viable sites; clear system ownership; persistence and recovery checks |
| M3 Home and first expedition | Arrival, companionship, viable creative sustainable home, robotic/geological discovery, return/improvement | Gate 1; technical, progression and observed human proof; representative visual quality |
| M4 Repeatability | Different second expedition | Gate 2; meaningfully different decisions/outcomes, prior discoveries matter |
| M5 Early freedom | Complementary scientific/practical direction | Both viable in different orders, no compulsory specialist route; D-097 broad expansion gate |
| M6 Expand frontier | Selected regions, capabilities, investigations, restoration and optional challenges | M5 evidence accepted; scope ledger and access/evidence checks; no historical roster assumption |
| M7 Convergence | Physical Heart revelation, four crew landing achievements | Credible scientific and practical dependencies; approachable core, optional depth; prove intended alternatives and recoverable evidence |
| M8 Complete adventure | Earned crew landing, bounded persistent crew and continued freedom | All four outcomes; meaningful payoff; persistent home, progress and post-ending opportunities |
| M9 Release readiness | Whole journey testing, balance, presentation, performance and release-blocker review | Inherited validation contracts; regression checks, accessibility, saves and complete adventure evidence |
| Later | Review deferred content and lightweight Creative mode | Adventure first D-032; no schedule or final catalogue approved |

Order is dependency-led, not a rigid waterfall. Early bounded experiments and ending dependency analysis may precede integration; broad content expansion only after M3–M5 accepted. Revisit roadmap with actual evidence. No numerical duration, staffing or cost estimate approved. M0–M9 labels retained from 00F.4 as proposed planning structure pending consolidation.

## Current-state audit and production dependencies
Audit construction, survival, crafting, exploration, science, robotics (GAR-Y and Walker), vehicles, persistence, assets and tests. Record reuse / adapt / consolidate / build / investigate independently of keep / simplify or merge / defer / cut scope classification. Record source, version, observed result, unknowns, dependencies, owner/next action. Do not discard work or retire tests merely because historical plans differ; identify superseded requirements and obtain review.

Basic tools and accessible materials support sustainable essentials and early architecture; together they enable a viable personal home. Home, safe navigation/preparation and meaningful investigation support first expedition and recovery. Saving and recovery cross all stages. Early science should not require distant inaccessible equipment. Audit overlapping simulations and resource dependencies. Review final mission outcomes now: safe landing (initial beacon is not sufficient), return fuel (water/power/reserve and alternatives), suitable accommodation (functional capacity without taking over player's home), physical Heart revelation and risks addressed. All four converge on landing; no fixed order except genuine dependencies. Preserve specialist optionality and post-ending freedom.

Early bounded investigations: freeform construction connections/modification, terrain traversal, GAR-Y movement, save persistence, feasible Heart environments, credible bounded crew presence. Specify question, success evidence and stop point before each experiment. Do not build full outposts merely to answer feasibility questions.

## Production budget and asset strategy
For each milestone record verified reuse, adaptation/new mechanics, unique/reusable assets, dialogue and animation needs, technical risks, testing, rework, AI-output review, integration, available creator capacity and estimated effort with assumptions. Unknowns remain unknown until inventory and representative work establish a baseline. No estimates from historical file counts.

Use reusable habitat architecture, coordinated furniture sets, shared industrial/outpost components and instruments, reusable robot components and terrain materials with distinctive regional identity; focus character effort on important cast; reserve selected bespoke work for Heart and other meaningful moments. Functional stand-ins -> representative quality for testing wonder and home -> release quality. Avoid premature full polish or visually inadequate experience tests.

Creator's exact 00F.4 asset note: “Assets will be created via chatgpt using codex and blender..we might improve later with meshy or something”. Proposed workflow: ChatGPT asset briefs/visual direction; Codex-assisted Blender creation and integration; editable Blender sources; Godot checks. Optional Meshy or other refinement only after evaluation. No current tool integration, capability, generated output, licensing, cost or performance verification. Candidate asset standard: consistent scale, pivots, modular interfaces, collision, material/style conventions, animation where required, performance and provenance/usage rights, editable source and compatibility with saves/gameplay. Measure end-to-end effort, not generation time; avoid visual upgrades that silently change gameplay dimensions or invalidate existing builds. Exact standards and workflow feasibility remain open.

Narrative: preserve GAR-Y personality, Castle context, recognisable crew contribution, environmental storytelling, physical Heart and earned landing. Prefer selective memorable exchanges and credible persistent crew over extensive dialogue/animation or complex schedules. Voice/text and cast budget unresolved.

## Risk register (qualitative review priority, not measured likelihood)
| Risk | Priority | Response / review checkpoint |
|---|---|---|
| Design drift | High | Canon and decision notes; each milestone |
| Feature creep | High | Scope ledger and bounded briefs; before expansion |
| Conflicting existing systems | High | M1–M2 responsibility and dependency audit |
| Limited architecture | High | M3 two viable contrasting layouts, early expression |
| Repetitive exploration | High | M4 different decisions and outcomes |
| Ending infrastructure scope | High | M1 dependency audit; M7 four outcomes, economical credible solutions |
| Save/recovery failure | High | Persistence and recovery across gates |
| Asset/animation workload | Elevated | Reuse; sample representative asset and measure full effort |
| Vehicle/robot complexity | Elevated | Early feasibility, distinct roles and reliable behaviour |
| Excessive prototype polish | Elevated | Quality stages and gate review |
| AI-assisted asset inconsistency or integration cost | Added editorial risk; unmeasured | Sample workflow; verify geometry, collision, style, performance, provenance and editable source before bulk generation |
| Insufficient human play evidence | Added editorial risk; unmeasured | Keep pass/fail/not tested separate; recruit perspectives as feasible; no broad expansion based solely on automated checks |

Risk owners, probability, cost and schedule effects remain unassigned. Added risks are recommendations, not new approved decisions.

## Bounded future implementation brief (proposal)
Purpose/player experience; authority (specific canon and decisions); verified existing implementation and migration risks; permitted changes and explicit non-goals; prerequisites; acceptance criteria; technical/progression/human evidence requirements; affected assets/saves/tests; review checkpoint; actual changes and remaining uncertainty. Preserve uncommitted work; material design deviations require creator approval, with reason, displaced rule and retest impact. Minor implementation choices may be made within approved boundaries; record them when relevant. No brief here authorises implementation.

## Records and source limits
Preserve Decision_Register_v5.4.md, 00F_Scope_Ledger_v0.2.md, 00F_Integrated_Playable_Proof_v0.3.md (20 candidate checks plus inherited contracts), previous register versions, creator responses, and untouched Outpost_One_00E_Continuation.zip. All previous unresolved issues survive. Sources: GAME_BIBLE_KICKOFF.md, What the survey found / Planning sequence before new implementation / Bringing the plan back to Codex; master-design.md §10; silent-outposts.md §§8,12,15–18; playtest-2026-12-05.md The run and Known; print-shop-audit-2026-12-06.md §§2,6a; resource-density-2026-12-06.md §5; test-triage-2026-12-01.md; 00B Validation contract; 00C §§3–6; 00D §§6–9; 00E §§9–13; 00F_Continuation.md. Historical reports are not current runtime evidence. No repository/executable provided; no gate verified, actual asset count or cost established. Scope ledger individual treatments remain candidates; no newly approved content cuts. Next D-101, 00F.5 Scope consolidation; then 00G final canon review. No full Game Bible drafting or implementation now.


---



---

# Canon, dependencies and investigations

**Game Bible V1.0 — review draft | Authority: D-104–115**

The final canon governs interpretation of all earlier records. All unresolved investigations remain open unless expressly settled.

Source: [00G_Final_Canon_Review_v1.0.md](sources/00G_Final_Canon_Review_v1.0.md). The complete foundation follows, including acceptance contracts and open issues. Earlier stage instructions, pending questions and register-version labels inside preserved text are historical; D-001–115 and Final Canon Review govern. Candidate examples remain candidates. No current runtime verified.

# Outpost One: Mars — Final Canon Review V1.0
**Approved 12 December 2026 · Workshop 00G closed · Decision Register V7.0 · D-001–D-115 authoritative**

## 1. Purpose and authority
The creator approved A/A/A in 00G.4. This final review formally consolidates the six approved design foundations into one authoritative baseline, with the twelve 00G decisions. It is not the full Game Bible, a new feature specification, an implementation brief or evidence that the game works. D-113–115 authorise the next documentation stage in a fresh chat, not changes to code or assets. D-116 next; record only explicit creator approvals.

D-104 governs source authority: approved decisions and approved foundations govern; compatible historical detail remains a candidate; displaced requirements stay in history. Actual conflicts between approved commitments must return to the creator rather than being settled by date alone. Separate approved design, candidate detail, historical plan, reported implementation and verified evidence. Use exact filename, section and decision IDs. A dated test or report is evidence only within its recorded scope; do not extrapolate current runtime results. Prior handovers and old status notes remain historical.

## 2. One coherent game
**Go further. Make it home.** A grounded first-person exploration adventure on Mars, for curious adventurers with creative builders as an important complementary audience. Establish a personal home, investigate the silent robotic frontier of Aeolis Reach, extend capabilities, physically discover the extraordinary natural Heart of Mars, make crew landing possible and continue exploring and building after the ending. Exploration leads; home is a major complementary source of enjoyment. Supporting systems exist to serve these experiences.

Five approved pillars: curiosity drives the journey; ingenuity extends the frontier; Mars is beautiful but unforgiving; home is worth returning to; every expedition has a purpose. Retain the seven non-goals: no combat-led game, comprehensive engineering simulation, factory automation, colony management, terraforming, endless procedural sandbox or relentless survival as the dominant experience. Adventure first; lightweight Creative later, timing unresolved. Source: 00A Vision; 00B experience boundaries; D-001–018, D-032.

| Foundation | Authority and commitments | Current readiness |
|---|---|---|
| 00A_Vision_v1.0.md | D-001–018; creative identity, pillars, audience, selective simulation and boundaries | Approved |
| 00B_Playable_Spine_v1.0.md | D-019–034; home, meaningful expeditions, purposeful freedom, recovery, convergence | Approved; actual loop unverified |
| 00C_Progression_and_Systems_Architecture_v1.0.md | D-035–058; all seven system contracts and shared foundation | Approved; item-level dependency graph unverified |
| 00D_World_and_Destination_Architecture_v1.0.md | D-059–073; interconnected frontier, viable sites, varied expeditions, optional specialist challenges, candidate atlas | Approved principles; atlas not fixed |
| 00E_Narrative_and_Mission_Architecture_v1.0.md | D-074–088; silent frontier, characters, four science themes, evidence, Heart, four landing outcomes, ending | Approved direction; exact causal and practical solutions open |
| 00F_Scope_and_Production_Architecture_v1.0.md | D-089–103; three scope layers, protected minimum adventure, evidence-led production and AI asset preference | Approved contract; no gate certified |

## 3. Workshop 00G outcome
| Session | Decisions | Result |
|---|---|---|
| 00G.1 One consistent game | D-104–106 | Authority, representative solutions and meaningful flexibility, readiness boundaries |
| 00G.2 Walk the whole adventure | D-107–109 | Reference journey, gradual mission guidance, consequences with protected progression |
| 00G.3 Dependencies and contradictions | D-110–112 | Protected essentials, early Heart/mission design, audit-first reconciliation |
| 00G.4 Final canon readiness and approval | D-113–115 | Canon approved, investigations and production contract preserved, Bible drafting authorised |

See Decision_Register_v7.0.md for complete wording and reasons, 00G_Creator_Responses_v1.0.md for exact responses. All earlier creator records remain in the retained sources and historical registers/archives.

## 4. Representative adventure and minimum commitments
The expedition loop is choose → prepare → explore → discover → return → improve; moment loop observe → decide → interact → understand (00B Core experience). Creative sessions need not include expeditions. Use 00G_Player_Journey_v0.2.md as a complete design and acceptance reference, not an ordered walkthrough. Arrival and GAR-Y/Castle establish purpose; viable sustainable home and early architectural expression; approachable robotic/geological first expedition; different scientific and practical directions in viable orders; expanding reach, understanding, ingenuity, independence and expression; corroborated mystery, physical Heart discovery, mission convergence, ceremonial crew landing, persistent home and continued exploration. No compulsory crew countdown or extreme challenge. The dry channel, Power Farm and other historical destinations remain examples. Exact route, timing, roster and rewards remain open.

All seven system contracts remain: progression; exploration and science; habitation and construction; survival/recovery/assistance; transport/frontier logistics; engineering/resources; robots/companionship. No missing major system was identified by this paper review, but actual operation remains unverified. Protect exploration and early architectural expression especially; keep other contracts. GAR-Y is a Deep Station scout with damaged memory (D-077); power/escape/memory events remain open. Four science themes: life, climate, geology, preparing for humans (D-080). Required evidence must be credible and recoverable, not a fixed quota or exhaustive science campaign.

## 5. Mission and dependency commitments
Four mandatory outcomes with flexible means (D-083): safe landing/navigation; secured return fuel; suitable crew accommodation; Heart understood and relevant risks addressed. Explain purpose early and progressively introduce requirements, clear by convergence (D-108). Physical revelation cannot be replaced by reading a report; dramatic underground route a candidate if approachable; optional specialist intensity is not mandatory (D-084). Crew landing is an earned ceremony with bounded persistent human presence, no compulsory colony upkeep; home, discoveries, achievements and freedom persist (D-085).

Nine dependency chains and eight potential cycles remain in 00G_Dependency_Review_v0.2.md. CL-001–025 remain in 00G_Contradiction_Ledger_v1.0.md. No irreconcilable experience-level conflict was identified in the paper review; that is not proof of a complete playable graph. Protect sustainable essentials at all offered home sites without distant specialist requirements; early building investment must not block the core; basic science and safe return margin before specialist equipment; both intended early branch orders; credible independent recovery for stranded essentials; recoverable evidence; approachable Heart; credible fuel inputs and reserves, accommodation capacity and pre-arrival requirements. Permitted adverse choices can have lasting local consequences but must not permanently trap the core adventure. Prove one complete representative solution and validate the meaningful alternatives promised, not universal interchangeability. See D-105,109–111; 00C §§3–6; 00D §§6–8; 00E §§8–11.

Author-side Heart mechanism and representative mission route must be investigated early before dependent content commitments. Exact fictional causal explanation, chronology, evidence routes, mitigation, fuel production or reserves, crew roster and functional accommodation criteria remain unresolved. No particular historical facility becomes mandatory by implication. No claim that an alternative already exists.

## 6. Scope, evidence and production contract
Retain long-term vision, minimum complete adventure and integrated playable proof as three distinct layers (00F §§2–5). Minimum complete adventure is an experience commitment, not an approved asset count or compulsory roster. Individual scope-ledger treatments are candidates; no deletion or new cuts authorised. Reuse, simplify, consolidate or defer added complexity where justified, but material changes to protected experiences return for approval.

M0 canon/Bible; M1 current-state audit; M2 critical foundations; M3 Gate 1 home and first expedition; M4 Gate 2 different second expedition; M5 Gate 3 complementary direction and viable ordering; M6 broad frontier expansion; M7 mission convergence; M8 complete adventure; M9 release readiness. Early bounded feasibility work may overlap when authorised; broad expansion requires all three early gates accepted. This is a dependency roadmap, not a schedule. Retain all 20 candidate checks and inherited 00B D-034, 00C D-058, 00D D-072, 00E D-087 acceptance contracts. Technical, progression and observed human play evidence are complementary. Record version, conditions, route, outcome, limitation, assistance, evidence, owner and retest; no gate passed. See 00F §§5–8, integrated proof V0.3, roadmap/risks V0.4 and implementation review contract.

M1 audit before change: classify reuse/adapt/consolidate/build/investigate, preserve work in progress, inspect actual code/tests/assets/saves. Earlier reports of simplified resources, direct fabrication and overlapping survival simulation do not establish current behaviour. No blanket deletion or rebuild. Creator approval required for significant design departures. Asset preference: ChatGPT, Codex and Blender; Meshy or equivalent only after evaluation. Editable modular source, provenance, representative quality, integration and actual effort evidence; no new purchases or asset creation. D-099,100,102,112,114.

## 7. Remaining investigations and evidence limits
00G_Investigation_Index_v1.0.md routes the open work; it does not replace the complete original Open paragraphs or any architecture audit queue. Prioritise sustainable home, early architecture, resource access, basic science, first expedition, recovery and simulation overlap at M1–M3; branch order at M4–M5; early Heart and mission dependencies before content commitments and integrated proof at M7; persistence at M8; quality and release at M9. Final atlas, fleet, catalogue, recipes, costs, asset counts, crew, dialogue, exact ending, Creative timing and all original unresolved issues remain open. No repository or executable supplied; missing atlas, range ladder, systems-and-items specification and Subnautica loop-gap reference remain missing as documented in prior sources. Original source assertions are not independent runtime verification. No current tests, recipes, world coordinates or playable gates certified.

## 8. Readiness and next stage
Canon is approved at the experience and production-contract level, not implementation ready. Foundational planning: 7/7 workshops = 100%; overall high-level planning estimated 95% with Bible consolidation remaining (editorial estimate, not measured workload or release progress). Full Game Bible drafting explicitly authorised in a fresh chat. Organise it into practical reference chapters, trace each approved commitment, preserve candidate detail and all open investigations, retain the source archive and complete Decision Register. Do not invent details to fill gaps. No code, assets, edits, implementation or new feature decisions authorised. M0 remains open until Bible consolidation and review are complete. See START_HERE_GAME_BIBLE.md and GAME_BIBLE_Continuation.md.


---

Source: [00G_Dependency_Review_v0.2.md](sources/00G_Dependency_Review_v0.2.md) — retained in full; later approvals govern historical pending wording.

# Status update — D-110–112 approved
The three proposed handling rules below are now approved (C/C/C). The dependency chains remain editorial hypotheses and acceptance requirements, not verified routes. Early author-side Heart and representative mission dependency design is required before dependent content commitments; prove at M7. M1 audit first, M2 critical foundations, M3–M5 proof before broad expansion. No implementation permission or passed gate. All earlier open issues retained. See Decision_Register_v6.3.md.

# 00G.3 — Dependencies and contradictions (editorial working review)
D-001–109 approved; D-110 onward pending. Source references use the exact retained filenames or A–F as defined in the ledger. No runtime verified. No confirmed current circular dependency.

| Chain | Potential blocker | Required relationship and evidence | Stage |
|---|---|---|---|
| Arrival → sustainable home | Specialist material required for basic air/water/food; local ice discrepancy; finite basics | All offered sites viable; trace power, water, air, food, rest, fabrication, reachable supply and fallback. S §§15,18; P 8,11; R §5; C §§3–4.1; D-028,050,056,062 | M1–M2; M3 proof |
| Home → early expression → expedition | Decorative investment exhausts accessible essentials; early catalogue missing | Compact and expressive paths, sustainable supplies and recoverable expenditure; PS §6a; D-027,041–043,050,109 | M1–M3 |
| Basic kit → first expedition → wider reach | Tool/material behind own unlock; range leaves no investigation or return margin | List initial kit and acquisition graph; test complete trip incl. return; no garage, vehicle or specialist science required. P 7–12; C §§2–4; D-022,039,056,063 | M1–M3 |
| Science and engineering branches | Each needs exclusive reward from other | Validate both intended orderings; not every route interchangeable. F integrated proof; D-095–097,105,107 | M4–M5 |
| Vehicle/robot/service → recovery | Stranded asset required for its own rescue or single-use plan | Independent credible fallback; verify GAR-Y basic presence and persistent services. C §§2.4–2.7; D-053,056,109 | M1–M3 then M6 |
| Evidence → Heart → risk mitigation | Sole clue lost; safety upgrade requires conclusion it gates | Author-only causal explanation; credible overlapping evidence, approachable physical revelation and safe return; no compulsory deep challenge. E §§5,8–9; D-075–076,081,084,109 | Early design review before dependent content; M7 proof |
| Power and water → fuel → landing | Optional service stripped, circular supplies, crew-only operator | One complete pre-landing route including sources, capacity, restart and reserve; validate promised alternatives, communicate irreversible consequences. S §§8,12,15; E §9; D-083,105,109 | Early dependency review M1–M2; M7 proof |
| Home capacity → accommodation → landing | Required building plan only available after crew; private home takeover | Final roster and functional criteria, accessible resources and capabilities, ownership protected. E §§6,9–10; D-083,085,109 | Early review; M7 proof |
| Four outcomes → landing → continued freedom | Later service prerequisite, loss of access/save state | All pre-arrival dependencies attainable; readiness informed by Heart; persist home, equipment, crew and opportunities. E §§9–11; D-083–085,108–109 | M7–M8 |

## Canon readiness distinction
No direct irreconcilable conflict among the approved experience commitments established by this paper review. Missing complete fuel/evidence/Heart/accommodation design routes are release blockers if unresolved; exact runtime feasibility cannot be decided here. Before dependent content is committed, establish an author-side explanation, one representative non-circular mission route, credible essential evidence recovery and required alternative paths. Record as explicit conditional investigations, not passed criteria or complete detail. If later evidence shows the commitments incompatible, return for creator approval rather than silently changing them. All original risk, scope and unresolved records retained.

## Proposed questions (pending)
1. Shared and recovery dependencies: A strict linear route; B maximum interchangeability; C protected essentials and credible prerequisites, explicit fallback and progression review before integration (recommended).
2. Mission detail readiness: A settle exact mission science and route before canon; B defer everything until M7; C retain open details at canon, require author-side causal and representative route review early before dependent content and M7 proof (recommended).
3. Existing implementation: A rebuild to match paper; B preserve implementation by default; C audit and reuse where compatible, adapt/consolidate where evidence warrants, escalate material deviations with retest (recommended).

No production change, code, asset or full Bible authorised. All gates untested. Overall foundation progress 6.5/7 = 92.9% by equal weighting; overall design planning estimated 85% including Bible consolidation, not a measured workload or development percentage.


---

Source: [00G_Contradiction_Ledger_v1.0.md](sources/00G_Contradiction_Ledger_v1.0.md) — retained in full; later approvals govern historical pending wording.

# Final canon status — Contradiction Ledger V1.0
12 December 2026 · D-001–115 authoritative · 00G closed

D-113–115 approve the design baseline and preservation of every outstanding investigation. This approves the ledger as the continuing review record, not closure of the issues. All 25 entries and source references below retained unchanged; no new CL entries, no verified current defects or passed gates. Earlier pending statements are historical. Design-direction resolution does not imply runtime resolution. D-110–112 and the original retest requirements remain active. No compulsory historical roster or unproved alternative is introduced.

# Status update — 00G.4 working ledger V0.4
D-001–112 authoritative. All 25 entries preserved below verbatim; older status statements are historical. D-110 strengthens CL-002–006,009,017,019,020,022–023; D-111 strengthens early design investigations CL-008–013,016,018–020; D-112 strengthens runtime/audit treatment CL-001–006,014–015,021–023,025. CL-024 remains resolved at canon level only. No new closure, confirmed runtime defect or passed gate. No new CL entries needed for this review. Final approval pending.

# Status update — 00G.3 working ledger V0.3
D-001–109 authoritative. All CL-001–019 retained below verbatim (older status statements are historical). D-107 approves reference journey, D-108 settles mission-introduction direction, D-109 strengthens recoverability and ownership. CL-008,009,011–013,016–019 remain open in detail. No runtime findings or closure. New entries below the preserved ledger identify risks, not verified defects.

# Final canon review — contradiction ledger V0.2
12 December 2026 · D-001–106 authoritative · 00G.2 working review

Retains all 15 entries from 00G.1 (editorial reconstructions of the conversation ledger, not verbatim transcript); new observations CL-016–019. D-104 establishes source authority; D-105 governs proof and flexibility; D-106 governs readiness. No runtime finding or new design approval implied. Earlier registers, open issues, original sources, scope ledger and acceptance contracts remain unchanged. Source filenames and sections below refer to the retained archive. Abbreviations: A–F = corresponding approved 00A–00F V1.0 architecture. S = silent-outposts.md; P = playtest-2026-12-05.md; R = resource-density-2026-12-06.md; PS = print-shop-audit-2026-12-06.md; MD = master-design.md.

| ID | Conflict and consequence | Sources and authority | Current treatment and retest |
|---|---|---|---|
| CL-001 | Prolonged preparation vs early home and mystery | S §§9,17–18; P 1–6; B Player journey; D-004,019–022,056,095 | Direction resolved; reported shortened opening unplayed when written. Audit and observe Gate 1 before changes. |
| CL-002 | Site C local ice advantage vs every offered site viable | S §18; D §§4.1,7–8; D-020,050,062 | Open runtime audit: viable water and sustainable essentials at each offered site; compare layouts and supply routes. No site roster fixed. |
| CL-003 | Specialist recipes vs indefinitely sustainable home | S §15; P 8,11; R §5; C §§2.3–2.6,4.1; D-028,044,050,056,062 | Critical dependency investigation: distinguish essential service from abundance. Audit actual power/water/food/air chains and fallbacks. No recipe changes authorised. |
| CL-004 | Reduced catalogue and unavailable decor vs early expressive building | PS §§1,6a; B D-027; C §2.3; D-012,017,027,041–043,093 | Direction resolved; audit early catalogue and costs; test compact and expressive homes, modification recovery, no restoration gate. |
| CL-005 | Lost drone about 2 km away vs estimated bare suit 1.2 km out-and-back | S §16; P 8; D §§4.2,6–7; D-022,029,063,069 | Open access/runtime investigation; distances and range not verified safe. Test complete outward/investigation/return margin; near-field candidate can differ. |
| CL-006 | Late science in guide vs first meaningful scientific investigation | P 7–12; S §16; C §§2.1–2.2; D-022,039,063 | Direction resolved; guide order not proof of unlock. Audit tools and basic interpretation before vehicle/advanced tools. |
| CL-007 | Compulsory restoration network vs selective exploration | S §§8,12,15; D §§5–7; F §§3–4; D-033,035–036,055,067,083,092,104–105 | Direction resolved. Historical dependencies remain candidates; validate actual complete paths and meaningful alternatives. |
| CL-008 | Deep Heart and dramatic escape vs approachable core | S §§8,14; A audience; E §§5,9–10; D-029,046,069,075,084 | Open staging/access investigation; physical revelation mandatory, extreme route optional. Test cautious player and meaningful payoff. |
| CL-009 | Salvage/omission can destroy sole essential evidence | S §§8,15; E §8; D-055,067,076,081,105 | Open evidence dependency. Map credible corroboration and backup routes, not unexplained duplication; test skip, salvage, reload. |
| CL-010 | Opening beacon operational vs final safe landing | MD §7; S §§8,17–18; P 2; E §9; D-083 | Direction resolved: operational beacon not safety certification. Final requirements and risk mitigation remain open; verify readiness states. |
| CL-011 | Fuel Plant's historical power/water network vs flexible return-fuel outcome | S §§8,12,15; E §9; F scope ledger; D-052,083,092–094,105 | Open critical mission dependency; prove one credible fuel route including supplies, capacity, reserve and safe operation; validate alternatives before relevant acceptance. No alternative source assumed. |
| CL-012 | Personal home vs crew accommodation | S Decided so far; E §§9–10; F §3; D-012,041,083,085 | Open requirements; compact, expanded or separate crew accommodation candidates; ownership protected, roster and safe capacity unknown. Test without compulsory luxury. |
| CL-013 | Conflicting historical cast, power, timeline, Heart, vehicle ranges, ancient life | MD §§2,7; pillars.md Robots and vehicles; S §8 and Decided so far; E §§4–6,12; D-077–079,086,104 | Open factual reconciliation. GAR-Y Deep Station scout origin/damaged memory approved; details candidate. Verify fictional causal logic and avoid real-world science claims; retain conflicting versions. |
| CL-014 | Earlier terminal ending vs continued freedom | MD §7; E §10; F §3; D-015,085,090 | Direction resolved: authored landing and bounded persistent human presence, no automatic home takeover. Test saves across ending, continuation. |
| CL-015 | Two original playable loops vs added complementary gate | B Validation; D §8; F §§5–6; D-034,058,064,072,091,095–098 | Resolved: three gate sequence strengthens earlier criteria. All untested. Validate both intended orders before expansion. |
| CL-016 | Waiting orbital crew vs no compulsory countdown | E §4, §6; D-018,074; F §3 | Open narrative plausibility: explain credible waiting arrangements without timed pressure. Not a new timer or orbital simulation. |
| CL-017 | Home-building freedom vs spending materials needed to progress or recover | B Experience boundaries; C §§2.3,2.4,2.6; F §3; D-027–030,041–044,050,093 | Open economy/recovery investigation: both compact and expressive builds need recoverable essential capability; test spending, retreat, save/load. |
| CL-018 | Player can infer mystery early vs mission requires actual evidence | E §§5,8–9; D-075–076,081,083–084 | Open evidence design: allow early inference, distinguish leads/evidence/corroboration/revelation/readiness; no fixed clue quota or mandatory full science campaign. |
| CL-019 | Preparing for crew before landing vs post-landing services and potential prerequisite cycles | E §§9–11; C §§3–4; F §§3,6; D-056,083–085,105 | Open dependency: no pre-arrival requirement may rely solely on crew being present. Test all four readiness outcomes and landing transition. |

All runtime audits and gates remain unverified. D-104–106 approve handling rules only; no open detail closed. Missing atlas, range ladder, systems-and-items specification, subnautica-loop-gap.md and other missing references remain missing; see source limitations in original architectures. Next review: dependency graph, source reconciliations and blocker classifications in 00G.3 after creator responses.


## Additional dependency findings
| ID | Conflict / consequence | Source and authority | Treatment and retest |
|---|---|---|---|
| CL-020 | Historical restore-or-strip choice can remove a sole water/power service needed for return fuel; earlier vital-facility exceptions do not establish an approved compulsory roster. | silent-outposts.md Decided so far, §§8,12,15; 00E §9; D-055,067,083,104–105,109 | Critical mission design gap; identify credible complete input route and recovery for permitted choices; communicate genuine requirements before irreversible actions. No alternative assumed. Resolve before dependent content commitments, prove at M7. |
| CL-021 | Old room simulation and survival core overlap air, heat and power shedding; possible inconsistent survival states and misleading readiness. | print-shop-audit-2026-12-06.md §§2,6a; 00C §§3.1,4.1; D-044,056–057 | Historical report, current technical audit M1–M2; trace authority and save dependencies, test outages and recovery. Do not delete either system without review. |
| CL-022 | Historical clean files, Relay downloads and material discovery coexist with later fragment acquisition and Garage plan delivered after intake/solar; possible acquisition bottlenecks. | silent-outposts.md §15; playtest-2026-12-05.md steps 6–10, Known; 00C §§2.1,2.6,4.1; D-037,051,056,105,109 | Design direction resolved: direct fabrication, differentiated selective acquisition; actual sources, prerequisites and backup paths open. Audit M1–M2, validate M3–M5. |
| CL-023 | Transport or suit failure could require the same unavailable vehicle or tool to recover; charge estimates not safe travel radii. | playtest-2026-12-05.md steps 8–10 and Things to watch; silent-outposts.md §§12,17; 00C §§2.4–2.5,4; D-029–031,047–049,056,109 | Potential circular recovery, not confirmed. Test depleted charge, inaccessible equipment, retreat, return, recoverability and reload; M1–M3 then each fleet addition. |
| CL-024 | Earlier architecture's historical GAR-Y origin status is superseded by explicit D-077; exact memory/power still open. | 00C §4.1; 00E §§4,6; D-053,077,086,104 | Resolved canon status: Deep Station scout with damaged memory. Keep older wording as historical provenance; do not silently fix source. Power, escape, memory beats and service continuity remain open. |
| CL-025 | Old smelter and room-workflow tests/requirements versus direct fabrication and reported retired smelter. | test-triage-2026-12-01.md Still failing Phase 3; resource-density-2026-12-06.md §5; 00C §2.6; D-005,051,100,104 | Direction resolved: no mandatory processing wait. M1 audit current code/test expectations; preserve evidence and review any obsolete test replacement, not blanket deletion. |

No new design decision from these findings. Earlier open issues remain in register and original architectures. No runtime evidence supplied.


---

Source: [00G_Investigation_Index_v1.0.md](sources/00G_Investigation_Index_v1.0.md) — retained in full; later approvals govern historical pending wording.

# Continuing investigations — routing index V1.0
12 December 2026 · D-114 · Not a replacement for any original open list

Every open issue and acceptance criterion in Decision_Register_v7.0.md and the six approved architectures remains live unless explicitly settled by approval. Preserve exact source wording and status. This index groups work by commitment boundary rather than inventing new decisions, owners, dates or test results. All gates unverified. No implementation authorised.

This is a routing index, not a replacement for any prior open list. All entries remain live unless explicitly settled by an approved decision.
| Area | Investigations | Gate / commitment boundary |
|---|---|---|
| Current state | versioned code/assets/tests/saves, work in progress, provenance and reuse, old tests, overlapping simulations, missing originals | M1 audit; M2 resolve critical overlaps |
| Home and early expression | all offered sites viable, local resource and energy/air/water/food/rest chains, recipes, catalogue, construction placement/refunds/relocation, creative spending and recovery | M2 foundations; M3 Gate 1 |
| Expedition | safe actual range, navigation, basic science, return margin, retreat, recovery, accessibility, first encounter, GAR-Y/Walker services | M2–M3 Gate 1 |
| Branching and systems | both intended orders, science instruments/sample/journal, acquisition graph and backup, fleet/charge/storage/rescue, robot autonomy/services, engineering balance | M4–M5; continue relevant system tests |
| Heart and evidence | author-side natural causal mechanism, timeline/geography, ancient life claims, corroboration, recoverable evidence, spoiler order, core route and optional depth | Investigate early before dependent content; M7 proof |
| Mission | fuel input chain/capacity/reserve/restart/alternatives, beacon certification and mitigation, crew roster/accommodation, orbital waiting, pre-landing dependencies, trigger | Investigate early before dependent content; M7 proof |
| World and scope | exact atlas, sites/outposts, distances/density, hazard routes, distinct destination rewards, secondary footholds, content counts and scope treatments | M6 broad expansion only after M3–M5 accepted; no compulsory historical roster |
| Characters and finale | GAR-Y power/memory/escape, Castle/crew count/roles/dialogue, scene staging, persistent services and crew, continued access and saves | early dependency work; M7–M8 acceptance |
| Production and release | representative quality, asset pipeline/provenance, editable sources, actual effort/budgets, performance, balance, accessibility, regression, Creative timing | M1 onward; M9 release evidence; Creative later |

Sources: 00C §§4–7; 00D §§7–10; 00E §§4–13; 00F §§2–9 and appendices; complete register and ledger CL-001–025; original dated reports. All nine dependency chains and eight potential cycles in 00G_Dependency_Review_v0.2.md retained. No current repo or executable, no verified current playability, no gate certified. Missing referenced sources remain missing.


## Full-detail records that must be carried forward
- Decision_Register_v7.0.md: every historical Open paragraph and all 115 decisions.
- 00A_Vision_v1.0.md: Outstanding decisions and risks.
- 00B_Playable_Spine_v1.0.md: Source authority and unresolved dependencies; experience boundaries and validation contract.
- 00C_Progression_and_Systems_Architecture_v1.0.md: §§4–7, seven contracts and capability dependencies.
- 00D_World_and_Destination_Architecture_v1.0.md: §§5–10, candidate atlas and destination register, world acceptance contract.
- 00E_Narrative_and_Mission_Architecture_v1.0.md: §§4–13, timeline, evidence, mission and narrative acceptance.
- 00F_Scope_and_Production_Architecture_v1.0.md: §§2–9 and appendices A–C; separate working ledgers unchanged, including 20 candidate checks and all inherited checks, risk register and brief template.
- 00G_Contradiction_Ledger_v1.0.md: CL-001–025 with source, consequences and retest.
- 00G_Dependency_Review_v0.2.md: nine chains and eight possible dependency cycles.
- 00G_Player_Journey_v0.2.md: representative route, not verified playability.

At the next stage, retain a traceable investigation record with original reference, current authority, status, required decision or evidence, dependency boundary, and retest. Do not close an investigation merely by restating its intended outcome. M1 audit requires separate authorisation; do not edit the game in the Bible stage.



---

# Complete Decision Register V7.0

# Outpost One: Mars — Complete Decision Register V7.0
**12 December 2026 · 00A–00G complete · D-001–D-115 authoritative · next D-116**

Current authority: Final Canon Review V1.0 and all six approved foundations. Full Game Bible drafting authorised in a fresh chat; no implementation or asset production authorised. All previous decisions and open-issue paragraphs are reproduced below; older headers, next-ID notes, restrictions on pre-approval Bible drafting and pending-workshop statements are historical. The supplied V6.3 file retains a V6.2 internal heading; its appended D-110–112 are present. The new V7.0 header and final entries govern current status; the source file is unchanged.

---

# Outpost One: Mars — Complete decision register V6.2
**12 December 2026 · 00G.2 approved · D-001–109 authoritative · next D-110**

V6.1 retained in full below; this header and new appended entry govern current status.

# Outpost One: Mars — Complete decision register V6.1
**12 December 2026 · 00A–00F approved · 00G.1 approved · D-001–106 authoritative · next D-107**

V6.0 reproduced below in full, including historical next-step notes. This header and appended entry govern current status.

# Outpost One: Mars — Complete decision register V6.0
**12 December 2026 · 00A–00F approved · D-001–103 authoritative · next D-104 (00G)**

Earlier entries and open issues preserved verbatim below, including historical next-step notes; this header and final entry supersede those notes for current status.

## D-001–D-018 (verbatim V1.0 register)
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


## D-019–D-034
All approved 11 December 2026; design only, implementation unverified. D-032 resolves D-031 mode boundary.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-019 / 11 Dec | Intertwine mystery and first foothold | Integrated opening; displaces separate lengthy prologue or construction-only hook | Opening, narrative, guidance | 00B.1 Q1 |
| D-020 / 11 Dec | Guided choice among viable home sites with legible trade-offs and recommendation | Ownership without uninformed disadvantage; displaces fixed or unviable sites | Opening, habitation, world | 00B.1 Q2 |
| D-021 / 11 Dec | Curiosity and mystery lead voluntary expeditions, complemented by scientific, practical and creative rewards | Displaces survival urgency or recipe procurement as primary motivation | Loop, rewards, guidance | 00B.1 Q3 |
| D-022 / 11 Dec | First independent expedition combines small robotic mystery and meaningful science | Complete approachable adventure before major restoration or vehicle prerequisites | Opening, science, narrative | 00B.2 Q1 |
| D-023 / 11 Dec | Deliberate travel rhythm with quiet, observations, optional discoveries and proportionate route planning | Displaces empty travel, uniform encounter density and routine logistical overload | World, travel, survival | 00B.2 Q2 |
| D-024 / 11 Dec | Complementary knowledge, capability and creative rewards with player choice after return | Displaces compulsory single reward path and transactional home visits | Rewards, habitation, progression | 00B.2 Q3 |
| D-025 / 11 Dec | Range-based interconnected progression with increasing independence and ambition | Earned mastery; displaces distance-only progression and compulsory scaling | Progression, equipment, world | 00B.3 Q1 |
| D-026 / 11 Dec | Authored destinations using bounded shared mechanics, differentiated by context and outcome | Displaces bespoke mechanics everywhere, repetitive templates and endless procedural frontier | World, encounters, scope | 00B.3 Q2 |
| D-027 / 11 Dec | Early meaningful architectural toolkit; functional progression and additional creative discoveries | Displaces universal exploration-gated construction and separate mandatory architecture economy | Construction, unlocks, resources | 00B.3 Q3 |
| D-028 / 11 Dec | Accessible basic materials and graduated reduction of routine work through capability and bounded automation; specialist discoveries remain meaningful | Displaces permanent manual grind and extensive factory management | Resources, automation, fabrication | 00B.3 Q4 |
| D-029 / 11 Dec | Legible environmental margins, occasional signalled complications and optional high-risk challenges; accessible core routes | Displaces arbitrary punishment and compulsory extreme tension | Survival, hazards, world | 00B.4 Q1 |
| D-030 / 11 Dec | Prefer in-world recovery, bounded expedition consequences, established achievement protection and configurable severity | Avoid recovery spirals and permanent major setbacks by default | Recovery, saves, inventory | 00B.4 Q2 |
| D-031 / 11 Dec | Standard adventure with targeted assistance and separate creative play; core adventure accessible with assistance | Displaces one inflexible experience; mode architecture clarified by D-032 | Accessibility, modes, settings | 00B.4 Q3 |
| D-032 / 11 Dec | Adventure first; lightweight creative sandbox later using shared world, assets and construction; no independent campaign | Protects primary production priority; launch timing deferred | Modes, scope, construction | 00B.5 Q1 |
| D-033 / 11 Dec | Broad freedom with meaningful convergence milestones | Displaces rigid sequence, abstract completion checklist and comprehensive compulsory restoration | Progression, narrative, ending | 00B.5 Q2 |
| D-034 / 11 Dec | Validate complete first loop, then meaningfully different second expedition before broad content expansion; isolated tests as needed | Displaces mechanics-only proof or broad world first | Validation, production, scope | 00B.5 Q3 |


## D-035–D-037 — Workshop 00C.1
Approved 11 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-035 / 11 Dec | Bounded parallel capability paths with shared early foundation and meaningful convergence; habitation and creative expression throughout | Preserves purposeful freedom without independent campaigns or fixed equipment ladder | Progression, dependencies, narrative | 00C.1 Q1 C |
| D-036 / 11 Dec | Environmental limits with selective credible hard prerequisites; legible danger and accessible core outcomes | Avoids arbitrary locks and deceptive freedom; preserves physical and operational dependencies | World, progression, hazards, assistance | 00C.1 Q2 C |
| D-037 / 11 Dec | Shared discovery foundation with differentiated knowledge, capability and creative rewards; meaningful early toolkit; not every discovery unlocks equipment | Avoids universal blueprint gating, resource-only exploration and separate mandatory construction progression | Discovery, science, rewards, construction | 00C.1 Q3 C |

Exact dependency graph, acquisition mechanisms, equipment roles, survival floor implementation, catalogue and balance remain unresolved. Next decision D-038.


## D-038–D-040 — Workshop 00C.2
Approved 11 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-038 / 11 Dec | Layered discovery and navigation: natural clues and approximate leads for unknown locations, reliable return navigation for known destinations, targeted assistance | Preserves discovery without compulsory navigational mastery | Exploration, map, signals, accessibility | 00C.2 Q1 C |
| D-039 / 11 Dec | Accessible scientific foundation with selective deeper investigations; routine observations straightforward | Preserves meaningful reasoning without comprehensive simulation or bespoke minigames for every tool | Science, instruments, laboratory, validation | 00C.2 Q2 C |
| D-040 / 11 Dec | Interconnected scientific threads across four goals with selected findings contributing to central adventure and optional further investigations | Preserves scientific purpose without four compulsory campaigns or exhaustive collection | Science, narrative, journal, progression | 00C.2 Q3 C |

Open: exact first investigation, instrument roles and overlap, scientific accuracy, mandatory Heart evidence, journal/map presentation, station counts, repeat sampling rewards, evidence recovery. Earlier unresolved issues remain open. Next decision D-041.


## D-041–D-043 — Workshop 00C.3
Approved 11 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-041 / 11 Dec | Bounded architectural freedom: flexible floor planning, room arrangement and interior expression within consistent construction rules | Protects original builder identity without unrestricted CAD or prefab-only assembly | Habitation, construction, scope | 00C.3 Q1 C |
| D-042 / 11 Dec | Foundational creative catalogue available early, with discoverable specialist and distinctive additions | Enables a satisfying early home without compulsory expeditions; preserves creative rewards | Catalogue, discovery, economy | 00C.3 Q2 C |
| D-043 / 11 Dec | Functional habitat with lightweight domestic life; meaningful essential systems and optional domestic interactions rather than compulsory domestic management | Supports expedition readiness and personal attachment without furnishing optimisation or excessive simulation | Habitation, survival, domestic life | 00C.3 Q3 C |

Open: exact catalogue, builder capabilities and geometry, simulation ownership, sustainable life support, refunds and relocation, secondary bases, comfort effects, crew accommodation and creative mode timing. All earlier unresolved issues remain open. Next decision D-044.


## D-044–D-046 — Workshop 00C.4
Approved 11 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-044 / 11 Dec | Hierarchical survival pressure: primary expedition conditions, secondary preparation needs, contextual hazards and reliable home infrastructure | Legible danger without constant independent upkeep; preserves survival floor and increasing mastery | Survival, hazards, habitation, equipment | 00C.4 Q1 C |
| D-045 / 11 Dec | Graduated consequences with bounded recovery; prefer in-world rescue, protect established achievements and ensure viable fallback without circular dependencies | Meaningful expedition stakes without irreversible progression loss | Recovery, inventory, vehicles, saves | 00C.4 Q2 C |
| D-046 / 11 Dec | Standard Adventure with bounded targeted assistance; adjustable specific barriers without restricting core outcomes; basic accessibility distinct from difficulty | Avoids inflexible presets and excessive simulation sliders; preserves Adventure-first priority | Assistance, accessibility, modes, validation | 00C.4 Q3 C |

Open: sustainable starting provisions at all sites, consumption rates, secondary conditions, weather and radiation, simulation ownership, wear, GAR-Y rescue, vehicle recovery, inventory loss/refunds, assistance limits and critical save behaviour. All earlier unresolved issues remain open. Next decision D-047.


## D-047–D-049 — Workshop 00C.5
Approved 11 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-047 / 11 Dec | Small complementary fleet with expanding reach; retained vehicles justify distinct practical roles without artificial restrictions | Expands expedition possibilities without extensive fleet management or mandatory obsolescence | Transport, progression, vehicles, scope | 00C.5 Q1 C |
| D-048 / 11 Dec | Principal home with bounded secondary footholds and useful restored working sites; expansion increases independence rather than maintenance obligations | Preserves ownership and frontier freedom without unrestricted multi-base simulation | Habitation, world, restoration, logistics | 00C.5 Q2 C |
| D-049 / 11 Dec | Meaningful expedition preparation with bounded logistical automation; routine transport decreases with capability; viable vehicle recovery or replacement | Avoids compulsory hauling, complex fleet routing and circular recovery dependencies | Logistics, automation, recovery, engineering | 00C.5 Q3 C |

Open: actual vehicle roles and acquisition sequence, add-ons, safe ranges, suit/vehicle interactions, recall and recovery, charging and fuel, shared storage, secondary base placement and limits, principal-home designation, Hauler/Walker behaviour and rover release priority. All earlier unresolved issues remain open. Next decision D-050.


## D-050–D-052 — Workshop 00C.6
Approved 11 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-050 / 11 Dec | Sustainable foundational and essential resources with meaningful specialist resources and geographical identities | Protects creative freedom and survival floor without eliminating resource discovery | Economy, resources, science, construction | 00C.6 Q1 C |
| D-051 / 11 Dec | Direct fabrication with differentiated credible capability acquisition through knowledge, materials, salvage and restoration; fragments selective rather than universal | Preserves D-005 and D-037; avoids compulsory processing chains and repetitive fragment collection | Fabrication, Print Shop, progression, restoration | 00C.6 Q2 C |
| D-052 / 11 Dec | Functional infrastructure with bounded operational simulation; legible capacity and limits, simplified or delegated routine processing and distribution | Meaningful engineering without industrial management; reinforces D-028 and D-049 | Engineering, power, life support, automation | 00C.6 Q3 C |

Open: resource density and sustainable supply validation, exact materials and recipes, science sample handling, survival-floor dependencies, fragment/file rules and backups, restore-versus-strip consequences, refunds, storage, extraction and haulers, simulation ownership, machine wear, JOB proposals, advanced energy and fuel. All earlier unresolved issues remain open. Next decision D-053.


## D-053–D-055 — Workshop 00C.7
Approved 11 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-053 / 11 Dec | Characterful GAR-Y companion with bounded practical autonomy, reliable basic presence and selected capabilities; player leads meaningful discoveries | Companionship without relationship grinding, compulsory upkeep or autonomous adventure completion | GAR-Y, exploration, recovery, narrative | 00C.7 Q1 C |
| D-054 / 11 Dec | Visible robotic activity with bounded reliable service automation; player establishes capabilities rather than micromanaging agents | Supports living frontier and reduced routine work without fleet management | Robotics, logistics, engineering, persistence | 00C.7 Q2 C |
| D-055 / 11 Dec | Reusable robotic encounter framework with selected meaningful restorations; communicate significant consequences and protect mandatory evidence and viable progression | Preserves authored variety and agency without universal recruitment or bespoke mechanics | Encounters, restoration, world, narrative | 00C.7 Q3 C |

Open: GAR-Y origin, personality, power, upgrade and instrument overlap, navigation, rescue, habitat/vehicle presence; scout drone role, service delivery and persistence, Walker availability, restore-versus-strip rules, encounter distribution, animation/dialogue scope and slice 6 runtime validation. Earlier unresolved issues remain open. Next decision D-056; final consolidation pending.

## D-056–D-058 — Workshop 00C final consolidation
Approved 11 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-056 / 11 Dec | Minimum viable shared foundation with progressive introduction: sustainable habitation, early architectural expression and readiness for an approachable first expedition; introduce further systems through purpose | Avoids both premature exposure and comprehensive compulsory onboarding | Opening, progression, habitation, science | 00C final Q1 C |
| D-057 / 11 Dec | Distinct player value with selective mechanical depth; prefer shared responsibilities and reusable interactions; existing investment informs but does not justify retention alone | Avoids sunk-cost retention and indiscriminate simplification; no immediate cuts authorised | All systems, scope, production | 00C final Q2 C |
| D-058 / 11 Dec | Approve consolidated systems architecture, seven contracts, capability dependencies, responsibility boundaries and validation criteria with selected decisions | Establishes design authority while preserving unresolved content and implementation questions | Systems architecture, validation, future workshops | 00C final Q3 A |

All earlier open issues remain open unless explicitly resolved by these decisions. See architecture §6 for consolidated audit queue. Next D-059.


## D-059–D-061 — Workshop 00D.1
Approved 12 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-059 / 12 Dec | Compact interconnected frontier: continuous-feeling deliberately composed regional clusters, multiple approaches and a familiar home region; credible physical access constraints | Balances freedom, immersion, authored density and production scope; no commitment to technical streaming, dimensions or fixed atlas | World, atlas, traversal, progression | 00D.1 Q1 C |
| D-060 / 12 Dec | Shared exploration foundation with selected regional specialities and destination-led differentiation; vary landscape, traversal, science, practical opportunities and environmental pressure as appropriate | Reuse approved systems without uniform experiences or bespoke mechanics for every region | Regions, destinations, science, hazards, scope | 00D.1 Q2 C+D |
| D-061 / 12 Dec | Deliberate geographical compression with variable density, intentional quiet and decreasing travel friction through familiarity, transport and established footholds | Protects wonder, meaningful expedition scale and earned mobility without empty travel or uniformly dense encounters | World scale, travel, transport, logistics, validation | 00D.1 Q3 C+D |

Open: all previously unresolved issues remain open. No approval of historical site coordinates, region boundaries, counts, map dimensions, encounter spacing, travel times or safe ranges. Audit terrain connectivity, sustainable provisions and early creative access at every offered starting site, first and second expedition locations and dependencies, resource density, mandatory/optional hazard routes, destination distribution and secondary foothold placement. Original atlas referenced in silent-outposts.md §14 is absent from supplied archive; current terrain and runtime unverified. Next D-062 (00D.2).


## D-062–D-064 — Workshop 00D.2
Approved 12 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-062 / 12 Dec | Guaranteed sustainable survival floor, early architectural access and approachable first expedition at every offered home site; meaningful differences in convenience, scenery and local opportunities. Validate a smaller viable selection first if necessary; four historical sites remain candidates, not a required release count. | Protects ownership and prevents deceptive starting traps without flattening geographical identity; no unviable site offered merely to preserve count | Opening, habitation, atlas, survival, validation, scope | 00D.2 Q1 C+D |
| D-063 / 12 Dec | First independent expedition is a connected near-field robotic and geological encounter using approachable shared investigation systems, with meaningful evidence, voluntary departure and safe return or bounded recovery; no compulsory major restoration or vehicle. | Realises D-022 through a coherent small adventure rather than a large outpost or distant equipment gate; exact robot, geology, placement and rewards deferred | Opening, near field, science, encounters, guidance | 00D.2 Q2 C |
| D-064 / 12 Dec | Early complementary scientific and practical expedition directions as the intended experience; initially prove one representative authored second expedition with meaningful internal choices, then validate the alternative direction before claiming branching proof. | Protects early agency and repeatability while containing prototype scope; second expedition increases ambition, not necessarily distance or danger | Progression, destinations, validation, scope | 00D.2 Q3 C+D |

Open: all earlier unresolved issues remain open. Validate each offered home site's sustainable provisions, early catalogue, route access and recovery; number of sites for proof/release remains undecided. Exact first robotic encounter and geological evidence, its tool requirements, safe route geometry, lead and rewards remain open. Lost drone's reported historical distance is not an approved first-expedition location. Second-expedition scientific/practical candidates, prerequisites, internal choices, rewards and alternative-route validation remain open. No approval of exact destinations, map boundaries, numerical range or timing targets. Next D-065 (00D.3).


## D-065–D-067 — Workshop 00D.3
Approved 12 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-065 / 12 Dec | Layered destination hierarchy: selected landmarks, substantial destinations, focused investigations and small discoveries; selectively combine compatible functions into regional complexes where geography, purpose and player value justify it. | Avoids treating every historical outpost as an equally costly major facility; preserves distributed discovery and shared assets; no fixed destination counts or tier assignments. | Atlas, destinations, science, scope | 00D.3 Q1 C+D |
| D-066 / 12 Dec | Compose shared approved interactions around a distinct primary question or objective at each significant destination; permit selected signature depth only where distinct player value and validation justify the additional cost. | Avoids universal repair sequences and bespoke mechanics at every location; reinforces D-026, D-057 and D-060. | Destinations, engineering, exploration, science, production | 00D.3 Q2 C+D |
| D-067 / 12 Dec | Purpose-led destination outcomes: investigation, restoration, salvage or revisiting as appropriate; selective consequential choices with credible alternatives and protected essential evidence/progression. Permit progressive restoration at selected substantial facilities when stages deliver meaningful capabilities and net independence, not repeated upkeep or arbitrary upgrade levels. | Preserves player influence and visible world change without universal restore-or-strip choices, irreversible progression traps or industrial management; home survival stays independent. | Restoration, rewards, persistence, logistics, narrative | 00D.3 Q3 C+D |

Open: all earlier unresolved issues remain open. Individual destination tier, inclusion, placement, co-location, signature interaction, exact restoration stages, outcome permanence, compensation, evidence recovery, reward dependencies and operational simulation remain undecided. Eight major outposts and science station counts are historical candidates, not release commitments. Destination contract from 00D.3 is an editorial planning template consistent with 00D_Continuation.md, not a separate feature mandate. No exact narrative convergence or compulsory destination assignments approved. Frontier access routes, optional high-risk alternatives, transport dependencies, retreat/recovery and secondary foothold capabilities/placement remain for 00D.4. Next D-068 (00D.4).


## D-068–D-070 — Workshop 00D.4
Approved 12 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-068 / 12 Dec | Frontier access through a network of credible conditions: knowledge, preparation, equipment, transport, geography and infrastructure. Selectively establish routes and earned shortcuts that reduce familiar travel friction; retain physically justified hard prerequisites where appropriate. Essential outcomes require viable access, not multiple entrances to every place. | Replaces a universal linear equipment ladder without eliminating meaningful capability gates; reinforces D-025, D-035, D-059 and D-061. | World, atlas, traversal, progression, logistics | 00D.4 Q1 C+D |
| D-069 / 12 Dec | Graduated environmental pressure with approachable prepared core routes and optional specialist frontiers. Separate journey distance from environmental intensity; provide legible warnings, preparation, investigation and return margins, targeted assistance and bounded recovery. Core outcomes must not require extreme exposure; advanced capability should increase confidence rather than merely cancel new hazards. | Preserves grounded danger and exceptional challenges without compulsory escalating fear or specialist difficulty; reinforces D-029, D-044–046. | Hazards, accessibility, world, science, narrative, validation | 00D.4 Q2 C+D |
| D-070 / 12 Dec | Principal home supported by purposeful bounded expedition footholds, complementary transport and selected restored working sites, forming a progressively useful frontier network. Distinguish mobile reach, fixed refuge, industrial services and the principal architectural home. Expansion reduces familiar logistics and does not multiply routine upkeep or require fleet/settlement management. | Refines D-047–049 and D-052/054; rejects unrestricted full-base replication and mandatory infrastructure networks; no specific rover feature, foothold count or placement approved. | Habitation, transport, restoration, automation, atlas, scope | 00D.4 Q3 C+D |

Open: all earlier unresolved issues remain open. Exact terrain connections, equipment acquisition sources and prerequisites, hard gates, shortcut placement/persistence, suit and vehicle ranges, investigation reserves, warning and retreat behaviour, assistance limits, recovery and replacement, charging/fuel, secondary construction and services, shared storage, rover role and release priority, and working-site dependencies remain unresolved. Essential evidence placement, Deep Station/Heart role, Lakebed and Seismic access, and weather-mast alternatives require narrative and dependency review; no historical hazardous location automatically becomes compulsory. Environmental margin categories and frontier diagrams are editorial planning aids, not approved numerical rules or surveyed geography. No current runtime verified. Final atlas framework, validation contract and world architecture approval pending 00D.5; narrative reserved for 00E, release scope for 00F. Next D-071.


## D-071–D-073 — Workshop 00D.5 final consolidation
Approved 12 December 2026. Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-071 / 12 Dec | Two layers of world design: approved architecture and evolving source-grounded candidate atlas. Individual destination inclusion, tier, location, detailed interaction, access and release priority require subsequent justification; no fixed historical counts or coordinates. | Retains useful original design and flexibility; displaces definitive historical atlas and abstract-only planning. | World, atlas, destinations, scope, change control | 00D.5 Q1 C |
| D-072 / 12 Dec | Evidence-led geographical validation: adopt the world acceptance contract extending the two-loop gates; observe human players and measure routes, operating margins and dependencies before setting numerical targets. Validate the complementary second direction before claiming branching proof. | Avoids arbitrary scale and purely subjective judgements; distinguishes technical success, dependency viability and human enjoyment. | World, validation, travel, survival, scope | 00D.5 Q2 C |
| D-073 / 12 Dec | Approve World and Destination Architecture V1.0 with D-059–073; preserve candidate atlas, destination register, access architecture, acceptance contract, source provenance and unresolved issues. | Closes world-design workshop, not runtime testing, detailed destination design or release scope; proceed to narrative. | World, destinations, narrative, scope, design governance | 00D.5 Q3 A |

Open: all prior open issues remain live, including all eight contradiction risks and exact item-level dependency/route graph in World and Destination Architecture V1.0 §§6–9. No current executable, terrain or numerical balance verified. Essential evidence, Heart, GAR-Y, crew readiness, restoration consequences and ending reserved for 00E; final content quantities, site selection, vehicle roster and production scope for 00F. Historical coordinates, provisional destination tiers and representative destination assignments remain candidates. User requests simpler workshop language (presentation preference, not a gameplay decision). No implementation changes or full Game Bible drafting. Next D-074, Workshop 00E.


## D-074–D-076 — Workshop 00E.1: The mission and the mystery
Approved 12 December 2026 (creator responses C, C, C+D). Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-074 / 12 Dec | Personal adventure with a larger purpose: establish a sustainable home, explore freely and investigate the silent outposts; discoveries and meaningful readiness milestones enable safe crew landing. No compulsory crew countdown driving ordinary play; preserve freedom after the ending. | Unites personal exploration and authored mission without rigid orders or an irrelevant background story; reinforces D-011–015, D-021 and D-033. Exact convergence conditions deferred. | Narrative, mission, progression, habitation, crew, ending | 00E.1 Q1 C |
| D-075 / 12 Dec | The Heart remains an extraordinary natural phenomenon grounded in plausible Martian science, with an understandable core explanation and optional deeper geological and biological investigations. Use scientifically inspired fiction transparently; no alien-technology explanation adopted. | Protects grounded identity and scientific wonder without requiring the complete historical mechanism or specialist mastery; reinforces D-010, D-039–040 and D-069. | Heart, science, narrative, evidence, destinations | 00E.1 Q2 C |
| D-076 / 12 Dec | Gradually unfolding mystery discovered through exploration, with evidence recorded and optional interpretation/guidance from Castle or GAR-Y. Players may infer the truth early; required understanding must not depend on noticing one obscure log, solving an unaided puzzle or entering an extreme environment. | Preserves discovery and recoverable progress without compulsory detective mastery or automatic exposition; reinforces D-038–040 and D-069. | Narrative pacing, clues, journal, navigation, characters, accessibility | 00E.1 Q3 C+D |

Open: all previous unresolved issues remain live. Exact Heart physics, magnetic/seismic/surge mechanism, original ripple chronology, depth and location of discoveries, ancient-life evidence versus confirmation, essential evidence and alternative routes, clue recording and hint triggers, crew count/roster and status, GAR-Y origin/memory/power, Castle role, accommodation, beacon certification versus introductory activation, return fuel, crew-landing requirements and post-ending behaviour remain unresolved. Historic five/six waiting-crew references require reconciliation; latest silent-outposts premise uses six. Missing referenced originals remain missing; no new source replacement or runtime verification. No individual clue placements, map coordinates, compulsory restoration counts, numerical time rules or ending sequence approved. D-077–079 are reserved for proposed 00E.2 questions only, not yet approved. Next D-077.


## D-077–D-079 — Workshop 00E.2: The people and robots
Approved 12 December 2026 (creator responses C, C, C). Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-077 / 12 Dec | GAR-Y is a companion with a past: preserve his Deep Station scout origin and damaged memory. Recover memories through meaningful discoveries rather than compulsory restoration of particular outposts. Companionship remains valuable after the mystery is resolved; player leads discoveries, with bounded practical autonomy. | Adopts the historical origin while replacing restoration-only memory gates; reinforces D-014, D-053–055, D-067 and D-076. | GAR-Y, characters, evidence, restoration, narrative | 00E.2 Q1 C; silent-outposts.md Decided so far, §§8–9 |
| D-078 / 12 Dec | Castle is the familiar human voice at meaningful discoveries, milestones and occasional quiet moments; player-requested help is available. Preserve solitude, avoid repetitive unsolicited commentary and distinguish guidance from automatic revelation. | Balances human connection, independent discovery and feasible dialogue scope; reinforces D-014, D-038 and D-076. | Castle, radio, guidance, dialogue, accessibility | 00E.2 Q2 C; master-design.md §§3,5,7; silent-outposts.md §§9,14 |
| D-079 / 12 Dec | A small crew gradually becomes familiar through selective expertise-linked messages, advice and reactions; Castle remains the primary contact. No full relationship simulation, mandatory social activities or individual quest chains required. | Builds emotional investment in the crew's landing without a large ensemble production burden or social-simulation drift; reinforces D-014–018, D-074. | Crew, characters, science, mission, ending, scope | 00E.2 Q3 C; silent-outposts.md Decided so far, §8 (goal teams); master-design.md §7 |

Open: all previous open issues are retained, except the character directions explicitly resolved above. GAR-Y's Deep Station origin and damaged memory are now approved; exact escape circumstances, power source, memory content/order/triggers, evidence recovery, communication style and upgrade/recovery details remain open. Castle's broad role and selective crew characterisation are now approved; final roster/count (historical five/six discrepancy), names, individual roles, whether Castle is counted in the waiting crew, communications availability, dialogue/voice production, orbital logistics, accommodation and post-landing crew behaviour remain unresolved. Historical goal-team names and sites are preserved, not automatically final roster or compulsory content. The examples from 00E.2 do not establish individual missions, dialogue lines or event triggers. All prior source files remain unchanged in the continuation archive. No current runtime verification. Next D-080, Workshop 00E.3 — Discovering the truth; D-080–082 are proposed only until creator approval.


## D-080–D-082 — Workshop 00E.3: Discovering the truth
Approved 12 December 2026 (creator responses C, C, C). Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-080 / 12 Dec | Four ongoing interconnected scientific mysteries: life, climate, geology and preparing for humans. Meaningful questions, discoveries and leads can be pursued across Mars in flexible order; selected findings contribute to the core adventure, with further investigations optional and available after the ending. Shared investigation mechanics and cross-goal discoveries are preferred to four compulsory campaigns or exhaustive collection. | Refines D-039–040 and D-075; preserves scientific purpose and natural exploration without checklist or points-grind dominance. | Science goals, journal, exploration, rewards, narrative, ending | 00E.3 Q1 C; master-design.md §7; pillars.md Pillar 1; silent-outposts.md Decided so far, §8 |
| D-081 / 12 Dec | Several ways to understand the same mystery: establish essential truths through overlapping, credible evidence and flexible discovery order, while retaining selected meaningful authored revelations. Essential conclusions and progression must remain recoverable and approachable; specialist locations and deeper findings enrich the story rather than exclusively gate it. | Refines D-055, D-067, D-069 and D-075–077; displaces fixed clue chains and exhaustive collection requirements without making every clue interchangeable. | Heart, evidence, clue dependencies, GAR-Y, destinations, accessibility | 00E.3 Q2 C; master-design.md §7; silent-outposts.md §8 |
| D-082 / 12 Dec | Natural guidance with increasingly specific player-requested help: observations, signals and personal Notes lead exploration; Castle/GAR-Y and journal support progressively clearer assistance when needed, with reliable return navigation and recoverable progress. Preserve discovery as the default; assistance does not diminish access to core outcomes. | Refines D-038, D-046, D-076 and D-078; displaces both compulsory marker-led questing and rigid refusal of explicit help. | Notes, journal, map, signals, Castle, GAR-Y, accessibility, guidance | 00E.3 Q3 C; master-design.md §§3,5; silent-outposts.md §§13–14 |

Open: all earlier unresolved issues remain live except the broad science, clue and guidance directions explicitly resolved above. Exact Heart mechanism, ancient-life conclusion, essential truths and standards of evidence, source credibility and corroboration, alternate evidence placements, discovery order and spoiler handling, GAR-Y memory triggers, recoverability and salvage consequences, science station inclusion/restoration, individual goals and completion tracking, Notes/journal presentation, hint escalation and marker/search-area rules remain unresolved. The six-clue example and four guidance levels in 00E.3 are illustrative, not approved counts, placements, proof thresholds or UI requirements. No single clue is deemed sufficient merely because it belongs to a category; actual evidence dependencies need authoring and validation. Original mars-science-goals.md remains absent; preserved sources are not amended. Crew count, return fuel, Fuel Plant dependencies, beacon activation versus landing readiness, accommodation, Heart revelation and post-ending behaviour remain for 00E.4. No current runtime verification or implementation changes. Next D-083; D-083–085 reserved for 00E.4 proposals pending creator approval.


## D-083–D-085 — Workshop 00E.4: Bringing the mission together
Approved 12 December 2026 (creator responses C, C+A, C+A). Design only; no implementation authorisation. Combined choices are interpreted within the existing authoritative accessibility and continued-play boundaries; exact staging and requirements remain open.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-083 / 12 Dec | Four meaningful crew-landing achievements with flexible solutions: safe landing/navigation readiness, secured return-fuel supply, suitable safe crew accommodation, and an understood Heart with its relevant risks addressed. Judge outcomes rather than prescribe exhaustive restoration or a fixed floor plan; make readiness legible at convergence. | Retains the December four-condition mission, reconciles introductory beacon activation with later landing readiness, and preserves freedom and bounded engineering. Specific facility prerequisites, alternative solutions and safety thresholds are not approved. Reinforces D-033, D-041–043, D-052, D-067, D-074. | Mission, crew, landing, beacon, Fuel Plant, habitation, Heart, dependencies | 00E.4 Q1 C; silent-outposts.md Decided so far, §8; master-design.md §7; playtest-2026-12-05.md step 2 (reported) |
| D-084 / 12 Dec | Memorable physical core Heart revelation with an optional deeper/specialist expedition; preserve the creator's preference for a dramatic expedition into the deep as a strong candidate for staging the core discovery, provided the required route remains approachable. No extreme exposure or timed escape is required by this decision; D-069 remains authoritative. Exact depth, route and access are not approved. | Combines C and A without silently reversing the approachable-core boundary; avoids both a report-only finale and compulsory specialist survival. Reinforces D-069, D-075–076, D-081. | Heart, Deep Station, narrative climax, exploration, access, accessibility | 00E.4 Q2 C+A; master-design.md §7; silent-outposts.md §8 |
| D-085 / 12 Dec | Authored, ceremonial crew landing followed by a small persistent human presence with deliberately bounded ongoing activity and optional interactions. Continued exploration, construction and science remain available; the player is not required to manage the crew or a colony. | Combines the emotional significance and production restraint of A with the lasting world change of C, preserving D-014–015, D-018, D-074 and D-079. Exact staging and minimum persistent behaviours remain open. | Ending, crew, postgame, world persistence, habitation, scope | 00E.4 Q3 C+A; master-design.md §7 (historical ending superseded by D-015) |

Open: all earlier unresolved issues are preserved except the broad convergence, revelation and post-ending directions explicitly approved above. Still open: exact crew count and whether Castle is included; orbital logistics and no-countdown plausibility; Heart mechanism, scientific claims and ancient-life confirmation; timeline dates and causes; evidence sufficiency, corroboration, alternatives, spoiler order and salvage protection; GAR-Y power, memory events and communication; required core Heart route (including whether and how it enters the deep), optional specialist access and any storm finale; landing beacon certification, pad, magnetic survey and mitigation rules; Fuel Plant inclusion, water/power dependencies, safe restart and secured reserve, alternative supply viability and no passive waiting grind; crew accommodation capacity and location, functional criteria, continued protection of the principal home; readiness trigger and landing authorisation; ending presentation and minimum credible ongoing human presence, behaviours, dialogue, assets and persistence. Specific facility count, final atlas, release scope and numerical balance remain undecided. Historical sources and earlier approved documents remain unchanged. The five December playtest guide reports early beacon activation and states the build had not been hand-played; no runtime verification undertaken. D-086–088 are proposed slots for 00E.5 only; formal narrative consolidation awaits creator approval. No implementation changes or full Game Bible drafting.


## D-086–D-088 — Workshop 00E.5: Narrative consolidation
Approved 12 December 2026 (creator responses C, C, A). Design only; no implementation authorisation.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-086 / 12 Dec | Approve the story foundation and retain the detailed historical and candidate story plan separately. Major events, character responsibilities, core mystery, four landing outcomes and conclusion are authoritative within D-074–085; exact timeline, science, cast, clue placement and mission details remain candidates until validated. | Protects consistency without prematurely locking unverified detail or treating historical content counts as obligations; parallels D-071. | Narrative, timeline, Heart, characters, evidence, mission, canon | 00E.5 Q1 C |
| D-087 / 12 Dec | Validate narrative gradually alongside D-034, D-058 and D-072: purpose, curiosity, freedom, recoverability, companionship, accessibility, convergence, payoff and continued freedom. Begin with opening and first robotic/scientific discovery, then prove repeatability, different evidence routes, Heart, readiness and ending. Combine document and technical checks with human observation; no test pass or numeric target implied. | Finds contradictions and experiential problems before broad expansion; technical reachability does not prove understanding or enjoyment. | Narrative, validation, playable spine, evidence, production | 00E.5 Q2 C |
| D-088 / 12 Dec | Approve Narrative and Mission Architecture V1.0 with D-074–087 and the continuing authority of D-001–073. Close 00E and proceed to 00F scope and production; preserve all unresolved issues, original sources and prior approved documents. | Establishes narrative authority without fixing release content or authorising implementation or full Game Bible drafting. | Narrative architecture, decision register, scope, canon review | 00E.5 Q3 A |

Open: all previous unresolved issues retained, including D-083–085 open list. D-086 approves the two-layer story structure, not the detailed candidate timeline, scientific mechanism, evidence requirements, roster, route, facility list or mission trigger. D-087 approves criteria, not completed validation. Exact Heart science and ancient-life claim; orbital logistics; evidence corroboration and alternatives; salvage recovery; GAR-Y details; Castle/crew count, roles and behaviours; safe landing certification; fuel supply and reserve; accommodation capacity; core/deeper route; authorisation of descent; presentation and persistent crew scope remain open. Refer to Narrative and Mission Architecture §§11–13 and earlier architecture audit queues. Next D-089, Workshop 00F — Scope and production. No code, assets, implementation changes, current runtime verification or full Game Bible drafting.


## D-089–D-091 — Workshop 00F.1 (approved 12 December 2026)
These are approved production-design decisions, not release-content specifications or implementation certification.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-089 / 12 Dec | Maintain three layers: long-term vision, minimum complete adventure and integrated playable proof. Preserve historical candidates without automatically committing to them; distinguish each layer in scope reviews. | Protects ambition while controlling obligations; displaces full historical scope as the default and premature archival of the larger vision. | Scope, atlas, production, validation | 00F.1 Q1 C; 00F_Continuation.md, Production problem |
| D-090 / 12 Dec | Minimum complete game is a complete adventure with meaningful freedom: exploration, sustainable home, early architectural expression, approachable core, meaningful progression, optional discoveries and specialist challenges, Heart revelation, four flexible crew landing achievements, meaningful ending and continued freedom. Reduce breadth and complexity rather than remove these experiences. | Protects approved identity and both principal audiences; displaces linear story-only or sandbox-only minimum. | Scope, playable spine, systems, world, narrative, ending | 00F.1 Q2 C; D-001–088 |
| D-091 / 12 Dec | Prove successive playable gates: arrival, viable home and first complete expedition; meaningfully different second expedition; complementary direction before claiming branching proof or expanding broadly. Use isolated tests where needed; review evidence before expansion. Ending remains essential to the minimum complete adventure. | Tests integration and variety before breadth; displaces feature-by-feature completion as proof and premature full miniature campaign as first priority. | Production, validation, playable spine, world, narrative | 00F.1 Q3 C; D-034, D-058, D-064, D-072, D-087 |

Open: all earlier unresolved issues remain live. No exact release roster, destination count, vehicle selection, catalogue, fuel route, cast, asset budget, implementation schedule, numerical target, cut, merge or defer decision newly approved. Prior Creative-mode timing boundary (D-032) remains authoritative. No current executable/repository evidence supplied; historical reports are not new verification. Next D-092, Workshop 00F.2 — What stays and what can wait? 00F.2 candidate allocations are proposals until creator approval; retain originals and prior approved architecture documents unchanged. No implementation or full Game Bible drafting authorised.


## D-092–D-094 — Workshop 00F.2 (approved 12 December 2026)
Creator responses C/C/C; no additional thoughts or reflection supplied. Design only.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-092 / 12 Dec | A varied world with selective consolidation: retain substantial destinations, smaller investigations and discoveries; combine compatible facilities and scientific purposes where appropriate. Select final roster through player-value and dependency checks. | Protects varied exploration without committing to all historical outposts or premature roster cuts; reinforces D-026, D-057, D-071 and D-089–090. | World, atlas, science, engineering, scope | 00F.2 Q1 C; silent-outposts.md §§8,12,14–18; World Architecture §§4–6 |
| D-093 / 12 Dec | Protect exploration and architectural freedom; retain all seven system contracts, favour shared interactions and add specialist mechanical depth where justified. | Protects complementary experiences rather than making construction an afterthought or every system equally deep; reinforces D-012, D-017, D-027, D-041–043, D-057. | Systems, construction, exploration, scope | 00F.2 Q2 C; Progression and Systems Architecture; print-shop-audit-2026-12-06.md §§2–7 |
| D-094 / 12 Dec | Maintain evidence-led scope ledger: keep, simplify or merge, defer, cut. Evaluate distinct player value, dependencies, reuse, development effort and ongoing maintenance. Protect approved experiences; review evidence before final content commitments. | Avoids sunk-cost retention, arbitrary numerical limits and unapproved deletion. Design and implementation evidence remain independent. | Scope, production, audit, all content registers | 00F.2 Q3 C; D-057; 00F_Continuation.md, Production problem |

Open: preserve every earlier unresolved issue. See 00F_Scope_Ledger_v0.2.md for the candidate content ledger; its individual recommendations are not blanket approvals. No new specific destination, vehicle, item, character or feature cut, merge, release count, exact catalogue or cost is approved. Keep existing D-032 Creative timing and non-goals. No current runtime inventory or executable supplied. Next D-095, Workshop 00F.3 — Proving the adventure. No implementation changes or full Game Bible drafting authorised.


## D-095–D-097 — Workshop 00F.3 (approved 12 December 2026)
Creator responses C/C/C; no additional thoughts or reflection supplied. Design only.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-095 / 12 Dec | Representative home and expedition: first integrated proof includes arrival, companionship, viable home choice, sustainable habitation, early creative freedom, manageable preparation, meaningful robotic and scientific discovery, recovery and improvement. Then prove a different second expedition and the complementary direction. | Preserves the relationship between home and exploration; rejects exploration-only functional shelter or premature miniature full campaign as the first integrated proof. | Playable spine, habitation, science, world, validation | 00F.3 Q1 C; D-034, D-058, D-064, D-072, D-091, D-093 |
| D-096 / 12 Dec | Three complementary forms of proof: combine technical testing, progression checks and observed human play. Test different player perspectives where feasible, record evidence and limitations, and use evidence to establish later numerical targets. | Technical operation, dependency viability and player experience are separate questions; neither automated tests nor human enjoyment alone suffice. | Validation, accessibility, progression, production | 00F.3 Q2 C; 00B Validation contract; 00C §5; 00D §8; 00E §11 |
| D-097 / 12 Dec | Evidence-led readiness gates: review each playable gate, resolve core experience failures and blocking dependencies, record acceptable limitations, permit bounded risky-mechanic experiments and expand broadly only after the first two loops and complementary direction are demonstrated. Review later mission dependencies early without prematurely building the full ending. | Avoids both premature breadth and endless polish; strengthens D-091 while protecting the four landing achievements and complete adventure. | Production, validation, scope, narrative dependencies | 00F.3 Q3 C; D-083–087, D-091; 00F_Continuation.md |

Open: all earlier unresolved issues survive. Candidate integrated proof, scenario, 20-point checklist and inherited acceptance contracts preserved in 00F_Integrated_Playable_Proof_v0.3.md. Exact locations, rewards, equipment, catalogue, thresholds, tester availability, technical effort, implementation inventory, later mission dependencies and final release roster remain open. No gate passed or runtime verified. Scope ledger retained (00F_Scope_Ledger_v0.2.md); no additional content-specific cuts, merges or deferrals approved. Next D-098, Workshop 00F.4 — Building in the right order. No implementation changes or full Game Bible drafting authorised.


## D-098–D-100 — Workshop 00F.4 (approved 12 December 2026)
Creator responses C/C/C. Q2 creator note (verbatim): “Assets will be created via chatgpt using codex and blender..we might improve later with meshy or something”. No other thoughts or reflection supplied. Design only.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-098 / 12 Dec | Audit first, then develop through playable milestones: complete canon review, establish current state and reuse potential, resolve critical foundations, prove first and second expeditions and complementary direction, then expand towards complete adventure. Review later dependencies and investigate difficult mechanics early. | Avoids rebuilding useful work and premature expansion; displaces historical phase order or completing all systems separately as default. | Production, scope, validation, dependencies, narrative | 00F.4 Q1 C; D-091, D-095–097; GAME_BIBLE_KICKOFF.md, Planning sequence and Bringing the plan back to Codex |
| D-099 / 12 Dec | Representative quality with controlled production budgets: reusable assets and stand-ins where suitable, representative visuals for key experiences, selective bespoke work; estimate effort after auditing reuse, asset needs, testing and available development capacity. Creator intends AI-assisted asset creation via ChatGPT, Codex and Blender, with possible later improvement using Meshy or similar tools. Preserve this as a workflow preference, not a mandatory purchase or proven capability. | Protects wonder and architectural expression while avoiding premature polish or inadequate experience tests; actual AI-assisted effort and quality must be established. | Asset strategy, production, visual identity, construction, narrative, risk | 00F.4 Q2 C and creator note; silent-outposts.md §12; master-design.md §10 |
| D-100 / 12 Dec | Controlled implementation with review checkpoints: bounded briefs linked to approved decisions, inspect existing work before changes, require evidence and review, return material design changes for approval, maintain scope ledger, risk register and unresolved issues. | Protects canon without freezing legitimate adaptation; displaces broad agent discretion and rigid refusal of evidence-led changes. | Governance, implementation briefs, production, canon, validation | 00F.4 Q3 C; D-094, D-096–097; GAME_BIBLE_KICKOFF.md, Bringing the plan back to Codex |

Open: all earlier unresolved issues survive. Preserve 00F_Production_Roadmap_and_Risks_v0.4.md (M0–M9 candidate roadmap, audit classifications, production dependencies, asset/dialogue approach, qualitative risks and brief template); 00F_Scope_Ledger_v0.2.md and 00F_Integrated_Playable_Proof_v0.3.md unchanged. Detailed roadmap and asset standard await consolidation; no new content-specific cuts, exact roster, budget, asset counts, time estimates, release date, software purchase, AI pipeline verification, or numerical test thresholds approved. Actual repository/executable, reuse evidence, work-in-progress inventory, effort and capacity, asset integration and quality, crew/Heart feasibility, save and migration risks, and all earlier world/system/narrative issues remain open. No gate passed. Next D-101, 00F.5 Scope consolidation; 00G final canon review follows. No implementation changes or full Game Bible drafting authorised.


## D-101–D-103 — Workshop 00F.5 (approved 12 December 2026)
Creator responses C/C/A. No additional thoughts or reflection supplied. Design only.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-101 / 12 Dec | Approve the experience commitments and retain the scope ledger. Protect the minimum complete adventure, all seven system contracts and the ending; individual content treatments remain candidates until evidence supports final inclusion, consolidation or deferral. | Protects complete adventure without fixed unverified content counts or leaving the full game undefined. No new content-specific cuts authorised. | Scope, systems, atlas, production, ending | 00F.5 Q1 C; D-089–094 |
| D-102 / 12 Dec | Approve the evidence-led roadmap and production contract: M0–M9 planning structure, dependency-led order, controlled asset production, three forms of proof, readiness gates, risk register and bounded implementation briefs. Allow early feasibility investigations and evidence-led revisions. | Establishes production control without rigid scheduling or informal acceptance; preserves the AI-assisted asset preference and early ending dependency review. Detailed criteria and treatments remain subject to review and verification. | Production, dependencies, assets, validation, risks, governance | 00F.5 Q2 C; D-095–100 |
| D-103 / 12 Dec | Approve Scope and Production Architecture V1.0 with D-089–102 and continuing authority of D-001–088. Close 00F, preserve previous approved documents, original sources, creator responses and unresolved issues, and proceed to 00G final canon review. | Establishes sixth design foundation; does not certify implementation, freeze unresolved detail, authorise implementation or draft the full Game Bible. | Scope architecture, decision register, canon review | 00F.5 Q3 A |

Open: all prior unresolved issues remain live except the scope and production directions expressly approved. Scope ledger individual content treatments, exact home and destination roster, capabilities and recipe graph, equipment and catalogue counts, Heart science and evidence routes, fuel and accommodation solutions, crew details, asset standards and workflow feasibility, actual current state, estimates, risk owners/probability, quantitative targets and Creative mode timing remain open. No current repository/executable supplied, no gate certified, no release date or purchase authorised. See 00F_Scope_and_Production_Architecture_v1.0.md, retained V0.2–0.4 working records, and earlier architecture audit queues. Next D-104, 00G final canon review. No code, assets, implementation changes or full Game Bible drafting authorised by 00F.


## D-104–D-106 — Workshop 00G.1 (approved 12 December 2026)
Creator responses C/C/C; no additional thoughts or reflection supplied. Design only.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-104 / 12 Dec | Approved decisions and six approved foundations govern; retain compatible historical material as detailed candidates, record displaced requirements, and return genuine conflicts between approved decisions for explicit review. | Protects earlier work without accidental canon or arbitrary precedence. | Canon, sources, all architectures | 00G.1 Q1 C; D-001–103 |
| D-105 / 12 Dec | Prove a credible complete representative solution to essential progression requirements during development; validate alternatives needed to fulfil approved meaningful freedom before accepting the relevant milestone. Genuine physical prerequisites permitted; historical facilities not automatically compulsory. Existing recoverable evidence and accessible core protections unchanged. | Balances feasibility and freedom without pretending alternatives exist or imposing a fixed restoration chain. | Progression, world, mission, acceptance | 00G.1 Q2 C; D-033, D-055, D-067, D-069, D-081, D-083, D-097 |
| D-106 / 12 Dec | Complete the player journey and design dependency review; resolve experience-level contradictions before canon approval and preserve detailed implementation, balance and production investigations for appropriate evidence-led milestones. | Avoids speculative detail and premature canon approval. | Canon, production, validation, dependencies | 00G.1 Q3 C; D-096–103 |

Open: every prior unresolved issue and acceptance criterion remains live; these decisions approve governance, not a particular mission route, alternative, recipe, location or passed gate. See 00G_Contradiction_Ledger_v0.2.md and 00G_Player_Journey_v0.1.md. D-107 onward unassigned pending creator approval. No implementation changes, code, assets or full Game Bible drafting authorised.


## D-107–D-109 — Workshop 00G.2 (approved 12 December 2026)
Creator responses C/C/C; no additional thoughts or reflection supplied. Design only.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-107 / 12 Dec | Use the representative adventure as a design and acceptance reference, protecting the required experiences while allowing different routes, priorities and activity orders. | Supports end-to-end review without making the candidate destinations or order a compulsory walkthrough. | Player journey, progression, world, acceptance | 00G.2 Q1 C; D-033, D-095–097, D-105 |
| D-108 / 12 Dec | Establish the mission purpose early; progressively explain practical crew-landing requirements as they become relevant, and reveal the remaining safety issues as understanding of the Heart grows. Make all four outcomes clear by convergence. | Avoids early spoilers and late arbitrary requirements; no specific UI, trigger or dialogue approved. | Narrative, guidance, mission readiness | 00G.2 Q2 C; D-074, D-076, D-082–084 |
| D-109 / 12 Dec | Retain meaningful consequences while protecting credible recovery routes for essential capabilities, evidence and mission outcomes, preserving established investments and validating representative adverse player choices. | Avoids permanent progression traps without requiring every choice to be reversible or consequence-free. | Recovery, construction, evidence, progression, acceptance | 00G.2 Q3 C; D-030, D-055, D-067, D-081, D-085, D-105 |

Open: every earlier unresolved issue remains live. The representative journey is now approved as a reference, not a specific route or verified solution. No changes to six approved foundations, scope layers, roadmap or asset preference. See 00G_Player_Journey_v0.2.md, 00G_Contradiction_Ledger_v0.3.md and 00G_Dependency_Review_v0.1.md. D-110 onward unassigned pending creator approval. No runtime verified, no gate certified, no implementation or full Game Bible drafting authorised.


## D-110–D-112 — Workshop 00G.3 (approved 12 December 2026)
Creator responses C/C/C; no additional thoughts or reflection supplied. Design only.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-110 / 12 Dec | Protect sustainable habitation, early exploration, essential evidence and recovery. Allow genuine physical prerequisites while explicitly checking dependency chains, promised alternatives and representative adverse player choices. | Avoid permanent traps without requiring universal interchangeability or a rigid sequence. | Progression, home, science, recovery, validation | 00G.3 Q1 C; D-056, D-081, D-105, D-109 |
| D-111 / 12 Dec | Preserve approved Heart and mission direction; carry unresolved details as explicit investigations. Establish coherent author-side explanation and representative mission route early before committing dependent content; validate actual solutions at relevant milestones. | Avoid speculative lock-in and late redesign; no specific mechanism, destination, fuel route or clue approved. | Narrative, Heart, evidence, fuel, accommodation, production | 00G.3 Q2 C; D-075–087, D-105–106 |
| D-112 / 12 Dec | Audit existing code, systems, assets and tests against canon before authorising changes. Reuse compatible work, adapt or consolidate where evidence justifies, and seek creator approval for significant design departures. | Protect existing work and approved experience; no blanket rebuild, deletion or silent design drift. | Audit, production, validation, source authority | 00G.3 Q3 C; D-098–100, D-104 |

Open: all previous unresolved issues remain live. CL-001–025 retained; no runtime closure or new content-specific commitment. Representative journey unchanged. See 00G_Dependency_Review_v0.2.md and 00G_Contradiction_Ledger_v0.4.md. D-113 onward unassigned. Final canon approval and full Game Bible drafting remain pending explicit creator approval. No implementation changes authorised.


## D-113–D-115 — Workshop 00G.4 (approved 12 December 2026)
Creator responses A/A/A. No additional thoughts or reflection supplied. Design documentation only.

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-113 / 12 Dec | Approve the complete design canon: six approved V1.0 foundations, complete Decision Register, representative adventure as a design and acceptance reference, and explicitly retained unresolved investigations. | Closes experience-level review without making candidate details mandatory or claiming a verified dependency graph. | Canon, all foundations, player journey, source authority | 00G.4 Q1 A; D-104–112 |
| D-114 / 12 Dec | Preserve the three approved scope layers, all acceptance contracts, evidence-led M0–M9 roadmap, early mission dependency investigations, AI-assisted asset preference and implementation review contract. Keep all outstanding investigations; require evidence for milestone acceptance and creator approval for material design changes. | Canon approval waives no acceptance checks or unresolved work. No schedule, budget, content roster or passed gate inferred. | Scope, risks, validation, mission, production, governance | 00G.4 Q2 A; D-089–103, D-110–112 |
| D-115 / 12 Dec | Close Workshop 00G and approve Final Canon Review V1.0. Explicitly authorise full Game Bible drafting as the next stage, in a fresh chat. Design documentation only; no code, asset production or implementation changes authorised. | Completes foundation planning and enables faithful consolidation, not a runtime audit, release approval or implementation brief execution. | Canon, Game Bible, handover | 00G.4 Q3 A; creator final instruction |

Open: all earlier unresolved investigations, candidate details, source limitations and acceptance criteria remain in force unless explicitly settled by recorded approval. No current executable/repository supplied, no gate certified, no detailed Heart explanation, verified fuel chain or complete item-level dependency graph. See Final Canon Review V1.0, the preserved six architectures and their audit queues, 00G ledger CL-001–025, journey V0.2, dependency review V0.2, 00F scope ledger/proof/roadmap and the current investigation index. No new features, cuts, dates, purchases, code, assets or implementation changes authorised. Next D-116 only after explicit creator approval. Next stage: Game Bible drafting in a fresh chat.
