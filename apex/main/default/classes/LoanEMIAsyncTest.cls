@IsTest
private class LoanEMIAsyncTest {

    @TestSetup
    static void setupData() {

        // Temporarily disable automatic EMI calculation
        PLO_Automation_Settings__c settings =
            new PLO_Automation_Settings__c(
                SetupOwnerId = UserInfo.getOrganizationId(),
                Enable_EMI_Calculation__c = false
            );

        insert settings;

        Loan_Applicant__c applicant =
            new Loan_Applicant__c(
                Name = 'Async Test Applicant',
                Customer_Key__c = 'CUST-ASYNC-001',
                Active__c = true,
                Demo_Email__c = 'async@example.com'
            );

        insert applicant;

        // Loan with missing EMI
        Loan_Application__c loan1 =
            LoanTestDataFactory.createLoan(
                applicant.Id,
                120000,
                0,
                12,
                'REQ-ASYNC-001'
            );

        loan1.EMI__c = null;

        // Loan with incorrect EMI
        Loan_Application__c loan2 =
            LoanTestDataFactory.createLoan(
                applicant.Id,
                120000,
                0,
                40,
                'REQ-ASYNC-002'
            );

        loan2.EMI__c = 4000;

        // Loan with correct EMI
        Loan_Application__c loan3 =
            LoanTestDataFactory.createLoan(
                applicant.Id,
                120000,
                0,
                12,
                'REQ-ASYNC-003'
            );

        loan3.EMI__c = 10000;

        insert new List<Loan_Application__c>{
            loan1, loan2, loan3
        };

        // Restore automation
        settings.Enable_EMI_Calculation__c = true;
        update settings;
    }

    // Test 1: Batch Apex actual execution
    @IsTest
    static void testBatchExecution() {

        Test.startTest();

        Id jobId = Database.executeBatch(
            new LoanEMIBackfillBatch(false),
            100
        );

        Test.stopTest();

        Loan_Application__c loan = [
            SELECT EMI__c
            FROM Loan_Application__c
            WHERE Request_Key__c = 'REQ-ASYNC-001'
        ];

        System.assertEquals(10000, loan.EMI__c);

        AsyncApexJob job = [
            SELECT Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE Id = :jobId
        ];

        System.assertEquals('Completed', job.Status);
        System.assertEquals(0, job.NumberOfErrors);
    }

    // Test 2: Batch preview mode
    @IsTest
    static void testBatchPreview() {

        Test.startTest();

        Database.executeBatch(
            new LoanEMIBackfillBatch(true),
            100
        );

        Test.stopTest();

        Loan_Application__c loan = [
            SELECT EMI__c
            FROM Loan_Application__c
            WHERE Request_Key__c = 'REQ-ASYNC-001'
        ];

        System.assertEquals(
            null,
            loan.EMI__c,
            'Preview should not update records.'
        );
    }

    // Test 3: Queueable corrects incorrect EMI
    @IsTest
    static void testQueueableUpdate() {

        Loan_Application__c loan = [
            SELECT Id, EMI__c
            FROM Loan_Application__c
            WHERE Request_Key__c = 'REQ-ASYNC-002'
        ];

        System.assertEquals(4000, loan.EMI__c);

        Test.startTest();

        System.enqueueJob(
            new LoanEMIQueueable(loan.Id)
        );

        Test.stopTest();

        loan = [
            SELECT EMI__c
            FROM Loan_Application__c
            WHERE Id = :loan.Id
        ];

        System.assertEquals(3000, loan.EMI__c);
    }

    // Test 4: Queueable with correct EMI
    @IsTest
    static void testQueueableNoChange() {

        Loan_Application__c loan = [
            SELECT Id, EMI__c
            FROM Loan_Application__c
            WHERE Request_Key__c = 'REQ-ASYNC-003'
        ];

        Test.startTest();

        System.enqueueJob(
            new LoanEMIQueueable(loan.Id)
        );

        Test.stopTest();

        loan = [
            SELECT EMI__c
            FROM Loan_Application__c
            WHERE Id = :loan.Id
        ];

        System.assertEquals(10000, loan.EMI__c);
    }

    // Test 5: Queueable with automation disabled
    @IsTest
    static void testQueueableDisabled() {

        PLO_Automation_Settings__c settings =
            PLO_Automation_Settings__c.getOrgDefaults();

        settings.Enable_EMI_Calculation__c = false;
        update settings;

        Loan_Application__c loan = [
            SELECT Id, EMI__c
            FROM Loan_Application__c
            WHERE Request_Key__c = 'REQ-ASYNC-002'
        ];

        Test.startTest();

        System.enqueueJob(
            new LoanEMIQueueable(loan.Id)
        );

        Test.stopTest();

        loan = [
            SELECT EMI__c
            FROM Loan_Application__c
            WHERE Id = :loan.Id
        ];

        System.assertEquals(4000, loan.EMI__c);
    }

    // Test 6: Scheduled Apex registration
    @IsTest
    static void testScheduledApex() {

        Test.startTest();

        String jobId = System.schedule(
            'Loan EMI Scheduler Test',
            '0 0 2 15 3 ? 2099',
            new LoanEMIScheduler()
        );

        CronTrigger scheduledJob = [
            SELECT Id, CronExpression
            FROM CronTrigger
            WHERE Id = :jobId
        ];

        System.assertEquals(
            '0 0 2 15 3 ? 2099',
            scheduledJob.CronExpression
        );

        Test.stopTest();
    }

    // Test 7: Scheduler launches batch
    @IsTest
    static void testSchedulerExecution() {

        Test.startTest();

        LoanEMIScheduler scheduler =
            new LoanEMIScheduler();

        scheduler.execute(null);

        Test.stopTest();

        Loan_Application__c loan = [
            SELECT EMI__c
            FROM Loan_Application__c
            WHERE Request_Key__c = 'REQ-ASYNC-001'
        ];

        System.assertEquals(10000, loan.EMI__c);
    }

    // Test 8: Scheduler with automation disabled
    @IsTest
    static void testSchedulerDisabled() {

        PLO_Automation_Settings__c settings =
            PLO_Automation_Settings__c.getOrgDefaults();

        settings.Enable_EMI_Calculation__c = false;
        update settings;

        Test.startTest();

        new LoanEMIScheduler().execute(null);

        Test.stopTest();

        Loan_Application__c loan = [
            SELECT EMI__c
            FROM Loan_Application__c
            WHERE Request_Key__c = 'REQ-ASYNC-001'
        ];

        System.assertEquals(null, loan.EMI__c);
    }
}