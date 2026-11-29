# ADR-INF-002-GATE-01-R2

| Field | Value |
|---|---|
| Status | Proposed. Supersedes ADR text in r1. Not deployed. |
| Retained | One dedicated GitHub App. Check contexts `cto-review-gate` and `owner-merge-authorization`. |
| Baseline | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` |
| Object format | `sha1` (`git rev-parse --show-object-format` on 2026-11-29) |

## Decision

The gate has four separate facts, and none of them is inferred from another:

1. Deterministic semantic evidence validation of the PR head, performed by the review service from blobs it fetched. Hash equality is necessary and never sufficient.
2. A GitHub review object authored by `chatgpt-codex-connector[bot]` on that exact commit id. The service fetches it from the GitHub API. This is authentication of the connector's GitHub App identity. It is not an OpenAI signature.
3. An owner attestation whose `proof_class` is `owner_attestation_of_recorded_connector_review`. The owner key signs the review id and the review-body digest. The check text states that a GPT cryptographic signature is absent.
4. A second owner signature, `owner-merge-authorization`, over the same binding, consumed once at merge time.

The App is the only ruleset bypass actor, with `bypass_mode=pull_request`. The ruleset also restricts updates. The service calls the merge API with the validated head commit id and `bypass_rules=false`. A green check is an audit record. It is not the merge decision.

Native approving-review count stays 0. A second human GitHub account is not required.

## What r1 claimed that this ADR withdraws

R1 treated two Ed25519 keys held by one owner as CTO authentication and owner authorization. F01 is correct: those two keys do not authenticate GPT. R1 also left a stale `success` check mergeable by a human during a total outage and asked the owner to accept that as OD-03. This ADR withdraws that acceptance. The outage behavior is "no merge", provided the ruleset is the one in `proposed_ruleset_NOT_APPLIED.json` and the sandbox later proves it.

## Permission tension

The amended #2 text says the App has no contents write and no merge write. `PUT /repos/{owner}/{repo}/pulls/{pull_number}/merge` is documented under Contents write for a GitHub App. Merge-time enforcement needs that permission, and it needs the App on the bypass list. That is OD-APP-MERGE. #18 does not start until the owner records that choice. This research does not edit #2.

## Rejected options

| Option | Why it is not the decision |
|---|---|
| Owner relay with no stored connector review | The service cannot tell a chat paraphrase from a review. There is no object to re-fetch. |
| Parsing a connector comment as a GPT signature | Official Codex review documentation says the connector posts a review comment and does not approve or merge. This repository's PR #15 reviews by `chatgpt-codex-connector[bot]` are `COMMENTED` only. No signature field exists. |
| Model auto-approval | The model is not a signer. |
| Leaving a durable `success` for humans to merge | That is the stale-success hole. |
| Merge queue as the current control | Official gate: public organization repositories, or private repositories on GitHub Enterprise Cloud. This repository is owned by the user `mjshahabadi`. |
| Classic "restrict who can push" | Documented for organization-owned repositories. Admins can always push under that classic rule. |
