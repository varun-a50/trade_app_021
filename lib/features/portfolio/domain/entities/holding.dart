import '../../../../core/value_objects/money.dart';

/// Immutable open equity position persisted in the user's portfolio.
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.totalInvested,
  });

  final String symbol;
  final int quantity;
  final Money totalInvested;

  /// Average purchase price per share rounded to the nearest paisa.
  Money get averageCost =>
      quantity <= 0 ? Money.zero : totalInvested.proportionalShare(1, quantity);

  Holding copyWith({
    int? quantity,
    Money? totalInvested,
  }) {
    return Holding(
      symbol: symbol,
      quantity: quantity ?? this.quantity,
      totalInvested: totalInvested ?? this.totalInvested,
    );
  }
}
