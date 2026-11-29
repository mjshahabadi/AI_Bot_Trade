# Credential isolation plan — INF-002-GATE-01

| Field | Value |
|---|---|
| Document | ISO-INF-002-GATE-01 |
| Executed here | No. Read-only plan. |
| Current developer identity | `mjshahabadi` via GitHub CLI keyring |

## Why the current credential cannot survive into production

Inspection TC-DES-001 recorded:

- Account `mjshahabadi`, user id `32020042`.
- Token scopes `gist`, `read:org`, `repo`, `workflow`.
- Repository permission metadata `admin=true`.
- `GET /repos/mjshahabadi/AI_Bot_Trade/rulesets` returned `[]` with HTTP 200, so this token can read ruleset administration, not merely public metadata.
- `GET /branches/main/protection` returned HTTP 404 `Branch not protected`, not HTTP 403.

Official fine-grained PAT documentation: repository Administration write is what authorizes `POST/PUT/DELETE /repos/{owner}/{repo}/rulesets`. The classic `repo` scope on an owner account is broader than that split. Leaving this keyring token on the Cursor host means the developer plane can edit or delete the gate it is supposed to obey.

A fine-grained PAT owned by the same user is still that user. Scope reduction blocks API calls that need Administration. It does not create a second person. GitHub-native review approval and environment approval, if performed with any token of `mjshahabadi`, are the owner approving. That is why owner authorization in this design is a signature checked by the review service, not a GitHub review submitted by the account that also runs Cursor.

## Target split, before #2 activation

| Credential | Where it lives | Permissions | Cursor host |
|---|---|---|---|
| Human owner browser session | Owner interactive login only | Full admin, used to install the App and edit rulesets | Absent |
| `cursor-dev` fine-grained PAT | Cursor credential manager | This repo only. Contents write, Pull requests write, Issues write, Metadata read. Workflows write only if a ticket must edit workflow files. No Administration, no Secrets, no Environments | Present after cutover |
| App private key and webhook secret | Review host secret store | App permissions in document 08 | Absent |
| CTO Ed25519 private key | Review host, separate file from the App key | Signs attestations | Absent |
| Owner Ed25519 private key | Review host, separate file from the CTO key | Signs merge authorizations | Absent |
| Model API key | Review host | Dossier calls only, with a hard monthly cap chosen in OD-02 | Absent |

No key is committed. No key is pasted into an issue, log, or check-run text.

## Cutover order

This order is a precondition for production protection. This ticket stops at the plan.

1. Owner creates the review host and generates both signing keys and the App key there. The private key download must not land on the Cursor workstation. If it does, that key is burned and replaced before any check is trusted.
2. Owner installs the App on a disposable sandbox repository first (#19), not on production.
3. Sandbox proof: the future `cursor-dev` token receives HTTP 403 on ruleset creation and HTTP 403 on check-run creation. Record the raw responses. Do not treat a missing experiment as a pass.
4. Only after that proof, owner logs the Cursor CLI out of the current `repo`+`workflow` token and logs in the fine-grained token. Confirm `gh auth status` no longer lists `repo` and `workflow`.
5. #19 then repeats the 403 checks from the Cursor host.
6. Production ruleset activation remains #2, still blocked, and still requires a separate owner instruction.

Until step 4, this agent continues to hold owner-admin API capability. That is why this ticket must not call any write endpoint for rules, protection, or merges.

## What "Cursor loses access" means in a test

A later tester, from the Cursor environment, must show:

- `POST /repos/{sandbox}/rulesets` → 403
- `POST /repos/{sandbox}/check-runs` → 403
- `PUT` branch protection → 403
- Push to a feature branch and open a PR → success

Production `main` is not the place to learn that the token was still admin.

## Comment channel

A comment, review body, or issue edit by `mjshahabadi` is not a CTO credential and not an owner credential. The service schema has no field that accepts a comment URL as proof. Document 05 and document 06 are the only acceptance channels.
