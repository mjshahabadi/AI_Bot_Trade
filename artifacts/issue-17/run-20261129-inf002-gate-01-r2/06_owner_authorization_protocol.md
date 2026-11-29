# Owner merge authorization — r2

This signature is not the CTO proof. It references a stored `owner_attestation_of_recorded_connector_review` id and the binding. `proof_class` is `owner_merge_authorization`.

Required keys: `schema` = `owner-merge-v2`, `authorization_id`, `nonce`, `binding_sha256`, `cto_attestation_id`, `decision`, `expires_at`, `issued_at`, `key_id`, `not_a_gpt_signature`.

`decision` is `AUTHORIZE_MERGE` or `REVOKE`. `not_a_gpt_signature` must be `true`. `key_id` is `owner-merge-1`, distinct in purpose from `owner-attest-review-1` even if OD-04 later says one human holds both private keys. One signature cannot satisfy both check names.

The service publishes `owner-merge-authorization=success` only inside the merge lock, after `RESERVED`, and in the same operation as the merge call. If the merge HTTP call fails, it publishes `failure` and follows the nonce rules in document 12. A success check without a following merge attempt is not a resting state.

Expiry is enforced by the service clock at reservation time. GitHub does not enforce `expires_at`. Proposed lifetime remains 4 hours under OD-05.
