# Owner-controlled remediation and test App key rotation

Cursor does not perform these steps. They use the owner session and must not be pasted back as secrets. No production credential is rotated by this note.

## 1. Confirm the removed installations

Open https://github.com/settings/installations while signed in as `mjshahabadi`.

Record whether `ABT Gate Sandbox SBX` / `abt-gate-sandbox-sbx` appears. If it appears, open it and write down every repository name on the page. The required set is only `AI_Bot_Trade_Gate_Sandbox`. `AI_Bot_Trade` and All repositories are failures. Cancel rather than accept an ambiguous choice.

## 2. Install only the sandbox, if no correct installation exists

Open https://github.com/apps/abt-gate-sandbox-sbx/installations/new.

Choose Only select repositories. Clear every preselected repository. Select only `AI_Bot_Trade_Gate_Sandbox`. Compare that name with the sandbox repository id 1476762352 before pressing Install. Do not choose All repositories.

After install, reopen the installation settings page and copy the visible repository list into Issue #17. Do not copy a key, client secret, or token.

## 3. Review activity

Review the account security log for install and uninstall events for this App. In the App settings, confirm the webhook is inactive and review any deliveries. No production credential rotation is requested unless that review shows a separate production credential was exposed.

## 4. Rotate the test App key

Open https://github.com/settings/apps/abt-gate-sandbox-sbx.

Generate a new private key. Store it outside this workspace and outside Cursor. Delete the previous key in that GitHub page. Do not paste the PEM into chat, the issue, or the repository.

The key created during the manifest exchange is still on the execution machine and was used to sign the JWT lookups in this recovery. Custody is uncertain, and this runner is not the trusted runner for a later token. Rotation is recommended now. Cursor will not read, print, or receive the new key.

## 5. What Cursor will do after that evidence exists

Repeat JWT `GET /repos/mjshahabadi/AI_Bot_Trade_Gate_Sandbox/installation` and `GET /repos/mjshahabadi/AI_Bot_Trade/installation`. Continue only if the settings list is exactly the sandbox, the sandbox lookup succeeds, the production lookup is 404, and there is one selected installation. A scoped token, `repository_ids` = `[1476762352]` and minimum permissions, is allowed only after that proof and only on a runner that does not hold the previous key. An unrestricted installation token is not allowed.
