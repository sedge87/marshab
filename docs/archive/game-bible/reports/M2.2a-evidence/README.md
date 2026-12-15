# M2.2a evidence index

These are public copies, with the local user folder redacted to `<user>`. The originals and the full-suite logs are kept privately in `Backups\OutpostOne-M2.2a-evidence\` with `SHA256SUMS.txt`. Hashes of the files here are in `SHA256SUMS.txt` (this README excluded).

| File | What it is |
|---|---|
| probe_m22a_test.gd.txt | Validation probe (measurements only, no assertions). It ran unchanged on both commits and was never part of the repository |
| probe_m22a_baseline_5dfa199.log | Probe on the baseline |
| probe_m22a_branch_first-rule.log | Probe on the branch with the first allocation (every daytime surplus). **Rejected**: the battery went flat at night |
| probe_m22a_branch_final.log | Probe on the branch as committed (spare power only). This run was made with core_authority_test, which also passed |
| core_authority_test_final.log | The new targeted test, 57/57, from the final code |
| relevant_before_5dfa199_summary.tsv | 27 survival-related tests on the baseline |
| full_suite_branch_summary.tsv | Full suite on the branch: 114/34/0 |

See `../M2.2a-implementation-report.md` §5–6.
