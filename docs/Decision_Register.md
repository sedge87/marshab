# Decisions through D-141 • working compilation | 15 December 2026

This combines the full V13.0 record on main with the separate approved D-141. It does not assign a new official version. Check for newer decisions before issuing a number. The creator subsequently approved the First Home brief. That approval has no new identifier assigned here. The old prompt beneath D-141 has already been acted on. Read Continuation_Brief.md for the current task.

| Record | Subject |
|---|---|
| D-001–018 | Identity, pillars and boundaries |
| D-019–034 | Opening, player freedom, survival and accessibility |
| D-035–058 | Progression and seven systems |
| D-059–073 | Geography, routes and destinations |
| D-074–088 | Mystery, characters, science and crew landing |
| D-089–103 | Scope, evidence and production |
| D-104–115 | Reconciliation, dependencies and canon |
| D-116–121 | M0, M1 and technical stability |
| D-122–134 | Survival ownership, corrections and sequencing |
| D-135–140 | Closure, recovery exception, Slate deferral and testing |
| D-141 | Habitation and construction, four staged proofs |

## Latest standalone amendment • original record

# Outpost One: Mars — Habitation and Construction Review

15 December 2026 · Approved design direction and staged playable proof

## D-141 — Habitation and Construction design and staged proof

This standalone decision delta is for the next Decision Register revision. The GitHub register was checked through D-140. The review used the M2.2a design and implementation baseline on main at `32a28eddd50dd55f909c5da5143e5b40dcdc90cf`, with accepted code at `1fa18ee9ae4723b73a09879419be80b40ff4e3f0`. D-134 and D-139 authorised the design review. This approval covers design and validation direction. Implementation requires separate creator approval.

Creator approval (verbatim)

> A · Approve the design direction and staged proof

| Section | Approved direction | Creator selections |
|---|---|---|
| 1.1 First home | The player builds their first habitat from Walker's delivered kit. A short essentials checklist supports player-led fit-out. The Site Plan suggests a life-support rack position and lets the player preview and move it. First local expedition readiness means a home that can last the night and enough supplies for the trip. | B · Place them myself with a short checklist<br>B · Suggest a spot I can preview and move<br>B · A home that can last the night and enough supplies for the trip |
| 1.2 Expansion and removal | Trim individual outer cells or choose several together. The player clears affected equipment manually. Dismantling ordinary shell cells returns all their regolith. | B · Trim single cells or select several outer cells together<br>A · I move or pack everything away myself first<br>A · All of it, so I can rebuild the same cells elsewhere |
| 1.3 Materials and manufacturing | Gather regolith directly and use an optional intake to reduce repeat trips. Both feed the same store for ordinary shell cells. The Print Shop warns of an essential-material shortfall and lets the player proceed. Preserve direct fabrication and D-126 spending-trap protection. | C · Gather it when I need it, with an optional intake to reduce repeat trips<br>A · Regolith from either gathering or the intake<br>B · Warn me what I’ll be short of and let me go ahead |
| 1.4 Sustainable home and recovery | The Site Plan explains whether adding power or reducing heat loss helps the layout. Start with either local water collection or recycling, with a dependable local source available early. Retreat to nearby shelter or use a local emergency restart depending on the outage. | C · Try either, with the Site Plan showing which would help this layout<br>C · Let me start with either, with a reliable local source available early<br>C · Have both routes available so I can choose based on what failed |

## Staged playable proof

1. Compare a compact first home and a larger layout with a separate sleeping nook at the same site. Use the same starting supplies and rules. Observe whether a player can identify essential equipment and see and address an overnight shortfall before committing. Track F-15 using overnight power, heat and sleep outcomes.
2. Reshape part of the home. Verify single-cell and multi-cell selection, manual equipment clearance and the full ordinary-cell regolith refund. Check the relevant save/reload behaviours when the implementation reaches them.
3. Take the first outing with GAR-Y. Observe whether the home feels ready to return to, with finite supplies for the outing and a credible path to long-term water and food.
4. Carry the shelter and local-restart comparisons into M2.2d. Demonstrate recovery after an adverse save and reload before integrated survival acceptance. Preserve the isolated-survivor premise and D-136's temporary exception.

## Open work and handover

