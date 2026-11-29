# REST excerpts used by R3

Fetched 2026-11-29 from GitHub docs rendered for `apiVersion=2022-11-28`. These are quotations for the design. They are not a sandbox result and they do not show that a ruleset is enforced on this repository.

## Ruleset create body

Source: https://docs.github.com/en/rest/repos/rules?apiVersion=2022-11-28

- `bypass_actors`: "The actors that can bypass the rules in this ruleset."
- `actor_id`: "The ID of the actor that can bypass a ruleset. Required for Integration, RepositoryRole, Team, and User actor types." Type: integer or null.
- `actor_type` enum includes `Integration`. `OrganizationAdmin` "is not applicable for personal repositories."
- `bypass_mode` enum: `always`, `pull_request`, `exempt`. Default `always`. "`pull_request` means that an actor can only bypass rules on pull requests." "`pull_request` is only applicable to branch rulesets."
- `update`: "Only allow users with bypass permission to update matching refs." Parameter `update_allows_fetch_and_merge` is required. The documented meaning of that boolean is "Branch can pull changes from its upstream repository."
- `deletion`: "Only allow users with bypass permissions to delete matching refs."
- `pull_request`: "Require all commits be made to a non-target branch and submitted via a pull request before they can be merged."
- `non_fast_forward`: "Prevent users with push access from force pushing to refs."
- `required_status_checks`: "Choose which status checks must pass before the ref is updated."
- `integration_id`: "The optional integration ID that this status check must originate from."
- `strict_required_status_checks_policy` is required.

The fetched schema does not define a per-rule bypass list. Bypass actors belong to the ruleset. Two rulesets are therefore the schema shape that can put a bypass actor on one group of rules and on none of another. This package does not claim GitHub evaluates `bypass_rules` that way until a sandbox records it.

`actor_id` 0 is an integer. The fetched page does not say the API rejects 0. R3 preflight rejects 0 before a request body is built. Posting that negative to GitHub is BLOCKED by OD-07 and the no-provision rule. It is not PASS.

## Merge endpoints

Source: https://docs.github.com/en/rest/pulls/pulls?apiVersion=2022-11-28

`PUT /repos/{owner}/{repo}/pulls/{pull_number}/merge` documents body fields `commit_title`, `commit_message`, `sha`, and `merge_method`. The fetched page does not list `bypass_rules` on that request. Response 409 is "Conflict if sha was provided and pull request head did not match."

`PUT /repos/{owner}/{repo}/pulls/{pull_number}/merge-async` documents `bypass_rules` (boolean, default `false`): "Whether to bypass repository rules that the authenticated actor is permitted to bypass." It also documents `sha`. Response 202 means the request was accepted to run in the background. A timeout after 202 is not a definitive rejection.

## App permission classification

Source: https://docs.github.com/en/rest/authentication/permissions-required-for-github-apps?apiVersion=2022-11-28

Under repository permissions for "Contents", both of these are listed as `write` for installation tokens:

- `PUT /repos/{owner}/{repo}/pulls/{pull_number}/merge`
- `PUT /repos/{owner}/{repo}/pulls/{pull_number}/merge-async`

The approved #2 amendment still says the App has no contents write and no merge write. R3 does not select either endpoint.
