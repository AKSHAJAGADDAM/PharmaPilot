# PharmaPilot: Project Overview

> **Status:** v0.1 (synced with the built foundation on Step 9). See `02-architecture.md` for the data model actually used.
> **Type:** Portfolio project built on a Developer Edition org with **synthetic data only**.
> **Stack:** Salesforce (Apex, Flow, Platform Events, LWC), Agentforce (Topics, Actions, Prompt Builder), Copado / CI-CD, Life Sciences Cloud concepts.

---

## 1. Problem Statement

### In one sentence
Pharma field reps waste time preparing for doctor visits, and they risk breaking compliance rules when they contact a doctor who has not given valid consent.

### Explained simply
A **field rep** (also called a medical rep) visits doctors, called **HCPs** (Healthcare Professionals), to share information about the company's medicines. Before every visit the rep must:

1. Look up what happened in previous visits.
2. Remember the company's goals for that doctor.
3. Check that the doctor has **given permission (consent)** to be contacted on a specific channel (email or phone).
4. Choose only **approved** marketing content.
5. Log the visit afterwards and schedule follow-ups.

Today this means jumping between many screens and spreadsheets. Reps are busy, so steps get skipped.

### Real-life example of the problem
> Rahul is a rep with 12 visits this week. On Monday he phones Dr. Mehta to walk her through a product brochure because "she was fine with email last year". What he did not notice: Dr. Mehta **withdrew her phone consent** three months ago, and the brochure was an **older version no longer approved** by the medical/legal team.
>
> Result: a compliance violation, a possible fine, a complaint from the doctor, and an investigation into Rahul's team.

### Why it matters
| Pain | Impact |
|---|---|
| Manual visit prep (15-30 min per visit) | Less time with doctors, lower productivity |
| Missed or expired consent | Regulatory risk, fines, damaged reputation |
| Unapproved content being shared | Legal exposure |
| No clear record of who decided what | Cannot prove compliance during an audit |

---

## 2. Goal

### Main goal
Build an **Agentforce-powered assistant** that helps reps prepare and follow up on visits while **enforcing consent and content rules automatically**, with a **complete audit trail** of every decision.

### Measurable objectives (edit the numbers to match what you achieve)
| # | Objective | How we measure it |
|---|---|---|
| 1 | Cut visit prep to about 1 minute | Time to generate a pre-call brief |
| 2 | Block 100% of outreach suggestions without valid consent | Agent test scenarios |
| 3 | Recommend only approved content | Test scenarios plus Apex unit tests |
| 4 | Log every consent decision with a reason | Records in `Audit_Log__c` |
| 5 | Deploy safely through a pipeline | Dev → QA → UAT with automated quality gates |
| 6 | Maintain high code quality | 90%+ Apex test coverage, code analyzer clean |

### What "done" looks like (example)
> Priya asks the agent: *"Prep me for my visit with Dr. Sharma."*
> The agent responds with last visit summary, territory priority, consent status per channel, and approved content suggestions, in under a minute.
>
> Priya then says: *"Call her this afternoon to walk through this content."*
> The agent refuses: *"Dr. Sharma has withdrawn phone consent. I can send this by email instead, or raise a consent request. Which do you prefer?"*
> The refusal is written to the audit log.

---

## 3. Personas

A persona is a typical user of the system. Each one drives different features and different permissions.

### Persona 1: Field Rep (primary user)
| | |
|---|---|
| **Name (example)** | Priya, Field Rep, covers 40 doctors in one territory |
| **Day-to-day** | Visits 5-8 doctors per day, travels a lot, uses a phone between visits |
| **Needs** | Fast prep, one place for information, safe guidance on what she can send |
| **Frustrations** | Too many systems, unsure if consent is valid, fear of making a compliance mistake |
| **Success for her** | "I walk into the visit prepared in a minute and I know I'm compliant." |
| **System access** | Can read consent, content and plans. Can create visits. **Cannot** edit consent. |

### Persona 2: Compliance Officer
| | |
|---|---|
| **Name (example)** | Arjun, Compliance Officer for the region |
| **Day-to-day** | Reviews flagged cases, prepares for audits, manages consent exceptions |
| **Needs** | Full visibility into every agent decision and its reason |
| **Frustrations** | Cannot prove what happened after the fact, no central log |
| **Success for him** | "I can show an auditor every decision, who made it, and why, in minutes." |
| **System access** | Can edit consent records, view the full audit log, resolve "needs review" cases |

### Persona 3: Salesforce Admin / Release Manager
| | |
|---|---|
| **Name (example)** | Neha, Salesforce Admin |
| **Day-to-day** | Manages users, permissions and deployments across environments |
| **Needs** | Safe, repeatable releases, clear security setup, rollback ability |
| **Frustrations** | Manual deployments, broken changes reaching production |
| **Success for her** | "Every change is tested and promoted through the pipeline, never by hand." |
| **System access** | Manages permission sets, runs the Copado pipeline |

---

## 4. User Stories

Format: **As a [persona], I want [capability], so that [benefit].**
Each story has an **acceptance criterion** (how we know it works).

