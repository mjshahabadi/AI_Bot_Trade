# Test matrix — R3

Local rows were executed by `tools/Invoke-GateDesignFixtures.ps1` on this host. Their results are in `inspections/fixture_results.csv`. A local PASS is a design-fixture result. It is not a GitHub enforcement result.

| Id | Class | Expected | Executed |
|---|---|---|---|
| VR-001 | Negative verdict plus owner ACKNOWLEDGE | FAIL | Local PASS |
| VR-002 | Missing structured verdict plus owner ACKNOWLEDGE | FAIL | Local PASS |
| VR-003 | Two structured verdicts | FAIL | Local PASS |
| VR-004 | INCONCLUSIVE plus owner ACKNOWLEDGE | FAIL | Local PASS |
| VR-005 | Spoofed user id | FAIL | Local PASS |
| VR-006 | Edited review body versus signed digest | FAIL | Local PASS |
| VR-007 | Wrong node id | FAIL | Local PASS |
| VR-008 | Verdict head does not match the binding | FAIL | Local PASS |
| VR-009 | ACCEPT, pin match, owner ACKNOWLEDGE, digest match | SUCCESS_ELIGIBLE | Local PASS |
| VR-010 | Owner decision ACCEPT_RECORDED_REVIEW | FAIL | Local PASS |
| VR-011 | Owner payload carries a verdict | FAIL | Local PASS |
| VR-012 | Verdict enum outside the allowed set | FAIL | Local PASS |
| TR-001 | Timeout after the server has merged | CONSUMED, one call | Local PASS |
| TR-002 | Revoke before linearization | REVOKED, no call | Local PASS |
| TR-003 | Revoke after dispatch, unknown HTTP | DISPATCH_UNKNOWN, one call | Local PASS |
| TR-004 | Base drift before linearization | REVOKED, no call | Local PASS |
| TR-005 | Crash after linearization, unclear recovery | DISPATCH_UNKNOWN, no local call | Local PASS |
| TR-006 | HTTP unknown and unclear recovery | DISPATCH_UNKNOWN, not UNUSED | Local PASS |
| TR-007 | Definitive rejection | MERGE_REJECTED, not UNUSED | Local PASS |
| TR-008 | Competing pull request while another is DISPATCHED | stays RESERVED, no call | Local PASS |
| TR-009 | Timeout, then recovery sees a merge on a different base | MERGE_UNCONFIRMED, one call, not UNUSED | Local PASS |
| SEM-001 | Failing test with matching digest shape | FAIL and NOT_PROVEN | Local PASS |
| SEM-002 | Missing required test | FAIL and NOT_PROVEN | Local PASS |
| SEM-003 | PASS with non-zero exit code | FAIL and NOT_PROVEN | Local PASS |
| SEM-004 | Publication commit differs from head | FAIL and NOT_PROVEN | Local PASS |
| SEM-005 | Blocking finding | FAIL and NOT_PROVEN | Local PASS |
| SEM-006 | Semantic rules hold | PASS_SEMANTIC and NOT_PROVEN | Local PASS |
| SEM-007 | Digest mismatch | FAIL and NOT_PROVEN | Local PASS |
| SEM-008 | Source path outside the allowlist | FAIL and NOT_PROVEN | Local PASS |
| SEM-009 | PASS for a test id outside the policy | FAIL and NOT_PROVEN | Local PASS |
| SEM-010 | Mapped test is FAIL | FAIL and NOT_PROVEN | Local PASS |
| SEM-011 | Diff path on the evidence allowlist | PASS_SEMANTIC and NOT_PROVEN | Local PASS |
| SEM-012 | Manifest allowlist would permit a source path the external policy rejects | FAIL and NOT_PROVEN | Local PASS |
| SEM-013 | Path `evidence/../src/EA.mq5` | FAIL and NOT_PROVEN | Local PASS |
| SCH-001 .. SCH-008 | Ruleset sketch preflight | Empty checks bypass, null actor id, no contents write, update parameter present, both rulesets inapplicable, no integration id 0, posture NOT_APPLICABLE | Local PASS |
| SCH-N1 .. SCH-N5 | Negative sketches: actor id 0, bypass on the checks ruleset, combined bypass, missing update parameter, integration id 0 | REJECT | Local PASS |
| GIT-001 | Temporary git repository, evidence-only diff then source drift | ALLOW_ONLY and DRIFT_DETECTED | Local PASS |

## Not run

| Id | Expected when a disposable repository exists | Status |
|---|---|---|
| SBX-SPLIT-BYPASS | App `bypass_rules=true` still cannot skip the checks ruleset whose bypass list is empty | BLOCKED. OD-07 is unresolved and this ticket forbids provisioning. Not PASS. |
| SBX-ACTOR-ZERO | Posting `actor_id` 0 is recorded and not assumed to fail | BLOCKED by OD-07. Not PASS. |
| SBX-OMIT-INTEGRATION | A check from another app is rejected only when `integration_id` is set | BLOCKED by OD-07. Not PASS. |
| SBX-OUT-HUMAN | Service stopped, old check green, human merge under the authorized ruleset | BLOCKED by OD-07. The design expects this may succeed and would confirm the residual, not close it. Not PASS. |
| SBX-UPDATE-LOCK | Update rule with an empty bypass list rejects every update, including a valid pull request | BLOCKED by OD-07. Not PASS. |
| SBX-ASYNC-202 | HTTP 202 then a timeout stays unknown and does not release the nonce | BLOCKED by OD-07. Not PASS. |
| TC-DES-001 .. TC-DES-005, REG-DES-001 | Read-only inspections in `inspections/INSPECTIONS.md` | Inspection recorded separately. Runtime NOT RUN. |

No row above is a production PASS.