- Keep the physical rack proposal distinct from M2.2a's software ownership of air, heat and power. Exact kit contents, geometry, recipes, supply and intake balance, water equipment and emergency mechanics remain open.
- Maintain INV-01 to INV-03 and the F-15 priority. Preserve D-111 mission feasibility, the four flexible crew landing achievements and existing validation gates. INV-04 Slate redesign remains deferred. Q7 relocation remains outside this approval.
- Use D-140 testing. Start with targeted checks, then cover affected systems and save compatibility where relevant. Full suites belong at major architectural changes, substantial integrated milestones or release candidates.

Sources

- [Game Bible V1.1](https://github.com/sedge87/marshab/blob/32a28ed/docs/game-bible/Game_Bible_V1.1.md)
- [Decision Register V13.0 through D-140](https://github.com/sedge87/marshab/blob/32a28ed/docs/game-bible/Decision_Register_v13.0.md)
- [M2.2a consolidation report](https://github.com/sedge87/marshab/blob/32a28ed/docs/game-bible/reports/M2.2a-consolidation-report.md)
- [Issue Register](https://github.com/sedge87/marshab/blob/32a28ed/docs/game-bible/ISSUE_REGISTER.md)
- [Investigation Register](https://github.com/sedge87/marshab/blob/32a28ed/docs/game-bible/INVESTIGATION_REGISTER.md)

## Continuation prompt

> Continue Outpost One: Mars from the approved Habitation and Construction Review. Read this D-141 delta, the current Game Bible and register, and the relevant M2.2a reports. Compare the accepted first-home flow with the approved compact and expanded-home proof. Propose the smallest playable scope and targeted checks, with F-15 as the overnight test and open decisions explicitly identified. Present the draft for creator review before issuing implementation instructions to Claude.


---

## Earlier numbered decisions • original cumulative register

Status headings inside this historical sequence have different dates. Later explicit approvals govern the same subject.

# Complete Decision Register V13.0 — 14 December 2026
M0, M1, M2.1 closed; **M2.2a accepted with documented outstanding requirements (D-135)** and consolidated into main subject to verification (D-137, D-139). D-136: temporary removal of the emergency reserve accepted; credible replacement recovery mandatory in M2.2d. D-137: proportionate testing. D-138: Slate redesign kept as a deferred investigation (M2.2-INV-04). D-139: consolidation and preparation of the Habitation and Construction Review (D-134); no implementation authorised, Q7 not moved. D-001–D-140 authoritative; next D-141 (D-140 appended 14 Dec, below). D-001–D-134 below are unchanged from V12.0. Earlier status notes are historical.

# Complete Decision Register V12.0 — 14 December 2026
M0, M1 and M2.1 closed. D-130–D-134 approved 14 December 2026: M2.2a corrective work authorised (intake power correction D-130, accurate production information D-131, optional playtest tutorial retention D-132, tutorial rewriting deferred D-133, Habitation and Construction Review brought forward after M2.2a closure D-134). M2.2a remains open and not accepted; M2.2b–d, M2.3, Q7 relocation and merge to main not authorised. D-001–D-134 authoritative; next D-135. D-001–D-129 below are unchanged from V11.0. Earlier status notes are historical.

# Complete Decision Register V11.0 — 13 December 2026
M0, M1 and M2.1 closed. D-122–D-129 approved 13 December 2026: M2.2 investigation accepted for direction only (D-122); M2.2a Survival System Ownership authorised conditionally after preflight (D-129). M2.2b–d not authorised. D-001–D-129 authoritative; next D-130. Construction material economy investigation M2.2-INV-01 open. Earlier status notes are historical.

# Complete Decision Register V10.0 — 13 December 2026
M0, M1 and M2.1 formally closed. Consolidation authorised, pending confirmation. D-001–D-121 authoritative; next D-122. M2.2 and later implementation not authorised. Earlier status notes are historical.

# Complete Decision Register V9.0 — 13 December 2026
M0 and M1 closed; M2.1 authorised only. D-001–118 authoritative; next D-119. Earlier status notes are historical. Original design canon unchanged.

# Outpost One: Mars — Complete Decision Register V8.0

**12 December 2026 · M0 closed · M1 authorised read-only · D-001–D-116 authoritative · next D-117**

Earlier status notes below are historical. All earlier decisions and open issues are retained verbatim.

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


## D-116 — Final Game Bible approval

| ID / date | Approved decision | Reason / displaced idea | Affected wiki pages | Authority |
|---|---|---|---|---|
| D-116 / 12 Dec | Approve Game Bible V1.1 as the development reference, close M0 and authorise M1 read-only current-state audit. Preserve all earlier decisions, sources, acceptance contracts and unresolved investigations. No implementation changes authorised. | Moves from design planning to evidence gathering without waiving any gameplay gate. | Game Bible, canon, production, handover | Creator final review response A; D-112–115 |

Additional thoughts: None. No runtime gate certified. M2 not authorised.

## D-117–118 — M1 approval
| ID / date | Approved decision | Reason | Affected records | Authority |
|---|---|---|---|---|
| D-117 / 13 Dec | Accept consolidated M1 audit and baseline `165adcfbe0fef3adae8d509914495deac9069722`; close M1 and authorise M2.1 Technical Stability only. | Establish reproducible development starting point; known defects remain open. | Audit, validation, roadmap, brief | Creator final M1 approval |
| D-118 / 13 Dec | Maintain Game Bible and registers in GitHub with downloadable milestone backups. | Shared source of truth across ChatGPT and Claude. | Documentation governance | Creator final M1 approval |

Additional thoughts: None. No M2.2+ implementation or gameplay gate accepted. Candidate solutions remain candidates. Historical approvals and all open investigations remain binding as applicable.

## D-119–D-121 — M2.1 creator milestone approval (13 December 2026)
| ID / date | Approved decision | Reason / boundary | Affected records | Authority |
|---|---|---|---|---|
| D-119 / 13 Dec | Formally accept M2.1 Technical Stability at code d223f26 and evidence 39a43ba; close milestone. | Technical acceptance only; known failures, limitations and all later gameplay gates retained. | Approval, validation, roadmap | Creator final M2.1 approval Q1 |
| D-120 / 13 Dec | Authorise GitHub consolidation of the reviewed branch following closure, preserve prior baselines, update living production records and milestone backup. | Consolidation only; no additional implementation, history rewrite or unrelated changes. Final main SHA requires confirmation. | Documentation workflow, changelog, handover | Creator final M2.1 approval Q2 |
| D-121 / 13 Dec | Approve future relocation of tests/interior_asset_gallery.gd in an authorised brief, preserving historical inventory and comparisons. | Q7 remains open until implemented and verified; not permission to move it now. | Issue register, future brief | Creator final M2.1 approval Q3 |

Additional thoughts: None. Next D-122. M2.2 implementation not authorised.


## D-122–D-129 — M2.2 investigation review and production decisions (13 December 2026)
Appended verbatim from the approved decision delta `M2.2_DECISIONS_D122-D129.md` (approval package `M2.2a-approval`, SHA-256 017f146fe1a38924083a745170f515b13e43e987ab75abd0986f84faa5ec1b61). D-001–D-121 above are unchanged.

Append to Decision Register V10.0 as V11.0, preserving D-001–D-121 verbatim. This is a decision delta, not a replacement for the complete register. Base: 5dfa199ccf8cfe4e49f0a0e5d8915b8aaf575b0c. Next available decision D-130.

| ID | Approved decision | Rationale / authority and limits |
|---|---|---|
| D-122 | Accept the M2.2 read-only investigation as sufficient to establish production direction; retain the four-stage plan M2.2a–d and all evidence limitations. | Creator approved investigation direction. Not acceptance of indefinite survival, any gameplay gate, or closure of outstanding findings. |
| D-123 | Functional supplemental heating. | O1; D-010/044/052/057. Heating should have a real benefit and accounted power demand. Exact mechanics remain for M2.2b; no per-room simulation commitment. |
| D-124 | Bunks provide rest and accommodation only before crew landing. | O2; D-043/083/085/110. No premature active crew or artificial bunk-triggered stores; preserve existing legitimate progress and future crew capacity. |
| D-125 | Replace automatic emergency resupply with credible recovery after validation. | O3; D-030/045/046. Do not remove an effective safety net before its replacement is demonstrated. Exact recovery policy deferred to M2.2d. |
| D-126 | Accessible economy with spending-trap protection. | O4; D-005/006/027/028/050–052. No exact cost, refund, intake rate or material model approved. |
| D-127 | Storms affect solar while protecting basic habitation. | O5; D-003/013/029/044/050. Exact attenuation and power-pack architecture deferred to M2.2b. |
| D-128 | Clear essential versus optional equipment guidance. | O6; D-029/043/056. No particular UI or tutorial approved; later opening/catalogue scope unchanged. |
| D-129 | Authorise M2.2a survival system ownership only, subject to source and evidence preflight and the focused implementation brief. | No authorisation for M2.2b–d, later milestones, Q7 relocation, merge to main or unrelated changes. Preserve existing stability and evidence. |

## Exact creator response

My M2.2 investigation review and production decisions:

O1 — Heaters: Functional supplemental heating (recommended)
O2 — Bunks and crew: Rest and accommodation only before crew landing (recommended)
O3 — Emergency resupply: Replace with credible recovery after validation (recommended)
O4 — Resources: Accessible economy with spending-trap protection (recommended)
O5 — Storms: Affect solar while protecting basic habitation (recommended)
O6 — Guidance: Clear essential versus optional equipment guidance (recommended)

Production authorisation: Approve investigation direction and authorise M2.2a subject to preflight
Additional thoughts: i have to question the regolith intake and using reoglith to build the habitat... do we continue to use regolith as the method of building cells and rooms for our habitat? or do we use resources that we pick up like subnautica does instead of an idle kind of mining system that keeps building up regolith in the background?

Record approved decisions beginning at D-122. Preserve the original investigation report, evidence, complete Game Bible, all previous decisions and unresolved investigations. Prepare the focused M2.2a brief where authorised, including outstanding source and evidence preflight, save compatibility and validation requirements. No unauthorised implementation, later-stage development or Q7 relocation.

## New open investigation — construction material economy (proposed label M2.2-INV-01)

Compare existing passive regolith intake, active gathering/direct construction, and active gathering with optional later bounded automation. ChatGPT recommends the third as a candidate, not an approved solution. Assess whether regolith remains a building ingredient, how gathered materials and salvage are used, inventory/storage and hauling, sustainable supply, early creative freedom, costs/refunds, existing assets and save compatibility. Compare compact and expressive homes; first, fifth and twentieth gathering cycles; time spent waiting versus actively exploring; recovery from adverse spending order; and specialist rewards. Retain current recipes, intake availability, production rates, costs and building material definitions pending M2.2c review. No new design decision inferred from the creator's question. Do not make M2.2a depend on the eventual economy choice.

Additional thoughts: recorded verbatim above. Next D-130. M2.2a authorised subject to preflight; M2.2b–d, Q7 relocation and merge to main not authorised.


## D-130–D-134 — M2.2a corrective work and production sequence (14 December 2026)
Appended to Decision Register V11.0 as V12.0. D-001–D-129 above are unchanged. Next available decision D-135.

| ID | Approved decision | Rationale / authority and limits |
|---|---|---|
| D-130 | Intake power correction: correct the intake power allocation so that operation is not dependent on an almost-full habitat battery. Protect essential life support and account for energy only once. | R1 (F-13, T6). An interim correction; the construction economy remains under investigation (M2.2-INV-01). No change to solar output, battery capacity, starting materials or production rates. Creator approved with life-support and energy-accounting safeguards. |
| D-131 | Accurate production information: communicate actual production, operating status and reasons for interrupted production. Do not present nominal production capacity as achieved output. | R2 (F-14). Existing interface patterns; no HUD redesign; the 150 kg a sol figure stays provisional (M2.2-INV-01). |
| D-132 | Playtest launcher: an optional setting retains previously seen tutorial cards in an isolated playtest profile. Fresh-profile behaviour stays the default. | R4a (F-16). The real settings are read only; only the seen list is copied; personal saves and settings are never modified. Tutorial content and triggers unchanged. |
| D-133 | Tutorial content: defer substantive tutorial rewriting until the Habitation and Construction Review. Preserve all existing cards and the tutorial audit. | R4b (F-16, M2.2-INV-03). Not permission to change cards now. |
| D-134 | Production sequence: after formal M2.2a closure, bring forward the Habitation and Construction Review. | Preserve all M2.2b–d and M2.3 requirements, outstanding investigations (M2.2-INV-01/02/03) and later validation gates. Not authorisation to start the review before M2.2a closes. |

## Exact creator response

My M2.2a corrective work and production decisions:
Intake correction (R1): Approve with life-support and energy-accounting safeguards
Production information (R2): Approve accurate production and status information
Playtest launcher (R4a): Approve optional retention of seen tutorials
Tutorial content (R4b): Defer rewriting until the Habitation Review
Production sequence: Bring forward the Habitation and Construction Review after M2.2a closure
Additional thoughts: None

Additional thoughts: None. Next D-135. M2.2a open; corrective work does not close F-13, F-14 or F-16. M2.2b–d, M2.3, Q7 relocation and merge to main not authorised.


## D-135–D-139 — M2.2a acceptance and consolidation (14 December 2026)
Appended to Decision Register V12.0 as V13.0. D-001–D-134 above are unchanged. Next available decision D-140. Package as supplied: [approval-packages/M2.2a-closure](archive/game-bible/approval-packages/M2.2a-closure/START_HERE.md).

| ID | Approved decision | Scope and limits |
|---|---|---|
| D-135 | Accept M2.2a with documented outstanding requirements. | Includes D-129–D-133 and authorised F-17 correction. Creator passed all six corrective checks; manual F-17 confirmation remains open. No integrated gameplay gate passed. Consolidation subject to D-137/D-139. |
| D-136 | Accept temporary removal of the emergency reserve (D-125/F-11); require credible replacement in M2.2d. | Narrow exception to D-125 only; not acceptance of recovery, nor permanent removal. Preserve original evidence, including pre-evacuation availability and pending-delivery uncertainty. |
| D-137 | Approve proportionate testing and one full suite at consolidation. | Local fixes: targeted tests; shared systems: dependency and compatibility tests; consolidation: complete isolated regression suite and real-save check. Record scope, rationale, failures and limitations. |
| D-138 | Preserve Slate redesign as deferred design investigation. | M2.2-INV-04 candidate scope: physical presentation, HUD relationship, navigation, base monitoring, maps, science, inventory and communications. No redesign authorised. |
| D-139 | Authorise consolidation into main and prepare Habitation and Construction Review. | Preserve D-134 and outstanding M2.2b–d/M2.3 requirements; no further implementation or Q7 move. |

## Exact creator approval

My final M2.2a closure decisions:

Milestone acceptance: Accept M2.2a with documented outstanding requirements
Emergency recovery — D-125 / F-11: Accept temporary removal; require credible replacement in M2.2d
Testing policy: Approve proportionate testing and one full suite at consolidation
Slate redesign: Preserve as a deferred design investigation
Consolidation and next stage: Authorise consolidation into main and prepare the Habitation Review

Additional thoughts: None

## Earlier creator reflection (preserved verbatim)

im going to add that i'd really like to revamp the slate or recosnider the slate but we can do this later... i'd much prefer to get on with the habitat and construction

## Earlier creator request on testing (14 December, preserved)

The creator asked that testing be proportionate: "do a targeted one now and run the slate related tests for this. and then ask chat to really consider if we need to do the full suite or targeted depending on the type of change we do." (Answered by D-137.)

Additional thoughts: None. Next D-140. M2.2a accepted with outstanding requirements; D-136 is a temporary exception only. No implementation authorised; Q7 not moved; the Habitation and Construction Review is the next design stage.


## D-140 — exception to the consolidation full suite; proportionate testing going forward (14 December 2026)
Appended to V13.0 after D-135–D-139. Those entries and the text above are unchanged. Next available decision D-141.

| ID | Approved decision | Scope and limits |
|---|---|---|
| D-140 | Explicit creator exception to D-137's consolidation full suite for M2.2a. M2.2a is consolidated on the existing automated results, targeted Slate regression tests, rendered evidence and creator playtesting, with their documented limitations. Going forward: proportionate, risk-based testing; full regression suites only for major architectural changes, substantial integrated milestones and release candidates. | The running full suite was stopped safely; its partial results are kept (49/150 tests, all verdicts matching the corrective run; real saves unchanged). Not acceptance of any gameplay gate; no issue closed by it. No additional gameplay implementation or Q7 relocation. |

### Exact creator instruction (verbatim)

Change of production direction.

Do not require another full regression suite for M2.2a consolidation. I accept the existing automated results, targeted Slate regression tests, rendered evidence and creator playtesting, with their documented limitations.

If the full suite is currently running, stop it safely and preserve the partial results.

Complete the remaining documentation, preservation, repository and backup checks, then consolidate M2.2a into main, provided no new material blocker has been identified.

Record my explicit exception to the full-suite consolidation requirement under D-140.

Going forward, use proportionate, risk-based testing. Reserve full regression suites for major architectural changes, substantial integrated milestones and release candidates.

I want to prioritise actual game development, particularly habitation and construction, rather than repeatedly spending an hour on regression testing.

No additional gameplay implementation or Q7 relocation. Return a concise consolidation confirmation.


---

## Creator evidence and unresolved work • dated appendices

Apply D-141 to older questions about the kit, rack, regolith, overnight choices, water and recovery. Keep unresolved implementation and validation issues open. Older next-step text has no independent authority.

---

# Creator and developer evidence — conversation record
Creator playtest (reported; build SHA not identified): landing fine, reminiscent of Subnautica; GAR-Y rolls up interrupting activity, follows with unclear purpose/capabilities; beacon and Walker sequence understandable but Walker/core may undermine base freedom; essentials unclear, large library and material access make personalisation difficult; signal journey boring, broken robot/scrap and terminal felt random. Save/reload not reported. These are experiential observations, not code diagnoses.

Developer preservation report (conversation summary, full intermediate report and model sheets not supplied here): verified backup of project, builds, saves and all branches; same drive, off-device copy recommended. New placement/scanning/model work preserved; rendered scripted smoke 10/10; manual B-wheel feel unverified. Trike accepted; original lockers and bench retained, alternatives quarantined. Survey mast rig added, obsolete teardown test quarantined, site cells test corrected to intentional free placement. No new gameplay design authorised by those actions.

Final sync report: local and GitHub main `165adcfbe0fef3adae8d509914495deac9069722`; original tag m1-baseline at 45bf976; local quarantine at 8c6af8d. Normal fast-forward, no force push or shared history rewrite. LFS fsck 161 files; 144 new LFS objects 385 MB accepted; fresh clone matches local main, all 161 LFS files downloaded, no pointers left; temporary clone deleted. Quarantined items absent as intended. Local export path uncommitted. Billing page not inspected; upload success does not establish future cost or quota. Compacted project approximately 2 GB per creator. M2 not started. GitHub main SHA independently checked by ChatGPT, remaining claims developer-reported.


---

# M2.2a creator playtest feedback, 14 Dec 2026 (verbatim)

Played on the review branch `m2.2a/survival-ownership` (code `3b1c5a9`) with the
isolated launcher `tools\playtest.ps1` (throwaway profile, a new Survival game).
The message below is kept exactly as the creator relayed it. Findings and
recommendations are in `M2.2a-creator-playtest-findings.md`.

Screenshots (the creator's own, kept unaltered):
- `M2.2a-evidence/playtest-followup/creator-screenshots/2026-12-14_1155_regolith-300-of-500.png`
  is the screenshot named in finding 1 ("300 kg of 500 kg held", placing Quarters −25 kg → 275 kg).
- `M2.2a-evidence/playtest-followup/creator-screenshots/2026-12-14_1145_gar-y-orders-card.png`
  was taken in the same session ("Giving GAR-Y orders" card). It is kept for finding 2.

---

> Continue Outpost One: Mars — M2.2a creator playtest follow-up.
> Preserve my latest creator feedback verbatim alongside the existing M2.2a review evidence.
> New findings:
>
> 1. The regolith intake displayed a message stating that it produced 150 kg overnight, but the player's resource count did not increase. The attached screenshot shows 300/500 kg of regolith.
> 2. Old tutorials have reappeared. Their current relevance is unclear.
> 3. The power system is understandable.
> 4. It remains unclear which equipment the player needs to build to establish a functioning base.
> 5. The Walker still delivers a prebuilt six-cell habitat, restricting the player's architectural freedom.
> 6. I want to reconsider the physical habitat core, general modules, room types and the overall building experience.
>
> Complete the following read-only investigations alongside the outstanding M2.2a evidence review:
>
> * Reproduce the intake discrepancy through actual gameplay and sleeping overnight.
> * Trace actual production, storage writes, power allocation, overnight simulation, notifications and HUD refresh.
> * Compare baseline and branch behaviour.
> * Investigate why old tutorials have reappeared, including whether this is a regression or existing behaviour.
> * Inventory existing tutorial triggers and their relevance to the current game.
> * Preserve the screenshot and exact creator feedback.
> * Record the physical habitat core, Walker delivery, room types and building experience as open design investigations.
> * Preserve the existing regolith economy investigation M2.2-INV-01.
>
> ChatGPT is considering bringing forward a focused Habitation and Construction Review before further survival development.
> Do not redesign or remove existing systems. Do not change recipes, tutorials, construction mechanics, equipment, room types or Walker behaviour without separate approval.
> Return findings and recommended corrections for review. No merge, M2.2b implementation or Q7 relocation is authorised.


---

# Investigation routing
All original investigations remain open: [complete index](game-bible/sources/00G_Investigation_Index_v1.0.md), [CL-001–025](game-bible/sources/00G_Contradiction_Ledger_v1.0.md), [dependency review](game-bible/sources/00G_Dependency_Review_v0.2.md), [scope ledger](game-bible/sources/00F_Scope_Ledger_v0.2.md), and all earlier open issues in Decision Register V9.0. This routing adds no closures.
| Investigation | Route |
|---|---|
| Safe saves, stale vs real regressions | M2.1 |
| Sustainable home, early resource access, survival ownership | M2.2 (investigation accepted for direction only, D-122; M2.2a survival ownership authorised conditionally, D-129; M2.2b–d pending) |
| M2.2-INV-01 Construction material economy: passive regolith intake vs active gathering/direct construction vs active gathering with optional later bounded automation; regolith as building ingredient, gathered materials and salvage, storage/hauling, sustainable supply, early creative freedom, costs/refunds, assets, save compatibility; compact vs expressive homes; 1st/5th/20th gathering cycles; waiting vs exploring; adverse spending order; specialist rewards (creator question 13 Dec, see Decision Register V11.0) | Open for M2.2c. No decision inferred; current recipes, intake availability, rates, costs and material definitions retained; M2.2a independent of it 14 Dec: interim intake correction only (D-130), rate unchanged and provisional; measured output about 35–55 kg a sol on spare daytime power; review brought forward after M2.2a closure (D-134). 14 Dec: open; into the Habitation and Construction Review (D-134/D-139). |
| M2.2-INV-02 The physical habitat core, general modules and room types: whether the core stays the walker's fixed module or becomes a placeable piece; what a general module is; what room types do once the survival core owns air, heat and power; where array, battery and heater capacity belong; several bases; crew accommodation; save migration (creator openness relayed 13 Dec; scoping note `reports/M2.2-INV-02-habitat-core-modules-rooms.md`) | Open for ChatGPT review before M2.2b. No decision inferred; nothing redesigned or implemented; linked to M2.2-INV-01, Q3, F-1 to F-10, D-111. **Widened 14 Dec (creator playtest, findings 4–6):** also the Walker's prebuilt six-cell delivery, the overall building experience and what a functioning base needs (PX-003, PX-004, F-15); ChatGPT is considering a focused Habitation and Construction Review before further survival work (`reports/M2.2a-creator-playtest-findings.md` §5, scoping note §7) 14 Dec: grown bases' night power and heat (F-15) now also block intake output; input to the Habitation and Construction Review (D-134). 14 Dec: scope per closure delta: physical core, Walker delivery, modules/rooms, essentials, building and expansion; into the Habitation and Construction Review. |
| M2.2-INV-03 Onboarding and tutorial relevance: how-it-works cards and first-time hints are seen once per profile, so they reappear in every isolated playtest; several describe pre-revamp or Missions-mode systems (`crew` fires on the first bunk although D-124 makes it a bed) | Open, opened 14 Dec (`reports/M2.2a-creator-playtest-findings.md` §3, F-16, R4). Inventory done, no card changed; depends on M2.2-INV-02 14 Dec: playtest retention option built (D-132); rewriting deferred to the Habitation and Construction Review (D-133); cards and audit preserved. 14 Dec: open; tutorial rewriting with the Habitation and Construction Review (D-133). |
| M2.2-INV-04 Slate and player information architecture (deferred design investigation, D-138): physical presentation, HUD relationship, navigation, base monitoring, maps, science, inventory and communications. Creator reflection kept verbatim in Decision Register V13.0 | Open, deferred; no redesign authorised; not part of the Habitation and Construction Review |
| Architectural freedom, Walker delivery alternatives, viable sites | M2.3/4 |
| GAR-Y purposeful introduction | M2.4 |
| Early science, meaningful destinations, evidence recovery, travel | M2.5 |
| Heart causal explanation, four mission outcomes and fuel/accommodation feasibility | Begin early design investigation, D-111; integrated route M2.6 |
| Both expedition orders and recovery under adversity | M3–5 |
| Historical missing atlas, range ladder, systems/items and loop-gap sources | Retrieve exact originals if available; do not substitute unverified repository editions |

No proposed Walker, companion or survival design solution is approved by M1 closure.


---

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
