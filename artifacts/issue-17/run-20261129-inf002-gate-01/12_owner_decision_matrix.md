# Owner decision matrix — INF-002-GATE-01

No row is executed. "Recommended" is the research recommendation, not an owner approval.

| ID | Decision | Options | Recommendation | Status |
|---|---|---|---|---|
| OD-01 | Where the review host runs | H1 existing isolated machine; H2 new small VPS; H0 same host as Cursor | H1 if it already exists, else H2. Never H0. | UNRESOLVED |
| OD-02 | Budget cap for host plus model API | Set a monthly ceiling, or defer the model and allow only manual dossier text hashed on the review host | Defer paid model until a ceiling is written. Manual hashed dossier still satisfies the protocol. Spend authorized by this ticket: 0. | UNRESOLVED |
| OD-03 | Stale success while the service is down | Accept the residual on the user-owned repo; or move the repo to an organization later to use merge queue | Accept the residual and keep #2 blocked until the owner writes that acceptance. Do not move the repo in #18. | UNRESOLVED |
| OD-04 | CTO key custody | Review host file, owner-only; not in GitHub, not in Cursor | Review host. Same person may hold it. | UNRESOLVED |
| OD-05 | Owner authorization lifetime | 1 hour, 4 hours, 24 hours | 4 hours, enforced only while the service is up | UNRESOLVED |
| OD-06 | One check context or two | Combined `cto-review-gate` only; or `cto-review-gate` plus `owner-merge-authorization` | Two contexts, same `integration_id`, so a CTO accept cannot merge alone | UNRESOLVED |
| OD-07 | Sandbox repository | Owner creates a new disposable public repo | Required before #19. Name not chosen here. | UNRESOLVED |
| OD-08 | When Cursor loses the current `repo`+`workflow` token | After SBX-013/014 pass, before any production ruleset | That order. Not during #17. | UNRESOLVED |
| OD-09 | `statuses:write` on the App | Grant now; grant only if sandbox UI refuses to pin the App | Grant only if #19 shows the pin requires it | UNRESOLVED |
| OD-11 | Model provider | None (manual dossier); or a named API under OD-02 | None until OD-02 is set | UNRESOLVED |
| OD-12 | Confirm two keys, one human, no second GitHub reviewer | Confirm CR-INF-002-001 operating model | Matches the approved architecture. Still needs an explicit owner confirmation that key custody in OD-04 is acceptable. | UNRESOLVED |

OD-10 is intentionally unused so later tickets do not collide with a renumbered decision.

Conversation resolution stays on because the approved #2 amendment already requires it. It is not reopened here.
