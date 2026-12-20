@IsTest
private class LoanRunAsTest {

    @IsTest
    static void testUserSpecificAutomation() {

        User testUser = new User(
            FirstName = 'Loan',
            LastName = 'Tester',
            Alias = 'ltester',
            Email = 'loantester@example.com',
            Username = 'loantester.' +
                UserInfo.getOrganizationId() +
                System.currentTimeMillis() +
                '@example.com',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = UserInfo.getProfileId()
        );

        insert testUser;

        System.runAs(testUser) {

            LoanTestDataFactory.enableAutomation();

            PLO_Automation_Settings__c userSettings =
                new PLO_Automation_Settings__c(
                    SetupOwnerId = testUser.Id,
                    Enable_EMI_Calculation__c = false
                );

            insert userSettings;

            Loan_Application__c loan =
                LoanTestDataFactory.createLoan(
                    null, 120000, 0, 12, 'REQ-RUNAS-01'
                );

            loan.EMI__c = 4000;

            Test.startTest();

            LoanApplicationTriggerHandler.beforeSave(
                new List<Loan_Application__c>{loan}
            );

            Test.stopTest();

            System.assertEquals(
                testUser.Id,
                UserInfo.getUserId()
            );

            System.assertEquals(
                4000,
                loan.EMI__c,
                'User override should disable EMI calculation.'
            );
        }

        // Verify automation for the original user
        Loan_Application__c normalLoan =
            LoanTestDataFactory.createLoan(
                null, 120000, 0, 12, 'REQ-RUNAS-02'
            );

        normalLoan.EMI__c = 4000;

        LoanApplicationTriggerHandler.beforeSave(
            new List<Loan_Application__c>{normalLoan}
        );

        System.assertEquals(
            10000,
            normalLoan.EMI__c,
            'Organization default should enable EMI calculation.'
        );
    }
}