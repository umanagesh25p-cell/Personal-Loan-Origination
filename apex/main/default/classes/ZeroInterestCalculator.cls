public class ZeroInterestCalculator extends BaseEMICalculator {

    protected override Decimal monthlyPayment(
        Decimal principal,
        Decimal annualRate,
        Integer months
    ) {

        if (annualRate != 0) {
            throw new BaseEMICalculator.InvalidInputException(
                'This calculator requires a zero rate.'
            );
        }

        return principal / months;
    }
}