# Outpost One: Mars — game bible kickoff

*Prepared 11 Dec 2026 from a read-only survey of the repository. This is a handoff for design discussion, not new game canon. The current build was not launched or hand-played for this survey.*

## What this project is now

**Current working pitch:** A first-person Mars exploration and survival game about going farther into Aeolis Reach, restoring a home and a network of silent robot outposts, discovering what stopped them, and preparing for six people in orbit to land. Mars itself is the danger. GAR-Y, a robot companion, helps you survey and reach places. Building, crafting, science, and vehicles should increase your range or deepen your understanding of what you find.

**Current pillars:** “Go further. Make it home.” The three experiences in `docs/pillars.md` are wonder at being first to see a place, exposure to Mars, and a foothold that becomes home. `docs/silent-outposts.md` changes the premise, and `docs/subnautica-loop-gap.md` gives the most recent loop direction.

**Important historical shift:** The repository began as a freeform habitat construction game. An earlier master brief still calls it a simplified base builder with no mining, crafting, rovers, or full survival. Later documents and the current implementation include all of those. Treat `MARS_HABITAT_CODEX_MASTER.md` and older design documents as history until individual decisions are explicitly reaffirmed.

## What the survey found

- This is an active Godot 4 project with roughly 239 GDScript files, 147 GDScript tests, 111 Markdown design documents, 28 JSON data files, Blender source assets, and playtest builds. These counts are an inventory, not a quality judgment.
- The newest committed work (7 Dec) includes a plain Hab room, suit refill anywhere indoors, a tube escape route, equipment bench recipes, and playtest fixes. There are also substantial uncommitted edits and assets. Preserve them; inventory them before any implementation work.
- `docs/subnautica-loop-gap.md` records a recent pivot toward named-item crafting, early gear, range upgrades, vehicles, and region-specific finds. Many slices are marked built; several explicitly say they have not been hand-played.
- `docs/silent-outposts.md` supplies the newer premise and first-home rules, but is still labelled a discussion draft. Its Dec 1 decisions and Dec 5 opening revisions need consolidating. The outposts and their full network are still partly proposal.
- `docs/print-shop-audit-2026-12-06.md` found about 93 plans offered on sol 1 and an old habitat simulation overlapping the newer survival core. Its calls and subsequent changes need checking against code and play.
- `docs/resource-density-2026-12-06.md` says near-field resources and costs were adjusted, but the new density had not yet been judged by hand.
- `docs/test-triage-2026-12-01.md` records known failing tests by planned phase. It is a dated snapshot, not a current test result.
- `docs/playtest-2026-12-05.md` is a playtest guide, not a report of player outcomes. Recent commits refer to 7 Dec playtest findings. Do not infer that the whole loop has been validated.

## The design problem to solve

The project has many good decisions, but no single maintained authority. Documents contain explicit “this replaces that” notes, while later work adds another layer. For example:

1. **Identity and loop.** Is the primary repeatable pleasure exploration through gear and new places, outpost repair and network restoration, habitat building, or science? Choose the hierarchy and make the others support it.
2. **Premise versus current opening.** The silent-outposts story promises a mystery and working places across the map. The recent loop work shortens the opening and prioritises crafting within minutes. Define how both fit, beat by beat.
3. **Survival and economy.** A former “power + hull only” direction coexists with food, water, materials, machines, named-item recipes, and an older habitat sim. Decide which pressures earn their place and what counts as routine work versus busywork.
4. **Scale.** Eight major outposts, four science stations, robot stops, multiple vehicles, a large region, a six-person ending, and a full game wiki are a large solo project. Define a shippable core, a later expansion list, and clear cuts.
5. **Proof of fun.** Several built slices passed automated checks but were not hand-played when documented. The bible should specify a measurable vertical slice and a player test before further breadth.

These are design questions, not assertions that existing work should be discarded.

## Suggested authority for the new bible

Create one **game bible index** and a linked wiki. Each entry should carry `Status: Canon / Proposed / Implemented but unverified / Deprecated`, a decision date, a short reason, and source links. “Implemented” describes code state; “Canon” describes a design decision. They are independent.

When sources disagree, use this review order, then confirm with the developer:

1. Explicit recent decisions in `docs/subnautica-loop-gap.md`, `docs/silent-outposts.md`, and dated 6–7 Dec playtest changes.
2. `docs/pillars.md` for enduring pillars.
3. `docs/phase0-assessment-2026-11-28.md` for pit mechanics and lessons, where later work has not replaced it.
4. `docs/master-design.md` and `docs/systems-and-items.md` for historical detail and ideas that still need checking.
5. Older briefs and notes as historical context only.

