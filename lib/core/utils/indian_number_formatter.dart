import '../value_objects/money.dart';

/// Shared Indian numbering and financial formatting helpers (DRY).
abstract final class IndianNumberFormatter {
  /// Formats [money] in Indian rupee grouping (e.g. `₹1,23,456.78`).
  ///
  /// When [showSign] is true, positive values are prefixed with `+` and negative
  /// values with `-` before the `₹` symbol (e.g. `+₹245.50`, `-₹120.00`).
  static String formatMoney(Money money, {bool showSign = false}) {
    final absPaise = money.paise.abs();
    final whole = absPaise ~/ 100;
    final frac = (absPaise % 100).toString().padLeft(2, '0');
    final groupedWhole = _groupIndianDigits(whole);

    final prefix = money.isNegative
        ? '-'
        : (showSign && money.isPositive ? '+' : '');
    return '$prefix₹$groupedWhole.$frac';
  }

  /// Formats a signed percentage value with 2 decimals (e.g. `+1.42%`, `-0.35%`).
  static String formatPercent(double percent, {bool showSign = true}) {
    final sign = percent > 0 && showSign
        ? '+'
        : (percent < 0 ? '-' : '');
    return '$sign${percent.abs().toStringAsFixed(2)}%';
  }

  /// Formats a non-negative integer share count using Indian grouping.
  static String formatQuantity(int quantity) {
    if (quantity < 0) {
      return '-${_groupIndianDigits(quantity.abs())}';
    }
    return _groupIndianDigits(quantity);
  }

  /// Groups digits according to Indian numbering (3 trailing, then 2s).
  static String _groupIndianDigits(int value) {
    final digits = value.toString();
    if (digits.length <= 3) return digits;

    final lastThree = digits.substring(digits.length - 3);
    var remaining = digits.substring(0, digits.length - 3);
    final groups = <String>[];

    while (remaining.length > 2) {
      groups.add(remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.add(remaining);
    }

    return '${groups.reversed.join(',')},$lastThree';
  }
}
