# PharmaPilot: Architecture

> **Status:** Draft v0.1 (Day 2). Update as you build. The diagram below uses Mermaid, so it renders automatically on GitHub. You can also redraw it in draw.io and export a PNG for the README.

---

## 1. Architecture in one picture
C:\Users\aksha\Pictures\Screenshots\Screenshot 2026-12-19 151541.png
```mermaid
flowchart TD
    REP["Field Rep<br/>(Lightning / Salesforce Mobile)"] --> AGENT

    subgraph AF["Agentforce Layer"]
        AGENT["Rep Copilot Agent"]
        T1["Topic: Pre-Call Planning"]
        T2["Topic: Content Recommendation"]
        T3["Topic: Visit Logging"]
        T4["Topic: Consent Inquiry"]
        PB["Prompt Builder<br/>(Pre-Call Brief template)"]
        AGENT --> T1 & T2 & T3 & T4
        T1 --> PB
    end

    subgraph SVC["Apex Service Layer"]
        CS["ConsentService<br/>(rules engine)"]
        CTS["ContentService"]
        VS["VisitService"]
        AUD["AuditService"]
    end

    T1 --> VS
    T2 --> CTS
    T2 --> CS
    T3 --> VS
    T4 --> CS

    CS --> AUD
    CTS --> CS

    subgraph DATA["Data Layer (Life Sciences Cloud concepts)"]
        ACC["Account / HCP"]
        VIS["Visit"]
        CON["Consent"]
        CNT["Content"]
        PLAN["Account Plan"]
        LOG["Audit_Log__c"]
    end

    VS --> VIS
    VS --> ACC
    VS --> PLAN
    CS --> CON
    CTS --> CNT
    AUD --> LOG

    VS -- "publishes" --> EVT(["Visit_Logged__e<br/>Platform Event"])
    EVT --> FLOW["Flow: create follow-up task<br/>and trigger survey"]

    CTS -- "Named Credential" --> EXT["Mock External API<br/>(content / medical info)"]

    CO["Compliance Officer"] --> LOG
    CO --> CON

    subgraph OPS["DevOps"]
        GIT["GitHub"] --> PIPE["Copado pipeline<br/>Dev - QA - UAT"]
        PIPE --> GATES["Quality gates:<br/>Apex tests, Code Analyzer,<br/>Agent tests"]
    end
```

---

## 2. Components explained simply

| Layer | Component | What it does | Real-life analogy |
|---|---|---|---|
| Agentforce | **Rep Copilot Agent** | Understands the rep's chat message and picks the right topic | A smart receptionist who routes your request |
| Agentforce | **Topics** | Groups of related abilities (planning, content, logging, consent) | Departments in a company |
| Agentforce | **Prompt Builder template** | Builds the pre-call brief using real record data | A form letter that auto-fills facts |
| Apex | **ConsentService** | Decides ALLOWED / BLOCKED / NEEDS_REVIEW with a reason | A security guard checking permission slips |
| Apex | **ContentService** | Returns only approved, relevant content | A librarian who only hands out approved books |
| Apex | **VisitService** | Creates visits, fetches visit history | A diary keeper |
| Apex | **AuditService** | Writes every decision to the audit log | A court stenographer |
| Data | **Audit_Log__c** | Permanent record of decisions | The filing cabinet auditors open |
| Events | **Visit_Logged__e** | Announces "a visit was logged" so other things happen automatically | A bell that triggers other staff |
| Flow | **Follow-up flow** | Creates the follow-up task and survey | An assistant who handles paperwork after the bell rings |
| Integration | **Named Credential + mock API** | Safely calls an external system | A secure phone line to another office |
| DevOps | **Copado pipeline** | Promotes changes Dev - QA - UAT with automated checks | An assembly line with quality inspectors |

---

## 3. Walkthrough: what happens for one request

**Rep types:** *"Send Dr. Sharma an SMS with the Product B summary."*

1. **Agent** picks the *Content Recommendation* topic.
2. The topic calls **ContentService** to find approved content for Product B.
3. Before suggesting any outreach, it calls **ConsentService** for (Dr. Sharma, SMS).
4. ConsentService reads the Consent records and applies the rules. Result: **BLOCKED**, reason `SMS_CONSENT_WITHDRAWN`.
5. **AuditService** writes an `Audit_Log__c` record (who, what, decision, reason, time).
6. The agent replies: *"I can't send an SMS. Dr. Sharma withdrew SMS consent. I can email it instead, or raise a consent request."*

**Second flow: logging a visit**

1. Rep says *"Log my visit with Dr. Sharma, we discussed Product B."*
2. **VisitService** creates the Visit record and publishes `Visit_Logged__e`.
3. A **Flow** subscribed to the event creates a follow-up task and a survey record.
4. The rep gets a confirmation. Heavy work happens in the background, so the chat stays fast.

---

## 4. Design principles (use these in interviews)

| Principle | How it shows up here |
|---|---|
| **Compliance by design** | Every outreach path must pass through ConsentService. The agent cannot skip it. |
| **Separation of concerns** | Agent handles conversation. Apex handles rules. Data layer stores facts. |
| **Testability** | Business rules live in Apex services, so they can be unit tested without the agent. |
| **Least privilege** | Reps read consent, only Compliance edits it. |
| **Asynchronous where sensible** | Platform Events handle follow-ups outside the user's request. |
| **Auditability** | Every decision is logged with a reason code. |
| **Repeatable delivery** | Nothing is deployed by hand. Everything goes through the pipeline. |

---

## 5. Consent decision rules (first version, refine on Day 4-5 and Week 2)

| Condition | Decision | Reason code |
|---|---|---|
| Consent record for channel with status Granted and not expired | ALLOWED | `CONSENT_VALID` |
| No consent record for that channel | BLOCKED | `CONSENT_MISSING` |
| Status Withdrawn | BLOCKED | `CONSENT_WITHDRAWN` |
| Expiry date in the past | BLOCKED | `CONSENT_EXPIRED` |
| Multiple records disagree (one Granted, one Withdrawn) | NEEDS_REVIEW | `CONSENT_CONFLICT` |

---

## 6. Known limitations and future scaling (add more later)
- Delivery of messages is simulated, not real.
- Consent rules are simplified. Real regulations vary by region.
- At high volume, consider caching, selective queries and Platform Event retry handling.

## 7. Change Log
| Date | Change |
|---|---|
| Day 2 | Initial architecture, component list, flows and consent rules |
