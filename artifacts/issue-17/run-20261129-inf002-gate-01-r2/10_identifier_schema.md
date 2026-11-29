# Canonical identifiers and serialization — F03

## Two different identifiers

| Name | Algorithm | Length | Matches |
|---|---|---|---|
| `commit_id` | Git object id for this repository | 40 lowercase hex digits | `git rev-parse` of a commit. Object format observed: `sha1`. |
| `git_blob_sha256` | SHA-256 of `git cat-file blob <id>` bytes | 64 lowercase hex digits | Evidence file bytes stored in git |
| `evidence_sha256` | SHA-256 of an exact byte string named in the field | 64 lowercase hex digits | Review body, dossier, or canonical JSON |

A 64-character value is never accepted in `head_commit_id`, `base_commit_id`, `merge_base_commit_id`, `tested_commit_id`, or `review_commit_id`. A 40-character value is never accepted as a SHA-256 digest.

The baseline commit id is `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`. That string is 40 hex digits. R1's examples that called the head "64-lowercase-hex" are withdrawn.

Uppercase hex, mixed case, `sha1:` prefixes, and surrounding whitespace fail validation.

## Canonical JSON

The signed payload is UTF-8 with no BOM. Object keys are sorted by Unicode code point. Separators are a single comma and a single colon, with no space. No trailing newline is inside the hashed bytes. Integers have no leading zeros. The only booleans are `true` and `false`. Duplicate keys are rejected. Unknown keys are rejected. Strings are JSON strings. Commit ids and digests are lowercase.

`binding_sha256` is SHA-256 of those canonical binding bytes. The signature is Ed25519 over the canonical attestation bytes, and those bytes include `binding_sha256`. Verifiers recompute both hashes. They do not accept a client-supplied hash they did not recompute.

## Binding, schema gate-binding-v2

```json
{"base_commit_id":"d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd","base_ref":"refs/heads/main","head_commit_id":"d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd","merge_base_commit_id":"d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd","policy_version":"40-lowercase-hex-commit-id-of-policy","pr_number":17,"repo_full_name":"mjshahabadi/AI_Bot_Trade","repo_id":1468659318,"schema":"gate-binding-v2"}
```

The example repeats one real commit id so the width is obvious. A real pull request uses the fetched head, base, and merge-base. `policy_version` is a commit id in the review-service policy repository, not a SHA-256 digest.
