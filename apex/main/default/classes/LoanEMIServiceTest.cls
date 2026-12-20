@IsTest
private class LoanEMIServiceTest {

    // Test 1: Standard interest calculation
    @IsTest
    static void testStandardEMI() {

        Test.startTest();

        Decimal emi = LoanEMIService.estimate(
            300000, 12, 36
        );

        Test.stopTest();

        System.assertEquals(9964.29, emi);
    }

    // Test 2: Zero interest calculation
    @IsTest
    static void testZeroInterest() {

        Decimal emi = LoanEMIService.estimate(
            120000, 0, 12
        );

        System.assertEquals(10000.00, emi);
    }

    // Test 3: Rounding
    @IsTest
    static void testRounding() {

        System.assertEquals(
            33.33,
            LoanEMIService.estimate(100, 0, 3)
        );

        System.assertEquals(
            50.01,
            LoanEMIService.estimate(100.01, 0, 2)
        );
    }

    // Test 4: Compare repayment terms
    @IsTest
    static void testDifferentTerms() {

        Decimal emi36 = LoanEMIService.estimate(
            300000, 12, 36
        );

        Decimal emi48 = LoanEMIService.estimate(
            300000, 12, 48
        );

        System.assertEquals(9964.29, emi36);
        System.assertEquals(7900.15, emi48);
        System.assert(emi48 < emi36);
    }

    // Test 5: Invalid inputs
    @IsTest
    static void testInvalidInputs() {

        assertInvalid(120000, 0, 0);
        assertInvalid(120000, 12, -1);
        assertInvalid(120000, 12, null);
        assertInvalid(0, 12, 12);
        assertInvalid(-1000, 12, 12);
        assertInvalid(null, 12, 12);
        assertInvalid(120000, -1, 12);
        assertInvalid(120000, null, 12);
    }

    private static void assertInvalid(
        Decimal amount,
        Decimal rate,
        Integer term
    ) {

        try {

            LoanEMIService.estimate(
                amount, rate, term
            );

            System.assert(
                false,
                'Expected an invalid input exception.'
            );

        } catch (
            BaseEMICalculator.InvalidInputException ex
        ) {

            System.assert(
                String.isNotBlank(ex.getMessage())
            );
        }
    }
}