# CTO review protocol — R3

R2 let `ACCEPT_RECORDED_REVIEW` stand in for a parsed verdict. That decision is withdrawn. The owner acknowledgment cannot substitute for technical acceptance.

## Pinned connector identity

Read-only `GET /users/chatgpt-codex-connector%5Bbot%5D` on 2026-11-29 returned:

| Field | Value |
|---|---|
| login | `chatgpt-codex-connector[bot]` |
| id | `199175422` |
| node_id | `BOT_kgDOC98s_g` |
| type | `Bot` |

Raw response: `raw/api_connector_bot_identity.json`. Login alone is not the pin. `id`, `node_id`, `login`, and `type` must all match. This is a GitHub user record. It is not an OpenAI signature. `gpt_cryptographic_signature` still has no success edge.

PR #15 identity rows in the r2 raw file do not include review bodies. This package does not claim those bodies contain a `cto-verdict-v1` block. Parsing those bodies was not run.

## Structured verdict

The service reads the review body GitHub returns. It accepts exactly one fenced JSON object whose `schema` is `cto-verdict-v1`. Zero objects, two objects, a duplicate key, a missing field, a non-40-hex commit id, or a `verdict` outside `ACCEPT`, `REJECT`, and `INCONCLUSIVE` is ambiguous and fails.

The object binds `repo_id`, `repo_full_name`, `pr_number`, `head_commit_id`, `base_commit_id`, `policy_version`, `evidence_publication_commit_id`, and `tested_source_commit_id`. Each value must equal the binding the service fetched or pinned from the trusted policy commit. The review `commit_id` must equal the pull request head.

`REJECT` and `INCONCLUSIVE` fail even when the owner acknowledges the review. Prose outside the object is not a verdict.

## Owner acknowledgment

The only accepted owner decision for this check is `ACKNOWLEDGE`. The payload names `review_id` and `review_sha256`. `review_sha256` is SHA-256 of the exact review body bytes the service just fetched. The payload has no `verdict` field. `ACCEPT_RECORDED_REVIEW` fails.

`cto-review-gate` may be `success` only when the parsed verdict is `ACCEPT`, the identity pin matches, the binding matches, and the owner acknowledgment matches that same body. Either fact alone is a failure. The check title is `Structured connector verdict ACCEPT. Owner acknowledgment is not the verdict. GPT cryptographic signature absent.`

The owner merge signature remains a second check. It cannot create the CTO fact.

## Fixture coverage

`tools/Invoke-GateDesignFixtures.ps1` executed VR-001 through VR-012. Negative verdict plus owner consent, missing verdict, two verdicts, inconclusive verdict, wrong user id, wrong node id, edited-body digest, wrong head binding, withdrawn owner decision, and an owner payload that carries its own verdict all returned `FAIL`. VR-009 returned `SUCCESS_ELIGIBLE` only for the local fixture. That is not a GitHub check and not runtime acceptance.
