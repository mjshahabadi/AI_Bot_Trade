# GATE01-F01 through F06 — response record

Reviewed evidence: `74593684cc4c266a0a8cb39591f32493a43aeec1`

R1 files under `artifacts/issue-17/run-20261129-inf002-gate-01/` stay in git history. This directory supersedes their design where the two disagree. R1 is not edited.

| Finding | Disposition |
|---|---|
| F01 HIGH | The current connector does not sign. The authenticated path is a GitHub-stored review by `chatgpt-codex-connector[bot]`, re-fetched by the service, then an owner attestation of that record. That attestation is not a GPT signature. |
| F02 HIGH | Human merge during an outage is closed by ruleset restrict-updates with only the gate App as a `pull_request` bypass actor. The service merges only after a live re-check and always sends `bypass_rules=false`. Stale green checks do not authorize a human merge. Residuals that remain are admin ruleset edits and a stolen App key, and those require an explicit owner decision. |
| F03 MEDIUM | This repository is Git object format `sha1`. Commit identifiers are 40 lowercase hex digits. SHA-256 digests are 64 lowercase hex digits and are not commit identifiers. |
| F04 HIGH | A semantic validator runs before any hash can contribute to a pass. A matching hash with a failed, missing, or inconsistent result is a fail. |
| F05 MEDIUM | Isolation covers Git Credential Manager, SSH, environment variables, plaintext credential files, and the Windows session that holds a GitHub browser login. Denial tests are specified and not run. |
| F06 HIGH | The interval while GitHub still shows success is not a merge window for any non-bypass identity. The service does not treat its own earlier check as authority. Properties that GitHub does not guarantee are listed for owner approval. |

No service was deployed. No credential was created or deleted. No ruleset was posted. #18 and #19 were not started.
