# Reconciliation of SBX-SEC-001 and SBX-SEC-002

Historical raw files were not edited. This note applies the CTO correction in comment 7269038504.

| Item | SBX-SEC-001 | SBX-SEC-002 |
|---|---|---|
| Installation | 187168444 | 187179125 |
| App | 5979469 | 5979469 |
| repository_selection | all | selected |
| Repository effect | every repository available to the account, including production 1468659318 | installation repository list returned only production 1468659318 |
| Installation token | not minted | minted, HTTP 201, recorded permissions Checks write and Contents write |
| Use of that token | none | one `GET /installation/repositories` |
| Production contents, ruleset, or merge | none recorded | none recorded |
| Removal | DELETE HTTP 204 before any token | DELETE HTTP 204 after the list call |
| Independent revocation or audit | not verified | not verified |

The statement "no installation token" is accurate for SBX-SEC-001 and for the 2026-11-29T17:12:41Z discovery. It is not accurate for SBX-SEC-002. Unchanged production `main` `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd` does not close either incident.

Raw evidence left intact:

- `SBX-SEC-001.md`
- `SBX-SEC-002.md`
- `raw/installation_get.json`
- `raw/installation_all_removed.txt`
- `raw/installation_production_removed.txt`
- `raw/probe_token_permissions.json`
- `raw/probes/token_mint_redacted.txt`
- `raw/probes/installation_repositories.txt`
