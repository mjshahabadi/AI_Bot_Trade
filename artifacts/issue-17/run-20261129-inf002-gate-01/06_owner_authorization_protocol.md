# Owner authorization protocol — INF-002-GATE-01

| Field | Value |
|---|---|
| Document | PROTO-OWNER-INF-002-GATE-01 |
| Check context | `owner-merge-authorization` |
| Distinct from | CTO attestation, GitHub approving review, merge button |

## Purpose

CTO acceptance says the snapshot passed the technical gate. Owner authorization says that exact snapshot may be merged. Neither one is inferred from the other. The GitHub merge button remains a third, later act, and the ruleset allows it only when both checks are successful and the branch is up to date.

## Canonical authorization

Same binding object as document 05. Additional canonical object:

```json
{
  "alg": "Ed25519",
  "authorization_id": "own-uuid",
  "binding_sha256": "same-as-cto-binding",
  "cto_attestation_id": "cto-uuid",
  "decision": "AUTHORIZE_MERGE",
  "expires_at": "2026-11-29T04:00:00Z",
  "issued_at": "2026-11-29T00:00:00Z",
  "key_id": "owner-merge-1",
  "nonce": "128-bit-hex"
}
```

`decision` is only `AUTHORIZE_MERGE`. There is no silent default. `expires_at` is enforced by the service clock. Proposed lifetime is 4 hours (OD-05, unresolved). GitHub will not expire the check by itself.

## Publish rule for `success`

- Owner signature verifies under `owner-merge-1`.
- `cto_attestation_id` refers to a stored ACCEPT attestation for the same `binding_sha256`.
- `expires_at` is in the future at publish time.
- The unique-PR and up-to-date checks from document 05 still hold.
- Conclusion written is `success`.

If the CTO attestation is missing or REJECT, this check is `failure` even if the owner key signs. The owner key cannot mint technical acceptance.

## Expiry and revocation

While the service is up, a scheduler publishes a new check run with conclusion `failure` on the same name and `head_sha` when `expires_at` passes, when the owner submits a revocation object signed by the same key, or when base SHA changes. The revocation object is the authorization object with `decision` value `REVOKE`.

While the service is down, GitHub keeps the last `success`. This protocol does not pretend otherwise. See T7 and OD-03.

## What the owner is not asked to do

The owner is not asked to add a second GitHub account, to approve their own pull request with the native review UI, or to type a secret into a pull request comment. The signing operation happens on the review host or on an owner-only console that the Cursor workspace cannot read.
