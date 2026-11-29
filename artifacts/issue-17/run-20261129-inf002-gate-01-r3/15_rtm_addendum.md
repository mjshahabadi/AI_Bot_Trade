# RTM addendum — R3

| Field | Value |
|---|---|
| Document | RTM-ADD-INF-002-GATE-01-R3 |
| Baseline `docs/RTM.md` | Unchanged at `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` |
| Issue #2 | Not edited. `updated_at` observed `2026-11-28T17:26:47Z` before this package was written. |
| Authority | None. CTO acceptance of r3 is pending. |

| Requirement or criterion | Where it is addressed | Status |
|---|---|---|
| AC-001 threats, including owner credentials, prompt injection, key compromise, admin limits, service integrity | `01_threat_model.md` rows T1, T-INJECT, T-KEY, T-ADMIN, T-SVC | Design text only. Acceptance UNVERIFIED. Not PASS. |
| AC-002 GitHub limits and credential isolation | `schema/rest_ruleset_excerpts.md`, `08_github_app_permission_design.md`, r2 `04_credential_isolation_plan.md` retained | Isolation retest NOT RUN. Acceptance UNVERIFIED. |
| AC-003 protocol and fail-closed machine, same SHA, stale success | `05_cto_review_protocol.md`, `07_gate_state_machine.md`, `09_outage_and_merge_enforcement.md`, `12_concurrency_replay_revocation.md` | Local fixtures executed. GitHub runtime NOT RUN. Acceptance UNVERIFIED. |
| AC-004 cost and owner decisions, no spend, no security mutation | R1 `10_hosting_cost_comparison.md` retained; R3 correction in `14_owner_decision_matrix.md` | Spend 0. No settings write. Acceptance UNVERIFIED. Not PASS. |
| AC-005 sandbox plan and traceability, independent CTO acceptance | `13_test_matrix.md`, this file | CTO acceptance PENDING. |
| F-R2-01 permission contradiction | `02_adr.md`, `08_github_app_permission_design.md`, `09_outage_and_merge_enforcement.md` | Addressed as conditional, not as a grant. |
| F-R2-02 verdict parsing | `05_cto_review_protocol.md`, VR-001..VR-012 | Local fixtures executed. |
| F-R2-03 source versus publication SHA | `11_semantic_evidence_validation.md`, SEM-004, SEM-008, SEM-009, SEM-012, SEM-013, GIT-001 | Local fixtures executed, including one temporary git repository. Execution of product tests not proven. |
| F-R2-04 revocation and atomicity | `12_concurrency_replay_revocation.md`, TR-001..TR-009 | Local fixtures executed. Network race NOT RUN. |
| F-R2-05 ruleset schema | `schema/rest_ruleset_excerpts.md`, `proposed_rulesets_NOT_APPLIED.json`, SCH-001..SCH-008, SCH-N1..SCH-N5 | Schema read and negative sketches rejected locally. GitHub enforcement BLOCKED by OD-07. Not PASS. |
| F-R2-06 exact bytes and AC mapping | `tools/Verify-GitBlobSha256.ps1`, this table, `inspections/` | Developer verifier run is recorded in the manifest commit. Independent recompute PENDING. |
| REQ-INF-002 and #18 and #19 | Not modified | Blocked |

AC-001 through AC-005 are not marked PASS.
