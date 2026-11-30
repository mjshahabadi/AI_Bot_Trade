# Isolation verification package — BLOCKED

UTC: 2026-11-30T08:09:00Z approximately, written after the keyless reads below.
Decision: https://github.com/mjshahabadi/AI_Bot_Trade/issues/17#issuecomment-7269334241
Owner checklist: reported complete in the execution request. That report is not independent evidence. No GitHub comment after 7269334241 contains the checklist, the repository list, an installation ID, or sanitized JWT output. Issue body `updated_at` remains 2026-11-30T05:04:38Z.

This run did not read a private key, did not open the owner session, did not issue an installation token, and did not repeat the JWT probes.

## Keyless reads

| Check | Result | Class |
|---|---|---|
| Sandbox repository | `mjshahabadi/AI_Bot_Trade_Gate_Sandbox` id `1476762352`, public | Re-read with owner OAuth, not the App |
| Production repository id | `1468659318` | Re-read with owner OAuth |
| Production `main` | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` | Re-read with owner OAuth |
| Production rulesets | `[]` | Re-read with owner OAuth |
| App metadata without the private key | `GET /apps/abt-gate-sandbox-sbx` HTTP 404 | App ID `5979469` was not re-proven this run |
| Positive sandbox JWT lookup | not run | Required from the trusted runner |
| Negative production JWT lookup | not run | Required from the trusted runner; a 404 is meaningful only after the sandbox call succeeds |
| Selected repository list | absent | Owner-reported completion did not include the names |
| Old key revoked on GitHub | not visible here | Owner-reported only |
| Local obsolete key copies removed | not inspected | This run did not open the secret directory |
| Separate trusted runtime | not evidenced | Same-machine relocation is not sufficient; no zero-cost separate runtime was identified |

## Incident reconciliation

| ID | What remains true | This package |
|---|---|---|
| SBX-SEC-001 | Installation `187168444`, `repository_selection=all`, removed HTTP 204 before a token | Raw files unchanged |
| SBX-SEC-002 | Installation `187179125` minted an HTTP 201 token with Checks write and Contents write, listed only production `1468659318`, then was deleted. Key deletion does not prove that token was revoked | Raw files unchanged. HIGH remains open |
| SBX-SEC-003 | Scripts on this branch read the manifest private key from the Cursor machine and can write a PEM there. That breaks the trust boundary. It is not proof the key was copied off the machine | No further use of that key in this run |

## Prepared runner

`tools/Invoke-TrustedRunnerJwtLookup.ps1` contains no secret. SHA256 `f35a39a79a615ca6c24fcdeef8eb5a2943a3e57eba28fe0ae4c1cb80ca3accfd`. It refuses the known Cursor secret directory. It signs with a PEM path supplied on the separate runtime, prints only ids and selection, and does not create an installation token. Its two repository calls do not list every selected repository. The settings list is still required.

Cursor must not execute that script.

## Owner action still required

On the separate runtime, run the script with the new key and return only the summary file. In Issue #17, also paste the settings page repository names and the installation ID. Do not paste a key or token.

Until that sanitized output shows App `5979469`, one selected installation, sandbox success, and production 404, and until the settings list is exactly `AI_Bot_Trade_Gate_Sandbox` (`1476762352`), isolation stays unproven. Stage 2 waits for CTO acceptance. Issue #17 stays BLOCKED.
