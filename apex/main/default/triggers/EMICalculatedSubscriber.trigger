trigger EMICalculatedSubscriber
    on EMI_Calculated__e (after insert) {

    System.debug('PLATFORM EVENT RECEIVED');

    System.debug(
        'Total Events Received = ' +
        Trigger.new.size()
    );

    for (EMI_Calculated__e eventRecord : Trigger.new) {

        System.debug(
            'Loan Application ID = ' +
            eventRecord.Loan_Application_ID__c
        );

        System.debug(
            'Application Number = ' +
            eventRecord.Application_Number__c
        );

        System.debug(
            'Calculated EMI = ' +
            eventRecord.Calculated_EMI__c
        );

        System.debug(
            'Calculation Source = ' +
            eventRecord.Calculation_Source__c
        );
    }

    System.debug('EVENT PROCESSING COMPLETED');
}