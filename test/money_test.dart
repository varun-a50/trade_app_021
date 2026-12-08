import 'package:flutter_test/flutter_test.dart';
import 'package:trade_app_021/core/utils/indian_number_formatter.dart';
import 'package:trade_app_021/core/value_objects/money.dart';

void main() {
  group('Money value object', () {
    test('parses decimals without IEEE-754 floating point drift', () {
      final price = Money.tryParse('2945.55');
      expect(price, isNotNull);
      expect(price!.paise, 294555);

      // Classic float trap: 0.1 + 0.2 == 0.30000000000000004 in double.
      final a = Money.tryParse('0.10')!;
      final b = Money.tryParse('0.20')!;
      final sum = a + b;
      expect(sum.paise, 30);
      expect(IndianNumberFormatter.formatMoney(sum), '₹0.30');
    });

    test('multiplies unit price by integer quantity exactly', () {
      final ltp = Money.tryParse('1865.25')!;
      final total = ltp * 37;
      expect(total.paise, 6901425);
      expect(IndianNumberFormatter.formatMoney(total), '₹69,014.25');
    });

    test('computes proportional share half-up in paise', () {
      final invested = Money.fromPaise(10000); // ₹100.00
      final remaining = invested.proportionalShare(1, 3);
      expect(remaining.paise, 3333);
      final twoThirds = invested.proportionalShare(2, 3);
      expect(twoThirds.paise, 6667);
    });

    test('formats Indian grouping for large and negative amounts', () {
      expect(
        IndianNumberFormatter.formatMoney(Money.fromPaise(123456789)),
        '₹12,34,567.89',
      );
      expect(
        IndianNumberFormatter.formatMoney(
          Money.fromPaise(-45025),
          showSign: true,
        ),
        '-₹450.25',
      );
      expect(
        IndianNumberFormatter.formatMoney(
          Money.fromPaise(45025),
          showSign: true,
        ),
        '+₹450.25',
      );
    });
  });
}
