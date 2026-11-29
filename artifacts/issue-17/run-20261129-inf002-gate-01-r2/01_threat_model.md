# Threat model — r2

R1 threats T1 through T14 remain in the preserved r1 file. The changes below are the ones F01, F02, F04, and F06 require.

| Id | Attack | Control in r2 | Residual that still needs an owner decision |
|---|---|---|---|
| T1 | Developer uses the current owner token | Credential split in document 04, including Credential Manager, SSH, environment, and browser profile. Ruleset blocks non-bypass updates. | Until cutover, the token is still admin. OD-SESSION. |
| T5 | Prompt injection steers the connector review | Review prose is not an allow token. Semantic validator does not read it. Owner attestation binds the exact body digest. | The owner can attest a poisoned review. That is the owner's act, recorded as such. |
| T7 | Service dead, old check still green | Restrict-updates. Only the App can change `main`, and it is down. | OD-ADMIN if the owner edits the ruleset. This is no longer an accepted stale-merge window for developers. |
| T15 | Two owner keys treated as a GPT signature | Proof class `gpt_cryptographic_signature` has no success transition. Attestation class says `not_a_gpt_signature=true`. | OD-12: owner accepts this proof class as the CTO record. |
| T16 | Hash-only manifest with `FAIL` inside | Semantic order in document 11. | A fully consistent false `PASS` is not detected by hashes or by field checks. The attested connector review is the additional record, not a re-run. |
| T17 | Merge during (t0, t2) by a developer | Document 12. Developer is not a bypass actor. | Stolen App key with `bypass_rules=true` is OD-APP-KEY. |
| T18 | Connector comment forged by the owner account | Service requires `chatgpt-codex-connector[bot]`. Owner-user comments fail. | The owner can still ask the connector to post the review. |

T4, key theft of the App, now includes the merge permission if OD-APP-MERGE is accepted. The blast radius is larger than a check-only App. Document 08 states that directly.
