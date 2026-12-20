trigger LoanApplicationTrigger on Loan_Application__c (
    before insert,
    before update,
    after insert,
    after update
) {

    // Calculate and validate EMI
    if (Trigger.isBefore) {

        LoanApplicationTriggerHandler.beforeSave(
            Trigger.new
        );
    }

    // Publish EMI calculation events
    if (Trigger.isAfter) {

        PLO_Automation_Settings__c settings =
            PLO_Automation_Settings__c.getInstance();

        if (settings != null &&
            settings.Enable_EMI_Calculation__c == true) {

            List<Loan_Application__c> changedLoans =
                new List<Loan_Application__c>();

            for (Loan_Application__c loan : Trigger.new) {

                if (loan.EMI__c == null) {
                    continue;
                }

                if (Trigger.isInsert ||
                    loan.EMI__c !=
                    Trigger.oldMap.get(loan.Id).EMI__c) {

                    changedLoans.add(loan);
                }
            }

            if (!changedLoans.isEmpty()) {

                EMIEventPublisher.publishEvents(
                    changedLoans,
                    'Loan Application Trigger'
                );
            }
        }
    }
}