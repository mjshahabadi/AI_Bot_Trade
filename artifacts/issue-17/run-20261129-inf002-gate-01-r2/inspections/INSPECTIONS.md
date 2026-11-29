# Design inspections — r2 reassessment

Re-read at inspection time on 2026-11-29 after the r1 tip `74593684cc4c266a0a8cb39591f32493a43aeec1`. Runtime remains NOT RUN for every row. PASS means the inspection was done.

## TC-DES-001

Expected: production baseline unchanged, object format known, auth identity known.

Actual: `origin/main` is `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`, `protected=false`, ruleset count 0, object format `sha1`, CLI identity still `mjshahabadi` with admin-capable scopes. Issue #2 `updated_at` is `2026-11-28T17:26:47Z`.

Inspection: PASS. Runtime: NOT RUN.

## TC-DES-002

Expected: F01, stale merge, hash-only pass, and the (t0, t2) interval each have a control and a named residual.

Actual: `01_threat_model.md` rows T5, T7, T15, T16, T17. Residuals are OD items, not silent acceptances.

Inspection: PASS. Runtime: NOT RUN.

## TC-DES-003

Expected: CTO path and owner path are specified, and a GPT signature is not claimed.

Actual: documents 05 and 06. Proof class `gpt_cryptographic_signature` has no success transition. Owner attestation names the connector review digest. PR #15 connector reviews are `COMMENTED` by the bot.

Inspection: PASS. Runtime: NOT RUN.

## TC-DES-004

Expected: outage options compared against official GitHub behavior and this repository's ownership.

Actual: document 09. Merge API `bypass_rules` default false and Contents-write classification were read from GitHub docs on this rework. Merge queue remains organization-gated. Classic push restriction remains organization-gated. User-owned repo facts match TC-DES-001.

Inspection: PASS. Runtime: NOT RUN.

## TC-DES-005

Expected: stale success, revocation, and replay have tests that do not treat a late `failure` check as the only lock.

Actual: `13_test_matrix.md` rows SBX-OUT-HUMAN, SBX-RACE-DEV, SBX-RACE-REVOKE, SBX-REPLAY. All NOT RUN.

Inspection: PASS. Runtime: NOT RUN.

## REG-DES-001

Expected: r1 evidence preserved, `main` and settings unchanged, INF-001 untouched, #18 and #19 not started.

Actual: new files are only under `run-20261129-inf002-gate-01-r2/`. R1 path was not modified. Ruleset file is `NOT_APPLIED`. No credential delete. Issue #2 timestamp unchanged at this read.

Inspection: PASS. Runtime: NOT RUN.
