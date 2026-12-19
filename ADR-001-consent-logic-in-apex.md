# ADR-001: Consent Logic Lives in Apex, Not Flow

- **Status:** Accepted
- **Date:** Day 2
- **Decision makers:** Project owner

## Context
The agent must check consent before any outreach. The rules involve channel, status, expiry date, and conflicting records. These rules must be correct every time because a mistake is a compliance violation.

## Decision
Implement consent evaluation in an **Apex service class (`ConsentService`)** exposed to the agent through an invocable action. Flows only call it. They do not contain the rules.

## Why
- **Testable:** Apex unit tests can cover 20+ edge cases (expired, withdrawn, conflicting records) automatically.
- **Readable for complex logic:** many nested conditions get messy in Flow.
- **Reusable:** the same service is used by multiple agent topics and any future API.
- **Bulk-safe:** it can evaluate many records at once.

## Alternatives considered
| Option | Why not chosen |
|---|---|
| Pure Flow | Hard to test edge cases, hard to read with many branches |
| Logic inside the agent instructions only | Not deterministic. An AI should not be the only guard for compliance |
| Validation rules / formulas | Too limited for multi-record logic |

## Consequences
- Slightly more code to write and maintain.
- Admins cannot change the rules without a developer. This is acceptable because consent rules should be controlled and reviewed.
- Gives a strong interview talking point: "I did not trust the LLM with compliance. The decision is made by deterministic code."
