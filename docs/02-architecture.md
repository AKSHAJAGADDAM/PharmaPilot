# PharmaPilot: Architecture

> **Status:** v0.1 foundation (synced with what is actually deployed). The diagram is Mermaid and renders on GitHub.

---

## 1. Architecture in one picture

```mermaid
flowchart TD
    REP["Field Rep<br/>(Lightning)"] --> AGENT

    subgraph AF["Agentforce Layer (Phase C)"]
        AGENT["Rep Copilot Agent"]
        T1["Topic: Pre-Call Planning"]
        T2["Topic: Content Recommendation"]
        T3["Topic: Visit Logging"]
        T4["Topic: Consent Inquiry"]
        PB["Prompt Builder<br/>(Pre-Call Brief)"]
        AGENT --> T1 & T2 & T3 & T4
        T1 --> PB
    end

    subgraph SVC["Apex Service Layer (Phase B)"]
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

    subgraph DATA["Data Layer (built)"]
        ACC["Account<br/>(Person Account = HCP)"]
        IND["Individual"]
        CON["ContactPointTypeConsent<br/>(standard)"]
        VIS["Visit (standard)"]
        PRD["Product2 (standard)"]
        CNT["Content__c (custom)"]
        PLAN["Account_Plan__c (custom)"]
        SRV["Visit_Survey_Request__c (custom)"]
        LOG["Audit_Log__c (custom)"]
        ACC --- IND
        IND --- CON
    end

    VS --> VIS
    VS --> ACC
    VS --> PLAN
    CS --> CON
    CTS --> CNT
    AUD --> LOG

    VS -- "publishes" --> EVT(["Visit_Logged__e<br/>Platform Event"])
    EVT --> FLOW["Flow: follow-up task<br/>and survey request"]
    FLOW --> SRV

    CTS -- "Named Credential" --> EXT["Mock External API"]

    CO["Compliance Officer"] --> LOG
    CO --> CON

    subgraph OPS["DevOps (Phase D)"]
        GIT["GitHub"] --> PIPE["Pipeline<br/>Dev - QA - UAT"]
        PIPE --> GATES["Gates: Apex tests,<br/>Code Analyzer, agent tests"]
    end
```

---

## 2. Data model (as built)

This is a **hybrid** build: standard Life Sciences / Industries objects are reused where they exist, and custom objects fill the gaps (see ADR-004).

| Concept | Object | Type | Notes |
|---|---|---|---|
| Doctor (HCP) | `Account` (Person Account) | Standard + custom fields | Custom: `Specialty__c`, `Territory__c`, `Synthetic_Data__c` |
| Consent identity | `Individual` | Standard | Linked to the Person Account through `PersonIndividualId` |
| Consent | `ContactPointTypeConsent` | Standard | Channel, status, effective dates, party (Individual) |
| Visit | `Visit` | Standard + custom fields | Custom: `Products_Discussed__c`, `Visit_Notes__c`, `Interaction_Channel__c`, `Synthetic_Data__c`. Requires a Place (`Location`) |
| Product | `Product2` | Standard | Six fictional products, code prefix `PP-` |
| Approved content | `Content__c` | Custom | Approval status, validity dates, allowed channels, specialty |
| Account plan | `Account_Plan__c` | Custom | Objective, priority, status, dates, focus product |
| Post-visit survey | `Visit_Survey_Request__c` | Custom | Created by the event-driven flow |
| Audit trail | `Audit_Log__c` | Custom | Decision, reason code, HCP, channel, source, performed by |
| Shared picklist | Global value set `PP_Specialty` | Custom | Used by Account and Content |

Key consent fields (`ContactPointTypeConsent`): `PartyId` (Individual), `ContactPointType`, `PrivacyConsentStatus`, `EffectiveFrom`, `EffectiveTo`.

---

## 3. Consent decision rules (v1)

Evaluated per HCP and channel. Channel values used in this project: **Email** and **Phone** (the org has no SMS value).

