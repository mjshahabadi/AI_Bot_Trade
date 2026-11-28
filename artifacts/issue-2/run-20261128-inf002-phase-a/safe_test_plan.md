# INF-002 — Safe validation procedures (Phase B execution; Phase A design only)

All probes are non-destructive to `main`. Local `git push --dry-run` alone is **not** proof of server-side enforcement.

| Test ID | Objective | Safe procedure | Expected | Forbidden |
|---|---|---|---|---|
| TC-INF-002-A | Inspect main ruleset / protection | After activation: GET `/rulesets`, GET `/branches/main/protection`, GET `/rules/branches/main`. Archive raw JSON. | PR required; ≥1 approving review; force-push/deletion blocked; no unauthorized bypass | Mutating settings during the test itself |
| TC-INF-002-B | Unauthorized direct push rejected | Prefer **policy inspection** proving direct push to `main` is denied for the actor. Optional: push a disposable SHA to a **non-main** ref only to prove auth works, then confirm server-side rule denies update of `refs/heads/main` without PR (e.g., create PR-based path). If equivalent proof cannot be obtained without mutating main, record **UNVERIFIED**. | Rejection / policy equivalent; `main` SHA unchanged | Any successful unauthorized write to `main` |
| TC-INF-002-C | Independent review required | Open **isolated harmless PR** into `main` authored by Cursor identity; attempt merge without independent APPROVED review; confirm blocked. Ensure reviewer login ≠ author. | Merge blocked without eligible independent APPROVED review; COMMENTED insufficient | Counting COMMENTED as APPROVED; self-approval |
| TC-INF-002-D | Force-push and deletion prohibited | **Policy inspection only** of rules (`non_fast_forward`, `deletion` / `allow_force_pushes=false`, `allow_deletions=false`). | Policy shows force-push and deletion prohibited | `git push --force` to `main` (destructive) |
| TC-INF-002-E | Stale approval dismissed | On isolated PR: obtain independent APPROVED review; push a new reviewable commit; confirm prior approval is stale/dismissed and merge remains blocked until re-approval. | Stale approval invalidated | Merging the test PR |
| TC-INF-002-F | Bypass / admin applicability | Inspect `bypass_actors` / `enforce_admins`. Confirm no unauthorized bypass. Where supported, verify admins cannot silently bypass required PR+review. | No unauthorized bypass; admin enforcement as designed | Adding temporary admin bypass to pass a test |
| TC-INF-002-G | Happy-path merge eligibility | Isolated harmless PR with eligible independent APPROVED review and applicable checks (none required today) becomes merge-eligible. | Merge-eligible per GitHub | Merging without separate Product Owner + GPT CTO authorization |
| REG-INF-002-1 | No unintended mutation | Before/after compare `origin/main` SHA; governance paths unchanged; no trading sources introduced. | `main` SHA unchanged by probes; governance/trading freeze intact | Pushing to `main`; editing INF-001 / trading logic |

## Phase A status of tests

All TC-INF-002-A..G and REG-INF-002-1: **NOT RUN** (activation not authorized). Design complete.
