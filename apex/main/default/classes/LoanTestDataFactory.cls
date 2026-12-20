@IsTest
public class LoanTestDataFactory {

    // Configure EMI automation for tests
    public static void enableAutomation() {

        PLO_Automation_Settings__c settings =
            new PLO_Automation_Settings__c(
                SetupOwnerId = UserInfo.getOrganizationId(),
                Enable_EMI_Calculation__c = true
            );

        insert settings;
    }

    // Create a sample loan application
    public static Loan_Application__c createLoan(
        Id applicantId,
        Decimal amount,
        Decimal annualRate,
        Integer months,
        String requestKey
    ) {

        return new Loan_Application__c(
            Applicant__c = applicantId,
            Amount__c = amount,
            Annual_Rate__c = annualRate,
            Months__c = months,
            Income__c = 80000,
            Existing_EMI__c = 5000,
            Stage__c = 'Draft',
            Channel__c = 'Branch',
            Request_Key__c = requestKey,
            Decision_Email__c = 'test@example.com'
        );
    }

    // Generate multiple loan applications
    public static List<Loan_Application__c>
        createBulkLoans(Id applicantId, Integer count) {

        List<Loan_Application__c> loans =
            new List<Loan_Application__c>();

        for (Integer i = 0; i < count; i++) {

            loans.add(
                createLoan(
                    applicantId,
                    300000,
                    12,
                    36,
                    'REQ-F-BULK-' + i
                )
            );
        }

        return loans;
    }
}