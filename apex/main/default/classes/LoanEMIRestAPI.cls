@RestResource(urlMapping='/loan/emi/*')
global with sharing class LoanEMIRestAPI {
    // Allow isolated tests to exercise invalid configuration without metadata changes.
    @TestVisible private static Loan_Policy__mdt policyOverride;


    @HttpPost
    global static void calculateEMI(
        Decimal principal,
        Decimal annualRate,
        Integer months
    ) {

        RestResponse res = RestContext.response;

        res.addHeader(
            'Content-Type',
            'application/json'
        );

        Map<String, Object> responseBody =
            new Map<String, Object>();

        try {

            // Retrieve configurable loan policy
            Loan_Policy__mdt policy =
                policyOverride ?? Loan_Policy__mdt.getInstance('Default');

            if (policy == null ||
                policy.Max_Tenure__c == null ||
                policy.Max_Annual_Rate__c == null) {

                res.statusCode = 500;

                responseBody.put('success', false);
                responseBody.put(
                    'message',
                    'Loan policy configuration is missing.'
                );

                res.responseBody = Blob.valueOf(
                    JSON.serialize(responseBody)
                );

                return;
            }

            // Validate loan tenure
            if (months != null &&
                months > policy.Max_Tenure__c) {

                throw new BaseEMICalculator.InvalidInputException(
                    'Loan tenure exceeds the permitted limit.'
                );
            }

            // Validate annual interest rate
            if (annualRate != null &&
                annualRate > policy.Max_Annual_Rate__c) {

                throw new BaseEMICalculator.InvalidInputException(
                    'Interest rate exceeds the permitted limit.'
                );
            }

            // Reuse existing EMI service
            Decimal emi = LoanEMIService.estimate(
                principal,
                annualRate,
                months
            );

            // A zero-rate loan repays exactly the principal. Apply the
            // rounding difference to the last payment, never to interest.
            Decimal totalPayment = annualRate == 0
                ? principal.setScale(2, System.RoundingMode.HALF_UP)
                : (emi * months).setScale(2);
            Decimal finalPayment = totalPayment - emi * (months - 1);
            if (finalPayment < 0) {
                // Very small principals can round up by more than one instalment.
                emi = principal.divide(months, 2, System.RoundingMode.DOWN);
                finalPayment = totalPayment - emi * (months - 1);
            }

            Decimal totalInterest = annualRate == 0 ? 0 : (totalPayment - principal).setScale(2);

            // Successful response
            res.statusCode = 200;

            responseBody.put('success', true);
            responseBody.put('principal', principal);
            responseBody.put('annualRate', annualRate);
            responseBody.put('months', months);
            responseBody.put('estimatedEMI', emi);
            responseBody.put('totalPayment', totalPayment);
            responseBody.put('finalPayment', finalPayment);
            responseBody.put('totalInterest', totalInterest);
            responseBody.put('currency', 'INR');

            responseBody.put(
                'message',
                'EMI calculated successfully.'
            );

        } catch (
            BaseEMICalculator.InvalidInputException ex
        ) {

            res.statusCode = 400;

            responseBody.put('success', false);
            responseBody.put('message', ex.getMessage());

        } catch (Exception ex) {

            res.statusCode = 500;

            responseBody.put('success', false);

            responseBody.put(
                'message',
                'Unable to calculate EMI.'
            );

            System.debug(
                LoggingLevel.ERROR,
                ex.getMessage()
            );
        }

        res.responseBody = Blob.valueOf(
            JSON.serialize(responseBody)
        );
    }
}