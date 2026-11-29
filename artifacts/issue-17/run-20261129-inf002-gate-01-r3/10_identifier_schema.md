# Identifier schema — R3

R2 identifier widths remain in force and are not restated as a new algorithm. Commit ids are 40 lowercase hex digits. SHA-256 digests are 64 lowercase hex digits. A digest is never stored in a commit-id field.

R3 adds these commit-id fields, each 40 lowercase hex digits:

| Field | Role |
|---|---|
| `tested_source_commit_id` | Source tree the manifest claims was executed. |
| `evidence_publication_commit_id` | Commit that contains the evidence blobs. |
| `head_commit_id` | Fetched pull request head. Must equal the publication id when the evidence under review is the pull request head. |

`policy_version` remains a 40-hex commit id in the trusted policy repository, not a SHA-256 digest.

`execution_proof` is the literal string `NOT_PROVEN` from the semantic validator. It is not a digest and not a commit id.
