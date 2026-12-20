public class StandardEMICalculator extends BaseEMICalculator {

    protected override Decimal monthlyPayment(
        Decimal principal,
        Decimal annualRate,
        Integer months
    ) {

        if (annualRate == 0) {
            throw new BaseEMICalculator.InvalidInputException(
                'Use the zero-interest calculator.'
            );
        }

        // Convert annual percentage into monthly interest rate
        Decimal monthlyRate = annualRate.divide(
            1200, 20, System.RoundingMode.HALF_UP
        );

        Decimal monthlyFactor = 1 + monthlyRate;

        Decimal growth = monthlyFactor.pow(months);

        // Calculate monthly EMI
        return principal * monthlyRate * growth / (growth - 1);
    }
}