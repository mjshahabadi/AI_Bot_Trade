# Gate state machine — r2

```mermaid
stateDiagram-v2
  [*] --> CLOSED
  CLOSED --> EVALUATING: webhook or operator request
  EVALUATING --> CLOSED: bad repo, bad signature, or proof class gpt_cryptographic_signature
  EVALUATING --> EVIDENCE_FAIL: semantic validator returns FAIL
  EVALUATING --> REVIEW_BOUND: evidence PASS and connector review re-fetched
  REVIEW_BOUND --> CTO_ATTESTED: owner attestation matches the fetched review
  CTO_ATTESTED --> MERGE_RESERVED: owner merge signature verifies and nonce moves UNUSED to RESERVED
  MERGE_RESERVED --> MERGED: merge API returns success with bypass_rules false
  MERGE_RESERVED --> CLOSED: merge API fails, or nonce re-read is not RESERVED
  EVIDENCE_FAIL --> CLOSED
  MERGED --> [*]
```

`CLOSED` publishes `failure`, or leaves the check unpublished. It never publishes `neutral` or `skipped`.

There is no state in which a human is expected to press Merge. `MERGE_RESERVED` is held by the service. The check color during `REVIEW_BOUND` may already be `success` for `cto-review-gate` and `failure` for the owner check. That combination still does not allow a non-bypass user to update `main`.

Outage from any state before `MERGED` stays there. No timer promotes a state to `MERGED`.
