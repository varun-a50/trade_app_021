/// Immutable fixed-point monetary value object backed by integer paise.
///
/// Storing currency in integer paise (`1 INR = 100 paise`) eliminates IEEE-754
/// floating-point rounding drift across repeated multiplications, additions,
/// and portfolio aggregations.
class Money implements Comparable<Money> {
  /// Creates a [Money] instance from an exact integer count of paise.
  const Money.fromPaise(this.paise);

  /// Creates a [Money] instance from a rupee amount, rounded to nearest paisa.
  factory Money.fromRupees(num rupees) => Money.fromPaise((rupees * 100).round());

  /// Zero rupee constant.
  static const Money zero = Money.fromPaise(0);

  /// Exact integer value in paise (1/100th of a rupee).
  final int paise;

  /// Parses a decimal rupee string (e.g. `'1234.5'`, `'-42.05'`) without
  /// intermediate floating-point arithmetic. Returns `null` if invalid.
  static Money? tryParse(String raw) {
    final trimmed = raw.trim().replaceAll(',', '');
    if (trimmed.isEmpty) return null;

    final negative = trimmed.startsWith('-');
    final unsigned =
        (negative || trimmed.startsWith('+')) ? trimmed.substring(1) : trimmed;
    if (unsigned.isEmpty) return null;

    final parts = unsigned.split('.');
    if (parts.length > 2) return null;

    final wholeText = parts[0].isEmpty ? '0' : parts[0];
    final fracText = parts.length == 2 ? parts[1] : '';

    if (!RegExp(r'^\d+$').hasMatch(wholeText)) return null;
    if (fracText.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fracText)) {
      return null;
    }

    final whole = int.tryParse(wholeText);
    if (whole == null) return null;

    // Pad or round fractional digits to 2 decimal places (paise).
    final padded = '${fracText}00';
    final twoDigits = int.parse(padded.substring(0, 2));
    var totalPaise = whole * 100 + twoDigits;

    // Round half-up if a 3rd fractional digit >= 5 exists.
    if (fracText.length > 2 && int.parse(fracText[2]) >= 5) {
      totalPaise += 1;
    }

    return Money.fromPaise(negative ? -totalPaise : totalPaise);
  }

  /// Decimal rupee representation for display or charting.
  double get rupees => paise / 100.0;

  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;
  bool get isZero => paise == 0;

  Money abs() => paise < 0 ? Money.fromPaise(-paise) : this;

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);

  Money operator -(Money other) => Money.fromPaise(paise - other.paise);

  Money operator -() => Money.fromPaise(-paise);

  /// Multiplies this unit price by an integer share [quantity] with exact math.
  Money operator *(int quantity) => Money.fromPaise(paise * quantity);

  /// Computes a proportional share `(this * numerator) / denominator` rounded
  /// half-up to the nearest paisa. Used when reducing invested cost on sells.
  Money proportionalShare(int numerator, int denominator) {
    assert(denominator > 0, 'Denominator must be positive');
    if (numerator == 0 || paise == 0) return Money.zero;
    final sign = (paise < 0) ^ (numerator < 0) ? -1 : 1;
    final absProduct = paise.abs() * numerator.abs();
    final rounded = (absProduct + (denominator ~/ 2)) ~/ denominator;
    return Money.fromPaise(sign * rounded);
  }

  /// Computes `(this / denominator) * 100`. Returns `0.0` if [denominator] is zero.
  double percentOf(Money denominator) {
    if (denominator.isZero) return 0.0;
    return (paise / denominator.paise) * 100.0;
  }

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Money && other.paise == paise);

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => 'Money(${paise}p)';
}
