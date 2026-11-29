# Outage and merge enforcement — F02

The property required during a total review-service outage is: `main` does not move. A green check left behind by the service is not permission to merge.

## Comparison

| Mechanism | What GitHub documents | Guarantee if the service is down | Residual | Available on this user-owned public repo |
|---|---|---|---|---|
| Durable required check, humans can merge | A previous `success` stays successful. There is no check TTL. `neutral` and `skipped` also count as success. | No. A human with write can merge the already-green SHA. | This is the r1 hole. Withdrawn. | Yes, and insufficient |
| Trusted merge-time authorization | Merge API takes `sha` and `bypass_rules` (default `false`). `sha` must match the head or the merge is cancelled. | Yes, if the only caller of the merge API is the service and it is down. | A stolen App key can call the API. | Yes, as the service's behavior |
| Restricted merge identity via ruleset | Restrict updates: only bypass actors can push. Bypass mode `pull_request` requires a pull request and lets that actor choose to bypass. Merge API `bypass_rules` defaults to false, so a normal merge still runs the rules. | Humans who are not bypass actors cannot push or merge, whether or not old checks are green. | The owner can edit the ruleset. A caller who sends `bypass_rules=true` skips rules the actor may bypass. | Yes. This is the selected GitHub enforcement. |
| Classic restrict-who-can-push | Documented for organization-owned repositories. People and apps with admin permission can always push. | Not a fit. | Admins remain pushers. | No |
| Merge queue | A queue entry is tested on a new merge-group SHA. The queue waits and can time out. Official availability: public repos owned by an organization, or private repos on GitHub Enterprise Cloud. | If the service is the reporter for the new SHA, a timeout fails the queue entry. The old head's green check is not the merge-group result. | Requires an ownership change. A ruleset editor can still disable it. | No, unless OD-ORG moves the repository |
| Required deployments | A deployment that already succeeded for a SHA can remain satisfied. | Same stale-success shape as a check, unless a new SHA is created. | Does not identify GPT. | Not selected |

## Selected pair

Use restricted merge identity and trusted merge-time authorization together.

1. Ruleset targets `refs/heads/main`.
2. Rule `update` is on, so only bypass actors can change the branch.
3. The only bypass actor is the gate App, `actor_type=Integration`, `bypass_mode=pull_request`. There is no admin role and no user on that list.
4. Required checks and the pull-request rule stay in the ruleset for any merge that does not explicitly bypass.
5. The service merges with `PUT /repos/{owner}/{repo}/pulls/{pull_number}/merge`, body `sha` set to the validated head commit id, `bypass_rules` set to `false`.
6. The service takes that action only after semantic validation, connector-review attestation, and a still-valid owner merge signature have been re-read inside the merge lock.
7. It does not merge because `cto-review-gate` is already green.

While the service process is stopped, it cannot perform step 5. Non-bypass identities cannot update `main` because of step 2. That is the outage guarantee. It does not depend on GitHub expiring the check.

## Residuals that are not the old stale-success acceptance

| Residual | Why it is outside the outage guarantee | Owner decision |
|---|---|---|
| The human owner disables or edits the ruleset from an admin session | Ruleset editors are not technically locked out | OD-ADMIN, must be explicitly accepted |
| Someone who holds the App private key sends `bypass_rules=true` | The API documents that flag for actors who are allowed to bypass | OD-APP-KEY. The production client must not contain a true value. Sandbox SBX-BYPASS-TRUE records that GitHub honors it. |
| Contents write on the App | The merge endpoint is documented under Contents write. The #2 amendment said no contents write. | OD-APP-MERGE, unresolved. #18 waits. |
| Repository moved to an organization so a merge queue exists | Real additional control, different ownership | OD-ORG, not required for this design |

Sandbox proof is mandatory before any production ruleset. If a write-token human can merge a green pull request while restrict-updates is active, this design is false and production stays blocked.
