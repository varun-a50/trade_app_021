import 'package:flutter_test/flutter_test.dart';
import 'package:trade_app_021/core/value_objects/money.dart';
import 'package:trade_app_021/features/portfolio/domain/entities/holding.dart';
import 'package:trade_app_021/features/portfolio/domain/usecases/portfolio_calculator.dart';

void main() {
  group('PortfolioCalculator', () {
    const calculator = PortfolioCalculator();

    test('aggregate summary strictly equals sum of individual rows', () {
      const h1 = Holding(
        symbol: 'RELIANCE',
        quantity: 7,
        totalInvested: Money.fromPaise(7 * 290015),
      );
      const h2 = Holding(
        symbol: 'ITC',
        quantity: 13,
        totalInvested: Money.fromPaise(13 * 49535),
      );

      final v1 = calculator.evaluateHolding(h1, const Money.fromPaise(295540));
      final v2 = calculator.evaluateHolding(h2, const Money.fromPaise(48120));

      final summary = calculator.summarize([v1, v2]);
      expect(summary.totalInvested, v1.invested + v2.invested);
      expect(summary.totalCurrentValue, v1.currentValue + v2.currentValue);
      expect(summary.totalPnl, v1.pnl + v2.pnl);
      expect(
        summary.totalPnl,
        summary.totalCurrentValue - summary.totalInvested,
      );
    });

    test('dynamically reorders when a holding crosses from loss to gain', () {
      const hReliance = Holding(
        symbol: 'RELIANCE',
        quantity: 10,
        totalInvested: Money.fromPaise(10 * 290000),
      );
      const hTcs = Holding(
        symbol: 'TCS',
        quantity: 10,
        totalInvested: Money.fromPaise(10 * 410000),
      );

      // Initially RELIANCE is in gain (+₹1000), TCS is in loss (-₹2000)
      final before = calculator.sortValuations(
        [
          calculator.evaluateHolding(hReliance, const Money.fromPaise(291000)),
          calculator.evaluateHolding(hTcs, const Money.fromPaise(408000)),
        ],
        field: HoldingsSortField.pnl,
        direction: SortDirection.descending,
      );
      expect(before.map((v) => v.symbol).toList(), ['RELIANCE', 'TCS']);

      // TCS rallies to +₹5000 while RELIANCE stays at +₹1000 -> TCS moves to #1
      final after = calculator.sortValuations(
        [
          calculator.evaluateHolding(hReliance, const Money.fromPaise(291000)),
          calculator.evaluateHolding(hTcs, const Money.fromPaise(415000)),
        ],
        field: HoldingsSortField.pnl,
        direction: SortDirection.descending,
      );
      expect(after.map((v) => v.symbol).toList(), ['TCS', 'RELIANCE']);
    });
  });
}
