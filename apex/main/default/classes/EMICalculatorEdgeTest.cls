@IsTest
private class EMICalculatorEdgeTest {

    // Test 1: Valid zero-interest calculation
    @IsTest
    static void testZeroInterestValid() {

        ZeroInterestCalculator calculator =
            new ZeroInterestCalculator();

        Decimal result =
            calculator.calculate(120000, 0, 12);

        System.assertEquals(10000, result);
    }

    // Test 2: Reject positive interest
    @IsTest
    static void testZeroInterestInvalidRate() {

        ZeroInterestCalculator calculator =
            new ZeroInterestCalculator();

        try {

            calculator.calculate(120000, 12, 12);

            System.assert(
                false,
                'Expected an invalid rate exception.'
            );

        } catch (
            BaseEMICalculator.InvalidInputException ex
        ) {

            System.assert(
                String.isNotBlank(ex.getMessage())
            );
        }
    }

    // Test 3: Valid standard calculation
    @IsTest
    static void testStandardValid() {

        StandardEMICalculator calculator =
            new StandardEMICalculator();

        Decimal result =
            calculator.calculate(300000, 12, 36);

        System.assertEquals(9964.29, result);
    }

    // Test 4: Reject zero interest
    @IsTest
    static void testStandardZeroRate() {

        StandardEMICalculator calculator =
            new StandardEMICalculator();

        try {

            calculator.calculate(120000, 0, 12);

            System.assert(
                false,
                'Expected a zero rate exception.'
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