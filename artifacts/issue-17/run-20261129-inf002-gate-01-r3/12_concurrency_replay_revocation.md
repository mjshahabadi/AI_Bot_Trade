# Concurrency, replay, and revocation — R3

The authorized service does not call merge, so it does not enter these states. The table is normative for a future merge caller. #18 is not authorized to implement that caller while `OD-APP-MERGE` is unresolved. The r2 release from `RESERVED` back to `UNUSED` is withdrawn. No transition in this table returns to `UNUSED`.

## Linearization point

The linearization point is the successful compare-and-set `RESERVED -> DISPATCHED` in the nonce store. The service performs that compare-and-set only after it has re-read the head, the base, the parsed verdict, the owner authorization, and the revocation record. The compare-and-set happens before the merge HTTP write. The HTTP response is not the linearization point. A crash after the compare-and-set and before a parsed response is `DISPATCH_UNKNOWN`, not `UNUSED`.

One repository lock allows only one nonce to be `DISPATCHED` or `DISPATCH_UNKNOWN` at a time. A competing pull request stays at `RESERVED` or earlier and does not call merge.

## Transitions

| From | To | When |
|---|---|---|
| `UNUSED` | `RESERVED` | Binding, verdict, and owner authorization verify, and the nonce is unexpired. |
| `UNUSED` | `REVOKED` | Revocation arrives before reserve. |
| `RESERVED` | `REVOKED` | Revocation, base drift, head drift, or a non-ACCEPT verdict arrives before the linearization compare-and-set. |
| `RESERVED` | `DISPATCHED` | Linearization compare-and-set. |
| `DISPATCHED` | `CONSUMED` | Parsed merge success for that head, confirmed by a later read of the pull request. |
| `DISPATCHED` | `MERGE_REJECTED` | Parsed definitive rejection, pull request still unmerged, head unchanged. |
| `DISPATCHED` | `DISPATCH_UNKNOWN` | Timeout, connection loss, HTTP 5xx, truncated body, or crash before a parsed response. |
| `DISPATCH_UNKNOWN` | `CONSUMED` | Recovery reads a merged pull request for that head and the merge base is still the authorized base. |
| `DISPATCH_UNKNOWN` | `MERGE_REJECTED` | Recovery has a definitive rejection and the pull request is unmerged with the same head. |
| `DISPATCH_UNKNOWN` | `MERGE_UNCONFIRMED` | Recovery sees a merge whose base is not the authorized base. Terminal. No release and no success. |
| `CONSUMED`, `REVOKED`, `MERGE_REJECTED` | terminal | No release and no second merge call. |

Revocation after `DISPATCHED` or `DISPATCH_UNKNOWN` sets a revoke-requested flag and does not change the state, does not release the nonce, and does not start a second call. An unclear recovery observation leaves `DISPATCH_UNKNOWN`.

`MERGE_REJECTED` is terminal for that nonce. A new merge requires a new owner authorization id. Replaying a consumed or revoked authorization publishes `failure`.

Webhook delivery ids are stored. A repeated delivery id does not copy a stored success. The handler loads current git state and the nonce store.

## Unknown HTTP outcomes

Definitive success is a parsed body with `merged=true` and a matching sha, plus a confirming read. Definitive rejection is a parsed 405, 409, or 422 whose following read shows the pull request unmerged and the head unchanged. Merge-async HTTP 202 is not success and not rejection; it is `DISPATCH_UNKNOWN` until the result read returns a terminal status. Timeouts and 5xx are unknown. Unknown outcomes do not return the nonce to `UNUSED` and do not retry the merge from this nonce.

## Base drift and same-head pull requests

If the fetched base no longer equals the authorized base at linearization, the nonce moves `RESERVED -> REVOKED` and no HTTP call is made. If the base changes after dispatch, recovery must not mark `CONSUMED` and must not return the nonce to `UNUSED`. The state is `MERGE_UNCONFIRMED`. Two open pull requests with the same head both fail closed; the service does not choose one of them by check color.

## Fixtures

TR-001 through TR-009 executed locally. Timeout followed by an observed server merge on the same base became `CONSUMED` with one call. The same timeout followed by a merge on a different base became `MERGE_UNCONFIRMED` with one call. Revoke-before made no call. Revoke-after left the in-flight outcome unknown and did not release. Base drift before linearization made no call. Crash recovery stayed `DISPATCH_UNKNOWN`. A definitive local rejection became `MERGE_REJECTED`, not `UNUSED`. A second pull request did not linearize while another nonce was `DISPATCHED`. These fixtures do not open a network socket. GitHub race tests remain NOT RUN.
