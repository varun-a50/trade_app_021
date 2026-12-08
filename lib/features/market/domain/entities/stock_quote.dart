import '../../../../core/value_objects/money.dart';

/// Direction of the most recent price tick relative to the prior LTP.
enum PriceDirection { up, down, unchanged }

/// Immutable live market snapshot for a single equity symbol.
class StockQuote {
  const StockQuote({
    required this.symbol,
    required this.ltp,
    required this.previousClose,
    required this.lastDirection,
    required this.updatedAt,
    this.tickSequence = 0,
  });

  final String symbol;
  final Money ltp;
  final Money previousClose;
  final PriceDirection lastDirection;
  final DateTime updatedAt;
  final int tickSequence;

  /// Absolute rupee change from [previousClose].
  Money get change => ltp - previousClose;

  /// Percentage change relative to [previousClose].
  double get changePercent => change.percentOf(previousClose);

  bool get isPositive => change.isPositive;
  bool get isNegative => change.isNegative;

  StockQuote copyWith({
    Money? ltp,
    PriceDirection? lastDirection,
    DateTime? updatedAt,
    int? tickSequence,
  }) {
    return StockQuote(
      symbol: symbol,
      ltp: ltp ?? this.ltp,
      previousClose: previousClose,
      lastDirection: lastDirection ?? this.lastDirection,
      updatedAt: updatedAt ?? this.updatedAt,
      tickSequence: tickSequence ?? this.tickSequence,
    );
  }
}
