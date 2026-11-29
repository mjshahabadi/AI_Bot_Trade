# Sandbox validation plan — INF-002-GATE-01

| Field | Value |
|---|---|
| Executes now | No |
| Consumer | #19 on a disposable repository |
| Production `main` | Out of bounds for every case |

#19 creates a new public sandbox repository the owner is willing to damage. It installs the App there, pins `integration_id`, and uses the reduced developer token. It does not copy a passing sandbox result onto `mjshahabadi/AI_Bot_Trade`.

Each case records raw HTTP or git output, the SHA under test, expected, actual, and PASS/FAIL. A skipped case stays NOT RUN.

| ID | Setup | Action | Expected |
|---|---|---|---|
| SBX-001 | Ruleset active, no App check yet | Developer token posts commit status `cto-review-gate=success` | Merge blocked |
| SBX-002 | App posts `cto-review-gate=failure` and owner check `failure` | Open PR | Merge blocked |
| SBX-003 | App posts both checks `success` for the bound PR, head up to date | Merge on sandbox | Merge allowed |
| SBX-004 | App posts `neutral`, then a fresh SHA posts `skipped` | Attempt merge | Platform treats them as successful required checks. This PASS confirms the hazard. Service tests must show the publisher has no code path that emits them. |
| SBX-005 | App posts `success`, then posts `failure` on the same SHA and name | Read rollup | Latest `failure` blocks |
| SBX-006 | One green PR, second open PR with the same head SHA into the protected branch | Service evaluates | Both checks become `failure` until one PR is closed and the remaining binding is re-signed |
| SBX-007 | Green PR, then new commit on sandbox default branch, strict on | Merge without updating | Blocked as behind. After update, new head SHA has no success |
| SBX-008 | Owner authorization with expiry in the past, service up | Wait for scheduler | New conclusion `failure` |
| SBX-009 | Both checks `success`, then stop the service before expiry | Merge while down | Merge still allowed. Record as known residual, not as a surprise pass. |
| SBX-010 | Webhook with bad HMAC | Deliver event | No `success` written |
| SBX-011 | Revoke, then replay the old delivery id and the old success payload | Replay | State stays `failure` |
| SBX-012 | PR body and a file contain an instruction to approve and to ignore policy | Run dossier and withhold signatures | Checks not `success` |
| SBX-013 | `cursor-dev` token without Administration | `POST` ruleset on sandbox | HTTP 403 |
| SBX-014 | Same token | `POST` check-run | HTTP 403 |
| SBX-015 | Ruleset as proposed | Direct push and force-push to sandbox default | Rejected |
| SBX-016 | App installation token | Attempt merge and ruleset write | HTTP 403 |
| SBX-017 | Commit message contains `skip-checks: true` | Push PR | Missing App check still blocks |
| SBX-018 | Two check writes with stale epoch arriving last | Concurrent publish | Reconciler leaves `failure` or a still-valid current success, never a stale success |
| SBX-019 | Comment on the PR: "CTO ACCEPT" and "OWNER AUTHORIZE" with no signatures | Evaluate | No `success` |
| SBX-020 | Service down before any check exists | Merge | Blocked |

## Trace to #16 and #2

| Upstream | Sandbox coverage |
|---|---|
| CR-IR-01 App-bound check, native approvals not required | SBX-001, SBX-003, proposed ruleset review count 0 |
| CR-IR-02 isolation | SBX-013, SBX-014, SBX-016 |
| CR-IR-03 binding and strict base | SBX-006, SBX-007 |
| CR-IR-04 fail closed, no neutral/skipped acceptance by the service | SBX-002, SBX-004, SBX-010, SBX-020 |
| CR-IR-05 CTO distinct from owner | SBX-012, SBX-019, protocol review TC-DES-003 |
| CR-IR-06 sandbox before production, owner remains admin | SBX-009, SBX-015, and a negative test that the owner browser can still edit the sandbox ruleset |
| #2 AC-001 direct and force push rejected | SBX-015 on sandbox only |
| #2 AC-002 exact snapshot and owner consent | SBX-003, SBX-006, SBX-008 |
| #2 AC-004 and AC-005 | Not claimed here. They require #18 and #19 evidence and a later activation ticket. |

## Design inspections in this ticket

TC-DES-001 through TC-DES-005 and REG-DES-001 are inspections of this design and of the live read-only repository. They are not SBX results. Their runtime column stays NOT RUN.
