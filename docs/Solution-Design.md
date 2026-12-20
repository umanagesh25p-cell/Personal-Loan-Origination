# Personal Loan Origination · Solution design

[Project README](../README.md) · [Field dictionary](field-dictionary.csv) · [Validation rules](../schema/main/default/objects/Loan_Application__c/validationRules)

A customer can submit several loan requests. Each request needs its own document checks, estimate and approval history. The request key identifies a single request across repeated imports. The customer key identifies the borrower across requests.

## Entity relationship diagram

```mermaid
erDiagram
    Loan_Applicant ||..o{ Loan_Application : "primary applicant lookup"
    Loan_Applicant ||--o{ Application_Party : "participates through"
    Loan_Application ||--o{ Application_Party : "has parties"
    Loan_Application ||--o{ Document_Check : "owns checks"
    Loan_Applicant {
        string Customer_Key__c UK
        boolean Active__c
    }
    Loan_Application {
        string Request_Key__c UK
        string Stage__c
        decimal Amount__c
        decimal EMI__c
        boolean Requires_Senior_Approval__c
    }
    Application_Party {
        string Role__c
    }
    Document_Check {
        string Kind__c
        boolean Verified__c
    }
```

The required applicant lookup filters for active applicants. A junction record holds the role of each additional participant. Master-detail links tie each check to one loan and allow a roll-up of verified checks. The review flow checks the two document types individually so two copies of one type cannot satisfy both requirements.

## Security matrix

The demonstration starts with private applicant and application records. Record access, object permissions and field permissions are separate checks.

| User or role | Record access in the demonstration | Field access and purpose |
| --- | --- | --- |
| Loan officer · Arjun Kumar | Own branch and explicitly shared cases | Can enter income and existing EMI with financial access. Reads verification status. |
| Restricted officer · Vikram Singh | Can open LA-00007. Cannot open LA-00008. | Protected financial fields hidden. Reads verification status. |
| Branch manager · Meera Rao | Reviews visible branch cases including LA-00008 | Can edit Verified and read the decision email field. |
| Test administrator | Isolated second org | Assign PLO_Apex_Test_Access for test data setup only. Remove it after testing. |

The checklist uses [LoanChecklistController](../apex/main/default/classes/LoanChecklistController.cls). The UI permission set grants access to the controller. Access to the underlying records and fields must be configured separately.

## Automation inventory

| Point in the process | Implementation | Expected result |
| --- | --- | --- |
| Import | External identifiers and org duplicate rule | Correct a request in place. Block an applicant with matching name and email. |
| Save | Metadata validation rules | Require income, valid terms and a Draft start. The migration exception only allows an Under Review start. |
| Estimate and escalation | [Trigger handler](../apex/main/default/classes/LoanApplicationTriggerHandler.cls) and loan policy | Check the configured limits, calculate EMI when enabled and flag amounts above INR 500,000. |
| Enter review | Before-save record-triggered flow in the demo org | Check verified identity and income on this loan. Block incomplete requests and assign eligible requests to the Loan Review Queue. |
| Decide | Approval process and email actions in the demo org | Branch review followed by senior review for flagged cases. Send the decision notice. |
| Correct or recalculate | Queueable, batch, scheduler and platform event | Process corrections and publish calculation results. Configure scheduling and the automation default in the target org. |
| Verify | [Lightning component](../ui/main/default/lwc/loanDocumentChecklist) and Apex | Check that the document belongs to the loan, verify it and refresh the checklist. |
| Monitor | Reports and dynamic dashboard in the demo org | Compare stage, channel, missing checks, amount bands and review age within the viewer's access. |

### Flow and Apex decisions

Administrators can inspect the document routing decisions in Flow Builder and adjust the approval steps in Setup. Apex provides one reusable calculation for record changes and REST requests, handles collections of loans, and supports scheduled recalculation. A Lightning web component keeps verification on the record page.

## Acceptance walkthrough

Use fictional data in a test org. Configure the org-specific items in the README before the walkthrough. The application numbers below refer to the demonstration org. Fresh orgs generate their own numbers.

| Case | Action | Expected result |
| --- | --- | --- |
| 01 | Create a draft for an active applicant and a second request for the same person. | Two distinct applications link to one borrower. |
| 02 | Correct a request using its original external key. | The amount changes and the request count stays the same. |
| 03 | Attempt to save an applicant with the same name and email. | A duplicate warning blocks the save. |
| 04 | Enter zero income, then supply valid income. | The first save fails and the corrected draft saves. |
| 05 | Use INR 120,000 over 12 months at 0% with automation enabled. | The monthly estimate is INR 10,000. |
| 06 | Attempt review with only identity verified. Verify income and retry. | The draft is protected until both checks pass. The queue takes ownership. |
| 07 | Approve an eligible INR 300,000 request. | The branch approval completes the decision. Check the notification. |
| 08 | Approve INR 750,000 at branch level and inspect history. Then complete senior review. | It remains Under Review until the second approval. |
| 09 | Reject a separate eligible case and inspect the decision notice. | Rejection ends the review and the notice identifies the request. |
| 10 | Compare manager and restricted views, then filter the dashboard by Online. | Restricted records stay hidden. Compare the filtered count with the report under the same user. |

## Worked example

Open LA-00012 in the demonstration org. Check the INR 750,000 amount against the INR 500,000 threshold, then open the identity and income checks. Approval History shows the branch decision followed by senior approval. Compare with LA-00009 at INR 300,000, where the branch decision completed the review. Use separate submitter and senior reviewer accounts in a live implementation.

## Reconciliation and limitations

The bulk test updates 200 unique requests and reconciles 400 checks. The second-org local test run reported 92% overall Apex coverage. The figures measure Apex execution. Verify browser behavior, sharing, email delivery, flow activation and dashboard visibility separately. This project uses synthetic records and does not perform credit checks, disbursement or collections.
