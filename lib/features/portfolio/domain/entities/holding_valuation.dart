import '../../../../core/value_objects/money.dart';
import 'holding.dart';

/// Live mark-to-market valuation for a single [Holding].
class HoldingValuation {
  const HoldingValuation({
    required this.holding,
    required this.ltp,
    required this.currentValue,
    required this.pnl,
    required this.pnlPercent,
  });

  final Holding holding;
  final Money ltp;
  final Money currentValue;
  final Money pnl;
  final double pnlPercent;

  String get symbol => holding.symbol;
  int get quantity => holding.quantity;
  Money get averageCost => holding.averageCost;
  Money get invested => holding.totalInvested;
}