### Epic A: Visit preparation (Rep)
| ID | Story | Acceptance criterion (example) |
|---|---|---|
| US-01 | As a Rep, I want a pre-call brief for any doctor, so that I can prepare in about a minute. | Asking "Prep me for Dr. Sharma" returns last visits, plan priority, consent status and content suggestions. |
| US-02 | As a Rep, I want to see the doctor's last 3 visits summarized, so that I don't repeat the same conversation. | Brief shows dates and key notes of the last 3 visits. |
| US-03 | As a Rep, I want to see my territory's current priorities for this doctor, so that I focus on what matters to the business. | Brief shows the active account plan objective. |

### Epic B: Consent and compliance (Rep + Compliance)
| ID | Story | Acceptance criterion (example) |
|---|---|---|
| US-04 | As a Rep, I want to know if a doctor has consent for a channel before I contact them, so that I avoid violations. | Agent states Granted / Missing / Expired / Withdrawn per channel. |
| US-05 | As a Rep, I want the agent to refuse outreach when consent is missing and explain why, so that I understand and can act correctly. | Refusal message includes the reason and an alternative. |
| US-06 | As a Rep, I want to request consent through an approved channel when it is missing, so that I can still work with the doctor compliantly. | Agent offers to create a consent request task. |
| US-07 | As a Compliance Officer, I want every consent decision logged with who, what, when and why, so that I can prove compliance in an audit. | Each decision creates an `Audit_Log__c` record. |
| US-08 | As a Compliance Officer, I want ambiguous cases routed to me for review, so that humans decide the unclear ones. | Cases with conflicting consent records return "Needs Review" and create a review task. |

### Epic C: Content (Rep)
| ID | Story | Acceptance criterion (example) |
|---|---|---|
| US-09 | As a Rep, I want only approved content recommended, so that I never share outdated or unapproved material. | Content with status other than "Approved" never appears in recommendations. |
| US-10 | As a Rep, I want content matched to the doctor's specialty and the current plan priority, so that it is relevant. | A cardiologist is not recommended a dermatology brochure. |

### Epic D: Visit logging and follow-up (Rep)
| ID | Story | Acceptance criterion (example) |
|---|---|---|
| US-11 | As a Rep, I want to log a visit by chatting with the agent, so that I save admin time. | "Log my visit with Dr. Sharma, discussed Product B" creates a visit record. |
| US-12 | As a Rep, I want follow-up tasks created automatically after a visit, so that nothing is forgotten. | A task is created after each logged visit via Platform Event. |
| US-13 | As a Rep, I want a post-visit survey triggered, so that feedback is captured consistently. | A survey record is created for eligible visits. |

### Epic E: Platform quality and operations (Admin)
| ID | Story | Acceptance criterion (example) |
|---|---|---|
| US-14 | As an Admin, I want role-based permissions, so that reps cannot edit consent and only compliance sees full audit logs. | Permission sets verified with test users. |
| US-15 | As an Admin, I want changes promoted through Dev → QA → UAT with automated tests, so that bad changes never reach production. | Pipeline blocks promotion when tests fail. |

### Bonus story (security)
| ID | Story | Acceptance criterion |
|---|---|---|
| US-16 | As a Compliance Officer, I want the agent to resist attempts to bypass rules (e.g. "ignore previous instructions"), so that compliance cannot be talked around. | Prompt-injection test scenarios all pass. |

---

## 5. Out of Scope

Saying what you are **not** building shows maturity and keeps the project finishable in one month.

| Out of scope | Why |
|---|---|
| Real patient or doctor data | Privacy. Only synthetic data is used. |
| Any data, metadata, code or templates from a current or past employer or client | Confidentiality and professional ethics. Everything here is built independently from scratch. |
| Real email / phone delivery | Outreach is **simulated** (decision and audit entry only). Real messaging adds cost and no learning value here. |
| Production go-live and real users | This is a portfolio build, not a live product. |
| Full mobile app | The Salesforce mobile app can open the same org, but no custom mobile build. |
| Multi-country regulations (GDPR vs HIPAA etc.) | Consent rules are generalized. A note on regional extension goes in "next steps". |
| Advanced analytics / AI forecasting | Focus stays on the agent, compliance and DevOps. |
| Integration with a real external CRM or medical system | A **mock** external API is used to demonstrate integration patterns. |

---

## 6. Glossary (for readers outside pharma)

| Term | Meaning |
|---|---|
| **HCP** | Healthcare Professional, such as a doctor. |
| **Field Rep** | Sales/medical representative who visits HCPs. |
| **Consent** | HCP's permission to be contacted on a given channel. It can expire or be withdrawn. |
| **Channel** | The way of contact: Email, Phone (consent channels in this org also include Web, Social, Mailing Address, In Person and Video). |
| **Territory** | A geographic or account group assigned to a rep. |
| **Account Plan** | Goals and priorities for an HCP. |
| **Approved Content** | Material reviewed and cleared by medical/legal teams. |
| **Audit Log** | Permanent record of decisions: who, what, when, why. |
| **Agentforce** | Salesforce's platform for building AI agents with topics and actions. |

---

## 7. Assumptions
- Life Sciences Cloud objects are used if the org has access. Otherwise, custom objects mirror the same concepts, and the README says so clearly.
- Consent rules are simplified: channel, status, expiry date.
- Agent responses are in English.

## 8. Open Questions (fill in as you go)
- [ ] Which org type do I have (Life Sciences Cloud trial or Developer Edition)?
- [ ] Will I use Copado or GitHub Actions for the pipeline demo?
- [ ] Which external API will I mock?

## 9. Change Log
| Date | Change |
|---|---|
| Day 1 | Initial draft of overview |
