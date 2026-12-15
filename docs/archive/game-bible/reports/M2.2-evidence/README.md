# M2.2 investigation evidence index

These are the raw evidence files behind `reports/M2.2-read-only-investigation.md`, the investigation accepted for direction only under D-122. They were preserved during the M2.2a preflight (D-129) on 13 December 2026.

## Where the originals are
The originals are kept privately, byte for byte, on the creator's machine in `Backups\OutpostOne-M2.2-investigation\`, with its own `SHA256SUMS.txt`. Copies in this public repository differ only in two ways:
- **Redaction:** the local user folder in paths is replaced with `<user>`, following the D-118 workflow ("redact publication copies, retain originals privately").
- **Renaming:** the probe scripts are renamed `*.gd.txt`, so Godot never loads them as project code. Their bytes are unchanged.

| File here | Original (private) SHA-256 | This copy SHA-256 | Notes |
|---|---|---|---|
| ../M2.2-read-only-investigation.md | 8b2b6fb3d35c129d48815169ee185472b1ff7fbcb3dc5cf8172d011af7e4507a | dad111bfcdfc7ae2accf06f68af3911d04bcb6e69300a998a7920b46836b51a9 | 2 local paths redacted. The original hash matches the approval package's SHA256SUMS. |
| probe_m22_test.gd.txt | a385c31f2742cb8a8dd2fc0abc1af3c07f9722b5b18b88c43cb711e7931c9f89 | same | Probe 1 (four sites). This is the version that produced the logs, after the `lp.core()` fix. |
| probe_m22b_test.gd.txt | 4f4446c9df8e657e933e2db259719bc5035cbcea5ea881123da6b7f6e608f170 | same | Probe 2 (HUD vs core, legacy crew); extends probe 1 |
| probe_m22_output.txt | fcac0bb9549cb5ddc08405d2e9d6181afe0775866fc14d933bb616e3b33ca9c0 | same | PROBE lines filtered from the raw log |
| probe_m22b_output.txt | f4099533430e611207743a4705c33c3f9eab90df346a6d42e56a43e7fa979123 | same | PROBE lines filtered from the raw log |
| raw-logs-redacted/probe_m22_test.log | d59d428a0762a48de2b6ea9150ca159805a49f8666bcf89dee0fbb2d8181fcc2 | 32a4278fca927dcecac05590e5ec6450163e3f71db3d784cfb5a77844722661b | Full Godot output; 5 profile paths redacted |
| raw-logs-redacted/probe_m22b_test.log | 3d2f200dbce03819403a296a5d07b4150eb8b70d77a94326350227733728f76f | 2f42eef76a61f4a6f0904dde08db14ff9ab2080732e6719a5b3ee790a503fab3 | 1 profile path redacted |
| raw-logs-redacted/m22_p1_summary.tsv | d3ea5fc3992f71d855d867a0bb0c76be5d04a587b95f36455f48ea552c9f887e | same | run_tests.sh verdict: pass, exit 0, 234 s |
| raw-logs-redacted/m22_p2_summary.tsv | acc9a3ddc1a17b98692030c9e872203de2905a130a48b19f7ec4e9593376c2f5 | same | run_tests.sh verdict: pass, exit 0 |

## How the probes ran
- **Disposable copy:** `git -c core.autocrlf=false archive 5dfa199 scripts data tests tools project.godot scenes`, extracted into the session scratchpad.
- **Runner:** `tools/run_tests.sh --project <copy> --jobs 1 --timeout 900`. Every test gets a throwaway APPDATA, and the automation guard line in each log shows the isolated profile.
- **Gameplay code:** identical to 5dfa199. The probes were never placed in the repository.

## What the probes are (and are not)
They are measurement scripts that print `PROBE` lines. **They contain no assertions.** A "pass" verdict means only that the script ran to the end without a script error. Every number in the investigation is a printed measurement, not a tested threshold.

### Probe 1: `probe_m22_test`
It runs once per home site, A, B, C and D, each in a fresh world built through the real version-5 opening to "hab down" (Walker 1 sent to the site, the General Module placed). It prints:
- the start budget and the plan costs;
- **72 h of the core only:** inside, heater "warm", clear weather, with the player drinking from the base tank;
- 72 h after one solar array and one regolith intake are added;
- a utility heater on High (Q3), the first bunk (T4), 24 h with that bunk, and the base tank emptied (T5).

### Probe 2: `probe_m22b_test`
It runs at site A only. It prints:
- 6 h inside, then the HUD `climate_at` reading against the core and the body;
- 4 × 24 h with a bunk, showing the legacy crew's health, evacuation, temperature, stores and alerts.

### Durations and coverage
- Every run is short. These are **clear-weather 72 h runs at four sites**, not long-duration proof.
- Not covered: storms, seasons, 30-sol stability, hull wear to failure, or a second base.
- Weather was not controlled or recorded. At 5dfa199 the core's solar ignores dust storms anyway (`survival_core.gd:184-189`). "Clear weather" therefore describes the power model, not an observed sky.

## Discrepancies resolved in the M2.2a preflight
See `reports/M2.2a-preflight.md` §3.

## Lost evidence
The probe's first run died at its second START line (`lp.core` is a method; fixing the read to `lp.core()` is the only change). Its log was overwritten when the corrected probe ran in the same output folder. Only the corrected run's log exists. The error is recorded in the investigation history, but its raw log is not preserved.
