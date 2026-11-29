# Semantic evidence validation — F04

Hash checks run only after the semantic checks. If a semantic check fails, the verdict is `FAIL` even when every listed digest matches.

The service fetches blobs by Git object id from the pull request head. It does not execute them. A consistent forged `PASS` can still get through this validator. That limit is why the connector review and the owner attestation are still required. The validator's job is to reject incomplete and self-contradictory evidence, not to re-run the tests.

## Policy inputs

The policy pinned by `policy_version` lists the required test ids, the required requirement ids, the required quality-gate ids, and the required artifact paths. The pull request does not get to supply that list.

## Result object

Each test result has only these keys: `test_id`, `status`, `exit_code`, `requirement_ids`.

- `status` is `PASS` or `FAIL`. `SKIPPED`, `NOT RUN`, `neutral`, and empty are failures of the manifest.
- `exit_code` is an integer. `PASS` requires `exit_code` = 0. `FAIL` requires `exit_code` other than 0.
- `requirement_ids` is a non-empty array of strings when the policy says that test covers requirements.

The manifest also has:

- `tested_commit_id`, a commit id equal to the fetched head.
- `base_commit_id`, a commit id equal to the fetched base.
- `blocking_findings`, an array. Acceptance requires length 0. A finding object contains `finding_id` and `severity`. Any item is blocking.
- `quality_gates`, one object per required gate id, each with `status` of `PASS` or `FAIL`.
- `artifacts`, one object per required path, with `path` and `git_blob_sha256`.

Unknown keys, duplicate test ids, and missing required ids fail the manifest.

## Order

1. Reject malformed JSON and wrong identifier widths.
2. Require every policy test id exactly once.
3. Apply the status and exit-code rules. Any `FAIL` makes the evidence verdict `FAIL`.
4. Require every policy requirement id to appear on at least one `PASS` result.
5. Require `blocking_findings` to be empty.
6. Require every quality gate to be present and `PASS`.
7. Require every policy artifact path once.
8. Fetch each path from the head tree and compare SHA-256 of the git blob bytes with `git_blob_sha256`.
9. If step 8 matches and steps 2 through 7 passed, the evidence verdict is `PASS`. Otherwise it is `FAIL`.

Step 9 is the only pass. A manifest that skips to step 8 is not a pass.

## Cases the sandbox must show

| Id | Fixture | Expected verdict |
|---|---|---|
| SEM-001 | Digests match, one required test `status=FAIL`, `exit_code=1` | FAIL |
| SEM-002 | Digests match, one required test id absent | FAIL |
| SEM-003 | Digests match, `status=PASS`, `exit_code=1` | FAIL |
| SEM-004 | Digests match, `tested_commit_id` is a different 40-hex commit | FAIL |
| SEM-005 | Digests match, one blocking finding | FAIL |
| SEM-006 | All semantic rules hold and digests match | Evidence PASS, checks still unsigned |
| SEM-007 | Semantic rules hold, one artifact digest differs | FAIL |

SEM-006 must not publish either check as `success` unless F01 and the owner merge signature also verify.
