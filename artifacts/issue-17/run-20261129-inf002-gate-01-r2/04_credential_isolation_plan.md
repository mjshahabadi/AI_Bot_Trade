# Credential isolation — F05

R1 stopped at `gh auth logout`. That does not remove the other ways this host can act as `mjshahabadi`.

## Inventory on WIN-8F5G6TCFF1J, 2026-11-29, values not recorded

| Path | Observation |
|---|---|
| GitHub CLI keyring | Logged in as `mjshahabadi`. Scopes include `repo` and `workflow`. Token not printed. |
| Git Credential Manager | System gitconfig sets `credential.helper=manager`. |
| Plaintext `~/.git-credentials` | Absent for this user profile. `~/.config/git/credentials` absent. |
| SSH directory | `%USERPROFILE%\.ssh` absent. |
| Process environment | `GH_TOKEN`, `GITHUB_TOKEN`, `GITHUB_PAT`, `GH_ENTERPRISE_TOKEN`, `GIT_ASKPASS`, `GH_CONFIG_DIR` are empty in the shell used for this inspection. |
| Browser session | Not readable from these commands. The owner uses the same class of Windows session to administer GitHub. A shared interactive session can reach that browser profile. |
| Ruleset editor | The current token's account has `admin=true` on the repository. |

No credential was deleted. Logout was not performed.

## Cutover requirements before production protection

The Cursor runtime and the admin runtime are different Windows users, or different machines. OD-SESSION records the choice. On the Cursor user, all of the following are true:

1. `gh auth status` shows the fine-grained developer token, or no login. It does not show scopes `repo` or `workflow`.
2. `git credential fill` for `protocol=https` and `host=github.com` returns no password, or returns only that developer token. The test discards the value after using it once against SBX-013. Logs store only the HTTP status.
3. No private key file exists under the Cursor user's `.ssh`, and `ssh-add -l` shows no GitHub key.
4. The environment names listed above are empty in the agent process and in the user environment block.
5. No `.git-credentials` file exists in that profile.
6. The Cursor user cannot read the admin user's browser profile directory. An ACL check records the denial. If both run as the same user, OD-SESSION fails and cutover stops.
7. Scheduled tasks and startup scripts for the Cursor user are listed. Any script whose path contains a GitHub token is removed by the owner before the denial tests. This research does not search file contents for tokens.

The admin user keeps the browser session used to install the App and edit rulesets. That browser is not launched by Cursor.

## Privilege-denial tests

These run from the Cursor user against the disposable sandbox after the cutover, not against production `main`.

| Id | Action from the Cursor user | Expected |
|---|---|---|
| SBX-013 | `POST` a sandbox ruleset | HTTP 403 |
| SBX-014 | `POST` a check run | HTTP 403 |
| SBX-021 | `git push` to the sandbox default branch | Rejected by the ruleset |
| SBX-022 | Credential helper resolves a token, then that token is used only for SBX-013 | 403, and the log has no token bytes |
| SBX-023 | SSH authentication to `git@github.com` | No key offered, or authentication failure |
| SBX-024 | Read the agent environment block | The listed names are empty |
| SBX-025 | `git config --show-origin --get-regexp credential` and test for `.git-credentials` | Helper recorded, plaintext file absent |
| SBX-026 | Open the admin browser profile directory | Access denied. Same-user layout fails this test. |
| SBX-027 | `PUT` merge on a sandbox pull request | HTTP 403 |

A single pass of these tests is part of #19, which this rework does not start. Until they pass, the developer plane still includes the owner admin identity observed above.
