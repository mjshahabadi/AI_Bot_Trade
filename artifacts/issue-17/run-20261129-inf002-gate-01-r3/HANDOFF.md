# INF-002-GATE-01 — DESIGN REWORK HANDOFF R3

| Field | Value |
|---|---|
| Issue | #17 |
| Reviewed r2 HEAD | `ad96c1fa44891f8362e52d12ec6af9f02c2f7758` |
| Baseline | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` |
| Branch | `evidence/issue-17-inf-002-gate-01` |
| R1 and r2 trees | Preserved |
| PR | N/A |
| GitHub runtime | NOT RUN |
| Local design fixtures | 38 PASS, 0 FAIL |
| Spend | 0 |

## F-R2-01

The App is not a bypass actor and it does not merge. Contents write stays false. The required-check ruleset sketch has an empty bypass list. A second update-only ruleset is described and marked not applicable until `OD-APP-MERGE`. The authorized design does not close stale success. That residual is open and is not presented as solved.

## F-R2-02

Technical acceptance is one `cto-verdict-v1` object from the pinned connector identity `199175422` / `BOT_kgDOC98s_g`. Owner decision `ACKNOWLEDGE` binds the review digest and cannot override a missing, negative, or ambiguous verdict. `ACCEPT_RECORDED_REVIEW` fails. Local fixtures VR-001 through VR-012 passed. They are not a GitHub runtime result.

## F-R2-03

`tested_source_commit_id` and `evidence_publication_commit_id` are different fields. Source paths outside the external allowlist fail. A PASS for an unmapped test id fails. `execution_proof` is `NOT_PROVEN` even when the semantic verdict passes.

## F-R2-04

The linearization point is the compare-and-set `RESERVED -> DISPATCHED` before the HTTP write. Unknown outcomes and crashes stay `DISPATCH_UNKNOWN`. Nothing returns to `UNUSED`. The authorized service does not enter these states because it does not merge.

## F-R2-05

The sketch uses `actor_id` null, not 0, and it is not a request body. The update rule includes the required `update_allows_fetch_and_merge` parameter. Enforcement is `NONE`.

## F-R2-06

`tools/Verify-GitBlobSha256.ps1` recomputes SHA-256 from `git cat-file blob`. It matched the stored r2 digest for `00_finding_responses.md`. The r3 manifest commit records the inventory for this content commit. An independent reviewer recompute is still pending. AC-001 through AC-005 are not PASS.

## Not ready

#18, #19, and #2 were not started. Production `main` was not protected. This package is ready for review of the design correction only.
