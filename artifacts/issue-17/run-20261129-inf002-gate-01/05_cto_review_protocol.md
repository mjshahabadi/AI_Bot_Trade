# Authenticated CTO review protocol — INF-002-GATE-01

| Field | Value |
|---|---|
| Document | PROTO-CTO-INF-002-GATE-01 |
| Check context | `cto-review-gate` |
| Channel | Ed25519 signature verified by the review service |
| Not a channel | GitHub issue comment, PR review comment, PR body, commit message, model JSON |

## Roles

The review service builds a dossier. The CTO operator reads it and signs one attestation. The model does not sign. Cursor does not sign. A GitHub comment is not a signature even when the author is `mjshahabadi` or a GPT connector.

The same person may hold the CTO key and the owner key. The keys differ, and the owner protocol in document 06 cannot run until a CTO attestation id exists. That preserves CR-IR-05 without a second GitHub user.

## Snapshot binding

Canonical JSON, UTF-8, keys sorted lexicographically, separators comma and colon with no extra space:

```json
{
  "base_ref": "refs/heads/main",
  "base_sha": "64-lowercase-hex",
  "dossier_sha256": "64-lowercase-hex",
  "head_sha": "64-lowercase-hex",
  "merge_base_sha": "64-lowercase-hex",
  "policy_version": "git-sha-of-review-service-policy",
  "pr_number": 1,
  "repo_full_name": "mjshahabadi/AI_Bot_Trade",
  "repo_id": 1468659318
}
```

`dossier_sha256` is SHA-256 of the exact dossier bytes the operator reviewed. The dossier lists evidence manifest hashes fetched by the service from GitHub blobs, the model findings, and the policy version. It is data. It is not executable.

## Attestation

```json
{
  "alg": "Ed25519",
  "attestation_id": "cto-uuid",
  "binding_sha256": "sha256-of-canonical-binding-bytes",
  "decision": "ACCEPT",
  "issued_at": "2026-11-29T00:00:00Z",
  "key_id": "cto-attest-1",
  "nonce": "128-bit-hex"
}
```

`decision` is `ACCEPT` or `REJECT`. The signature covers the canonical bytes of this object plus the raw binding bytes already hashed into `binding_sha256`. The service stores the signature and the public key id. `REJECT` forces check conclusion `failure`. Missing, unknown key, bad signature, replayed nonce, or binding mismatch forces `failure` or leaves the check absent. It never forces `success`.

## When the service may publish `cto-review-gate=success`

All of these are true:

- Webhook signature valid, or the evaluation was started by a signed operator request, and the repository id is the installed repository.
- Head, base, and merge-base were read from the GitHub API after the event, not copied from the pull request body.
- Exactly one open pull request targets `main` at that `head_sha`. Any second open PR with the same head forces `failure` for this SHA.
- `base_sha` in the attestation equals the current base SHA, and the head is not behind `main` (strict rule).
- Deterministic manifest check passed: listed blob hashes match blobs fetched from GitHub. No PR file was executed.
- Attestation verifies, `decision=ACCEPT`, nonce unused, `binding_sha256` matches.
- Policy version equals the policy pinned on the review host.

Otherwise the conclusion is `failure`, or the check stays unpublished. `neutral` and `skipped` are forbidden outputs because GitHub treats both as successful required checks (document 09).

## Dossier generation

The model call, if the owner funds one under OD-02 and OD-11, receives PR text as untrusted data delimited from the fixed policy prompt. The service discards any model field named approve, success, or tool call. The only hash that can later appear in a signature is the hash of the stored dossier. If the model is unavailable, the state stays `DOSSIER_BLOCKED`. Outage does not reuse an older success on a different binding, and it does not create a new success.

## Rerequest

`check_run` action `rerequested` recomputes from current git and stored signatures. It does not replay the previous conclusion.
