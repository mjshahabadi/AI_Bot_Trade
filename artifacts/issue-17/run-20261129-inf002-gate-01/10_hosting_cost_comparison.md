# Hosting and cost comparison — INF-002-GATE-01

| Field | Value |
|---|---|
| Spend in this ticket | 0 |
| Purchase performed | No |
| Prices below | Classes and official availability, not a quote and not an authorization to buy |

OD-02 remains unresolved. No row below is purchased.

## Options

| ID | Host | Trust fit | Cost class | Reject or keep |
|---|---|---|---|---|
| H0 | Same Windows session as Cursor (`WIN-8F5G6TCFF1J`) | App key would be readable by the developer agent | Incremental cash 0 | Reject as the production trust host |
| H1 | Second always-on host the owner already controls, Cursor not logged in | Fits the key plane if filesystem and SSH are not shared with Cursor | No new vendor until the owner chooses one | Acceptable candidate |
| H2 | New small VPS | Same isolation as H1 if only the owner can administer it | Public VPS list prices are typically a few USD per month for one small instance. Owner rechecks the vendor page on the purchase day. | Candidate only after OD-01 and OD-02 |
| H3 | GitHub-hosted Actions in this repository | Developer can edit workflows on a branch. A skipped job counts as success. Secrets in this repo are in the developer blast radius. | Standard runners on a public repo do not by themselves create a trust boundary | Reject as the place that holds the App key |
| H4 | Actions in a separate locked repository | Possible only if that repo's credentials and rules are outside Cursor. Still a long design, and this user account has no org merge queue. | Runner minutes may be free on a public repo; the lock is the expensive part in operational risk | Not the recommendation |
| H5 | Scale-to-zero HTTPS function | Webhook must ack within the short GitHub delivery window, then a worker must still be alive to publish `failure` on expiry | Request pricing can be near zero at this repo's PR volume, plus a worker that is not scale-to-zero if expiry enforcement matters | Optional only if the worker and the key store are isolated |
| H6 | Move the repo into a free organization to unlock merge queue | Changes ownership and admin model. Not authorized by #17. | Org is free; the cost is operational and it is an owner decision | OD-03 option, not a default |

Model API spend is separate from hosting. This ticket made no model call. A cap belongs to OD-02 and OD-11. The service design refuses to call a model when the cap is unset or exhausted, and that refusal stays `DOSSIER_BLOCKED` rather than `success`.

## Recommendation

Prefer H1 if the owner already has a machine Cursor cannot read. Otherwise H2 after a written budget. Do not use H0 or H3 for the App key. Do not transfer the repository to an organization inside #18. If the owner wants merge-queue fail-closed behavior, that is OD-03 and it happens before production activation, with its own acceptance, not as a side effect of this research.

## What this comparison refuses to do

No account signup, no card, no trial that needs a credential, and no "free tier" resource left running.
