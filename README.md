# PharmaPilot

A compliance-first Agentforce platform for pharma field teams. An agent prepares HCP visits, a deterministic Apex engine enforces consent before any outreach, only approved content is recommended, and every decision is written to an audit log.

> Independent portfolio project built on a Salesforce trial org with **synthetic data only**. No employer or client data, metadata or code is used.

## Status
| Phase | State |
|---|---|
| A. Foundation (docs, data model, seed data, security) | Done (`v0.1-foundation`) |
| B. Backend (consent engine, services, actions, events) | Next |
| C. Agent (Prompt Builder, topics, guardrails, tests) | Planned |
| D. Quality and launch (pipeline, agent tests, demo) | Planned |

## Data model at a glance
Standard Life Sciences / Industries objects are reused (Person Account, Individual, ContactPointTypeConsent, Visit, Product2); custom objects fill the gaps (Content, Account Plan, Visit Survey Request, Audit Log). See [ADR-004](docs/adr/ADR-004-hybrid-data-model.md).

## Documentation
- [Project overview](docs/01-overview.md)
- [Architecture and consent rules](docs/02-architecture.md)
- [Security matrix](docs/03-security-matrix.md)
- Decisions: [docs/adr/](docs/adr/)

## Set up in a fresh org (summary)
```
sf org login web --alias pharmapilot-dev
sf project deploy start --source-dir force-app --target-org pharmapilot-dev
sf apex run --file scripts/apex/seed.apex --target-org pharmapilot-dev
```
The target org needs Life Sciences / Industries Visit features, Person Accounts and Agentforce. Detailed steps will be added in Phase D.

## Repository layout
```
force-app/   metadata and Apex
scripts/     seed data (Apex) and PowerShell helpers
docs/        overview, architecture, security matrix, decision records
```
