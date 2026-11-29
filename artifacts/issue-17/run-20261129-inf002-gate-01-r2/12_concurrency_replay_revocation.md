# Concurrency, replay, and revocation — F06

## The interval

- t0: GitHub has accepted `success` for one or both check names on a head commit id.
- t1: the service records revocation, expiry, or a binding change.
- t2: GitHub shows a newer `failure` for those names.

Between t0 and t2 the check color is stale. The following table says what is still guaranteed.

| Property | Guaranteed in this design | Authority |
|---|---|---|
| A developer token that is not the App cannot merge during (t0, t2) | Yes, once restrict-updates is active and that token's user is not a bypass actor | GitHub ruleset. Not yet executed. SBX-RACE-DEV. |
| The service merges during (t0, t2) because the check is still green | No. The merge function does not read the check conclusion. | Service control flow. SBX-RACE-REVOKE. |
| A revoked nonce can be replayed into a second merge | No, after the nonce is `RESERVED` or `CONSUMED`. | Service store. |
| A replayed webhook restores `success` | No. Webhooks re-evaluate. They do not carry a conclusion the service copies. | Service. |
| The corrective `failure` is visible before any possible merge | No. t2 can lag t1. The design does not use t2 as the lock. | Do not claim this. |
| The owner cannot merge by editing the ruleset during the interval | No. | OD-ADMIN. |
| A stolen App key cannot merge with `bypass_rules=true` during the interval | No. | OD-APP-KEY. |

The corrective check is an audit correction. The merge lock is the control that covers the interval.

## Single-use authorization

The owner merge payload includes `authorization_id` and `nonce`. The store transitions are only:

`UNUSED -> RESERVED -> CONSUMED`

and

`UNUSED -> REVOKED`

`RESERVED -> UNUSED` is allowed only when the merge HTTP call fails and the git head is unchanged. Two workers use a compare-and-set on `UNUSED`. The loser gets `failure` and does not call merge. `CONSUMED` and `REVOKED` never return to `UNUSED`.

The merge request includes `sha` equal to `head_commit_id`. GitHub cancels the merge if the head moved. The service then revokes the reservation.

## Revocation

A revocation is an owner-signed object with `decision=REVOKE` and the same `authorization_id`. The handler sets `REVOKED`, publishes `failure` for both check names, and returns without calling merge. If a merge call is already in flight, the in-flight call has already passed the `RESERVED` transition; the handler does not start another. The in-flight call must re-read the nonce state immediately before the HTTP call and abort if the state is no longer `RESERVED` for that worker.

## Replay

Webhook delivery ids are stored. A repeated delivery id does not apply a stored success. The handler loads current git state and the nonce store. An old signed authorization presented again finds `CONSUMED` or `REVOKED` and publishes `failure`.

## Crash window

If the process dies after GitHub merges and before it marks `CONSUMED`, recovery reads the pull request state. A merged pull request for that head commit id becomes `CONSUMED`. If it is not merged, the reservation is released only when the authorization is unexpired and the binding still matches; otherwise it becomes `REVOKED`. Recovery never merges solely because a check is green.
