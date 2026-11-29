# INF-002-GATE-01 — TRUST MODEL AND FEASIBILITY HANDOFF

| Field | Value |
|---|---|
| Issue | #17 |
| Task | INF-002-GATE-01 |
| Type | RESEARCH |
| Baseline | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` |
| Branch | `evidence/issue-17-inf-002-gate-01` |
| Run | `run-20261129-inf002-gate-01` |
| PR | N/A. Research evidence branch. CTO may record that a PR is unnecessary. |
| Production mutation | None |

## Recommendation

Adopt ADR-INF-002-GATE-01: a dedicated GitHub App publishes `cto-review-gate` and `owner-merge-authorization`, pinned by `integration_id`, from a review host Cursor cannot read. A model may draft a dossier. Only an Ed25519 CTO attestation and a separate Ed25519 owner authorization can turn the checks green. GitHub comments do not authenticate anyone. Native approving-review count stays 0. Do not staff a second human reviewer.

Do not activate this on production `main` in #18. #19 must first show, on a disposable repository, that a forged commit status does not satisfy the pin, that `neutral`/`skipped` would, that a later `failure` replaces `success`, and that the reduced developer token receives 403 on ruleset writes.

## Unresolved owner decisions

OD-01 through OD-09, OD-11, and OD-12 in `12_owner_decision_matrix.md`. The blocking product choices before implementation spends money or protects `main` are the host (OD-01), the budget (OD-02), and written acceptance of stale success during outage (OD-03). Merge queue is not available on this user-owned repository.

## Inspection results

| Case | Inspection | Runtime |
|---|---|---|
| TC-DES-001 | PASS | NOT RUN |
| TC-DES-002 | PASS | NOT RUN |
| TC-DES-003 | PASS | NOT RUN |
| TC-DES-004 | PASS | NOT RUN |
| TC-DES-005 | PASS | NOT RUN |
| REG-DES-001 | PASS | NOT RUN |

Details: `inspections/INSPECTIONS.md` and `inspections/design_inspection_results.csv`.

## Developer report

Issue ID: 17

Requirement IDs: REQ-INF-002, CR-INF-002-001, REQ-INF-002-GATE-01

Branch: evidence/issue-17-inf-002-gate-01

Baseline Commit: d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd

Final Commit: recorded in `run_manifest.json` after commit

PR URL: N/A

Implementation Status: research documents only

Compilation Errors: N/A — no MQL5

Compilation Warnings: N/A

EX5 Generated: N/A

Unit Tests Total: 0

Unit Tests Passed: 0

Unit Tests Failed: 0

Unit Tests Blocked: 0

Unit Tests Not Run: 0

Integration Test Status: N/A — no service exists

Functional Test Status: N/A

Regression Test Status: REG-DES-001 inspection PASS; trading and INF-001 untouched

Smoke Test Status: N/A

Performance Test Status: N/A

Backtest Status: N/A — no Strategy Tester

Optimization Status: N/A

Acceptance Criteria Results: AC-001 through AC-005 delivered as research evidence. Independent CTO acceptance is not claimed.

Evidence Links: this directory on the evidence branch

Known Limitations: no check TTL; neutral and skipped count as success; same SHA cannot hold two check conclusions; merge queue unavailable; current Cursor token is still owner-admin

Remaining Risks: T7 stale success during outage; owner can edit rulesets; keys not yet created

Suggested Review Focus: neutral/skipped platform behavior, unique-SHA fail-closed rule, and whether two check contexts are required

Final Developer Status: READY FOR REVIEW for the research deliverable. Not DONE. #2 remains blocked. #18 and #19 not started.
