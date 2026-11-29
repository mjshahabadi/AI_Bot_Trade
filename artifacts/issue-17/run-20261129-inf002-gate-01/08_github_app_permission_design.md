# GitHub App permission design — INF-002-GATE-01

| Field | Value |
|---|---|
| Proposed App slug | `ai-bot-trade-cto-gate` (name only; App not created) |
| Installation | One sandbox repo for #19, then production repo only after acceptance |
| User authorization | Disabled. Installation token only. No OAuth callback on the Cursor host. |

## Repository permissions

| Permission | Level | Reason |
|---|---|---|
| Checks | Read and write | Create and update the two check runs. Official requirement for `POST /repos/{owner}/{repo}/check-runs`. |
| Contents | Read-only | Fetch blobs and commits. No write, so the App cannot push `main`. |
| Pull requests | Read-only | Read PR head, base, and number. No write, so the App cannot submit an approving review or edit the PR. |
| Metadata | Read-only | Mandatory App metadata. |
| Commit statuses | No access at creation | Success is a check run, not a commit status. See the UI caveat below. |
| Issues | No access | Comments are not an authentication channel. |
| Administration | No access | App cannot edit rulesets. |
| Workflows | No access | App cannot change Actions. |
| Secrets | No access | App cannot read Actions secrets. |
| Members / organization | None | User-owned repository; no org permissions. |

Webhook secret is a separate HMAC key, stored only on the review host.

Subscribed events: `pull_request`, `check_run`, `check_suite`.

The App homepage and webhook URL point at the review host. They are not configured in this ticket.

## Ruleset source pin

Both required contexts use the same numeric GitHub App id once #19 has observed `check_run.app.id`:

- context `cto-review-gate`, `integration_id` = that App id
- context `owner-merge-authorization`, `integration_id` = that App id

Until an App exists, the id is unknown. The placeholder in `proposed_ruleset_NOT_APPLIED.json` is `0` and means "do not apply".

## Statuses permission caveat

The ruleset documentation says an expected-source App must be installed with `statuses:write`, must have submitted a check recently, and must already be associated with the required check before the UI will offer it. The Checks API itself needs `checks:write`, not `statuses:write`.

#19 decides this with evidence:

- Try to pin `integration_id` with Checks write only.
- If the product refuses, add Commit statuses write, record the raw error, and keep the service code from calling `POST /statuses/{sha}`.
- Do not grant that permission on a guess in production.

A stolen key that also has `statuses:write` can publish a commit status as the same App. That is the same compromise as a forged check run, not a new trust boundary.

## What the developer token must still be unable to do

Even with Contents write, the developer token must not be able to create a check run (users cannot) and must not be able to change `integration_id` (no Administration). Forging a commit status of the same name is expected to be possible and must be shown not to satisfy the pin. Those three outcomes are sandbox tests, not claims of a drill already run.
