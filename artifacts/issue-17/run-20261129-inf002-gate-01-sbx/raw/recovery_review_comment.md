## Security recovery — BLOCKED, submitted for CTO isolation review

Evidence: `21306b8fbc7b03939cf2e0167dad0b1e778977f4` on `evidence/issue-17-inf-002-gate-01`. No installation token was issued. Stage 2 was not started. #18 and #19 were not started. Production settings were not changed.

SBX-SEC-001 and SBX-SEC-002 raw evidence is unchanged. Reconciliation: no token for 187168444; HTTP 201 token for 187179125 with Checks write and Contents write, used only for the repository-list GET, then the installation was deleted. Neither revocation nor a full audit is independently proven. Unchanged `main` does not close the incidents.

JWT lookups, App 5979469:

| Endpoint | Result |
|---|---|
| `GET /app` | 200, `installations_count` 0 |
| `GET /app/installations` | 200, `[]` |
| `GET /repos/mjshahabadi/AI_Bot_Trade_Gate_Sandbox/installation` | 404 |
| `GET /repos/mjshahabadi/AI_Bot_Trade/installation` | 404 |

The production 404 is not an exclusion proof because the sandbox positive control is also 404. The owner settings list was not read: this contract reserves that page to the owner, and Cursor did not open the owner session. The test App private key from the manifest exchange remains on the execution machine, so this runner is not a trusted key holder. Rotation instructions are in `04_owner_remediation.md`. No new key was generated or printed.

Scoped `repository_ids=[1476762352]` was not used. Pre-token isolation is not proven. Issue #17 remains BLOCKED until independent CTO acceptance.
