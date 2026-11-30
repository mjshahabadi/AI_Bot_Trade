# Security recovery result — BLOCKED, no token

UTC: 2026-11-30T04:53:01Z, repeated with distinct response files immediately afterward.
Contract: https://github.com/mjshahabadi/AI_Bot_Trade/issues/17#issuecomment-7269038504
Actor: App JWT for installation lookups. Owner OAuth only for the production ref comparison below. No installation token.

| Check | Expected | Actual |
|---|---|---|
| App ID | 5979469 | 5979469, `installations_count` 0 |
| Active installations | one selected installation | `GET /app/installations` = `[]` |
| Sandbox JWT `GET /repos/mjshahabadi/AI_Bot_Trade_Gate_Sandbox/installation` | 200, selected, this App | HTTP 404 Not Found |
| Production JWT `GET /repos/mjshahabadi/AI_Bot_Trade/installation` | 404, meaningful only after the sandbox control succeeds | HTTP 404 Not Found |
| Authenticated settings list | exactly `AI_Bot_Trade_Gate_Sandbox` | not collected; Cursor did not open the owner session |
| Scoped token `repository_ids=[1476762352]` | only after the checks above | not issued |
| Production main / rulesets | unchanged by this run | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`, rulesets 0, read with owner OAuth |

The production 404 is not evidence that production is excluded. The sandbox positive control also returned 404, and `installations_count` is 0. The settings page was not read because this contract reserves that page to the owner and forbids Cursor from using the owner session. Without that list, pre-token isolation is not proven.

No unrestricted token was issued. Stage 2 was not started. Issues #18 and #19 were not started. Production settings were not changed.

Issue #17 stays BLOCKED until the owner supplies the settings-list evidence, rotates the test key outside Cursor, and the CTO accepts the resulting isolation package.
