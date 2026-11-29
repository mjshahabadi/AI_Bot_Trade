# Owner decision matrix — r2

Spend in this rework: 0. No row is executed.

| Id | Decision | Recommendation | Status |
|---|---|---|---|
| OD-01 | Review host separate from Cursor | Separate host or separate admin user | UNRESOLVED |
| OD-02 | Budget | No model API inside the gate until a cap is written. The CTO record is the connector review, not a second paid call. | UNRESOLVED |
| OD-03 | Accept developer merge on a stale green check | Withdrawn. The r2 outage behavior is no merge. | CLOSED by this design |
| OD-ADMIN | Accept that the owner can edit or disable the ruleset | Required residual. Production activation needs a written acceptance. | UNRESOLVED |
| OD-APP-MERGE | Grant the one App Contents write and put only that App on the bypass list with mode `pull_request` | Required for the selected enforcement. Conflicts with the current #2 wording. Do not edit #2 from this ticket. | UNRESOLVED |
| OD-APP-KEY | Accept that a stolen App key can send `bypass_rules=true` | Residual of a bypass actor. The client must not send `true`. | UNRESOLVED |
| OD-ORG | Move the repository to an organization to gain merge queue | Not required for r2. Additional control only. | UNRESOLVED |
| OD-04 | Where the two owner private keys and the App key live | Review host, outside the Cursor user profile | UNRESOLVED |
| OD-05 | Merge authorization lifetime | 4 hours, enforced only by the service at reservation | UNRESOLVED |
| OD-06 | Two check contexts | Retained | UNRESOLVED as confirmation |
| OD-07 | Sandbox repository name | Owner creates a disposable public repo | UNRESOLVED |
| OD-08 | When to remove admin paths from the Cursor user | After SBX-013 and SBX-021 through SBX-027 pass, before any production ruleset | UNRESOLVED |
| OD-09 | `statuses:write` | Only if the sandbox cannot pin `integration_id` without it | UNRESOLVED |
| OD-11 | Extra model API | Off until OD-02 is set. Not the CTO authenticator. | UNRESOLVED |
| OD-12 | Accept `owner_attestation_of_recorded_connector_review` as the CTO proof, with GPT cryptographic signature absent | This is the honest current path. A second human is not requested. | UNRESOLVED |
| OD-SESSION | Cursor Windows user is not the user with the GitHub admin browser profile | Required by SBX-026 | UNRESOLVED |

OD-12 does not claim the connector is an independent organization. It asks the owner to accept a recorded bot review plus an owner signature of that record.
