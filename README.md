# Personal Loan Origination

A Salesforce project by Duda Uma Nagesh, ANITS.

Loan officers can record applicants and loan terms, estimate monthly instalments (EMIs) and verify supporting documents. The Apex trigger checks loan terms against configurable policy limits and flags applications for senior approval. The Lightning component displays the documents linked to a loan and refreshes after verification.

**20 December 2026** · Second Salesforce org · **92% org-wide Apex coverage** · **100% pass rate**

[Problem statement](Personal-Loan-Origination-Problem-Statement.pdf) · [Solution design and acceptance script](docs/Solution-Design.md) · [Field dictionary](docs/field-dictionary.csv)

## Project overview

Meridian National Bank receives personal loan requests from branches, online forms and bulk files. Salesforce links the request to a borrower, tracks supporting documents and routes complete cases for a decision. Managers can compare review queues by stage, channel and age.

## Problem statement

A branch officer can receive a request online and again in a spreadsheet. If both entries are processed, two reviewers may work on the same case. Missing income proof can also go unnoticed, and a high-value request may reach a decision without a second review.

## Objectives

- Capture branch, online and bulk applications in one place.
- Link each request to the correct applicant and prevent duplicate imports.
- Show which identity and income checks are still pending.
- Check that each application is ready for review before submission.
- Route high-value requests to a second reviewer.
- Record decisions and notify applicants of the outcome.
- Show managers where applications are waiting and for how long.

## Source

| Directory | Contents |
| --- | --- |
| schema | Loan Applicant, Loan Application, Application Party and Document Check, validation rules, loan policy, automation settings, EMI event, review queue and test permissions |
| apex | EMI calculators and REST endpoint, triggers, event publisher and subscriber, batch and scheduled jobs, checklist controller and tests |
| ui | Loan Document Checklist Lightning web component and controller access permission set |

The source covers the loan schema, Apex and checklist. Configure queue members, user assignments, Lightning pages, flows and approvals separately. The queue has no source-org members. The org-wide automation setting is separate from its definition.

## Reproduce the Apex test run

Use Salesforce CLI and a fresh Developer Edition org with API 68.0 support and synthetic data. Run each command from the repository root. For an already connected org, use its alias and skip login.

```sh
sf org login web --alias PLO_Test
sf project deploy start --target-org PLO_Test --source-dir schema --wait 30
sf org assign permset --target-org PLO_Test --name PLO_Apex_Test_Access
sf project deploy start --target-org PLO_Test --source-dir apex --test-level RunLocalTests --wait 30
sf apex run test --target-org PLO_Test --test-level RunLocalTests --code-coverage --result-format human --wait 30
```

Use the test permission set only for the test administrator in an isolated org. It grants write access to loan and financial fields for test setup. Remove the assignment after testing. Give business users access according to their roles.

## Verification

The second org reported **92% org-wide Apex coverage**, a **100% pass rate** and zero failures or skips on 20 December 2026. The deployment reported 49 passing tests. The separate CLI summary reported 53 tests and listed four test setup methods. The lowest reported class coverage was 81% for LoanChecklistController.

The tests exercise EMI calculations, zero interest, policy limits, incomplete configuration, asynchronous jobs, document verification and a bulk update involving 200 applications and 400 document checks.

## Optional checklist setup

```sh
sf project deploy start --target-org PLO_Test --source-dir ui --wait 30
```

Add Loan Document Checklist to the Loan Application record page in Lightning App Builder. Save and activate the page. Grant Loan_Checklist_Access to intended reviewers and configure the appropriate record, object and field access separately. Verify a document on a sample application and confirm the checklist updates. The Apex results above do not verify the browser interface.

## EMI estimate

Send an authenticated POST request to `/services/apexrest/loan/emi/` with a JSON body such as the following.

```json
{"principal":120000,"annualRate":0,"months":12}
```

The expected monthly instalment is INR 10,000. For automated calculations on records, set the organization default for Enable EMI Calculation in PLO Automation Settings.


## Scope of deployment

The Salesforce project uses three source directories. The reports, dashboards, matching and duplicate rules, page layouts, profiles, role hierarchy, sharing rules, approval process, email configuration and flows belong to the demonstration org. Recreate those items separately for the full walkthrough. See the [configuration inventory](docs/Solution-Design.md#automation-inventory) for the intended behavior.

## Epics and user stories

### A. Applicant records

**US-01** As a loan officer, I want to see all applications for one borrower so I can find the current request without merging separate loans.

**Acceptance check** Two requests link to one borrower. Each has its own document checklist.

### B. Intake and imports

**US-02** As an operations associate, I want to reload a corrected file without creating duplicate applications.

**Acceptance check** Import a corrected amount using the same request key. One updated application remains.

### C. Confidentiality

**US-03** As a branch manager, I want staff to see only authorised cases so another branch cannot read private borrower information.

**Acceptance check** A restricted user cannot open an unshared case or see a protected income field.

### D. Review and decisions

**US-04** As an underwriter, I want missing checks to stop submission and high-value cases to reach a senior reviewer.

**Acceptance check** An incomplete case stays in draft. A high-value case needs two approvals. A rejection ends review and creates a notification.

### E. Repayment estimate

**US-05** As a loan officer, I want an estimated monthly instalment so I can explain how a change in term affects repayment.

**Acceptance check** At zero interest, ₹1,20,000 over 12 months shows ₹10,000 per month. A zero-month term is blocked.

### F. Reliable batch processing

**US-06** As an operations lead, I want to know whether a large upload loses or duplicates records before I use it for a branch batch.

**Acceptance check** Run a 200-record test and reconcile unique requests, checks and failures against the input.

### G. Document checklist

**US-07** As a verifier, I want to mark a check complete while viewing the application so I can immediately see what is missing.

**Acceptance check** After one of two checks is verified, the page shows one remaining item. A failed update displays a useful message.

### H. Review backlog

**US-08** As a lending manager, I want to compare pending cases by channel and age so I can reassign delayed work.

**Acceptance check** Filter the dashboard to online requests and reconcile its counts with the source report.

### I. Operational handover

**US-09** As a new reviewer, I want a worked example so I can follow a case from intake to its decision without help.

**Acceptance check** A colleague can follow the documented example and locate the reason for a second review in the approval history.

## Scope

This academic demonstration uses fictional applicants and example routing rules. Reviewers make the final decisions. The scope ends with the decision notification and excludes live credit checks, disbursement and payment processing.
