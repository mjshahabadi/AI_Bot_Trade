# GitHub App permissions — R3

The permission ceiling is the #2 amendment, not this research note: Checks write; Metadata, Contents, pull requests, and Issues read as needed; no contents write; no administration; no merge write; empty routine bypass; no automatic merge.

| Permission | Authorized level | Conditional level |
|---|---|---|
| Checks | Read and write | Same |
| Metadata | Read | Same |
| Contents | Read | Write, only if `OD-APP-MERGE` is later accepted by editing #2. Not accepted here. |
| Pull requests | Read | Read. The App does not submit approving reviews. |
| Issues | Read | Read |
| Administration | None | None. The App does not edit the ruleset that names it. |
| Merge caller | None | None until the same owner amendment. |
| Bypass actor | None | One Integration on the restrict-updates ruleset only, `bypass_mode=pull_request`, real positive App id. Not accepted here. |

The permissions page fetched for API version `2022-11-28` lists both `PUT /repos/{owner}/{repo}/pulls/{pull_number}/merge` and `PUT .../merge-async` under Contents write for installation tokens. See `schema/rest_ruleset_excerpts.md`. Giving the App either call exceeds the current sentence.

`integration_id` on each required check is mandatory in this design even though the REST schema marks it optional. Omitting it would accept a check from any source. The value `0` is rejected by preflight. `null` in the sketch means the App does not exist yet, and `authorized_ruleset.applicable` is `false`.

Fixture SCH-003 observed `contents_write=False` in `proposed_rulesets_NOT_APPLIED.json`. SCH-007 observed that no required check uses `integration_id` 0.
