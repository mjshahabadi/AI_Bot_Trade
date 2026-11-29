# Design inspections — INF-002-GATE-01

Runtime column for every row is NOT RUN. PASS means the inspection described below was actually performed on 2026-11-29.

## TC-DES-001

Expected: production `main` is still the authorized baseline, unprotected, with no ruleset, and the active API identity is the owner.

Actual:

- `git rev-parse origin/main` = `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`
- Branch object `protected=false`, commit sha the same baseline
- Protection endpoint HTTP 404, message `Branch not protected`
- `GET /rulesets` body `[]`
- `GET /rules/branches/main` body `[]`
- Collaborators: only `mjshahabadi` id 32020042, role admin
- `gh auth status`: keyring token for `mjshahabadi`, scopes `gist`, `read:org`, `repo`, `workflow` (token redacted)
- Actions permissions: enabled, allowed_actions all, sha_pinning_required false
- Environments: total_count 0

Inspection: PASS. Runtime: NOT RUN.

## TC-DES-002

Expected: developer-with-owner-credentials, prompt injection, key compromise, owner admin limit, and service integrity each map to a control and a residual risk.

Actual: `01_threat_model.md` rows T1, T5, T4, T1/T13, and T7/T12. No attack was launched.

Inspection: PASS. Runtime: NOT RUN.

## TC-DES-003

Expected: written protocols for CTO review and owner authorization that a later service can implement, with comments excluded.

Actual: documents 05, 06, and 07. A GitHub comment is specified as a non-event. Signatures are Ed25519 over a canonical binding. Two check names. No service is running, so the protocol was reviewed on paper, not executed.

Inspection: PASS. Runtime: NOT RUN.

## TC-DES-004

Expected: constraints taken from official docs or from read APIs available to this token.

Actual: document 09 cites the Checks API, ruleset `integration_id`, neutral/skipped success behavior, merge-queue organization gate, and Administration permission for ruleset writes. Live reads match TC-DES-001. `GET /user/installations` returned HTTP 403 because this token is not an App user token. That 403 was not treated as "no apps installed".

Inspection: PASS. Runtime: NOT RUN.

## TC-DES-005

Expected: a test design for stale success, revocation, and races, not a claim those tests passed.

Actual: SBX-005, SBX-006, SBX-008, SBX-009, SBX-011, and SBX-018 in document 11. All of those rows are NOT RUN.

Inspection: PASS. Runtime: NOT RUN.

## REG-DES-001

Expected: this work does not change production `main`, repository settings, issue #2's amended body, INF-001, or trading logic.

Actual before publish:

- Evidence is only on branch `evidence/issue-17-inf-002-gate-01`, created from the baseline.
- `proposed_ruleset_NOT_APPLIED.json` was not posted to the API.
- Issue #2 `updated_at` read as `2026-11-28T17:26:47Z`, label `status:blocked`.
- Issues #16, #18, and #19 were not edited. Their `updated_at` values were `2026-11-28T17:26:50Z`, `2026-11-28T17:26:25Z`, and `2026-11-28T17:26:27Z`.
- No file under `docs/requirements/REQ-INF-001.md`, `tests/inf-001/`, or trading sources is in the evidence diff.
- The dirty checkout at `C:\Project\ai_bot_trade` was not used as the commit worktree.

Post-push confirmation is a separate raw file added only after `git push` of this evidence branch, together with a fresh read of `origin/main` and the ruleset list.

Inspection before push: PASS. Runtime: NOT RUN.
