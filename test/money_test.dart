import 'package:flutter_test/flutter_test.dart';
import 'package:trading_021/core/money.dart';

void main() {
  group('Money.format', () {
    test('uses Indian digit grouping', () {
      expect(Money.format(100000000), '₹10,00,000.00');
      expect(Money.format(129850), '₹1,298.50');
      expect(Money.format(5), '₹0.05');
    });
    test('signs', () {
      expect(Money.format(-1250, signed: true), '-₹12.50');
      expect(Money.format(1250, signed: true), '+₹12.50');
      expect(Money.format(0, signed: true), '₹0.00');
    });
  });

  group('Money.percent', () {
    test('rounds half away from zero to 2 decimals', () {
      expect(Money.percent(1, 3), '+33.33%');
      expect(Money.percent(2, 3), '+66.67%');
      expect(Money.percent(-2, 3), '-66.67%');
      expect(Money.percent(0, 100), '0.00%');
      expect(Money.percent(5, 0), '0.00%');
    });
  });

  test('mulDivRound', () {
    expect(Money.mulDivRound(1000, 1, 3), 333);
    expect(Money.mulDivRound(1001, 1, 2), 501);
  });

  test('no floating point drift: 0.1 + 0.2 style sums stay exact', () {
    var total = 0;
    for (var i = 0; i < 1000; i++) {
      total += 10; // ₹0.10
    }
    expect(Money.format(total), '₹100.00');
  });
}
