public with sharing class LoanEMIQueueable
    implements Queueable {

    private Id applicationId;

    public LoanEMIQueueable(Id applicationId) {
        this.applicationId = applicationId;
    }

    public void execute(QueueableContext context) {

        // Check automation settings
        PLO_Automation_Settings__c settings =
            PLO_Automation_Settings__c.getInstance();

        if (settings == null ||
            settings.Enable_EMI_Calculation__c != true) {

            System.debug('EMI automation is disabled.');
            return;
        }

        // Retrieve the loan application
        List<Loan_Application__c> loans = [
            SELECT Id,
                   Name,
                   Amount__c,
                   Annual_Rate__c,
                   Months__c,
                   EMI__c,
                   Stage__c
            FROM Loan_Application__c
            WHERE Id = :applicationId
            WITH USER_MODE
            FOR UPDATE
        ];

        if (loans.isEmpty()) {
            System.debug('Loan application not found.');
            return;
        }

        Loan_Application__c loan = loans[0];

        // Process draft applications only
        if (loan.Stage__c != 'Draft') {
            System.debug('Application is not in Draft stage.');
            return;
        }

        Decimal previousEMI = loan.EMI__c;

        // Calculate EMI
        Decimal calculatedEMI =
            LoanEMIService.estimate(
                loan.Amount__c,
                loan.Annual_Rate__c,
                loan.Months__c == null
                    ? null
                    : loan.Months__c.intValue()
            );

        // Avoid unnecessary updates
        if (previousEMI != calculatedEMI) {

            Loan_Application__c loanUpdate =
                new Loan_Application__c(
                    Id = loan.Id,
                    EMI__c = calculatedEMI
                );

            update as user loanUpdate;

            System.debug('EMI updated successfully.');
        }
        else {
            System.debug('EMI is already correct.');
        }

        System.debug('QUEUEABLE EXECUTION COMPLETED');
        System.debug('Application = ' + loan.Name);
        System.debug('Previous EMI = ' + previousEMI);
        System.debug('Calculated EMI = ' + calculatedEMI);
        System.debug('Job ID = ' + context.getJobId());
    }
}