import '../../../../core/value_objects/money.dart';
import '../entities/holding.dart';
import '../entities/holding_valuation.dart';
import '../entities/portfolio_summary.dart';

enum HoldingsSortField { pnl, symbol, currentValue }

enum SortDirection { descending, ascending }

/// Pure calculation and sorting service for live portfolio valuations.
class PortfolioCalculator {
  const PortfolioCalculator();

  HoldingValuation evaluateHolding(Holding holding, Money ltp) {
    final currentValue = ltp * holding.quantity;
    final pnl = currentValue - holding.totalInvested;
    final pnlPercent = pnl.percentOf(holding.totalInvested);

    return HoldingValuation(
      holding: holding,
      ltp: ltp,
      currentValue: currentValue,
      pnl: pnl,
      pnlPercent: pnlPercent,
    );
  }

  /// Sums individual [valuations] in integer paise so aggregate totals are
  /// guaranteed to match the sum of rows with zero floating-point drift.
  PortfolioSummary summarize(List<HoldingValuation> valuations) {
    if (valuations.isEmpty) return PortfolioSummary.empty;

    var investedPaise = 0;
    var currentPaise = 0;

    for (final v in valuations) {
      investedPaise += v.invested.paise;
      currentPaise += v.currentValue.paise;
    }

    final totalInvested = Money.fromPaise(investedPaise);
    final totalCurrentValue = Money.fromPaise(currentPaise);
    final totalPnl = totalCurrentValue - totalInvested;
    final totalPnlPercent = totalPnl.percentOf(totalInvested);

    return PortfolioSummary(
      totalInvested: totalInvested,
      totalCurrentValue: totalCurrentValue,
      totalPnl: totalPnl,
      totalPnlPercent: totalPnlPercent,
    );
  }

  List<HoldingValuation> sortValuations(
    List<HoldingValuation> valuations, {
    required HoldingsSortField field,
    required SortDirection direction,
  }) {
    final sorted = List<HoldingValuation>.from(valuations);
    final multiplier = direction == SortDirection.ascending ? 1 : -1;

    sorted.sort((a, b) {
      final primary = switch (field) {
        HoldingsSortField.pnl => a.pnl.compareTo(b.pnl),
        HoldingsSortField.symbol => a.symbol.compareTo(b.symbol),
        HoldingsSortField.currentValue =>
          a.currentValue.compareTo(b.currentValue),
      };
      if (primary != 0) return primary * multiplier;
      return a.symbol.compareTo(b.symbol);
    });
    return sorted;
  }
}
