# R3-F01 through R3-F04

Reviewed package: `9a950db66bf12ba799aca0a8bb0231cff3debd56`. The R3 tree is unchanged. This directory is the correction. Baseline `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`.

| Finding | Expected | Actual | Result class |
|---|---|---|---|
| R3-F01 | Do not treat an acknowledgment digest as authentication. Reject unknown fields, wrong types, case variants, and a dismissed review. Separate eligibility from success. Inspect PR #15. | `Get-CtoGate` returns `ELIGIBLE_UNAUTHENTICATED` at most. A caller flag `signature_verified=true` does not produce `CHECK_SUCCESS`. V01–V12 passed locally. PR #15 capability is `NOT_DEMONSTRATED` in `raw/pr15_connector_capability.json`. Real signature verification is named as #18 work and was not implemented. | Local fixture PASS. Platform feasibility NOT DEMONSTRATED. Production acceptance UNVERIFIED. |
| R3-F02 | Reject a missing, null, or string exit code, duplicate gates and artifacts, a manifest head that disagrees with the fetched binding, and a malformed digest. Git failure fails closed. NUL-delimited `--no-renames` diff. Rename out of source, case-sensitive paths, and a manifest committed into the tested source are failures. | S01–S12 and G01 passed locally. `execution_proof` stays `NOT_PROVEN`. | Local fixture PASS. Not production acceptance. |
| R3-F03 | A response string does not become `CONSUMED` or `MERGE_REJECTED` without a confirmation read of merge parents. Do not read the base from the branch tip. Freeze `MERGE_UNCONFIRMED` and a queued response after outage. | M01 stays `AWAITING_CONFIRMATION`. M05 reaches `CONSUMED` only when parents match, even if the branch tip differs. M02, M03, M04, M06, M07, M08, M09 passed locally. This model is conditional and is not the authorized no-merge service. | Local fixture PASS. Sandbox BLOCKED. Not a production grant. |
| R3-F04 | The previous 48 rows are not independent verification. Provide a batch verifier, inventory-to-manifest comparison, and fixture provenance. Do not call independent verification PASS. | `inspections/provenance.txt` records the script SHA-256 and `independent_verification=NOT_DONE`. `tools/Verify-GitBlobSha256Batch.ps1` hashes a bounded slice. Developer recompute is recorded only after it runs and is not an independent PASS. | Independent verification NOT DONE. |

No acceptance criterion of #17 is PASS.