Never silently choose a winner solely because a file is newer; identify the decision and ask when it changes the player experience.

## Planning sequence before new implementation

1. **Source audit and decision register.** Extract decisions, contradictions, open questions, and what the code actually does. Label each with evidence and confidence. Do not write the polished bible yet.
2. **One-page vision.** Agree on player fantasy, game promise, pillars in priority order, intended audience, tone, and what this game intentionally leaves out.
3. **Playable spine.** Write the first 10 minutes, first hour, first full expedition, midgame loop, and ending as player actions and rewards. Make the route through crafting, exploration, outposts, science, base, survival, and story explicit.
4. **System contracts.** For each system, specify purpose, player verbs, inputs/outputs, unlocks, failure/recovery, links to other systems, and scope. Prioritise opening, range, crafting, building, survival, outposts, GAR-Y, map/signals, science, narrative, and save/modes.
5. **World and narrative wiki.** Places, factions/crew, robots, timeline, Heart mystery and clue order, science, assets and terminology. Separate player-facing facts from author-only spoilers.
6. **Scope and production plan.** Set a minimum complete game, a cut list, milestone order, dependencies, time/asset assumptions, and a vertical slice acceptance test. Mark everything beyond the slice as deferred until it is played.
7. **Canon review.** Run a contradiction pass across all entries and one complete player journey. Only then freeze the bible for implementation. Changes after that require a decision note: what changed, why, what it displaces, and what must be retested.

“Full plan” means all core decisions and dependencies are explicit. It need not mean every line of dialogue, model, or numerical balance value is final before playtesting.

## Suggested wiki structure

```text
00 Start here / vision / status / decision log
01 Player experience / opening / core loop / progression / ending
02 Systems / survival / crafting / construction / science / traversal / vehicles / GAR-Y / signals / saves and modes
03 World / region / outposts / hazards / materials / technology
04 Narrative / characters / timeline / mystery / clues / dialogue rules
05 Production / scope / milestones / vertical slice / playtests / backlog / cut list
06 Archive / superseded documents and discarded options
```

## Sources to bring into a Chat project

Start by uploading this file and the following current sources. Add older files only when resolving a specific decision; otherwise the large archive can blur the current direction.

- `docs/pillars.md`
- `docs/silent-outposts.md`
- `docs/subnautica-loop-gap.md`
- `docs/playtest-2026-12-05.md`
- `docs/print-shop-audit-2026-12-06.md`
- `docs/resource-density-2026-12-06.md`
- `docs/test-triage-2026-12-01.md`
- `docs/master-design.md` (historical source with explicit supersession notes)

If file limits make that awkward, begin with this kickoff plus pillars, silent outposts, and the loop gap. Bring the rest in when needed. Chat will not automatically see the local repository merely because this chat can.

## Paste into the first Chat message

> I am designing **Outpost One: Mars**, a solo-developed Godot game. The attached `GAME_BIBLE_KICKOFF.md` summarises an audit of my actual repository and points to the current source documents. I keep changing direction and want a coherent game design document and linked wiki **before further implementation**.
>
> Act as a rigorous game design editor and producer, not a feature generator. First read the attached sources. Distinguish settled decisions, implemented-but-unverified mechanics, proposals, and historical plans. Do not treat the oldest “master” brief as current canon. Cite the file and section behind important claims, and flag uncertainty.
>
> Start with a concise **state of the game**: the current promise, the actual playable loop as best the documents establish, the five highest-impact contradictions, and the missing proof that the loop is fun. Then propose a design-decision order and a wiki table of contents. Ask me no more than three high-leverage questions at a time, with your recommendation and trade-off for each. Do not draft the whole bible until we've decided the vision and playable spine. Do not invent lore, mechanics, or final numbers as facts.
>
> For each decision we make, maintain a decision register with date, status, reason, displaced ideas, and pages to update. When the plan is coherent, help me produce a one-page vision, full GDD, wiki, minimum complete game, cut list, vertical slice test, and milestone plan. Challenge any feature that does not serve the core player experience or is too costly for a solo developer. No game code or assets until I approve the plan.

## Bringing the plan back to Codex

Once the bible is approved, export the canon pages and decision register as Markdown into this repository. Then ask Codex to compare the approved bible with the actual Godot project, list gaps and migration risks, and implement **one validated milestone at a time**. Keep wiki decisions and implementation status separate.
