public with sharing class LoanEMIScheduler
    implements Schedulable {

    public void execute(SchedulableContext context) {

        // Check automation settings
        PLO_Automation_Settings__c settings =
            PLO_Automation_Settings__c.getInstance();

        if (settings == null ||
            settings.Enable_EMI_Calculation__c != true) {

            System.debug('EMI automation is disabled.');
            return;
        }

        // Retrieve loan policy
        Loan_Policy__mdt policy =
            Loan_Policy__mdt.getInstance('Default');

        if (policy == null ||
            policy.Batch_Size__c == null ||
            policy.Batch_Size__c < 1 ||
            policy.Batch_Size__c > 2000) {

            System.debug('Invalid batch configuration.');
            return;
        }

        // Retrieve configured batch size
        Integer batchSize =
            policy.Batch_Size__c.intValue();

        // Launch existing Batch Apex
        Id batchJobId = Database.executeBatch(
            new LoanEMIBackfillBatch(false),
            batchSize
        );

        System.debug('SCHEDULER EXECUTED SUCCESSFULLY');
        System.debug('Batch Size = ' + batchSize);
        System.debug('Batch Job ID = ' + batchJobId);
        System.debug('Execution Time = ' + System.now());
    }
}