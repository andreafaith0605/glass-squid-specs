# 00 — Skills index

**Purpose:** choose a reading path, locate evidence, and maintain this knowledge set.

**Historical baseline:** The numbered skill documents were generated from API `0a6aa99`, Android `8a1c4f5`, Web `c5bf6c2`, and specs `f438874` on 2026-11-12. They are background knowledge, not current implementation status. Use `Development/HANDOFF.md`, `Development/TRACEABILITY.md`, and Android `MILESTONE-2.md` for current LT8 status; re-check source before relying on implementation claims.

## Reading order by task

| Task | Read |
|---|---|
| Join the project | 01 → 02 → 15 → 14 |
| Change behavior | 04 → 07/08/09 → 11 |
| Investigate a failure | 05 → 06 → 12/13 |
| Prepare a release | 03 → 10 → 11 |
| Contribute knowledge | INBOX → relevant topic → 16 |

## Documents

| Document | Last verified |
|---|---|
| [01 ARCHITECTURE](01_ARCHITECTURE.md) | 2026-11-12 |
| [02 PROJECT STRUCTURE](02_PROJECT_STRUCTURE.md) | 2026-11-12 |
| [03 CODE STYLE](03_CODE_STYLE.md) | 2026-11-12 |
| [04 CHANGE RULES](04_CHANGE_RULES.md) | 2026-11-12 |
| [05 DEBUGGING PLAYBOOK](05_DEBUGGING_PLAYBOOK.md) | 2026-11-12 |
| [06 FAILURE STORIES](06_FAILURE_STORIES.md) | 2026-11-12 |
| [07 DATABASE](07_DATABASE.md) | 2026-11-12 |
| [08 API](08_API.md) | 2026-11-12 |
| [09 SECURITY](09_SECURITY.md) | 2026-11-12 |
| [10 DEPLOYMENT](10_DEPLOYMENT.md) | 2026-11-12 |
| [11 TESTING](11_TESTING.md) | 2026-11-12 |
| [12 PERFORMANCE](12_PERFORMANCE.md) | 2026-11-12 |
| [13 DEPENDENCIES](13_DEPENDENCIES.md) | 2026-11-12 |
| [14 DEVELOPER WORKFLOWS](14_DEVELOPER_WORKFLOWS.md) | 2026-11-12 |
| [15 KNOWN LIMITATIONS](15_KNOWN_LIMITATIONS.md) | 2026-11-12 |
| [16 ENGINEERING PRINCIPLES](16_ENGINEERING_PRINCIPLES.md) | 2026-11-12 |
| [INBOX](INBOX.md) | 2026-11-12 |

Historical note: the 2026-11-12 baseline recorded that no application implementation was found at that time. That statement does not describe the current working trees.

## Cross-repository planning artifacts

| Artifact | Last reviewed | Scope |
|---|---|---|
| [Development handoff](../HANDOFF.md) | 2026-12-18 | Primary LT8 continuation guide and current cross-repository status. |
| [Cross-repository traceability](../TRACEABILITY.md) | 2026-12-18 | LT8 status plus broader requirements and evidence limits. |
| Android Milestone 2 | 2026-12-17 evidence | Foundation, sign-in/session implementation, and recorded build/test limitations. |
| [Web handoff](../../../glass-squid-web/HANDOFF.md) and [web traceability](../../../glass-squid-web/TRACEABILITY.md) | Historical snapshot: 2026-12-13 | Web implementation inventory; not a fresh audit. |
| [API handoff](../../../glass-squid-api/HANDOFF.md) and [API traceability](../../../glass-squid-api/TRACEABILITY.md) | Updated 2026-12-18 | API baseline plus isolated verifier addendum; verifier is not route-integrated. |

The numbered skills still include claims from their 2026-11-12 baseline that code, manifests, routes, migrations, tests, and environment configuration were absent. They have not been fully refreshed. For LT8, follow the handoff and traceability status rather than treating those old claims as current.

## Contributions and refresh

A rough [INBOX](INBOX.md) entry beats none. Direct edits are welcome; preserve author credit and evidence. Best practices go to 03/14; methodologies to 10/11/14; decisions to 01; change rules to 04; failures to 06; debugging tips to 05; limitations to 15; dependencies to 13. Propose proven principles for 16 for user approval.

Refresh after releases, incidents, decisions, new lockstep sets, a full inbox, or a few quiet weeks. See 14 #3: compare history, verify contributions, retain conflicts for user decision, retire superseded knowledge, and update dates and this log. Without refresh, stale advice can become a false contract.

## Changelog (newest first)

- **2026-12-18:** Marked the 2026-11-12 skills snapshot as historical and updated the LT8 handoff/traceability and API verifier references. The Web inventory remains explicitly historical. Documentation only.

- **2026-12-13:** Added repository handoffs and traceability audits after the Android, API, web, and specs repositories gained implementation and contracts beyond the 2026-11-12 skills baseline. Mapped finalized business requirements R01–R24 and wrote measurable Android milestone gates. See the companion artifacts above. This is a planning-document update; no application code, tests, schema, deployment, or migration was changed.
- **2026-11-12:** Created 00–16 and INBOX from the repository instructions, complete handoff, file inventories, comment search, and all available local commit history. Recorded missing implementation honestly; no runtime incidents or dependency decisions invented. No commits, tags, or deployments made.
