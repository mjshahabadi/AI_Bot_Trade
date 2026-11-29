## INF-002-GATE-01-SBX isolation hold — BLOCKED

Authenticated read-only discovery at 2026-11-29T17:12:41Z. No installation token was issued in this run. Stage 2 was not started. #18 and #19 were not started.

| Check | Expected | Actual |
|---|---|---|
| App ID | 5979469 | 5979469, `installations_count` 0 |
| repository_selection | selected | no active installation |
| Authorized repositories | {1476762352} | empty |
| Production access | none | no active installation, so the allow-list is not proven |
| Token issued to discover scope | no | no |

`GET /app/installations` returned `[]`. `GET /user/installations` with the current owner token returned HTTP 403 because that token is not a user-to-server token for this App. Official repository enumeration requires either an installation token (`GET /installation/repositories`) or an App user-to-server token. The exact set cannot be established before a token. Per comment 7259454180, no token was issued.

Production read at the same time: `main` `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`, rulesets `[]`, branch protection HTTP 404. Unchanged `main` is not treated as proof that the removed installations had no other effect.

SBX-SEC-001 and SBX-SEC-002 evidence is preserved on `evidence/issue-17-inf-002-gate-01` at `f92f08e04015bf5b2a6de4d4f206bff4931b48e4`:

- SBX-SEC-001: installation 187168444, `repository_selection=all`, deleted HTTP 204 before an installation token.
- SBX-SEC-002: installation 187179125, `repository_selection=selected`, the installation repository list returned only production `1468659318`. An installation token was minted for that list call. No production contents, ruleset, or merge call was made. The installation was deleted HTTP 204.

`GET /app/hook` returned HTTP 401. No webhook delivery record was retrieved. No private key or client secret is in the evidence tree. The test key was not rotated here.

Result: BLOCKED. OD-SANDBOX-B is not accepted and Stage 2 remains NOT RUN.
