# INF-002-GATE-01 — DESIGN REWORK HANDOFF R2

| Field | Value |
|---|---|
| Issue | #17 |
| Reviewed r1 HEAD | `74593684cc4c266a0a8cb39591f32493a43aeec1` |
| Baseline | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` |
| Branch | `evidence/issue-17-inf-002-gate-01` |
| R1 tree | Preserved |
| PR | N/A |
| Runtime tests | NOT RUN |
| Spend | 0 |

## F01

The connector does not provide a GPT signature. PR #15 reviews from `chatgpt-codex-connector[bot]` are `COMMENTED`. The path is: GitHub stores that bot review, the service re-fetches it, and the owner signs `owner_attestation_of_recorded_connector_review` with `not_a_gpt_signature=true`. Two owner keys do not authenticate GPT. Check text states that the cryptographic GPT signature is absent.

## F02

Stale success is not an accepted merge path. Restrict-updates plus the App as the only `pull_request` bypass actor blocks human updates while the service is down. The service merges only after a live re-check, with `bypass_rules=false` and `sha` set to the head commit id. Merge queue and classic push restriction are documented and unavailable on this user-owned repository. Residuals that remain are OD-ADMIN and a stolen key sending `bypass_rules=true`.

## F03

Object format is `sha1`. Commit ids are 40 lowercase hex digits. Evidence digests are 64 lowercase hex digits. Canonical JSON rules are in `10_identifier_schema.md`.

## F04

Semantic checks on test ids, PASS/FAIL, exit codes, tested commit id, requirement coverage, blocking findings, quality gates, and the artifact list run before hash comparison. Matching hashes with a failed or inconsistent result stay FAIL.

## F05

Isolation now includes Git Credential Manager, an absent SSH directory on this profile, empty token environment names, absent plaintext credential files, and a separate Windows user for the admin browser. Denial tests SBX-013 and SBX-021 through SBX-027 are specified and not run. `gh auth logout` was not treated as sufficient, and it was not executed.

## F06

Between a stale `success` and a later `failure`, a non-bypass developer still cannot merge. The service does not merge from the check color. Revocation uses a single-use nonce and a re-read immediately before the merge HTTP call. The design does not claim that the failure check appears before every race. OD-ADMIN and OD-APP-KEY stay outside the guarantee.

## Owner decisions still open

OD-01, OD-02, OD-ADMIN, OD-APP-MERGE, OD-APP-KEY, OD-ORG, OD-04, OD-05, OD-06, OD-07, OD-08, OD-09, OD-11, OD-12, OD-SESSION.

OD-03, accepting developer merge on a stale green check, is withdrawn.

OD-APP-MERGE blocks #18: Contents write and the bypass entry contradict the current #2 permission sentence. This ticket does not change #2.

## Inspections

| Case | Inspection | Runtime |
|---|---|---|
| TC-DES-001 | PASS | NOT RUN |
| TC-DES-002 | PASS | NOT RUN |
| TC-DES-003 | PASS | NOT RUN |
| TC-DES-004 | PASS | NOT RUN |
| TC-DES-005 | PASS | NOT RUN |
| REG-DES-001 | PASS | NOT RUN |

Final developer status: READY FOR REVIEW of r2. Not DONE. #18 and #19 were not started. Production `main` was not protected.
