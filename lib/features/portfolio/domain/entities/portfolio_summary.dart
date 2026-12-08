import '../../../../core/value_objects/money.dart';

/// Aggregate portfolio totals equal to the exact sum of individual holdings.
class PortfolioSummary {
  const PortfolioSummary({
    required this.totalInvested,
    required this.totalCurrentValue,
    required this.totalPnl,
    required this.totalPnlPercent,
  });

  static const PortfolioSummary empty = PortfolioSummary(
    totalInvested: Money.zero,
    totalCurrentValue: Money.zero,
    totalPnl: Money.zero,
    totalPnlPercent: 0.0,
  );

  final Money totalInvested;
  final Money totalCurrentValue;
  final Money totalPnl;
  final double totalPnlPercent;
}
