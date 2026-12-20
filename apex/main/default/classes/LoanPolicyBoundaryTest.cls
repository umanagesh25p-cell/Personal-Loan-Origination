@IsTest
private class LoanPolicyBoundaryTest {
    @IsTest
    static void missingRateReturnsConfigurationError() {
        RestContext.response = new RestResponse();
        LoanEMIRestAPI.policyOverride = new Loan_Policy__mdt(Max_Tenure__c = 120);
        LoanEMIRestAPI.calculateEMI(120000, 8, 12);
        Assert.areEqual(500, RestContext.response.statusCode);
        Map<String,Object> body = (Map<String,Object>) JSON.deserializeUntyped(
            RestContext.response.responseBody.toString());
        Assert.areEqual(false, body.get('success'));
        Assert.areEqual('Loan policy configuration is missing.', body.get('message'));
        Assert.isFalse(body.containsKey('estimatedEMI'));
    }

    @IsTest
    static void invalidThresholdRejectsWholeInputList() {
        LoanApplicationTriggerHandler.policyOverride = new Loan_Policy__mdt(Senior_Amount__c = 0);
        List<Loan_Application__c> loans = LoanTestDataFactory.createBulkLoans(null, 2);
        LoanApplicationTriggerHandler.beforeSave(loans);
        for (Loan_Application__c loan : loans) {
            Assert.areEqual(1, loan.getErrors().size());
            Assert.areEqual('Senior approval policy configuration is missing or invalid.',
                loan.getErrors()[0].getMessage());
            Assert.isNull(loan.EMI__c);
        }
    }

    @IsTest
    static void missingTenureStopsCalculation() {
        LoanTestDataFactory.enableAutomation();
        LoanApplicationTriggerHandler.policyOverride = new Loan_Policy__mdt(
            Senior_Amount__c = 500000, Max_Annual_Rate__c = 100);
        List<Loan_Application__c> loans = LoanTestDataFactory.createBulkLoans(null, 1);
        LoanApplicationTriggerHandler.beforeSave(loans);
        Assert.areEqual(1, loans[0].getErrors().size());
        Assert.areEqual('Loan policy configuration is missing.', loans[0].getErrors()[0].getMessage());
        Assert.isNull(loans[0].EMI__c);
    }

    @IsTest
    static void approvalIsStrictlyAboveLimit() {
        LoanApplicationTriggerHandler.policyOverride = new Loan_Policy__mdt(
            Senior_Amount__c = 500000, Max_Tenure__c = 120, Max_Annual_Rate__c = 100);
        List<Loan_Application__c> loans = LoanTestDataFactory.createBulkLoans(null, 2);
        loans[0].Amount__c = 500000;
        loans[1].Amount__c = 500001;
        LoanApplicationTriggerHandler.beforeSave(loans);
        Assert.isFalse(loans[0].hasErrors());
        Assert.isFalse(loans[1].hasErrors());
        Assert.isFalse(loans[0].Requires_Senior_Approval__c);
        Assert.isTrue(loans[1].Requires_Senior_Approval__c);
    }

    @IsTest
    static void incompleteLoansProduceNoEvents() {
        Assert.isTrue(EMIEventPublisher.publishEvents(null, 'Test').isEmpty());
        Assert.isTrue(EMIEventPublisher.publishEvents(new List<Loan_Application__c>(), 'Test').isEmpty());
        List<Loan_Application__c> loans = new List<Loan_Application__c>{
            new Loan_Application__c(EMI__c = 2000),
            new Loan_Application__c(Id = Id.valueOf(
                Loan_Application__c.SObjectType.getDescribe().getKeyPrefix() + '000000000001'))
        };
        Assert.isTrue(EMIEventPublisher.publishEvents(loans, 'Test').isEmpty());
    }

    @IsTest
    static void missingQueueTargetDoesNoDml() {
        LoanTestDataFactory.enableAutomation();
        Test.startTest();
        new LoanEMIQueueable(null).execute(null);
        Integer writes = Limits.getDmlStatements();
        Test.stopTest();
        Assert.areEqual(0, writes);
    }

    @IsTest
    static void disabledBatchDoesNotQueryOrWriteLoans() {
        insert new PLO_Automation_Settings__c(SetupOwnerId = UserInfo.getOrganizationId(),
            Enable_EMI_Calculation__c = false);
        LoanEMIBackfillBatch batch = new LoanEMIBackfillBatch(false);
        Test.startTest();
        batch.execute(null, LoanTestDataFactory.createBulkLoans(null, 1));
        Integer queries = Limits.getQueries();
        Integer writes = Limits.getDmlStatements();
        Test.stopTest();
        Assert.areEqual(0, queries);
        Assert.areEqual(0, writes);
    }
}
