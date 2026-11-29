# Official GitHub capability research — INF-002-GATE-01

| Field | Value |
|---|---|
| Fetched | 2026-11-29 |
| Method | GitHub docs pages plus read-only REST calls on `mjshahabadi/AI_Bot_Trade` |
| Runtime enforcement | NOT RUN |

Quotes below are from the pages fetched on that date. Behavior GitHub documents and behavior a ruleset actually enforces are separated. Only #19 may turn a documented enforcement claim into a tested result.

## Repository under inspection

| Fact | Evidence |
|---|---|
| Public user-owned repo, default branch `main` | `raw/api_repo_redacted.json` |
| `main` SHA `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`, `protected=false` | `raw/api_branch_main_redacted.json` |
| Branch protection GET HTTP 404 `Branch not protected` | `raw/api_main_protection_get.txt` |
| Rulesets `[]` and rules for `main` `[]` | `raw/api_rulesets_get.txt`, `raw/api_rules_branches_main_get.txt` |
| One collaborator, `mjshahabadi`, role admin | `raw/api_collaborators_redacted.json` |
| Actions enabled, `allowed_actions=all`, `sha_pinning_required=false` | `raw/api_actions_permissions.json` |
| Environments `total_count=0` | `raw/api_environments.json` |
| `GET /user/installations` HTTP 403 because this token is not a GitHub App user token | Recorded in TC-DES-004. Not proof that zero Apps exist. |

## Checks are App-only

Source: [REST API endpoints for check runs](https://docs.github.com/en/rest/checks/runs), fetched 2026-11-29.

> Write permission for the REST API to interact with checks is only available to GitHub Apps. OAuth apps and authenticated users can view check runs and check suites, but they are not able to create them.

Create check run requires `head_sha`. There is no expiry parameter. Conclusion enum includes `neutral` and `skipped`. "You cannot change a check run conclusion to stale, only GitHub can set this."

Users with push access can create commit statuses (`error`, `failure`, `pending`, `success`) via [commit statuses](https://docs.github.com/en/rest/commits/statuses). A status is not a check run. The context string can still collide with a check name.

## Required checks and app source

Source: [Available rules for rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets) and [About protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches).

- Any person or integration with write permission can set the state of any status check.
- A required check can name an App as the expected source. A status set by anyone else does not allow the merge.
- REST ruleset parameter `integration_id` is "The optional integration ID that this status check must originate from." `strict_required_status_checks_policy` requires the PR to be tested with the latest code.
- Strict mode is the "require branches to be up to date" behavior. Loose mode allows a green head to merge into a moved base.

Source: [Troubleshooting required status checks](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks).

- Successful required outcomes are `success`, `skipped`, and `neutral`.
- If a check and a commit status share a name, both must pass when that name is required.
- A workflow skipped because of a commit message stays pending and blocks. A job skipped by a conditional reports success.
- Up-to-date PRs that pass checks can be merged locally and pushed, unless another rule blocks the push. The pull-request rule is what blocks that direct push. `Restrict updates` with an empty bypass list would block every push, including a legitimate merge, and is not part of the proposed ruleset.

## Head SHA, test merge, and same SHA across PRs

The Checks API attaches a run to `head_sha`, not to a pull request id. Troubleshooting distinguishes "checks for the merge commit" from "checks for the latest head commit". The service must record which SHA the sandbox merge box actually evaluates.

[Require a pull request](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets) also says that other open PRs whose head branch points at the same commit and that have pending or rejected reviews can block a merge. With `required_approving_review_count=0` this native review interaction is not our binding. The service binding in document 07 is still required because check conclusions are per SHA.

Copilot unattributed PRs require one extra approval only when the ruleset requires at least one approval. Zero required approvals makes that extra demand inactive. The proposed ruleset uses zero so a solo owner is not pushed back into a second-human review.

## Merge queue is not available here

Source: GitHub docs reusable `data/reusables/gated-features/merge-queue.md` on `github/docs` main, fetched 2026-11-29:

> Pull request merge queues are available in any public repository owned by an organization, or in private repositories owned by organizations using GitHub Enterprise Cloud.

This repository is owned by the user `mjshahabadi`, not by an organization. Merge queue is therefore not a control we can turn on without an ownership change. Where merge queue does exist, GitHub builds a temporary SHA and waits for required checks on that SHA, which would fail closed if the publisher is down. That property is documented and unused.

## Administration permission

Source: [Permissions required for fine-grained personal access tokens](https://docs.github.com/en/rest/authentication/permissions-required-for-fine-grained-personal-access-tokens).

`POST`, `PUT`, and `DELETE` of repository rulesets require repository Administration write. A later `cursor-dev` token omits that permission. This ticket did not create that token and did not attempt the write.

## Webhook timing

GitHub expects a webhook handler to acknowledge quickly (best-practice guidance is a fast 2xx, with the documented delivery timeout on the order of 10 seconds). The design acks, then evaluates. A slow model call must not be inside the webhook HTTP response. That is an implementation constraint for #18, not a service to provision now.

## Limits that change the design

| Platform fact | Design consequence |
|---|---|
| No check TTL | Expiry is a new `failure` check written by a live service, or it does not happen |
| `neutral` and `skipped` count as success | Publisher must not use them to mean "fail closed" |
| Checks bind to SHA, not PR | Unique-PR rule and fail-all when a second PR shares the head |
| User-owned repo cannot use merge queue | Stale success during outage is a residual risk, OD-03 |
| App source pin is optional in the API | Production ruleset must set `integration_id`; omitting it leaves T2 open |
| Owner can edit rulesets | Documented ultimate admin trust; credential split only removes that power from Cursor |
