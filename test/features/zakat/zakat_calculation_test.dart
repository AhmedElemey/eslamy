import 'package:flutter_test/flutter_test.dart';

import 'package:eslamy/features/zakat/models/zakat_calculation.dart';

void main() {
  test('takes 2.5% of wealth after debts once it reaches the nisab', () {
    final result =
        calculateZakat(
          const ZakatInput(
            goldPrice21: 100,
            cash: 9000,
            tradeGoods: 1000,
            receivables: 500,
            debts: 500,
          ),
        )!;
    expect(result.nisab, 8500);
    expect(result.netWealth, 10000);
    expect(result.due, 250);
  });

  test('exactly the nisab is due, just below it is not', () {
    expect(
      calculateZakat(const ZakatInput(goldPrice21: 100, cash: 8500))!.due,
      212.5,
    );
    final below =
        calculateZakat(const ZakatInput(goldPrice21: 100, cash: 8499))!;
    expect(below.reachesNisab, isFalse);
    expect(below.due, 0);
  });

  test('values each karat by the pure gold in it', () {
    final result =
        calculateZakat(
          const ZakatInput(
            goldPrice21: 210,
            gold24: 10,
            gold21: 10,
            gold18: 10,
          ),
        )!;
    // 24k costs 240 a gram here, 21k 210 and 18k 180.
    expect(result.netWealth, closeTo(6300, 0.001));
  });

  test('the nisab follows the chosen standard', () {
    double nisab(NisabBasis basis) =>
        calculateZakat(
          ZakatInput(basis: basis, goldPrice21: 210, silverPrice: 2),
        )!.nisab;
    expect(nisab(NisabBasis.gold21), 17850);
    expect(nisab(NisabBasis.gold24), closeTo(20400, 0.001));
    expect(nisab(NisabBasis.silver), 1190);
  });

  test('asks for a price instead of guessing', () {
    expect(
      missingZakatPrice(const ZakatInput(cash: 100)),
      ZakatMissingPrice.gold,
    );
    expect(
      missingZakatPrice(const ZakatInput(goldPrice21: 1, silver: 5)),
      ZakatMissingPrice.silver,
    );
    expect(calculateZakat(const ZakatInput(cash: 100)), isNull);
    expect(
      missingZakatPrice(
        const ZakatInput(basis: NisabBasis.silver, silverPrice: 2),
      ),
      isNull,
    );
  });

  test('debts larger than the wealth leave nothing due', () {
    final result =
        calculateZakat(
          const ZakatInput(goldPrice21: 1, cash: 100, debts: 500),
        )!;
    expect(result.netWealth, 0);
    expect(result.due, 0);
  });

  test('reads Western and Arabic number typing', () {
    expect(parseAmount('1,250.5'), 1250.5);
    expect(parseAmount('١٬٢٥٠٫٥'), 1250.5);
    expect(parseAmount('۴۵'), 45);
    expect(parseAmount(''), 0);
    expect(parseAmount('1.2.3'), 0);
  });
}
