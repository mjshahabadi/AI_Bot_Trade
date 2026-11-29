# SBX-SEC-002 — selected installation contained only production

Severity: HIGH. No confirmed production write. Not accepted as isolation.

| Field | Value |
|---|---|
| App ID | 5979469 |
| Installation ID | 187179125 |
| Account | mjshahabadi |
| repository_selection | selected |
| Authorized repository returned by the installation | 1468659318 `mjshahabadi/AI_Bot_Trade` |
| Required repository | 1476762352 `AI_Bot_Trade_Gate_Sandbox` |
| Removal | DELETE /app/installations/187179125 returned HTTP 204 |
| Sandbox ruleset or merge | not run |

This installation is not SBX-SEC-001. SBX-SEC-001 was installation 187168444 with `repository_selection=all`, removed before an installation token existed.

For 187179125, an installation token was minted and used for one call: `GET /installation/repositories`. That response listed only the production repository. No contents read or write, ruleset change, or merge was performed on production. The installation was then deleted. Unchanged production `main` does not by itself prove the absence of other effects.

Preserved raw evidence:

- `raw/installation_production_removed.txt`
- `raw/probes/installation_repositories.txt`
- `raw/manifest_listener_status.txt` line `INSTALL_RECORDED id=187179125`
