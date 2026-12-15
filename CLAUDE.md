# Outpost One: Mars — notes for Claude

- Start with `docs/README.md`. Current authority: `docs/Decision_Register.md` (D-001–D-141), then `docs/Game_Bible.md`, then `docs/Development_Roadmap.md` and `docs/Continuation_Brief.md`.
- `docs/archive/` is history, not current design. Don't build from it; code comments pointing there describe the original design only.
- Godot 4.7 at `C:/Tools/Godot/godot.exe`. Every run uses a throwaway profile (`tools/run_tests.sh`, `tools/playtest.ps1`); never touch personal saves.
- Testing (D-140): targeted tests for the change; full suite only for major architectural changes, big integrated milestones and release candidates.
- The repository is public: no personal paths or data in commits. Commit locally; push only when asked.
