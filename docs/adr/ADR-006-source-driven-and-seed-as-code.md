# ADR-006: Source-Driven Development and Seed Data as Code

- **Status:** Accepted
- **Date:** Step 9

## Context
The trial org expires after 30 days, and the project needs repeatable environments for a Dev, QA and UAT pipeline.

## Decision
- All metadata (objects, fields, permission sets, app) lives in Git and is deployed with the Salesforce CLI.
- Synthetic data is created by an Apex class (`SeedData`) with a matching cleanup method. Every record it creates is marked (`Synthetic_Data__c`, a `PP ` name prefix or a `PP-` product code), so cleanup never touches other data.
- Picklist values are resolved from the org at runtime, so the seed adapts to API-value or label differences between orgs.

## Why
- Any environment can be rebuilt from the repository.
- Relationships between records (HCP, Individual, consent) are handled natively in Apex.
- The same seed can run in the pipeline as a data-seeding step.

## Alternatives considered
| Option | Why not chosen |
|---|---|
| Python with Faker writing CSVs | Cross-object IDs are awkward to resolve |
| Manual record creation | Not repeatable |

## Consequences
- Seed code must be kept in sync with the data model.
- Running the seed twice creates duplicates; run `cleanup` first when re-seeding.
