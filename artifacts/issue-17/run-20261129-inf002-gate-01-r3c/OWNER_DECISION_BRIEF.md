# Owner decision brief — split-ruleset feasibility

This brief does not select an option and does not approve a sandbox, a permission change, or a production ruleset.

The authorized design still has no Contents write and no bypass actor. It does not close a stale green check during an outage. The CTO review recorded that retaining that residual is not the recommended end state. Closing it is not claimed here.

| Option | What the owner would be deciding | What this ticket did | Status |
|---|---|---|---|
| A | Keep the no-write architecture and explicitly accept that a human can merge an already green commit while the service is down | No change to that residual | UNDECIDED. Not recommended by the R3 verdict. Not accepted here. |
| B | Authorize an isolated sandbox evaluation of a split ruleset: required checks with an empty bypass list, and a separate update rule whose only bypass actor would be the App. No production grant. | Not created. No App, credential, repository, or ruleset. | UNDECIDED. Blocked on Product Owner authority and on naming the disposable repository. |
| C | Evaluate an organization and merge queue without migrating this repository | No organization was created and the repository was not moved | UNDECIDED. |

OD-VERDICT was inspected, not decided. On PR #15 the connector reviews do not carry a structured `cto-verdict-v1` object. Feasibility of the current connector as that verdict source is NOT DEMONSTRATED. Choosing a different verdict channel remains an owner decision. OD-12, OD-ADMIN, and OD-APP-MERGE stay reserved. Sandbox provisioning stays reserved.

#18 and #19 are not authorized by this brief.
