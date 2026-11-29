# GitHub App permissions — r2

One App. Two check contexts: `cto-review-gate` and `owner-merge-authorization`. Both `integration_id` values are that App id after it exists. Placeholder `0` means do not apply.

| Permission | Level in this design | Note |
|---|---|---|
| Checks | Read and write | Publish the two contexts. Never publish `neutral` or `skipped`. |
| Contents | Read and write | Write is required because the documented merge endpoint sits under Contents write. This contradicts the current #2 sentence that forbids contents write. OD-APP-MERGE. |
| Pull requests | Read-only | The merge call is the Contents endpoint above. Pull-request write is not granted, so the App does not submit approving reviews. |
| Metadata | Read-only | Default. |
| Administration | None | The App does not edit the ruleset that names it. |
| Commit statuses | None unless SBX shows the pin UI requires it | Same caveat as r1. |

Installation is single repository. No user-to-server OAuth on the Cursor host. Webhook secret and private key stay on the review host.

Bypass list, if OD-APP-MERGE is accepted: this App only, `bypass_mode=pull_request`. The client hard-codes `bypass_rules=false`. A test or a build flag that sets `true` is a failed review of #18.

The App's merge call is the restricted execution identity. It is still one App, not a second product.
