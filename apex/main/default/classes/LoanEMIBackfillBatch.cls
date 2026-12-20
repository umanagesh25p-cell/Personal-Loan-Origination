public with sharing class LoanEMIBackfillBatch
    implements Database.Batchable<SObject>,
               Database.Stateful {
    private Boolean previewOnly;

    private Integer processed = 0;
    private Integer successful = 0;
    private Integer failed = 0;

    public LoanEMIBackfillBatch(Boolean previewOnly) {
        this.previewOnly = (previewOnly != false);
    }

    public Database.QueryLocator start(
        Database.BatchableContext bc
    ) {

        return Database.getQueryLocator([
            SELECT Id, Name,
                   Amount__c,
                   Annual_Rate__c,
                   Months__c,
                   EMI__c,
                   Stage__c
            FROM Loan_Application__c
            WHERE EMI__c = NULL
            WITH USER_MODE
        ]);
    }

    public void execute(
        Database.BatchableContext bc,
        List<Loan_Application__c> scope
    ) {

        PLO_Automation_Settings__c settings =
            PLO_Automation_Settings__c.getInstance();

        if (settings == null ||
            settings.Enable_EMI_Calculation__c != true) {

            System.debug('EMI automation is disabled.');
            return;
        }

        List<Loan_Application__c> updates =
            new List<Loan_Application__c>();

        Map<Id, Loan_Application__c> scopeMap =
            new Map<Id, Loan_Application__c>(scope);

        Set<Id> loanIds = scopeMap.keySet();

        List<Loan_Application__c> loans = [
            SELECT Id, Name, Amount__c,
                   Annual_Rate__c, Months__c,
                   EMI__c, Stage__c
            FROM Loan_Application__c
            WHERE Id IN :loanIds
            AND EMI__c = NULL
            WITH USER_MODE
            FOR UPDATE
        ];

        for (Loan_Application__c loan : loans) {

            processed++;

            try {

                Integer months = loan.Months__c == null
                    ? null
                    : loan.Months__c.intValue();

                Decimal calculatedEMI =
                    LoanEMIService.estimate(
                        loan.Amount__c,
                        loan.Annual_Rate__c,
                        months
                    );

                System.debug(
                    'Application = ' + loan.Name +
                    ' | EMI = ' + calculatedEMI
                );

                if (previewOnly) {
                    successful++;
                }
                else {
                    updates.add(
                        new Loan_Application__c(
                            Id = loan.Id,
                            EMI__c = calculatedEMI
                        )
                    );
                }

            } catch (
                BaseEMICalculator.InvalidInputException ex
            ) {

                failed++;

                System.debug(
                    'Failed = ' + loan.Name +
                    ' | Reason = ' + ex.getMessage()
                );
            }
        }

        if (!updates.isEmpty()) {

            Database.SaveResult[] results =
                Database.update(
                    updates,
                    false,
                    AccessLevel.USER_MODE
                );

            for (Database.SaveResult result : results) {

                if (result.isSuccess()) {
                    successful++;
                }
                else {
                    failed++;

                    System.debug(
                        'Update failed = ' +
                        result.getErrors()[0].getMessage()
                    );
                }
            }
        }
    }

    public void finish(Database.BatchableContext bc) {

        System.debug('BATCH PROCESSING COMPLETED');
        System.debug('Preview Only = ' + previewOnly);
        System.debug('Total Processed = ' + processed);
        System.debug('Successful = ' + successful);
        System.debug('Failed = ' + failed);
        System.debug('Job ID = ' + bc.getJobId());
    }
}