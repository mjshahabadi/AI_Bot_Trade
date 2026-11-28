# INF-002 Phase A — Deployment order and rollback (NOT APPLIED)

## Deployment order (Phase B only, after CTO READY)

1. **Prerequisite — Independent reviewer**
   - Product Owner adds a distinct GitHub user (not the PR author identity used by Cursor) as repository collaborator with permission sufficient for an approving review to count (Write or Maintain; Admin discouraged for routine review).
   - Verify the account can open an APPROVED review on a disposable non-main branch PR.
   - Record login, permission role, and that COMMENTED ≠ APPROVED.
2. **Prerequisite — Recheck baseline**
   - `git fetch origin main` and confirm SHA still matches authorized baseline or report drift.
3. **Apply protection (choose one mechanism)**
   - Preferred: create repository ruleset `protect-main-inf-002` exactly as in `proposed_main_protection.json`.
   - Alternate: classic branch protection PUT body in the same file.
   - Do **not** enable nonexistent required status checks.
   - Do **not** enable CODEOWNERS until identities are verified.
4. **Inspect**
   - GET rulesets / GET branch protection / GET rules/branches/main and archive evidence.
5. **Safe validation**
   - Execute TC-INF-002-A..G and REG-INF-002-1 per `safe_test_plan.md`.
   - Do not merge any test PR without separate Product Owner + GPT CTO authorization.
6. **Handoff**
   - Publish evidence; leave Issue #2 for GPT CTO acceptance. Do not mark DONE.

## Rollback plan (owner-approved only)

Trigger: misconfiguration blocks legitimate authorized workflow, or emergency hotfix path required.

1. Product Owner explicitly authorizes rollback in Issue #2 comment (UTC timestamp + actor).
2. Disable or delete ruleset `protect-main-inf-002` **or** DELETE classic `/branches/main/protection`.
3. Archive before/after API snapshots (SHA256 of published blobs).
4. Restore intended protection only via a new authorized change; do **not** leave main unprotected longer than the emergency window.
5. Never use “temporary bypass for convenience” as standing policy.
6. Cursor must not silently weaken approval count, dismiss-stale, or admin enforcement.

## Explicit non-actions this phase

- No ruleset created.
- No branch protection PUT/DELETE.
- No collaborator invitations sent by Cursor.
- No PR opened or merged.
- No push to `main`.
