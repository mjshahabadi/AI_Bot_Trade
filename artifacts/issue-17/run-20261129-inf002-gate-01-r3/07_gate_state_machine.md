# Gate state machine — R3

## Authorized machine

```mermaid
stateDiagram-v2
  [*] --> CLOSED
  CLOSED --> EVALUATING: webhook or operator request
  EVALUATING --> CLOSED: bad identity, missing or non-ACCEPT verdict, bad owner acknowledgment
  EVALUATING --> EVIDENCE_FAIL: semantic validator returns FAIL
  EVALUATING --> CHECKS_PUBLISHED: verdict ACCEPT and semantic result PASS_SEMANTIC and owner acknowledgment matches
  CHECKS_PUBLISHED --> CLOSED: head, base, verdict, or authorization changes
  EVIDENCE_FAIL --> CLOSED
```

`CLOSED` publishes `failure` or leaves the check unpublished. It never publishes `neutral` or `skipped`. `CHECKS_PUBLISHED` is an audit record. It is not a merge. There is no `MERGED` state in the authorized machine. `execution_proof` remains `NOT_PROVEN`.

From any state, an outage does not create a merge. It also does not make an already green commit unmergeable by a human. That gap is `RESIDUAL-STALE-SUCCESS`.

## Conditional machine

This machine is specified so the withdrawn `RESERVED -> UNUSED` edge is not copied. It is not authorized.

```mermaid
stateDiagram-v2
  [*] --> RESERVED: future merge caller only
  RESERVED --> REVOKED: revoke, base drift, or non-ACCEPT verdict
  RESERVED --> DISPATCHED: linearization compare-and-set
  DISPATCHED --> CONSUMED: parsed and confirmed merge
  DISPATCHED --> MERGE_REJECTED: definitive rejection
  DISPATCHED --> DISPATCH_UNKNOWN: timeout, 5xx, or crash
  DISPATCH_UNKNOWN --> CONSUMED: recovery observes merge on the authorized base
  DISPATCH_UNKNOWN --> MERGE_UNCONFIRMED: recovery observes merge on a different base
  DISPATCH_UNKNOWN --> MERGE_REJECTED: recovery observes definitive rejection
```

No edge returns to `UNUSED`. No timer promotes a state to `CONSUMED`.
