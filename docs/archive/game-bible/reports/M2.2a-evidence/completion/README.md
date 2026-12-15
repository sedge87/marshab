# M2.2a evidence completion: index

Public copies, with local folders redacted to `<home>` and `<scratch>`. Originals, PNG screenshots and the personal-save hash list are kept privately in `Backups\OutpostOne-M2.2a-evidence\completion\` with `SHA256SUMS.txt`. Hashes of the files here are in `SHA256SUMS.txt` (this README excluded). Report: `../../M2.2a-evidence-completion.md`.

| File | What it is |
|---|---|
| m22a_smoke.gd.txt, run_smoke.sh.txt | Rendered smoke script and its isolated runner (never in the repository as code) |
| rendered-smoke-branch.log, rendered-smoke-baseline.log | Smoke output: every SMOKE line with the numbers behind each shot |
| rendered-smoke/*.jpg | Screenshots, both commits, 1600 × 900 (JPEG copies of the PNG originals) |
| d125_probe.gd.txt, run_d125.sh.txt | D-125 comparison probe and its isolated runner |
| d125_baseline.log | Probe on 5dfa199 (writes the baseline states) |
| d125_branch.log | Probe on 3b1c5a9, final run (loads the baseline states) |
| d125_branch_attempt1_habdown_false.log | First branch attempt: the scripted opening's timed hab-down step failed; rerun unchanged |
| d125_dbg.gd.txt, d125_dbg.log | Case G alone, run to explain a contaminated first full run (the core was not reset between cases) |
| d125-baseline-states/ | The baseline's own sim, chapter and crew states, as loaded on the branch |
