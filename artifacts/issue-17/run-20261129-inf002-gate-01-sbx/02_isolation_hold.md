# Isolation discovery under CTO security hold — BLOCKED

UTC: 2026-11-29T17:12:41Z
Actor: owner OAuth session `mjshahabadi` for production reads; App JWT for App metadata. No installation token was issued in this discovery.
Contract: https://github.com/mjshahabadi/AI_Bot_Trade/issues/17#issuecomment-7259454180

| Check | Expected | Actual | Status |
|---|---|---|---|
| App ID | 5979469 | 5979469, slug `abt-gate-sandbox-sbx`, `installations_count` 0 | App exists |
| repository_selection | selected | no active installation | MISSING |
| Authorized repository set | {1476762352} | empty | MISSING |
| Production repository included | no | no active installation | NOT PROVEN by an allow-list |
| Installation token issued this run | no | no | PASS |

`GET /app/installations` returned HTTP 200 and `[]`. `GET /user/installations` with the current owner token returned HTTP 403: the token is not a user-to-server token for this GitHub App.

Official enumeration of an installation's repositories is `GET /installation/repositories`, which requires an installation access token, or `GET /user/installations/{id}/repositories`, which requires a user-to-server token for the App. Neither can establish the set `{1476762352}` before a token. Per the hold, no token was issued to discover scope.

Production at the same time: `main` `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`, rulesets `[]`, branch protection HTTP 404. This comparison does not prove that the removed installations had no other effect.

`GET /app/hook` returned HTTP 401. No webhook delivery record was returned. The manifest requested an inactive hook. No private key or client secret is present in this evidence tree. Cursor did not rotate the test key.

SBX-SEC-001 and SBX-SEC-002 evidence is preserved. Stage 2 was not started. Issue #18 and #19 were not started.

Result: BLOCKED. Isolation is not proven.
