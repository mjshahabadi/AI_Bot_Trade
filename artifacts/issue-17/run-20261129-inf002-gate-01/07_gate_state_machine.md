# Gate state machine — INF-002-GATE-01

Fail closed: every state except `BOTH_GREEN` publishes no `success`, or publishes `failure`. `neutral` and `skipped` are not states of this machine.

```mermaid
stateDiagram-v2
  [*] --> ABSENT
  ABSENT --> EVALUATING: signed webhook or rerequest
  EVALUATING --> FAILED: bad signature, wrong repo, injection-only request
  EVALUATING --> BLOCKED_BINDING: zero or multiple open main PRs, base mismatch, head behind
  EVALUATING --> DOSSIER_READY: manifest checks done
  EVALUATING --> DOSSIER_BLOCKED: model or manifest unavailable
  DOSSIER_BLOCKED --> EVALUATING: service recovers and event is still current
  DOSSIER_READY --> CTO_ACCEPTED: valid ACCEPT attestation
  DOSSIER_READY --> FAILED: REJECT or bad attestation
  CTO_ACCEPTED --> OWNER_AUTHORIZED: valid unexpired owner signature
  CTO_ACCEPTED --> FAILED: owner revoke or attestation no longer matches
  OWNER_AUTHORIZED --> BOTH_GREEN: both check writes succeeded for this binding
  BOTH_GREEN --> FAILED: expiry, revoke, second PR, base change, reconciler saw stale success
  BOTH_GREEN --> SUPERSEDED: new head SHA
  BLOCKED_BINDING --> EVALUATING: binding becomes unique and current
  FAILED --> EVALUATING: new evaluation, no cached success
  SUPERSEDED --> ABSENT: new SHA has no check yet
```

## Check output by state

| State | `cto-review-gate` | `owner-merge-authorization` |
|---|---|---|
| ABSENT | unpublished | unpublished |
| EVALUATING / DOSSIER_READY / DOSSIER_BLOCKED | `failure` or unpublished, never success | unpublished or `failure` |
| CTO_ACCEPTED | `success` only if document 05 rules hold | `failure` until owner signature |
| OWNER_AUTHORIZED / BOTH_GREEN | `success` | `success` |
| FAILED / BLOCKED_BINDING | `failure` | `failure` |
| SUPERSEDED | no success on the new SHA | no success on the new SHA |

GitHub merges only when both required contexts are successful on the SHA it evaluates, the strict up-to-date rule passes, and the pull-request rule passes. `BOTH_GREEN` on an old SHA does not apply to a new SHA.

## Same SHA, two pull requests

One context on one SHA has one latest conclusion. The machine therefore refuses `BOTH_GREEN` whenever two open PRs into `main` share `head_sha`. The transition is `BOTH_GREEN → FAILED` for that SHA. Closing the extra PR returns the state to `EVALUATING`, which requires fresh signatures if the binding PR number changed.

## Outage

| Situation | New SHA | SHA that is already BOTH_GREEN | Service action after recovery |
|---|---|---|---|
| Service down before success | Merge blocked; required check missing | Not this row | Evaluate; do not invent a skipped success |
| Service down after success, before expiry | Not this row | GitHub still shows success; merge remains possible | Recompute; publish `failure` if expired, revoked, or base moved |
| Service up, clock past `expires_at` | No success | Publish `failure` | Stay failed until a new owner signature |

There is no transition that reads a previous `success` and copies it forward. Recovery always re-evaluates.

## Races

The publisher holds a per-SHA lock. Each write carries a monotonic `gate_epoch` in `external_id` and in the check output. After every write, the publisher reads back the latest check run. If the latest `external_id` is older than the epoch just computed, it writes `failure` unless the latest payload still matches current state and is `success` for a still-valid binding. A late success from an earlier epoch is overwritten with `failure`.

## Explicit non-transitions

- Comment posted → no state change.
- Model returns the word approve → no state change beyond storing dossier bytes.
- `skip-checks: true` → ignored; evaluation still runs.
- Copy of a successful check onto another SHA or another repository → rejected by binding fields.