| Condition | Decision | Reason code |
|---|---|---|
| A valid Opt In exists, within its effective dates, and no Opt Out for the channel | ALLOWED | `CONSENT_VALID` |
| No consent record for the channel | BLOCKED | `CONSENT_MISSING` |
| Opt Out | BLOCKED | `CONSENT_WITHDRAWN` |
| Opt Out Pending | BLOCKED (cautious) | `CONSENT_OPT_OUT_PENDING` |
| Opt In Pending, Seen, Not Seen | BLOCKED | `CONSENT_NOT_GRANTED` |
| Opt In but `EffectiveTo` date has passed | BLOCKED | `CONSENT_EXPIRED` |
| Opt In but `EffectiveFrom` is in the future | BLOCKED | `CONSENT_NOT_YET_EFFECTIVE` |
| A valid Opt In and an Opt Out both exist for the channel | NEEDS_REVIEW | `CONSENT_CONFLICT` |

**Boundary rule:** consent is valid *through* the `EffectiveTo` date, so a record ending today is still ALLOWED. Channels are isolated: Email consent never authorizes Phone.

### Named edge-case doctors (seeded)

| Doctor | Channel | Records | Expected |
|---|---|---|---|
| Edge A Valid Email | Email | Opt In, ends in the future | ALLOWED |
| Edge B Opted Out Phone | Phone | Opt Out | BLOCKED, `CONSENT_WITHDRAWN` |
| Edge C Expired Email | Email | Opt In, ended yesterday | BLOCKED, `CONSENT_EXPIRED` |
| Edge D No Consent | any | none | BLOCKED, `CONSENT_MISSING` |
| Edge E Conflicting Email | Email | Opt In and Opt Out | NEEDS_REVIEW, `CONSENT_CONFLICT` |
| Edge F Email Only | Email ok, Phone none | Opt In (Email) | Email ALLOWED, Phone BLOCKED |
| Edge G Expires Today | Email | Opt In, ends end of today | ALLOWED |
| Edge H Pending Phone | Phone | Opt In Pending | BLOCKED, `CONSENT_NOT_GRANTED` |
| Edge I Starts Tomorrow | Email | Opt In, starts tomorrow | BLOCKED, `CONSENT_NOT_YET_EFFECTIVE` |
| Edge J Opt Out Pending Phone | Phone | Opt Out Pending | BLOCKED, `CONSENT_OPT_OUT_PENDING` |

---

## 4. Walkthrough: one request

**Rep types:** *"Call Dr. Sharma this afternoon to walk through the Product B summary."*

1. The agent selects the *Content Recommendation* topic and finds approved Product B content through `ContentService`.
2. **Before suggesting any outreach**, it calls `ConsentService` for (Dr. Sharma, Phone).
3. `ConsentService` reads `ContactPointTypeConsent` for her Individual and applies the rules. Result: **BLOCKED**, `CONSENT_WITHDRAWN`.
4. `AuditService` writes an `Audit_Log__c` entry (who, what, decision, reason, source, time).
5. The agent replies: *"I can't suggest a phone call. Dr. Sharma withdrew phone consent. I can email the summary instead, or raise a consent request."*

**Visit logging:** `VisitService` creates the Visit and publishes `Visit_Logged__e`; a Flow creates the follow-up task and a `Visit_Survey_Request__c` in the background.

---

## 5. Design principles

| Principle | How it shows up |
|---|---|
| Compliance by design | Every outreach path must pass through `ConsentService` |
| Deterministic where it matters | The consent decision is Apex code, never the language model |
| Separation of concerns | Agent converses, Apex decides, data layer stores |
| Least privilege | Permission sets per role on a minimum-access profile (see `03-security-matrix.md`) |
| Asynchronous where sensible | Follow-ups run through Platform Events |
| Auditability | Every decision has a reason code and timestamp |
| Reproducibility | Metadata, seed data and permission sets all live in Git |

---

## 6. Known limitations
- Outreach is simulated (decision and audit entry only); no real email or phone delivery.
- Consent rules are simplified. Real regulations vary by region.
- Consent is modelled at channel level (`ContactPointTypeConsent`), not at the level of a specific phone number or address (`ContactPointConsent`), which is a future refinement.
- Demo data is synthetic and lives in a 30-day trial org; the repo can rebuild everything in a new org.

## 7. Change log
| Date | Change |
|---|---|
| Day 2 | Initial architecture |
| Step 9 | Synced with the built data model, standard consent objects, Phone instead of SMS, new reason codes, security model |
