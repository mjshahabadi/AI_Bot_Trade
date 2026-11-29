# RTM addendum — INF-002-GATE-01

| Field | Value |
|---|---|
| Document | RTM-ADD-INF-002-GATE-01 |
| Base matrix | `docs/RTM.md` at `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` |
| Effect on `docs/RTM.md` | None. This file is an addendum on the evidence branch. |
| Authority | None until GPT CTO accepts this research. Does not ratify INF-001. Does not close #16 or #2. |

Baseline RTM row REQ-INF-002 says "Not modified / NOT APPROVED". That statement is true for the baseline file. After #16, the requirement is amended in the GitHub issue record, not in `docs/RTM.md`. This addendum traces the amendment to evidence without editing the baseline file and without editing issue #2.

| Requirement | Rule | Issue | This change | Approval | Authority effect |
|---|---|---|---|---|---|
| REQ-INF-002 | RULE-GOV-002 | #2 | Not modified in git. Issue text already contains the CR-INF-002-001 amendment. Activation remains blocked. | Architecture direction approved by Product Owner on #16. Implementation acceptance pending. | None for production settings |
| CR-INF-002-001 | RULE-GOV-002 | #16 | Consumed as the architecture input for #17. Issue #16 body not edited. | Product Owner instruction 2026-11-28, recorded on #16. #16 stays open. | Authorizes this design ticket only |
| REQ-INF-002-GATE-01 | RULE-GOV-002 | #17 | Threat model, ADR, protocols, capability research, sandbox plan, this addendum | PENDING GPT CTO review | None |
| REQ-INF-002-GATE-02 | RULE-GOV-002 | #18 | Not started. Label remains `status:backlog`. | Not approved for execution by this ticket | None |
| REQ-INF-002-GATE-03 | RULE-GOV-002 | #19 | Not started. Sandbox cases specified, not run. | Not approved for execution by this ticket | None |
| REQ-INF-001 | RULE-GOV-001 | #1 | Not touched | Unchanged PROPOSED | None |
| REQ-INF-003 | RULE-ENV-001 | #3 | Not touched | Unchanged scoped approval | None |

## Acceptance criteria traced

| AC | Evidence | Result in this ticket |
|---|---|---|
| #17 AC-001 threat model, including owner-credential developer, prompt injection, key compromise, admin limit, service integrity | `01_threat_model.md` T1, T4, T5, T7, T12 | Design delivered. Attacks not executed. |
| #17 AC-002 capability limits and credential isolation; comments do not authenticate GPT | `04_credential_isolation_plan.md`, `09_github_capability_research.md`, protocols 05 and 06 | Design delivered. Token not rotated. |
| #17 AC-003 protocol and fail-closed state machine, same SHA, prior success during outage | `05`, `06`, `07` | Design delivered. Machine not running. |
| #17 AC-004 hosting alternatives and owner decisions; no spend and no security mutation | `10`, `12`, REG-DES-001 | Delivered. All OD rows UNRESOLVED. Spend 0. |
| #17 AC-005 sandbox plan and traceability; independent CTO design acceptance | `11`, this file | Plan delivered. CTO acceptance PENDING. |
| #16 AC-001 architecture recorded | Already on #16 and amended #2. This ticket does not rewrite them. | Not re-performed |
| #16 AC-002 threat model and dependencies | This package plus #18 and #19 still backlog | Design part only |
| #16 AC-003 isolated tests before activation | `11_sandbox_validation_plan.md` | NOT RUN |
| #2 AC-001..AC-005 | Unchanged issue text. No protection activated. | NOT RUN |

## Inspection trace

| Case | Class | Inspection | Runtime |
|---|---|---|---|
| TC-DES-001 | Read current main, rulesets, auth, baseline | PASS | NOT RUN |
| TC-DES-002 | Map attacks to controls and residual risk | PASS | NOT RUN |
| TC-DES-003 | Review CTO and owner protocols | PASS | NOT RUN |
| TC-DES-004 | Platform constraints from official docs and read APIs | PASS | NOT RUN |
| TC-DES-005 | Design stale success, revocation, and race tests | PASS | NOT RUN |
| REG-DES-001 | No mutation of main, settings, or INF-001 | PASS | NOT RUN |
