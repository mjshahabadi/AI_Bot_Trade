# F01 — Authenticated path from the GPT review to the signing service

## What was observed

On PR #15, GitHub stored reviews with `user.login=chatgpt-codex-connector[bot]`, `user.type=Bot`, `state=COMMENTED`, and a `commit_id`. The same pull request also has `COMMENTED` reviews by `mjshahabadi`. Raw identities are in `raw/pr15_connector_reviews.json`. Review bodies are not copied here.

ChatGPT Learn, "Review GitHub pull requests with Codex", fetched for this rework, describes the connector posting a standard GitHub review after `@codex review` or automatic review. It does not describe a detached signature, a JWS, a check run, or an approve/merge action. A third-party summary of the same product says the review posts comments and does not approve or merge. This design uses the official description and the PR #15 records. It does not add a capability from the third-party summary.

## Proof classes

| Class | Who can produce it today | What the service trusts it for |
|---|---|---|
| `gpt_cryptographic_signature` | Nobody documented, and nobody observed | Rejected. No transition accepts it. |
| `github_connector_review_record` | `chatgpt-codex-connector[bot]`, as stored by GitHub | Proves that GitHub attributes that review id to that bot on that commit id. Does not prove the prose is correct or unsteered. |
| `owner_attestation_of_recorded_connector_review` | The owner key | Proves the owner signed a statement that names one fetched review and accepts or rejects that record as the CTO decision. The statement's `not_a_gpt_signature` field is required and must be `true`. |
| `owner_merge_authorization` | A different owner signature payload | Proves merge consent for one binding. It cannot create the CTO fact. |

A chat transcript in Cursor or ChatGPT is not one of these classes. The service has no API that re-fetches that transcript.

## Path

1. The connector posts a review on the pull request. The service does not ask the connector for a signature, because that request would invent an API.
2. The service calls the pulls reviews API with its installation token and loads the review id it was given. It rejects the object unless `user.login` is `chatgpt-codex-connector[bot]`, `user.type` is `Bot`, and `commit_id` equals the current head commit id.
3. It hashes the exact review body bytes with SHA-256. That digest is `connector_review_sha256`. It is not a commit id.
4. The owner signs `owner_attestation_of_recorded_connector_review` containing that review id, that commit id, and that digest, with decision `ACCEPT_RECORDED_REVIEW` or `REJECT_RECORDED_REVIEW`.
5. The service verifies the owner signature, then fetches the review again. The second fetch must still match the signed id, commit id, login, type, and digest.
6. Only then, and only together with semantic evidence validation, may `cto-review-gate` be `success`.

The check output title is fixed text: `Owner attested a recorded Codex connector review. GPT cryptographic signature absent.`

## What this does not authenticate

The owner operates the ChatGPT account that drives the connector. A bot review therefore does not prove a second organization. It proves a GitHub App wrote a review that the owner then bound with a signature. Prompt injection can still shape the review prose. The prose is not parsed as allow or deny. The structured owner decision and the semantic validator are the allow and deny.

A comment by `mjshahabadi`, including a comment that quotes GPT, fails step 2.

## If OpenAI later ships a real signature

A future proof class can be added only after a response signature verifies under a published OpenAI key over the canonical binding bytes. Until that evidence exists, the state machine has no success edge labeled `gpt_cryptographic_signature`.
