# Inspections — R3

Host `WIN-8F5G6TCFF1J`. PowerShell `5.1.17763.9376`. Git `2.51.2.windows.1`. UTC start of the read-only reads: `2026-11-29T07:55:01Z`.

| Case | What was inspected | Actual | Inspection | Runtime |
|---|---|---|---|---|
| TC-DES-001 | `origin/main`, rulesets, branch protection, object format | `d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd`; rulesets body `[]`; protection HTTP 404; object format `sha1` | PASS | NOT RUN |
| TC-DES-002 | R3 threat delta | `01_threat_model.md` names injection, key, admin, stale success, same SHA, and hash limits. Stale success is not claimed closed. | PASS | NOT RUN |
| TC-DES-003 | Verdict protocol and local fixtures | Owner `ACKNOWLEDGE` is not the verdict. VR-001 through VR-012 are in `fixture_results.csv`. | PASS | NOT RUN |
| TC-DES-004 | REST schema excerpts versus the sketch | Required update parameter, per-ruleset bypass, Contents-write merge classification, and actor id 0 are recorded in `schema/rest_ruleset_excerpts.md`. Enforcement is not claimed. | PASS | NOT RUN |
| TC-DES-005 | Local transition fixtures | TR-001 through TR-008 passed with no socket. GitHub race behavior is not claimed. | PASS | NOT RUN |
| REG-DES-001 | Production mutation and prior evidence | R1 and r2 paths were not edited. Issue #2 `updated_at` at read time was `2026-11-28T17:26:47Z` and label `status:blocked`. Issues #18 and #19 were `status:backlog`. | PASS for this read | NOT RUN |

Local design fixtures: 48 PASS, 0 FAIL. See `fixture_results.csv`. Those rows are not GitHub runtime results. Sandbox enforcement is BLOCKED by OD-07, not PASS.

AC-001 through AC-005 remain UNVERIFIED for acceptance.
