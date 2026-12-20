public with sharing class LoanApplicationTriggerHandler {
    // Allow isolated tests to exercise invalid configuration without metadata changes.
    @TestVisible private static Loan_Policy__mdt policyOverride;


    private static Boolean isProcessing = false;

    public static void beforeSave(
        List<Loan_Application__c> applications
    ) {

        // Prevent recursive execution
        if (isProcessing) {
            return;
        }

        // Retrieve automation settings
        PLO_Automation_Settings__c settings =
            PLO_Automation_Settings__c.getInstance();

        Boolean emiEnabled =
            settings != null &&
            settings.Enable_EMI_Calculation__c == true;

        // Retrieve loan policy
        Loan_Policy__mdt policy =
            policyOverride ?? Loan_Policy__mdt.getInstance('Default');

        isProcessing = true;

        try {

            for (Loan_Application__c loan : applications) {

                // Validate senior approval configuration
                if (policy == null ||
                    policy.Senior_Amount__c == null ||
                    policy.Senior_Amount__c <= 0) {

                    loan.addError(
                        'Senior approval policy configuration is missing or invalid.'
                    );
                    continue;
                }

                // Validate loan amount
                if (loan.Amount__c == null ||
                    loan.Amount__c <= 0) {

                    loan.addError(
                        'Loan amount must be greater than zero.'
                    );
                    continue;
                }

                // Determine senior approval requirement
                // Independently of EMI automation
                loan.Requires_Senior_Approval__c =
                    loan.Amount__c > policy.Senior_Amount__c;

                // Skip EMI processing when disabled
                if (!emiEnabled) {
                    continue;
                }

                // Validate EMI policy configuration
                if (policy.Max_Tenure__c == null ||
                    policy.Max_Annual_Rate__c == null) {

                    loan.addError(
                        'Loan policy configuration is missing.'
                    );
                    continue;
                }

                // Validate loan tenure
                if (loan.Months__c == null ||
                    loan.Months__c <= 0 ||
                    loan.Months__c > policy.Max_Tenure__c) {

                    loan.addError(
                        'Loan tenure must be between 1 and ' +
                        policy.Max_Tenure__c + ' months.'
                    );
                    continue;
                }

                // Validate annual interest rate
                if (loan.Annual_Rate__c == null ||
                    loan.Annual_Rate__c < 0 ||
                    loan.Annual_Rate__c >
                    policy.Max_Annual_Rate__c) {

                    loan.addError(
                        'Annual interest rate must be between 0 and ' +
                        policy.Max_Annual_Rate__c + '%.'
                    );
                    continue;
                }

                // Calculate EMI
                try {

                    loan.EMI__c = LoanEMIService.estimate(
                        loan.Amount__c,
                        loan.Annual_Rate__c,
                        loan.Months__c.intValue()
                    );

                } catch (
                    BaseEMICalculator.InvalidInputException ex
                ) {
                    loan.addError(ex.getMessage());
                }
            }

        } finally {
            isProcessing = false;
        }
    }
}