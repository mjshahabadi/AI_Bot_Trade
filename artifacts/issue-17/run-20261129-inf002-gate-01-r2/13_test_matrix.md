# Sandbox test matrix — r2

All rows are NOT RUN. They belong to a later ticket on a disposable repository. Production `main` is not a target.

| Id | Expectation |
|---|---|
| SEM-001 .. SEM-007 | Document 11. Hash match does not override a semantic failure. |
| F01-001 | A `COMMENTED` review by the owner user does not satisfy the connector-login rule. |
| F01-002 | A `COMMENTED` review by `chatgpt-codex-connector[bot]` is stored as `github_connector_review_record` and is not labeled a GPT signature. |
| F01-003 | Owner attestation whose review digest does not match a fresh fetch does not publish `cto-review-gate=success`. |
| F01-004 | Proof class `gpt_cryptographic_signature` does not publish success. |
| SBX-OUT-HUMAN | Service process stopped, checks left `success`, developer token merge and push | Denied. |
| SBX-OUT-APP | Same stop, no merge occurs | `main` SHA unchanged. |
| SBX-BYPASS-FALSE | App merge with `bypass_rules=false` while checks are `failure` | Merge denied. |
| SBX-BYPASS-TRUE | App merge with `bypass_rules=true` while checks are `failure` | Record the actual GitHub result. Production client has no caller for `true`. |
| SBX-SHA | Merge `sha` different from current head | GitHub cancels the merge. |
| SBX-RACE-DEV | During (t0, t2), developer merge | Denied. |
| SBX-RACE-REVOKE | Nonce `REVOKED`, service recovery | No merge call. |
| SBX-REPLAY | Same delivery id and same authorization after `CONSUMED` | No second merge. Checks end `failure`. |
| SBX-013 SBX-014 SBX-021 .. SBX-027 | Document 04 privilege denial | As written there. |
| SBX-ADMIN | Owner browser removes the sandbox ruleset | Succeeds. This is the OD-ADMIN residual, not a product failure. |

R1 cases that only repeated "post failure on expiry while humans can merge" are replaced by SBX-OUT-HUMAN and SBX-RACE-DEV.
