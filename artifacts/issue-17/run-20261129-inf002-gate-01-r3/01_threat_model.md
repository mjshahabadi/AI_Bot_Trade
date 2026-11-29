# Threat model delta — R3

R2 `01_threat_model.md` remains the historical statement. Where it says a non-bypass developer cannot merge during an outage because the App is the only bypass actor, R3 replaces that control with the following.

| Id | Threat | R3 control | Residual |
|---|---|---|---|
| T1 | Developer uses the current owner token | No new credential split was executed. R2 isolation plan stays the plan. | The token is still admin. OD-SESSION. |
| T-INJECT | Untrusted pull request or review prose says the change is accepted | Prose is not a verdict. A missing, duplicate, or non-ACCEPT `cto-verdict-v1` block fails. An owner acknowledgment cannot override it. | A pinned connector review can still contain an ACCEPT block that a model wrote. OD-VERDICT and OD-12. |
| T-KEY | App key is stolen | The authorized design creates no App key and grants no Contents write. | COND-SPLIT, if later accepted, reopens this residual. |
| T-ADMIN | Owner edits rulesets | Not prevented. | OD-ADMIN. |
| T-STALE | Service is down and an old check is green | Authorized design does not block a human merge of that commit. | `RESIDUAL-STALE-SUCCESS`. Not accepted as the desired end state. Not claimed closed. |
| T-SAME-SHA | Same head on two pull requests | Both fail closed for a future merge caller. The authorized service does not merge either one. | Runtime NOT RUN. |
| T-HASH | Matching evidence hashes | `execution_proof=NOT_PROVEN`. | Hashes do not prove the tests ran. |
| T-SVC | Review service publishes success without a parsed ACCEPT verdict, or treats its own earlier success as merge authority | The authorized machine has no merge state. Missing, negative, and ambiguous verdicts stay `CLOSED`. A green check is an audit record. | Service compromise after a real ACCEPT is still a residual. Sandbox enforcement of that rule is blocked by OD-07. |

No trading threat is in scope. Trading behavior is unchanged.
