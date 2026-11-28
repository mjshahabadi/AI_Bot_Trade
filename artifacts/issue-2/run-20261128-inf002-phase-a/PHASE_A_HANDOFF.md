# INF-002 — PHASE A DISCOVERY HANDOFF

| Field | Value |
|---|---|
| Issue | #2 |
| Task | INF-002 |
| Requirement | REQ-INF-002 (scoped Product Owner authorization 2026-11-28) |
| Rule | RULE-GOV-002 |
| Phase | A — read-only discovery & security design |
| Run ID | `run-20261128-inf002-phase-a` |
| Official issue status | **BLOCKED** (unchanged) |
| Mutation | **None** |

## 1. Actual repository SHA

- Authorized / `origin/main`: `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`
- Remote drift vs authorized baseline: **None**
- Local checkout `C:\Project\ai_bot_trade` remains behind on `6bb80fc…` with **preserved** user modifications (not fast-forwarded)

## 2. Administrative access: VERIFIED

- Authenticated account: `mjshahabadi` (User)
- Visibility: public; owner: `mjshahabadi`
- Effective permissions metadata: `admin=true` (also maintain/push/pull/triage)
- GitHub CLI: available; scopes include `repo` (token redacted in evidence)
- Protection GET `/branches/main/protection`: **HTTP 404** “Branch not protected” (readable; **not** 403)
- Rulesets GET: `[]` (HTTP 200)
- Rules on main GET: `[]`
- Actions permissions GET: succeeds (`enabled=true`)
- Admin API **write not exercised** (Phase A forbids mutation)

## 3. Independent reviewer: BLOCKED

- Collaborators: only `mjshahabadi` (admin)
- Teams: none
- CODEOWNERS: absent
- PR #15 history: `chatgpt-codex-connector` reviews were **COMMENTED** only; author/merger `mjshahabadi`
- Self-approval invalid; previously rejected HTTP 422
- No distinct eligible GitHub identity exists whose APPROVED review would count independently of the PR author
- **Do not** create artificial reviewer accounts

## 4. Supported protection controls (discovered)

| Control | Supported now | Notes |
|---|---|---|
| Classic branch protection API | Yes (endpoint readable) | Currently unprotected (404) |
| Repository rulesets API | Yes | Empty list |
| Require pull request + approving reviews | Yes (proposed) | Needs eligible reviewer |
| Dismiss stale reviews | Yes (proposed) | |
| Require last push approval | Yes (proposed; where compatible) | |
| Conversation resolution | Yes (proposed) | |
| Block force-push / deletion | Yes (proposed) | |
| Enforce admins / empty bypass | Yes (proposed) | |
| Required status checks | **Not proposed** | No validated merge-gate checks |
| CODEOWNERS | **Deferred** | No verified second identity |

## 5. Exact proposed configuration

See `proposed_main_protection.json` (ruleset preferred; classic alternate). **Not applied.**

## 6. Required Product Owner actions

1. Add a **distinct** GitHub user as collaborator with permission sufficient for an approving review to count (Write/Maintain).
2. Confirm that identity will be the independent technical approver path (separate from Cursor PR author; GPT CTO acceptance remains a separate governance gate).
3. Confirm Phase B authorization after reviewer verification evidence is attached.
4. Do **not** authorize activation while reviewer remains BLOCKED.

## 7. Rollback plan

See `deployment_order_and_rollback.md`. Owner-approved only; no standing bypass.

## 8. Safe test matrix

See `safe_test_plan.md` for TC-INF-002-A..G and REG-INF-002-1. All **NOT RUN** this phase.

## 9. Evidence links

Published on dedicated evidence branch after this package is committed (see Issue #2 comment).

## 10. Remaining blockers (G1)

1. **Independent eligible GitHub reviewer missing** — BLOCKED.
2. Activation / policy mutation not authorized until CTO confirms DoR complete.
3. Required CI checks intentionally omitted until real validated workflows exist.
4. CODEOWNERS deferred until valid identities exist.

INF-001 / Issue #14 / trading logic untouched. No push to main. No PR opened. Not READY / not APPROVED / not DONE.
