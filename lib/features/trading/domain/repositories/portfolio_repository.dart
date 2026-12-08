import 'package:flutter/foundation.dart';

import '../../../../core/value_objects/money.dart';
import '../../../portfolio/domain/entities/holding.dart';
import '../entities/order_record.dart';

/// Aggregate persisted state of the user's trading account.
class PortfolioSnapshot {
  PortfolioSnapshot({
    required this.walletBalance,
    required List<Holding> holdings,
    required List<OrderRecord> orders,
  })  : holdings = List.unmodifiable(holdings),
        orders = List.unmodifiable(orders);

  /// Default starting virtual margin: ₹5,00,000.00.
  static final Money defaultInitialBalance = Money.fromPaise(50000000);

  factory PortfolioSnapshot.initial() => PortfolioSnapshot(
        walletBalance: defaultInitialBalance,
        holdings: const [],
        orders: const [],
      );

  final Money walletBalance;
  final List<Holding> holdings;
  final List<OrderRecord> orders;

  /// Returns the currently held quantity for [symbol], or `0` if not held.
  int heldQuantityFor(String symbol) {
    for (final holding in holdings) {
      if (holding.symbol == symbol) return holding.quantity;
    }
    return 0;
  }

  /// Returns the [Holding] for [symbol], or `null` if not held.
  Holding? holdingFor(String symbol) {
    for (final holding in holdings) {
      if (holding.symbol == symbol) return holding;
    }
    return null;
  }

  PortfolioSnapshot copyWith({
    Money? walletBalance,
    List<Holding>? holdings,
    List<OrderRecord>? orders,
  }) {
    return PortfolioSnapshot(
      walletBalance: walletBalance ?? this.walletBalance,
      holdings: holdings ?? this.holdings,
      orders: orders ?? this.orders,
    );
  }
}

/// Persistence and reactive state contract for wallet balance, holdings, and orders.
abstract interface class PortfolioRepository {
  ValueListenable<PortfolioSnapshot> get snapshotListenable;
  PortfolioSnapshot get currentSnapshot;

  Future<void> load();
  Future<void> saveSnapshot(PortfolioSnapshot snapshot);
  Future<void> resetAccount();
}
