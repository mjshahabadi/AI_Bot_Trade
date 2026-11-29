# ADR-INF-002-GATE-01 — Isolated CTO review gate

| Field | Value |
|---|---|
| Status | Proposed for CTO review. Not deployed. |
| Issue | #17 |
| Supersedes | Phase A requirement for a second human GitHub approver, already replaced by CR-INF-002-001 (#16) |
| Baseline | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` |

## Context

`main` is unprotected. The only collaborator is `mjshahabadi`. Phase A correctly stopped native self-approval. The Product Owner then approved a different architecture: a dedicated GitHub App, an independent CTO review service, an app-bound required check, credential isolation, and owner authorization bound to the exact snapshot. Native approval count is zero only after that gate is proven. This ADR chooses how those pieces fit together. It does not create them.

## Decision

Use all three of the following, and do not collapse them into one button:

1. A dedicated GitHub App publishes two check runs, `cto-review-gate` and `owner-merge-authorization`, both pinned by `integration_id`.
2. An independent review service, outside the Cursor workspace, fetches git from GitHub, checks evidence manifests, and may call a model API. The model writes a dossier. It does not publish `success`.
3. Two offline signatures from keys that never enter the developer plane:
   - CTO attestation covers the dossier hash and the snapshot binding.
   - Owner merge authorization covers the same binding and the CTO attestation id, and it expires by a service-side clock.

The ruleset on `main` requires a pull request, both checks from that App, strict up-to-date, conversation resolution, no force-push, no deletion, and no bypass actor. `required_approving_review_count` is 0. `require_last_push_approval` is false. Those two settings are what remove the second-human prerequisite without turning comments into approval.

## Options compared

### Option R — Owner-controlled approval relay

The owner presses a button and the service posts `success`. No separate dossier and no CTO signature.

Rejected as the sole control. CR-IR-05 says automated review must not silently replace CTO acceptance, and owner authorization is a separate act. A relay keeps the App binding but deletes the technical review. The same human may operate both keys; the protocol still requires two signatures over a dossier hash so a merge click cannot skip the review record.

### Option M — Model auto-approval

The service posts `success` when the model returns an approve string.

Rejected. Pull request text is an injection channel. Official platform behavior would then enforce the injected decision.

### Option H — Second human approving review

Rejected as the target architecture. It remains impossible with one GitHub user, and #16 already removed it as the prerequisite. This ADR must not reintroduce it.

### Option A — App check plus model dossier plus CTO attestation plus owner signature

Selected. It matches #16 and the amended #2 contract. Comments are display-only.

## Consequences

- #18 implements the service and the App publisher. It does not protect production `main`.
- #19 runs the sandbox cases in document 11 on a disposable repository.
- #2 stays blocked until #19 evidence is accepted and the owner has removed the admin-capable token from the Cursor host.
- Merge queue cannot close the stale-success-during-outage hole on this user-owned repository. That residual risk is OD-03, not a hidden assumption.
- The App never receives Contents write, Administration, or pull-request write, so it is not a second merge button.

## Non-decisions

No vendor account, no App, no key, no ruleset, and no spend are created by accepting this ADR. Owner decisions in document 12 stay unresolved.
