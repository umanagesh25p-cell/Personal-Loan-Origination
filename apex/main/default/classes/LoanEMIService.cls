public with sharing class LoanEMIService {

    public static Decimal estimate(
        Decimal principal,
        Decimal annualRate,
        Integer months
    ) {

        IEMICalculator calculator;

        if (annualRate == 0) {
            calculator = new ZeroInterestCalculator();
        }
        else {
            calculator = new StandardEMICalculator();
        }

        return calculator.calculate(
            principal,
            annualRate,
            months
        );
    }
}