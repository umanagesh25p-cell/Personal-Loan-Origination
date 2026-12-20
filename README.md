# Personal Loan Origination

**Salesforce CRM · Banking and retail lending**  
Duda Uma Nagesh · Anil Neerukonda Institute of Technology and Sciences (ANITS)

Loan officers at the fictional Meridian National Bank use this Salesforce app to track applications, estimate monthly instalments, verify documents and route loans for approval.

When a spreadsheet corrects an online request, the officer can update the existing loan by its request key. A second loan for the same borrower gets its own key, checklist and approval history.

**92% org-wide Apex coverage** · **100% pass rate** · **200 applications and 400 document checks in the bulk test**  
Second Salesforce org · 20 December 2026 · [Test results](#test-results)

[Problem statement](Personal-Loan-Origination-Problem-Statement.pdf) · [Solution design](docs/Solution-Design.md) · [Field dictionary](docs/field-dictionary.csv) · [10 acceptance scenarios](docs/Solution-Design.md#acceptance-walkthrough) · [Setup](#setup)

## How a loan moves through review

The diagram shows the standard workflow in the demo org. [Setup](#setup) explains which parts need separate Salesforce configuration.

```mermaid
flowchart TD
    A["Branch, online or bulk request"] --> B["Create or update the draft by request key"]
    B --> C{"Identity and income verified?"}
    C -->|No| D["Keep in Draft and show missing checks"]
    D --> C
    C -->|Yes| E["Loan Review Queue"]
    E --> F{"Branch decision"}
    F -->|Reject| G["Rejected"]
    F -->|Approve| H{"Above ₹5,00,000?"}
    H -->|No| I["Approved"]
    H -->|Yes| J{"Senior decision"}
    J -->|Approve| I
    J -->|Reject| G
    I --> K["Send decision notice"]
    G --> K
```

### Two applications, two approval paths

| Demo record | Requested amount | What the reviewer sees in Approval History |
| --- | ---: | --- |
| LA-00009 | ₹3,00,000 | Branch approval completes the decision. |
| LA-00012 | ₹7,50,000 | The loan stays Under Review after branch approval. Senior approval completes the decision. |

The [default loan policy](schema/main/default/customMetadata/Loan_Policy.Default.md-meta.xml) requires senior review **above** ₹5,00,000. A request for exactly ₹5,00,000 follows the branch-only path. The trigger evaluates this rule even when automatic monthly instalment calculation is disabled.

## Salesforce components

| Capability | Implementation | Where to look |
| --- | --- | --- |
| Borrowers and requests | Loan Applicant and Loan Application use separate customer and request keys. Application Party links co-applicants and guarantors to a loan. | [Data model](docs/Solution-Design.md#entity-relationship-diagram) · [Object definitions](schema/main/default/objects) |
| Intake and validation | Validation rules check the starting stage, monthly income and loan terms. Corrected imports reuse the request key. | [Validation rules](schema/main/default/objects/Loan_Application__c/validationRules) |
| Document verification | A Lightning Web Component displays Document Check records. Its Apex controller checks that the selected document belongs to the loan before updating it. | [Checklist UI](ui/main/default/lwc/loanDocumentChecklist) · [Controller](apex/main/default/classes/LoanChecklistController.cls) |
| Repayment estimate | The record trigger and REST endpoint share an Apex service for standard and zero-interest equated monthly instalments (EMIs). | [Trigger handler](apex/main/default/classes/LoanApplicationTriggerHandler.cls) · [EMI service](apex/main/default/classes/LoanEMIService.cls) · [REST API](apex/main/default/classes/LoanEMIRestAPI.cls) |
| Background processing | Queueable Apex recalculates a single loan. Batch and scheduled Apex handle groups of loans. A platform event carries the calculation result. | [Queueable](apex/main/default/classes/LoanEMIQueueable.cls) · [Batch](apex/main/default/classes/LoanEMIBackfillBatch.cls) · [Scheduler](apex/main/default/classes/LoanEMIScheduler.cls) · [Subscriber](apex/main/default/triggers/EMICalculatedSubscriber.trigger) |
| Review and notification | A record-triggered Flow checks for verified identity and income on the same loan. The approval process routes eligible cases and sends the decision notice. | [Demo org automation](docs/Solution-Design.md#automation-inventory) |

### Access and reporting

Loan records start private. Record sharing controls which requests a user can open. Field permissions control access to income, existing EMI and verification actions. In the [security walkthrough](docs/Solution-Design.md#security-matrix), a restricted officer can open LA-00007 but cannot open LA-00008.

The dynamic dashboard shows workload by stage, channel and age for the current user. To check its totals, select **Online** and compare the count and amount with the source report under the same account. Use the missing-checks report to find applications that have no checklist yet.

## Test results

| Check | Recorded result |
| --- | --- |
| Apex deployment | 49 of 49 tests passed |
| Separate Salesforce CLI run | 53 entries reported, 100% pass rate, zero failures and zero skips |
| Org-wide Apex coverage | 92% against a project target above 90% |
| Lowest class coverage | `LoanChecklistController` at 81% |
| [Bulk reconciliation](apex/main/default/classes/LoanBulkReconciliationTest.cls) | 200 unique requests updated, 400 related checks preserved, zero failed updates |

The CLI report also lists four test setup methods. The [policy tests](apex/main/default/classes/LoanPolicyBoundaryTest.cls) cover missing configuration. Coverage measures the executable Apex lines exercised across the org. Browser behaviour, sharing, emails and reports have separate [acceptance checks](docs/Solution-Design.md#acceptance-walkthrough).

## Setup

Use Salesforce CLI and a fresh Developer Edition org with API 68.0 support. Run the commands from the repository root using fictional data. If the org is already connected, skip login and replace `PLO_Test` with its alias.

### 1. Deploy the schema and run Apex tests

```sh
sf org login web --alias PLO_Test
sf project deploy start --target-org PLO_Test --source-dir schema --wait 30
sf org assign permset --target-org PLO_Test --name PLO_Apex_Test_Access
sf project deploy start --target-org PLO_Test --source-dir apex --test-level RunLocalTests --wait 30
sf apex run test --target-org PLO_Test --test-level RunLocalTests --code-coverage --result-format human --wait 30
```

Use `PLO_Apex_Test_Access` only for the test administrator in an isolated org. It grants write access to financial fields for test setup. Remove the assignment after testing.

### 2. Add the Lightning checklist

```sh
sf project deploy start --target-org PLO_Test --source-dir ui --wait 30
```

In Lightning App Builder, add **Loan Document Checklist** to the Loan Application record page. Save and activate the page. Assign `Loan_Checklist_Access` to reviewers and configure record, object and field access. Verify one of two documents and confirm the checklist refreshes to show one remaining item.

### 3. Configure the demonstration org

The [Salesforce project](sfdx-project.json) contains three source directories, [schema](schema), [apex](apex) and [ui](ui). The full walkthrough also requires these org-specific steps.

- Add members to the review queue and configure profiles, roles, sharing, user assignments and page layouts.
- Set the organisation default for **Enable EMI Calculation** in **PLO Automation Settings** to enable automatic estimates on records.
- Configure the matching and duplicate rules, review Flow, approval process, email actions, reports and dashboards using the [solution design](docs/Solution-Design.md).

## Try the EMI endpoint

Send an authenticated `POST` request to `/services/apexrest/loan/emi/` with a JSON body.

```json
{
  "principal": 120000,
  "annualRate": 0,
  "months": 12
}
```

For this zero-interest loan, expect HTTP 200 with `estimatedEMI` of ₹10,000, `totalPayment` of ₹1,20,000 and `totalInterest` of ₹0. Changing `months` to zero should return HTTP 400.

## Epics and user stories

<details>
<summary>View all nine user stories and acceptance checks (US-01 to US-09)</summary>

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

</details>

## Scope and next steps

This academic demonstration uses fictional records. Reviewers make the lending decision. The project ends at notification and excludes live credit checks, disbursement and payment processing.

Further work could measure time spent specifically in review, test self-approval restrictions and extend [checklist tests](apex/main/default/classes/LoanChecklistControllerTest.cls) for restricted users and failed updates.
