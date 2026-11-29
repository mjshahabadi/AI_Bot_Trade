# SBX-SEC-001 — initial All repositories installation

Status: removed before any installation token.

| Field | Value |
|---|---|
| App ID | 5979469 |
| App slug | abt-gate-sandbox-sbx |
| Installation ID | 187168444 |
| Account | mjshahabadi (32020042) |
| repository_selection | all |
| Created | 2026-11-29T15:27:33Z |
| Removal | DELETE /app/installations/187168444 returned HTTP 204 |
| Installation token minted | no |
| Production contents, rulesets, or merges through the App | no |

The installation object was read with the App JWT. `repository_selection` was `all`, which includes every repository the account can access, including production `mjshahabadi/AI_Bot_Trade` (1468659318). The installation was deleted before `POST /app/installations/{id}/access_tokens`.

Evidence:

- `raw/installation_get.json` shows `repository_selection` `all` and `app_id` 5979469
- `raw/installation_all_removed.txt` records the deletion
- `raw/manifest_listener_status.txt` records `INSTALL_RECORDED id=187168444` at 2026-11-29T15:27:33.6493258Z

A later selected installation, 187179125, authorized only production repository 1468659318. That is a separate incident. Its repository list was read and the installation was deleted with HTTP 204 before any sandbox probe. See `raw/installation_production_removed.txt`.
