# Outage and merge enforcement — R3

`main` must not move while the review service is down. The authorized design does not meet that property. Saying that it does would repeat the r2 finding.

## What the fetched schema supports

Bypass actors are a field of one ruleset. They are not a field of one rule. A required-check ruleset can therefore have an empty `bypass_actors` array while a different ruleset carries an actor. The merge-async field `bypass_rules` is documented as bypassing rules the actor is permitted to bypass. This package treats per-ruleset evaluation as a reading of that sentence. Sandbox proof is NOT RUN. No enforcement is claimed.

The `update` rule says only bypass actors may update matching refs, and it requires `update_allows_fetch_and_merge`. The r2 sketch `{"type":"update"}` does not contain that required parameter. The R3 conditional object contains the parameter and is still not applicable.

The sync merge endpoint's fetched body does not list `bypass_rules`. The async merge endpoint does, default `false`. Neither endpoint is authorized, because both are Contents write.

`deletion` and `non_fast_forward` stay on the empty-bypass ruleset in both sketches, so a future bypass actor on the update ruleset is not also granted deletion or force-push by this document.

## Authorized behavior

1. Ruleset `protect-main-inf-002-gate-r3-checks`, `bypass_actors` empty, not posted.
2. Rules: `pull_request`, `required_status_checks`, `deletion`, `non_fast_forward`. No `update` rule.
3. The service does not call a merge endpoint.
4. A human merge of a commit that already has `success` remains possible while the service is down. That is `RESIDUAL-STALE-SUCCESS`. It is open. `OD-03` stays closed as a rejected choice: this residual is not accepted as the desired end state, and it is not described as solved.

## Conditional behavior `COND-SPLIT`

Blocked by `OD-APP-MERGE`. `applicable` is false.

1. The checks ruleset above keeps `bypass_actors` empty. The App is not on that list, so a later `bypass_rules=true` is not a design permission to skip required checks. Whether GitHub honors that split is sandbox case SBX-SPLIT-BYPASS, BLOCKED by OD-07, not PASS.
2. A second ruleset contains only `update`, with `update_allows_fetch_and_merge=false`. Its only bypass actor is the App, `actor_type=Integration`, `bypass_mode=pull_request`, `actor_id=null` until a real positive App id exists. `actor_id` 0 is not a placeholder this design will post.
3. If an owner amendment later allows Contents write, the client calls merge-async with `sha` set to the validated head and `bypass_rules=false`. A `true` value is a failed review of that future ticket.
4. While that service is stopped, humans who are not bypass actors on the update ruleset cannot update `main` only if GitHub enforces the posted update rule. That sentence is not a current guarantee.

Sandbox enforcement is BLOCKED. OD-07, the sandbox repository name, is unresolved, and this ticket forbids provisioning. SBX-SPLIT-BYPASS, SBX-ACTOR-ZERO, SBX-OMIT-INTEGRATION, SBX-OUT-HUMAN, and SBX-UPDATE-LOCK are therefore not PASS. If a later disposable repository shows that a write-token human can merge a green pull request while only the empty-bypass checks ruleset is active, that result confirms `RESIDUAL-STALE-SUCCESS` and still does not authorize production.
