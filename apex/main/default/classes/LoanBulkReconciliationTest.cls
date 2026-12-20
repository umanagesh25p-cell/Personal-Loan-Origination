@IsTest(SeeAllData=false)
private class LoanBulkReconciliationTest {
    private static String requestKey(Integer i) {
        return 'US06-REQ-' + String.valueOf(i);
    }

    @TestSetup
    static void prepareBatch() {
        Loan_Applicant__c applicant = new Loan_Applicant__c(
            Name = 'Batch Test Applicant', Active__c = true,
            Customer_Key__c = 'US06-TEST-APPLICANT',
            Demo_Email__c = 'us06@example.com'
        );
        insert applicant;

        List<Loan_Application__c> loans = new List<Loan_Application__c>();
        for (Integer i = 1; i <= 200; i++) {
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
                    Verified__c = (kind == 'Identity')
                ));
            }
        }
        insert checks;
    }

    // Include the original record Id, parent, document type and verification flag.
    private static Map<Id, String> snapshotChecks() {
        Map<Id, String> result = new Map<Id, String>();
        Set<String> pairs = new Set<String>();
        for (Document_Check__c dc : [
            SELECT Id, Application__r.Request_Key__c, Application__c, Kind__c, Verified__c
            FROM Document_Check__c
        ]) {
            String pair = dc.Application__r.Request_Key__c + '-' + dc.Kind__c;
            System.assert(pairs.add(pair), 'Duplicate document ' + pair);
            result.put(dc.Id, pair + '/' + dc.Application__c + '/' + dc.Verified__c);
        }
        for (Integer i = 1; i <= 200; i++) {
            String key = requestKey(i);
            System.assert(pairs.contains(key + '-Identity'), 'Missing identity for ' + key);
            System.assert(pairs.contains(key + '-Income'), 'Missing income for ' + key);
        }
        System.assertEquals(400, result.size(), 'Expected two checks per request');
        return result;
    }

    @IsTest
    static void update200UniqueRequests_preserve400Checks_zeroFailures() {
        Map<String, Id> originalIds = new Map<String, Id>();
        for (Loan_Application__c a : [
            SELECT Id, Request_Key__c, Amount__c FROM Loan_Application__c
        ]) {
            System.assertEquals(120000, a.Amount__c);
            System.assert(!originalIds.containsKey(a.Request_Key__c), 'Duplicate input');
            originalIds.put(a.Request_Key__c, a.Id);
        }
        System.assertEquals(200, originalIds.size());
        Map<Id, String> beforeChecks = snapshotChecks();
        List<Loan_Application__c> changes = new List<Loan_Application__c>();
        Map<String, Decimal> expected = new Map<String, Decimal>();
        for (Integer i = 1; i <= 200; i++) {
            String key = requestKey(i);
            System.assert(originalIds.containsKey(key), 'Missing input ' + key);
            Decimal amount = 120000 + 24 * i;
            expected.put(key, amount);
            changes.add(new Loan_Application__c(Id = originalIds.get(key), Amount__c = amount));
        }

        Test.startTest();
        Database.SaveResult[] results = Database.update(changes, false);
        Test.stopTest();

        List<String> failures = new List<String>();
        for (Integer i = 0; i < results.size(); i++) {
            if (!results[i].isSuccess()) {
                failures.add(requestKey(i + 1) + ' ' + results[i].getErrors()[0].getMessage());
            }
        }
        System.assertEquals(200, results.size());
        System.assertEquals(0, failures.size(), String.join(failures, ' | '));

        Set<String> seen = new Set<String>();
        for (Loan_Application__c a : [
            SELECT Id, Request_Key__c, Amount__c FROM Loan_Application__c
        ]) {
            String key = a.Request_Key__c;
            System.assert(seen.add(key), 'Duplicate output ' + key);
            System.assertEquals(originalIds.get(key), a.Id, 'Unexpected record for ' + key);
            System.assertEquals(expected.get(key), a.Amount__c, 'Incorrect amount for ' + key);
        }
        System.assertEquals(originalIds.keySet(), seen, 'Request keys changed');
        Map<Id, String> afterChecks = snapshotChecks();
        System.assertEquals(beforeChecks, afterChecks, 'Document records or links changed');
        System.debug(LoggingLevel.WARN, 'US06 PASS | input=' + changes.size()
            + ' | unique requests=' + seen.size() + ' | updated=' + results.size()
            + ' | failures=' + failures.size() + ' | checks before=' + beforeChecks.size()
            + ' | checks after=' + afterChecks.size());
    }
}