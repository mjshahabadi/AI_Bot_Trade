# Semantic evidence validation — R3

Hash equality is necessary for `PASS_SEMANTIC` and never sufficient. `PASS_SEMANTIC` does not mean the tests ran. The validator sets `execution_proof` to `NOT_PROVEN` on every result, including a semantic pass. Independent validation remains the structured CTO verdict plus a later sandbox. Neither is produced by this hash function.

## Two commit ids

| Field | Meaning |
|---|---|
| `tested_source_commit_id` | Commit whose source tree the manifest claims was executed. |
| `evidence_publication_commit_id` | Commit that contains the evidence files. |
| `head_commit_id` | Pull request head fetched by the service. It must equal `evidence_publication_commit_id`. |

Setting `tested_source_commit_id` equal to the head is not required and is not proof. Evidence is often committed after the run, so those ids may differ.

## Source-tree equivalence

The service runs `git diff --name-only <tested_source_commit_id> <head_commit_id>` on objects it fetched. Every path must be empty or start with a prefix on the external policy allowlist `evidence_only_paths`. A source path outside that list is source drift and the verdict is `FAIL`. The allowlist is read from the trusted policy commit `policy_version`. The pull request does not supply it.

## Policy mapping

The same external policy lists required test ids, the exact test ids that cover each requirement id, required quality-gate ids, and required artifact paths. A `PASS` row whose test id is not in the policy is forged coverage and fails. A requirement is covered only when every mapped test id is present once and `PASS`. A manifest statement that a requirement is covered does not override a missing or failing mapped test.

## Other semantic rules

Result keys remain `test_id`, `status`, `exit_code`, `requirement_ids`. `status` is `PASS` or `FAIL`. `PASS` requires `exit_code` 0. `FAIL` requires a non-zero `exit_code`. Any `FAIL` fails the manifest. `blocking_findings` must be empty. Every required quality gate must be `PASS`. Artifact bytes are the git blob bytes at the publication commit. Their SHA-256 must equal `git_blob_sha256`. Provenance fields `runner_host`, `utc_start`, and `utc_end` must be present and are non-probative: filling them in does not change `execution_proof`.

Hashes are compared only after the semantic rules. A matching digest with any semantic failure stays `FAIL`.

## Fixtures

SEM-001 through SEM-011 were executed locally. SEM-006 and SEM-011 returned `PASS_SEMANTIC|NOT_PROVEN`. Source drift, forged coverage, publication mismatch, digest mismatch, failing tests, and missing tests returned `FAIL|NOT_PROVEN`. GitHub runtime remains NOT RUN.
