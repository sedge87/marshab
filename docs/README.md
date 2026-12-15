# Outpost One: Mars — documentation, start here

Cleaned up 15 December 2026. Everything older is in `archive/`, unchanged, and under the git tag `pre-cleanup`.

## Current (read these, in this order)
1. **[Continuation_Brief.md](Continuation_Brief.md)** — where the project stands, how we work, and the approved First Home brief (D-141).
2. **[Decision_Register.md](Decision_Register.md)** — every approved decision, D-001 to D-141. **This wins over everything else.**
3. **[Game_Bible.md](Game_Bible.md)** — the game's vision and system contracts (Game Bible V1.1 in full, plus later notes).
4. **[Development_Roadmap.md](Development_Roadmap.md)** — milestones and open issues/investigations (F-1–F-17, INV-01–04), with validation and changelog.

Supporting:
- **game-bible/** — the approved V1.1 chapters (01–07), `Game_Bible_V1.1.md`, `Decision_Register_v13.0.md` (official record through D-140) and `sources/`, the original foundation records the Bible cites.
- **house-style.md** and **house-style/** — the art rules for models (role materials, Blender rules).
- **MarsHabitat_Balance.xlsx** — live balance spreadsheet; `tools/import_balance.py` turns it into data/resources.json and data/hazards.json.
- Controls: in game, Escape → Controls (the old CONTROLS.md is archived).

## Rules
- If two documents disagree, the order is Decision_Register.md → Game_Bible.md → game-bible/ originals. Report the conflict; don't pick silently.
- **Nothing in `archive/` is current.** It is history: old design notes (October–December), old registers, approval packages, closure histories and reports. Use it only to look up past evidence or feedback.
- Code comments that point to `docs/archive/...` describe how a system was first designed, not what is approved now.
