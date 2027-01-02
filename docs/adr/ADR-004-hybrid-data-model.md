# ADR-004: Hybrid Data Model (Standard Life Sciences Objects Plus Custom Gaps)

- **Status:** Accepted
- **Date:** Step 9

## Context
An inspection of the trial org (Steps 2 and 5) showed which concepts already exist as standard objects and which do not.

## Decision
Reuse standard objects wherever they exist; add custom objects only for the gaps.

| Reused (standard) | Custom (gaps) |
|---|---|
| `Account` (Person Account), `Individual`, `ContactPointTypeConsent`, `Visit`, `Product2`, `Location` | `Content__c`, `Account_Plan__c`, `Visit_Survey_Request__c`, `Audit_Log__c` |

Custom fields were added to `Account` and `Visit` only where the standard model has no equivalent.

## Why
- Follows platform conventions, so the design is familiar to any Salesforce team.
- Less to build and maintain, and standard objects integrate with other features.
- Honest and verifiable: the README states exactly which objects are standard and which are custom.

## Alternatives considered
| Option | Why not chosen |
|---|---|
| All custom objects | Rebuilds what the platform provides; weaker story |
| Standard `PartyConsent` for consent | It has no channel field, which our rules depend on |
| Standard Survey objects for post-visit surveys | Require a full survey definition; out of scope for one month. A request object is enough to show the event-driven flow |

## Consequences
- Consent hangs off `Individual`, so each HCP needs a linked Individual record.
- Visit requires a Place, so seed data creates clinic Locations.
- The design depends on Industries Visit licensing in the target org (see ADR-005).
