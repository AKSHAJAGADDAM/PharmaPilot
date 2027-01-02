# ADR-002: Audit Trail as a Custom Object (`Audit_Log__c`)

- **Status:** Accepted
- **Date:** Day 2

## Context
A Compliance Officer must be able to prove, after the fact, what the agent decided and why. Normal debug logs expire and are not user-friendly.

## Decision
Create a custom object `Audit_Log__c` with fields such as: Action, Decision, Reason Code, HCP, Channel, Performed By, Timestamp, Source (Agent / Flow / User).
Every ConsentService decision writes a record through `AuditService`.

## Why
- **Queryable and reportable:** the Compliance Officer can build reports and dashboards.
- **Secure:** access is controlled through permission sets.
- **Persistent:** records stay until deliberately archived.
- **Linkable:** relates to the HCP and the visit.

## Alternatives considered
| Option | Why not chosen |
|---|---|
| Apex debug logs | Temporary, not business-friendly |
| Field History Tracking | Tracks field changes, not decisions |
| Event Monitoring / Shield | Valuable but needs extra licenses. Mentioned as a future enhancement |
| External logging system | Adds integration scope beyond one month |

## Consequences
- Extra storage grows over time. Add an archive/retention note to the docs.
- Writing a record per decision costs DML, so keep it bulk-safe.
