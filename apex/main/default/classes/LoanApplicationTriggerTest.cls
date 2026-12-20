@IsTest
private class LoanApplicationTriggerTest {

    @TestSetup
    static void setupData() {

        LoanTestDataFactory.enableAutomation();

        Loan_Applicant__c applicant =
            new Loan_Applicant__c(
                Name = 'Test Applicant',
                Customer_Key__c = 'CUST-F-001',
                Active__c = true,
                Demo_Email__c = 'test@example.com'
            );

        insert applicant;
    }

    private static Id getApplicantId() {

        return [
            SELECT Id
            FROM Loan_Applicant__c
            WHERE Customer_Key__c = 'CUST-F-001'
            LIMIT 1
        ].Id;
    }

    // Test 1: Automatic EMI calculation
    @IsTest
    static void testInsertLoan() {

        Loan_Application__c loan =
            LoanTestDataFactory.createLoan(
                getApplicantId(),
                120000, 0, 12, 'REQ-F-001'
            );

        Test.startTest();
        insert loan;
        Test.stopTest();

        loan = [
            SELECT EMI__c
            FROM Loan_Application__c
            WHERE Id = :loan.Id
        ];

        System.assertEquals(10000, loan.EMI__c);
    }

    // Test 2: EMI recalculation
    @IsTest
    static void testUpdateLoan() {

        Loan_Application__c loan =
            LoanTestDataFactory.createLoan(
                getApplicantId(),
                120000, 0, 12, 'REQ-F-002'
            );

        insert loan;

        Test.startTest();

        loan.Months__c = 24;
        update loan;

        Test.stopTest();

        loan = [
            SELECT EMI__c
            FROM Loan_Application__c
            WHERE Id = :loan.Id
        ];

        System.assertEquals(5000, loan.EMI__c);
    }

    // Test 3: Invalid loan amount
    @IsTest
    static void testInvalidAmount() {

        Loan_Application__c loan =
            LoanTestDataFactory.createLoan(
                getApplicantId(),
                -1000, 12, 12, 'REQ-F-003'
            );

        Database.SaveResult result =
            Database.insert(loan, false);

        System.assertEquals(false, result.isSuccess());

        System.assert(
            result.getErrors()[0].getMessage()
                .toLowerCase().contains('amount')
        );
    }

    // Test 4: Invalid tenure
    @IsTest
    static void testInvalidTenure() {

        Loan_Application__c loan =
            LoanTestDataFactory.createLoan(
                getApplicantId(),
                120000, 12, 0, 'REQ-F-004'
            );

        Database.SaveResult result =
            Database.insert(loan, false);

        System.assertEquals(false, result.isSuccess());

        String message =
            result.getErrors()[0].getMessage().toLowerCase();

        System.assert(
            message.contains('tenure') ||
            message.contains('term')
        );
    }

    // Test 5: Invalid interest rate
    @IsTest
    static void testInvalidRate() {

        Loan_Application__c loan =
            LoanTestDataFactory.createLoan(
                getApplicantId(),
                120000, -1, 12, 'REQ-F-005'
            );

        Database.SaveResult result =
            Database.insert(loan, false);

        System.assertEquals(false, result.isSuccess());

        System.assert(
            result.getErrors()[0].getMessage()
                .toLowerCase().contains('rate')
        );
    }

    // Test 6: Configurable senior approval
    @IsTest
    static void testSeniorApproval() {

        Loan_Policy__mdt policy =
            Loan_Policy__mdt.getInstance('Default');

        Decimal threshold = policy.Senior_Amount__c;

        Id applicantId = getApplicantId();

        List<Loan_Application__c> loans =
            new List<Loan_Application__c>{
                LoanTestDataFactory.createLoan(
                    applicantId,
                    threshold, 12, 36, 'REQ-F-006'
                ),
                LoanTestDataFactory.createLoan(
                    applicantId,
                    threshold + 1, 12, 36, 'REQ-F-007'
                )
            };

        Test.startTest();
        insert loans;
        Test.stopTest();

        List<Loan_Application__c> results = [
            SELECT Amount__c, Requires_Senior_Approval__c
            FROM Loan_Application__c
            WHERE Id IN :loans
            ORDER BY Amount__c
        ];

        System.assertEquals(2, results.size());

        System.assertEquals(
            false,
            results[0].Requires_Senior_Approval__c
        );

        System.assertEquals(
            true,
            results[1].Requires_Senior_Approval__c
        );
    }

    // Test 7: Bulk processing of 200 records
    @IsTest
    static void testBulkInsert() {

        List<Loan_Application__c> loans =
            LoanTestDataFactory.createBulkLoans(
                getApplicantId(), 200
            );

        Test.startTest();

        insert loans;

        System.debug(
            'SOQL Queries Used = ' + Limits.getQueries()
        );

        System.debug(
            'DML Statements Used = ' +
            Limits.getDmlStatements()
        );

        Test.stopTest();

        List<Loan_Application__c> results = [
            SELECT Id, EMI__c, Request_Key__c
            FROM Loan_Application__c
            WHERE Id IN :loans
        ];

        System.assertEquals(200, results.size());

        Set<String> requestKeys = new Set<String>();

        for (Loan_Application__c loan : results) {

            System.assertEquals(9964.29, loan.EMI__c);

            requestKeys.add(loan.Request_Key__c);
        }

        System.assertEquals(200, requestKeys.size());

        System.debug('BULK TEST PASSED - 200 RECORDS');
    }

    // Test 8: Automation switch disabled
    @IsTest
    static void testAutomationDisabled() {

        PLO_Automation_Settings__c settings =
            PLO_Automation_Settings__c.getOrgDefaults();

        settings.Enable_EMI_Calculation__c = false;
        update settings;

        Loan_Application__c loan =
            LoanTestDataFactory.createLoan(
                getApplicantId(),
                120000, 0, 12, 'REQ-F-008'
            );

        loan.EMI__c = 4000;

        Test.startTest();
        insert loan;
        Test.stopTest();

        loan = [
            SELECT EMI__c
            FROM Loan_Application__c
            WHERE Id = :loan.Id
        ];

        System.assertEquals(4000, loan.EMI__c);
    }
}