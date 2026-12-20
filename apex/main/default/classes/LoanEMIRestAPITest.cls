@IsTest
private class LoanEMIRestAPITest {

    private static Map<String, Object> callAPI(
        Decimal principal,
        Decimal annualRate,
        Integer months
    ) {

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestURI = '/services/apexrest/loan/emi/';
        req.httpMethod = 'POST';

        req.addHeader(
            'Content-Type',
            'application/json'
        );

        RestContext.request = req;
        RestContext.response = res;

        LoanEMIRestAPI.calculateEMI(
            principal,
            annualRate,
            months
        );

        return (Map<String, Object>)
            JSON.deserializeUntyped(
                res.responseBody.toString()
            );
    }

    // Test 1: Standard EMI
    @IsTest
    static void testStandardEMI() {

        Test.startTest();

        Map<String, Object> result =
            callAPI(300000, 12, 36);

        Test.stopTest();

        System.assertEquals(
            200, RestContext.response.statusCode
        );

        System.assertEquals(true, result.get('success'));

        System.assertEquals(
            9964.29,
            result.get('estimatedEMI')
        );

        System.assertEquals('INR', result.get('currency'));
    }

    // Test 2: Zero interest
    @IsTest
    static void testZeroInterest() {

        Map<String, Object> result =
            callAPI(120000, 0, 12);

        System.assertEquals(
            200, RestContext.response.statusCode
        );

        System.assertEquals(true, result.get('success'));

        System.assertEquals(
            10000, result.get('estimatedEMI')
        );

        System.assertEquals(
            0, result.get('totalInterest')
        );
    }

    // Test 3: Invalid principal
    @IsTest
    static void testInvalidPrincipal() {

        Map<String, Object> result =
            callAPI(-1000, 12, 12);

        System.assertEquals(
            400, RestContext.response.statusCode
        );

        System.assertEquals(false, result.get('success'));
    }

    // Test 4: Invalid tenure
    @IsTest
    static void testInvalidTenure() {

        Map<String, Object> result =
            callAPI(120000, 12, 0);

        System.assertEquals(
            400, RestContext.response.statusCode
        );

        System.assertEquals(false, result.get('success'));
    }

    // Test 5: Negative interest rate
    @IsTest
    static void testNegativeRate() {

        Map<String, Object> result =
            callAPI(120000, -5, 12);

        System.assertEquals(
            400, RestContext.response.statusCode
        );

        System.assertEquals(false, result.get('success'));
    }

    // Test 6: Maximum tenure validation
    @IsTest
    static void testMaximumTenure() {

        Loan_Policy__mdt policy =
            Loan_Policy__mdt.getInstance('Default');

        Map<String, Object> result =
            callAPI(
                120000,
                12,
                policy.Max_Tenure__c.intValue() + 1
            );

        System.assertEquals(
            400, RestContext.response.statusCode
        );

        System.assertEquals(false, result.get('success'));
    }

    // Test 7: Maximum annual rate validation
    @IsTest
    static void testMaximumRate() {

        Loan_Policy__mdt policy =
            Loan_Policy__mdt.getInstance('Default');

        Map<String, Object> result =
            callAPI(
                120000,
                policy.Max_Annual_Rate__c + 1,
                12
            );

        System.assertEquals(
            400, RestContext.response.statusCode
        );

        System.assertEquals(false, result.get('success'));
    }

    // Test 8: Missing inputs
    @IsTest
    static void testNullInputs() {

        Map<String, Object> result =
            callAPI(null, null, null);

        System.assertEquals(
            400, RestContext.response.statusCode
        );

        System.assertEquals(false, result.get('success'));
    }

    @IsTest static void zeroRateRoundingGoesToFinalPayment() {
        Map<String, Object> down = callAPI(100000, 0, 12);
        System.assertEquals(8333.33, down.get('estimatedEMI'));
        System.assertEquals(8333.37, down.get('finalPayment'));
        System.assertEquals(100000, down.get('totalPayment'));
        System.assertEquals(0, down.get('totalInterest'));
        Map<String, Object> up = callAPI(100000, 0, 6);
        System.assertEquals(16666.67, up.get('estimatedEMI'));
        System.assertEquals(16666.65, up.get('finalPayment'));
        System.assertEquals(0, up.get('totalInterest'));
        Map<String, Object> tiny = callAPI(1, 0, 120);
        System.assertEquals(0, tiny.get('estimatedEMI'));
        System.assertEquals(1, tiny.get('finalPayment'));
        System.assertEquals(0, tiny.get('totalInterest'));
    }
}
