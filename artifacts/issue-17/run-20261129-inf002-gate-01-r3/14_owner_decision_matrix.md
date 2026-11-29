# Owner decision matrix — R3

Spend in this revision: 0. No row was executed against GitHub settings.

| Id | Decision | R3 status |
|---|---|---|
| OD-01 | Review host separate from Cursor | UNRESOLVED |
| OD-02 | Budget | UNRESOLVED. Spend remains 0. |
| OD-03 | Accept developer merge on a stale green check | CLOSED as a rejected choice. The residual still exists in the authorized design and is named `RESIDUAL-STALE-SUCCESS`. It is not described as solved. |
| OD-ADMIN | Owner can edit or disable a ruleset | UNRESOLVED |
| OD-APP-MERGE | Amend #2 to allow Contents write and one bypass actor on a separate update ruleset | UNRESOLVED. Blocks `COND-SPLIT` and blocks #18. This ticket does not edit #2. |
| OD-APP-KEY | Stolen App key | UNRESOLVED. No App key exists. |
| OD-ORG | Move the repository to an organization | UNRESOLVED. Not required to state the R3 correction. |
| OD-04 | Key custody | UNRESOLVED |
| OD-05 | Merge authorization lifetime | UNRESOLVED. The authorized service does not merge. |
| OD-06 | Two check contexts | UNRESOLVED as confirmation. Names are unchanged. |
| OD-07 | Sandbox repository name | UNRESOLVED |
| OD-08 | Remove admin paths from the Cursor user | UNRESOLVED |
| OD-09 | `statuses:write` | UNRESOLVED |
| OD-11 | Extra model API | UNRESOLVED. Not used. |
| OD-12 | Accept a recorded connector review plus an owner signature as CTO proof | UNRESOLVED. R3 no longer treats the owner signature as the verdict. The structured verdict still comes from the connector review, which is not a second organization. |
| OD-VERDICT | Connector emits exactly one `cto-verdict-v1` block | UNRESOLVED. Current fetched PR #15 rows do not include bodies, and this revision did not parse them. Until a fetched body validates, the gate stays closed. |
| OD-SESSION | Separate Windows user for the GitHub admin browser | UNRESOLVED. R2 isolation text is retained and was not re-tested. |

#18 and #19 stay backlog. No decision in this table authorizes them.
