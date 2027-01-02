# ADR-005: Security Through Permission Sets on a Minimum-Access Profile

- **Status:** Accepted
- **Date:** Step 9

## Context
Three roles need different access: Rep, Compliance Officer and Admin. Several objects (Visit, consent, audit log) have Private default sharing.

## Decision
- Test users get the **Minimum Access - Salesforce** profile; all access comes from permission sets `PP_Rep`, `PP_Compliance_Officer` and `PP_Admin`, plus the Industries Visit license and standard permission set.
- **Reps can read all consent records but cannot edit them** (View All without Edit). A rep must be able to check consent for any doctor.
- **Compliance can edit consent and view all visits and all audit logs.**
- `Audit_Log__c` is **Private**: reps can create entries and see their own; only Compliance sees all.
- Apex actions run in user mode, so the same rules apply to the agent.

## Why
- Least privilege, and everything is defined in code (permission set metadata in Git).
- The permission model is itself testable and reviewable.

## Lessons recorded
- Person Accounts mean Account access also requires Contact access.
- Visit access requires Location access; View All on Visit requires View All on Location.
- View All on consent requires View All on Individual.
- Visit access needs the Industries Visit license **and** its standard permission set.
- Users need the Lightning Experience User permission to reach the PharmaPilot app.
- Custom fields deployed from metadata have **no field-level security** until a permission set grants it.

## Consequences
- Setup is more involved than using broad profiles, but it is repeatable and auditable.
- Per-rep visit ownership (visits owned by the demo rep) is an optional refinement for a realistic "my visits" demo.
