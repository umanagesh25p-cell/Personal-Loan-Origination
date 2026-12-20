public interface IEMICalculator {

    Decimal calculate(
        Decimal principal,
        Decimal annualRate,
        Integer months
    );

}