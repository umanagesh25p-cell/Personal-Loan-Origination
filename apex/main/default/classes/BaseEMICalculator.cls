public abstract class BaseEMICalculator implements IEMICalculator {

    public class InvalidInputException extends Exception {}

    public Decimal calculate(
        Decimal principal,
        Decimal annualRate,
        Integer months
    ) {

        if (principal == null || principal <= 0) {
            throw new InvalidInputException(
                'Enter a positive loan amount.'
            );
        }

        if (months == null || months <= 0) {
            throw new InvalidInputException(
                'Term must be at least one month.'
            );
        }

        if (annualRate == null || annualRate < 0) {
            throw new InvalidInputException(
                'Enter an annual rate of zero or more.'
            );
        }

        return monthlyPayment(principal, annualRate, months)
            .setScale(2, System.RoundingMode.HALF_UP);
    }

    protected abstract Decimal monthlyPayment(
        Decimal principal,
        Decimal annualRate,
        Integer months
    );
}