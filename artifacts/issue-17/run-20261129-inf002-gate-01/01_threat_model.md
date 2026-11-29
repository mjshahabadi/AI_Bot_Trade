# Threat model — INF-002-GATE-01

| Field | Value |
|---|---|
| Document | TM-INF-002-GATE-01 |
| Issue | #17 |
| Requirement | REQ-INF-002 / CR-INF-002-001 |
| Baseline | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` |
| Inspection | TC-DES-001, TC-DES-002 |
| Runtime attacks | NOT RUN |

This model describes the production gate that #18 may implement and #19 must try to break in a disposable repository. It does not activate protection on `mjshahabadi/AI_Bot_Trade`.

## Assets

| ID | Asset | Why it matters |
|---|---|---|
| A1 | `main` history of the production repository | Trading and governance code that must not change without a bound review |
| A2 | Ruleset / branch-protection configuration | The mechanical merge gate |
| A3 | GitHub App private key and webhook secret | Whoever holds these can publish the required check |
| A4 | CTO attestation signing key | Accepts the technical dossier for one exact snapshot |
| A5 | Owner merge-authorization signing key | Separate consent to merge that snapshot |
| A6 | Review-service policy version | The code that decides; must not be the pull request under test |
| A7 | Evidence manifests and audit log | What the CTO and owner actually signed |

## Actors

| Actor | Observed or assumed trust | Capability today (2026-11-29 inspection) |
|---|---|---|
| Product owner human | Ultimate admin. Not technically lockable out of repository settings. | Same GitHub user as below |
| Cursor development agent | Untrusted relative to the gate | Authenticated as `mjshahabadi` (id 32020042) with scopes `gist`, `read:org`, `repo`, `workflow` in the host keyring |
| GPT model called by the review service | Untrusted output. Useful as an analyst. | No production credential exists yet |
| CTO attestation operator | Trusted only through the attestation key, never through a GitHub comment | Same human may hold this key; that does not make a comment authentic |
| GitHub | Trusted for git object IDs, check-run storage, and ruleset enforcement | Public user-owned repository, `main` unprotected, rulesets `[]` |
| Pull request content | Untrusted data, including prompt injection | Any file, title, body, commit message, or comment |

A second human GitHub reviewer is not an actor in the target architecture. CR-INF-002-001 replaced that prerequisite.

## Trust boundaries

1. Developer plane: Cursor workspace, current owner token, feature branches, pull request text.
2. GitHub control plane: repository contents, rulesets, check runs, merge button.
3. Review-service plane: webhook verifier, git fetch via installation token, deterministic manifest checks, model call, signature verifier, check publisher.
4. Key ceremony plane: App private key, webhook secret, CTO key, owner key. Not stored in the developer plane.

Shared GitHub comments sit in the developer plane even when the account name is the owner. They are not boundary 3 or 4.

## Attack catalog

| ID | Attack | Control | Residual risk |
|---|---|---|---|
| T1 | Developer uses today's owner token to push `main`, edit a ruleset, or merge | Before production, replace the agent credential with a fine-grained token that has no Administration permission. Ruleset requires a pull request, blocks force-push and deletion, and has an empty bypass list. | The human owner can still change settings. A classic `repo` token, if left installed, can still administer the repo. |
| T2 | Developer forges commit status `cto-review-gate=success` | Ruleset pins `integration_id` to the dedicated App. Official docs: a status from any other person does not satisfy an app-sourced required check. | #19 must prove this on a sandbox. Docs also say `success`, `skipped`, and `neutral` all count as successful required checks, so the App must never publish `skipped` or `neutral`. |
| T3 | Developer creates a check run | Official Checks API: authenticated users and OAuth apps cannot create check runs. Only the App can. | A user-to-server token for that same App would be enough. The App must not issue a user token onto the developer host. |
| T4 | Stolen App private key | Key lives only on the review host. Owner deletes the key in GitHub and the ruleset then has no valid publisher. | Until revocation, the thief can publish `success`. Detection is audit-log review, not prevention. |
| T5 | Prompt injection in the PR, a file, or a comment tells the model to approve | Model output cannot set a check conclusion. The service treats repository text as data. Success requires a CTO signature over `dossier_sha256` and a distinct owner signature. | A human CTO can still be persuaded. The signature makes that a conscious act, not a comment parse. |
| T6 | Same head SHA opened as a second pull request, or reused after the base moves | Checks bind to `head_sha` only. Service allows `success` only for one open PR into `main` with recorded `base_sha`. A second open PR forces a new check conclusion `failure` on that SHA. Strict up-to-date ruleset blocks a behind PR. | Platform will not store two different conclusions for one context on one SHA. Fail-closed means both PRs go red until one is closed and re-authorized. #19 must prove a later `failure` replaces an earlier `success`. |
| T7 | Previously successful check during review-service outage | GitHub has no check-run TTL. A completed `success` stays successful while the service is down. | On this user-owned public repo, merge queue is not an available control (official gate: organization-owned public repo, or GHEC private). Stale success during a total outage remains mergeable. Owner decision OD-03. |
| T8 | Webhook replay or race posts an old success after revocation | Decisions recompute from current git and signature state. Delivery id is deduplicated. A replay cannot restore success after revocation. Writes are serialized per SHA; a stale success response is followed by `failure` if it does not match current state. | Concurrent HTTP calls can reorder at GitHub. #19 must show the reconciler wins. |
| T9 | Base drift with strict policy off | Design sets `strict_required_status_checks_policy=true`. Updating the branch creates a new head SHA with no success check. | If the owner later turns strict off, drift returns. That is an admin change (T1). |
| T10 | `skip-checks: true` or a skipped Actions job | Official troubleshooting: a workflow skipped by commit message stays pending and blocks a required check. A skipped Actions job is reported as success. The gate is not an Actions job. The service ignores skip trailers. | Sandbox must show a missing App check still blocks. Do not host the gate as a skippable workflow in this repository. |
| T11 | Compromise of one signing key | CTO key cannot satisfy the owner check, and owner key cannot satisfy the CTO check. | Same person holds both keys on the review host. Theft of that host is T4 plus both signatures. |
| T12 | Untrusted PR code runs inside the review service | Service fetches blobs and compares hashes. It does not compile or execute PR code. | #18 must keep compilers in a separate untrusted worker if a later ticket wants execution. |
| T13 | Impersonation by another App with the same check name | `integration_id` is the App id, not the display name. | Owner can retarget the ruleset. Empty bypass does not stop an admin edit. |
| T14 | Fork pull request with the production webhook | Installation is single-repo. Fork pushes do not create check suites in the parent (Checks API note). Service ignores events whose repository id is not the installed repo. | A fork is not `main`. Production ruleset is on `main` only. |

## Current exposure (inspection, not a drill)

The developer plane and the owner admin identity are the same token today. That is acceptable only while `main` stays unprotected and this ticket stays read-only. It is not acceptable at the moment #2 activates the ruleset. Credential split is a precondition recorded in document 04, not a change performed here.
