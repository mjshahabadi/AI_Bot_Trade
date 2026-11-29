# ADR-INF-002-GATE-01-R3

| Field | Value |
|---|---|
| Status | Proposed correction. Not deployed. |
| Supersedes | The r2 decision that the App is the bypass actor and the merge caller. |
| Preserved | R1 tree `artifacts/issue-17/run-20261129-inf002-gate-01/` and r2 tree `artifacts/issue-17/run-20261129-inf002-gate-01-r2/`. Neither tree is edited. |
| Baseline | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` |
| Enforcement claim | None. |

## Decision

The authorized design stays inside the #2 amendment recorded on 2026-11-28: the App has Checks write and Metadata, Contents, pull request, and Issues read as needed; it has no contents write, no administration permission, and no merge write; routine bypass is empty; there is no automatic merge.

Four facts stay separate:

1. Semantic evidence validation, which can return `PASS_SEMANTIC` and always returns `execution_proof=NOT_PROVEN`.
2. A structured `cto-verdict-v1` object parsed from the review body of the pinned connector identity. Only `verdict=ACCEPT` is technical acceptance. `REJECT`, `INCONCLUSIVE`, a missing block, and an ambiguous block are failures.
3. An owner `ACKNOWLEDGE` signature over that review id and the exact review-body digest. It cannot contain a verdict and it cannot turn a non-ACCEPT review into technical acceptance. `ACCEPT_RECORDED_REVIEW` is rejected.
4. A distinct owner merge authorization. It is not technical acceptance and it does not call the merge API in this authorized design.

The App publishes `cto-review-gate` and `owner-merge-authorization`. It does not merge. The authorized ruleset sketch has `bypass_actors` empty. It contains pull request, required status checks, deletion, and non-fast-forward rules. It does not contain the `update` rule. That rule, as documented, allows only bypass actors to update the ref, so an empty bypass list would lock `main`.

A human with write permission is the merge actor, and only through a pull request when GitHub reports the rules satisfied. This design does not claim that a previously successful check is unmergeable during an outage. That residual is `RESIDUAL-STALE-SUCCESS`. Closing it requires a later owner amendment. This ticket does not amend #2.

## Conditional design, not selected

`COND-SPLIT` is described in `09_outage_and_merge_enforcement.md` and `proposed_rulesets_NOT_APPLIED.json`. It is `applicable=false` and blocked by `OD-APP-MERGE`. It is not a grant of Contents write, not a bypass entry, and not an instruction for #18.

## What this ADR does not do

It does not create an App, a credential, a ruleset, or a pull request. It does not say #18 is ready. Native approving-review count stays undescribed as a production setting until a sandbox records the posted ruleset.
