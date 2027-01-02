# ADR-001: Consent Logic Lives in Apex, Not Flow or the Agent Prompt

- **Status:** Accepted (updated in Step 9 for the standard consent objects)
- **Date:** Day 2, revised Step 9

## Context
The agent must check consent before any outreach. The rules combine channel, consent status, effective dates and conflicting records (see `02-architecture.md`, section 3). A wrong decision is a compliance violation, so the logic must be correct, repeatable and testable.

## Decision
Implement consent evaluation in an **Apex service class (`ConsentService`)** that reads the standard `ContactPointTypeConsent` records and is exposed to the agent through an invocable action. The rule evaluation is a **pure method** (records in, decision out, no SOQL), so it can be unit tested exhaustively. Flows and the agent only call it.

## Why
- **Testable:** every rule and edge case (expired, opted out, conflicting, boundary date, channel isolation) gets its own unit test.
- **Deterministic:** the decision comes from code, never from a language model that could be talked around.
- **Reusable and bulk-safe:** one service serves several agent topics and any future API.

## Alternatives considered
| Option | Why not chosen |
|---|---|
| Pure Flow | Hard to test edge cases; many nested branches |
| Logic in agent instructions only | Not deterministic; an AI must not be the only compliance guard |
| Validation rules or formulas | Too limited for multi-record logic |

## Consequences
- More code to maintain; admins cannot change rules without a developer (acceptable for controlled compliance rules).
- Strong interview point: the agent relays the decision but never makes it.
