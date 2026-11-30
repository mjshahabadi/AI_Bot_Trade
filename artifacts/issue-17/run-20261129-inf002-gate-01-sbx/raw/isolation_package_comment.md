## Isolation verification package — BLOCKED

Evidence tip: `7cc4b4cad5ee88dd7872be08958f23d4a8c59523` on `evidence/issue-17-inf-002-gate-01`. Package: `artifacts/issue-17/run-20261129-inf002-gate-01-sbx/06_isolation_verification_package.md`.

The six-step remediation checklist is recorded only as owner-reported completion in the execution request. It is not independent evidence. No later GitHub comment supplies the repository list, installation ID, key-revocation record, or sanitized JWT output.

This run used no private key, no owner settings session, and no installation token. JWT probes were not repeated.

| Check | Class | Result |
|---|---|---|
| Sandbox repository ID | Keyless re-read | `1476762352` |
| Production repository ID | Keyless re-read | `1468659318` |
| Production main / rulesets | Keyless re-read | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`, rulesets `[]` |
| App ID `5979469` | Not re-proven without the key | `GET /apps/abt-gate-sandbox-sbx` returned HTTP 404 |
| Old key revocation | Owner-reported only | No settings or security-log record attached |
| Local key removal | Not inspected | The secret directory was not opened |
| Separate trusted runtime | Not evidenced | No zero-cost runtime inaccessible to Cursor was identified |
| Selected repository list | Missing | Owner report did not include the names |
| Sandbox JWT 200 / production JWT 404 | Not run by Cursor | Script prepared for the trusted runner |

SBX-SEC-001, SBX-SEC-002, and SBX-SEC-003 remain open. Historical raw incident files were not edited. SBX-SEC-002's HTTP 201 token is not assumed revoked by a later key deletion. SBX-SEC-003 is the Cursor-readable manifest key; this run did not use it.

Credential-free runner: `tools/Invoke-TrustedRunnerJwtLookup.ps1`, SHA256 `f35a39a79a615ca6c24fcdeef8eb5a2943a3e57eba28fe0ae4c1cb80ca3accfd`. It must be executed outside Cursor, refuses the known Cursor secret directory, and does not create an installation token. Those two lookups still do not replace the settings list.

Needed from the owner, with no key or token pasted: the settings repository names, the installation ID, and the runner summary file. Stage 2, #18, and #19 were not started. Issue #17 remains BLOCKED until independent CTO isolation acceptance.
