public with sharing class EMIEventPublisher {

    public static List<Database.SaveResult> publishEvents(
        List<Loan_Application__c> applications,
        String calculationSource
    ) {

        List<EMI_Calculated__e> events =
            new List<EMI_Calculated__e>();

        if (applications == null ||
            applications.isEmpty()) {

            return new List<Database.SaveResult>();
        }

        // Prepare platform events
        for (Loan_Application__c loan : applications) {

            if (loan.Id == null || loan.EMI__c == null) {
                continue;
            }

            EMI_Calculated__e emiEvent =
                new EMI_Calculated__e();

            emiEvent.Loan_Application_ID__c =
                String.valueOf(loan.Id);

            emiEvent.Application_Number__c =
                loan.Name;

            emiEvent.Calculated_EMI__c =
                loan.EMI__c;

            emiEvent.Calculation_Source__c =
                calculationSource;

            events.add(emiEvent);
        }

        if (events.isEmpty()) {
            return new List<Database.SaveResult>();
        }

        // Publish events in bulk
        List<Database.SaveResult> results =
            EventBus.publish(events);

        Integer successful = 0;
        Integer failed = 0;

        // Check event submission results
        for (Database.SaveResult result : results) {

            if (result.isSuccess()) {
                successful++;
            }
            else {
                failed++;

                for (Database.Error err :
                    result.getErrors()) {

                    System.debug(
                        'Event Error = ' +
                        err.getMessage()
                    );
                }
            }
        }

        System.debug('EVENT SUBMISSION COMPLETED');
        System.debug('Total Events = ' + events.size());
        System.debug('Accepted Events = ' + successful);
        System.debug('Failed Events = ' + failed);

        return results;
    }
}