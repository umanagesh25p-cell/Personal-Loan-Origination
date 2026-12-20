@IsTest(SeeAllData=false)
private class LoanChecklistControllerTest {
    private static String requestKey(Integer i) {
        return 'US07-REQ-' + String.valueOf(i);
    }

    @TestSetup
    static void prepareBatch() {
        Loan_Applicant__c applicant = new Loan_Applicant__c(
            Name = 'Batch Test Applicant', Active__c = true,
            Customer_Key__c = 'US07-TEST-APPLICANT',
            Demo_Email__c = 'us07@example.com'
        );
        insert applicant;

        List<Loan_Application__c> loans = new List<Loan_Application__c>();
        for (Integer i = 1; i <= 2; i++) {
            loans.add(new Loan_Application__c(
                Applicant__c = applicant.Id, Request_Key__c = requestKey(i),
                Channel__c = 'Branch', Stage__c = 'Draft', Amount__c = 120000,
                Annual_Rate__c = 0, Months__c = 24, Income__c = 80000,
                Existing_EMI__c = 5000
            ));
        }
        insert loans;

        List<Document_Check__c> checks = new List<Document_Check__c>();
        for (Loan_Application__c loan : loans) {
            for (String kind : new List<String>{'Identity', 'Income'}) {
                checks.add(new Document_Check__c(
                    Application__c = loan.Id, Kind__c = kind,
                    Check_Key__c = loan.Request_Key__c + '-' + kind,
                    Verified__c = false
                ));
            }
        }
        insert checks;
    }
    @IsTest static void verifyOneAndRefresh() {
        Id loan = [SELECT Id FROM Loan_Application__c WHERE Request_Key__c = 'US07-REQ-1'].Id;
        List<Document_Check__c> rows = LoanChecklistController.getChecks(loan);
        System.assertEquals(2, rows.size());
        Test.startTest();
        LoanChecklistController.verifyCheck(loan, rows[0].Id);
        LoanChecklistController.verifyCheck(loan, rows[0].Id);
        Test.stopTest();
        rows = LoanChecklistController.getChecks(loan);
        System.assertEquals(2, rows.size());
        System.assertEquals(true, rows[0].Verified__c);
        System.assertEquals(false, rows[1].Verified__c);
    }
    @IsTest static void rejectWrongLoan() {
        List<Loan_Application__c> loans = [SELECT Id FROM Loan_Application__c LIMIT 2];
        Id first = loans[0].Id;
        Id checkId = LoanChecklistController.getChecks(first)[0].Id;
        try {
            LoanChecklistController.verifyCheck(loans[1].Id, checkId);
            System.assert(false, 'Cross-loan verification must fail');
        } catch (AuraHandledException expected) {
            System.assertEquals(false, LoanChecklistController.getChecks(first)[0].Verified__c);
        }
    }
    @IsTest static void emptyChecklist() {
        Id loan = [SELECT Id FROM Loan_Application__c LIMIT 1].Id;
        delete [SELECT Id FROM Document_Check__c WHERE Application__c = :loan];
        System.assertEquals(0, LoanChecklistController.getChecks(loan).size());
    }
    @IsTest static void missingLoanReturnsEmptyList() {
        System.assertEquals(0, LoanChecklistController.getChecks(null).size());
    }

    @IsTest static void rejectInvalidRead() {
        try {
            LoanChecklistController.getChecks(UserInfo.getUserId());
            System.assert(false, 'A user cannot be used as a loan');
        } catch (AuraHandledException expected) {
            System.assertNotEquals(null, expected);
        }
    }

    private static void expectRejected(Id loanId, Id documentId) {
        Integer writes = Limits.getDmlStatements();
        Integer reads = Limits.getQueries();
        try {
            LoanChecklistController.verifyCheck(loanId, documentId);
            System.assert(false, 'Invalid IDs must be rejected');
        } catch (AuraHandledException expected) {
            System.assertEquals(writes, Limits.getDmlStatements());
            System.assertEquals(reads, Limits.getQueries());
        }
    }

    @IsTest static void rejectMissingIds() {
        Document_Check__c dc = [SELECT Id, Application__c FROM Document_Check__c LIMIT 1];
        expectRejected(null, dc.Id);
        expectRejected(dc.Application__c, null);
    }

    @IsTest static void rejectWrongRecordTypes() {
        Document_Check__c dc = [SELECT Id, Application__c FROM Document_Check__c LIMIT 1];
        expectRejected(dc.Id, dc.Id);
        expectRejected(dc.Application__c, dc.Application__c);
    }

    private static void assertRemaining(Id parentId, Integer expected) {
        Loan_Application__c loan = [SELECT Remaining_Checks__c FROM Loan_Application__c WHERE Id = :parentId];
        System.assertEquals(expected, loan.Remaining_Checks__c);
    }

    @IsTest static void missingIncomeAndDuplicateIdentity() {
        Id loanId = [SELECT Id FROM Loan_Application__c LIMIT 1].Id;
        delete [SELECT Id FROM Document_Check__c WHERE Application__c = :loanId AND Kind__c = 'Income'];
        assertRemaining(loanId, 2);
        Document_Check__c identity = [SELECT Id, Check_Key__c FROM Document_Check__c WHERE Application__c = :loanId];
        System.assertEquals(String.valueOf(loanId) + '-Identity', identity.Check_Key__c);
        LoanChecklistController.verifyCheck(loanId, identity.Id);
        assertRemaining(loanId, 1);
        Document_Check__c extra = new Document_Check__c(Application__c = loanId, Kind__c = 'Identity', Verified__c = true);
        Database.SaveResult duplicate = Database.insert(extra, false);
        System.assertEquals(false, duplicate.isSuccess());
        System.assert(duplicate.getErrors()[0].getMessage().contains('already exists'));
        assertRemaining(loanId, 1);
        Document_Check__c income = new Document_Check__c(Application__c = loanId, Kind__c = 'Income', Verified__c = true);
        insert income;
        assertRemaining(loanId, 0);
        income.Kind__c = 'Identity';
        System.assertEquals(false, Database.update(income, false).isSuccess());
        assertRemaining(loanId, 0);
    }

    @IsTest static void duplicateInSameInsert() {
        Id loanId = [SELECT Id FROM Loan_Application__c LIMIT 1].Id;
        delete [SELECT Id FROM Document_Check__c WHERE Application__c = :loanId];
        List<Document_Check__c> rows = new List<Document_Check__c>();
        for (Integer i = 0; i < 2; i++) {
            rows.add(new Document_Check__c(Application__c = loanId, Kind__c = 'Income'));
        }
        Database.SaveResult[] results = Database.insert(rows, false);
        System.assert(results[0].isSuccess());
        System.assert(!results[1].isSuccess());
        assertRemaining(loanId, 2);
    }
}
