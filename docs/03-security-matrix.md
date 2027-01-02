# PharmaPilot: Security Matrix

> Source of truth: the permission set files in `force-app/main/default/permissionsets/`. Reasons are in ADR-005.

## 1. User setup

| Item | Value |
|---|---|
| User license | Salesforce |
| Profile | Minimum Access - Salesforce |
| Permission set license | Industries Visit |
| Standard permission set | Industries Visit (`IndustriesVisit`) |
| Role permission set | `PP_Rep`, `PP_Compliance_Officer` or `PP_Admin` |
| System permission | Lightning Experience User |

## 2. Default sharing (organization-wide)

| Object | Default |
|---|---|
| Account, Contact, Individual, Location, Product2 | Public Read/Write |
| Content__c, Account_Plan__c | Public Read Only |
| Visit | Private |
| ContactPointTypeConsent | Private |
| Audit_Log__c | Private |
| Visit_Survey_Request__c | Public Read/Write |

## 3. Object access by role

C = create, R = read, E = edit, D = delete, VA = view all records, MA = modify all records.

| Object | Rep | Compliance Officer | Admin |
|---|---|---|---|
| Account | R | R | R, E |
| Contact | R | R | R, E |
| Individual | R, VA | R, VA | (profile) |
| Location | R | R, VA | R |
| Product2 | R | R | (profile) |
| Visit | C, R, E | R, VA | C, R, E, D |
| ContactPointTypeConsent | R, VA | C, R, E, VA | (profile) |
| Content__c | R | R | C, R, E, D, VA, MA |
| Account_Plan__c | R | R | C, R, E, D, VA, MA |
| Visit_Survey_Request__c | R | R | C, R, E, D, VA, MA |
| Audit_Log__c | C, R (own) | C, R, E, VA | C, R, E, D, VA, MA |

## 4. Field access (custom fields)

| Fields | Rep | Compliance Officer | Admin |
|---|---|---|---|
| Visit: Products_Discussed__c, Visit_Notes__c, Interaction_Channel__c | Edit | Read | Edit |
| Visit: Synthetic_Data__c; Account: Specialty__c, Territory__c, Synthetic_Data__c | Read | Read | Edit |
| Audit_Log__c: all custom fields | Edit (needed to create entries) | Edit | Edit |
| Content__c, Account_Plan__c, Visit_Survey_Request__c: all custom fields | Read | Read | Edit |

## 5. Tabs

| Tab | Rep | Compliance Officer | Admin |
|---|---|---|---|
| Audit Logs | Hidden | Visible | Visible |
| Approved Content, Account Plans | Visible | Visible | Visible |
| Visit Survey Requests | Available | Available | Visible |

## 6. Expected behaviour (verified by manual login as each user)

| Check | Rep | Compliance Officer |
|---|---|---|
| Open an Account and see Specialty and Territory | Yes | Yes |
| Open Visits | Yes | Yes |
| View Content and Account Plans | Yes | Yes |
| Edit a consent record | **No** | Yes |
| Open Audit Logs | **No** | Yes |

## 7. Open items
- [ ] Confirm visit ownership for the demo rep after running `scripts/apex/assign-visit-owner.apex` (optional refinement).
- [ ] Add automated permission tests with `System.runAs` in Phase B.
