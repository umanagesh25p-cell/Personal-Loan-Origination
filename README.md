# Personal Loan Origination

Banking & Retail Lending | Meridian National Bank

**Project status** — Planning and documentation. Salesforce implementation and testing are pending.

## Project overview

Meridian National Bank needs one way to track personal loan requests from branches, online forms and bulk uploads. Loan officers will use Salesforce to check documents and submit complete requests. Reviewers will record decisions, and managers will monitor pending work.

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
