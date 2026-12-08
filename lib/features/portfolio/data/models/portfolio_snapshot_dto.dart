import '../../../../core/constants/market_stocks.dart';
import '../../../../core/value_objects/money.dart';
import '../../../trading/domain/entities/order_record.dart';
import '../../../trading/domain/entities/order_side.dart';
import '../../../trading/domain/repositories/portfolio_repository.dart';
import '../../domain/entities/holding.dart';

/// JSON data-transfer mapper for [PortfolioSnapshot] local persistence.
abstract final class PortfolioSnapshotDto {
  static Map<String, dynamic> toJson(PortfolioSnapshot snapshot) {
    return {
      'walletBalancePaise': snapshot.walletBalance.paise,
      'holdings': snapshot.holdings.map(_holdingToJson).toList(growable: false),
      'orders': snapshot.orders.map(_orderToJson).toList(growable: false),
    };
  }

  static PortfolioSnapshot fromJson(Map<String, dynamic> json) {
    final balancePaise = json['walletBalancePaise'] as int? ??
        PortfolioSnapshot.defaultInitialBalance.paise;

    final holdings = (json['holdings'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(_holdingFromJson)
        .whereType<Holding>()
        .toList(growable: false);

    final orders = (json['orders'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(_orderFromJson)
        .whereType<OrderRecord>()
        .toList(growable: false);

    return PortfolioSnapshot(
      walletBalance: Money.fromPaise(balancePaise),
      holdings: holdings,
      orders: orders,
    );
  }

  static Map<String, dynamic> _holdingToJson(Holding holding) => {
        'symbol': holding.symbol,
        'quantity': holding.quantity,
        'totalInvestedPaise': holding.totalInvested.paise,
      };

  static Holding? _holdingFromJson(Map<String, dynamic> json) {
    final symbol = json['symbol'] as String?;
    final quantity = json['quantity'] as int?;
    final investedPaise = json['totalInvestedPaise'] as int?;
    if (symbol == null ||
        !MarketStocks.contains(symbol) ||
        quantity == null ||
        quantity <= 0 ||
        investedPaise == null) {
      return null;
    }
    return Holding(
      symbol: symbol,
      quantity: quantity,
      totalInvested: Money.fromPaise(investedPaise),
    );
  }

  static Map<String, dynamic> _orderToJson(OrderRecord order) => {
        'id': order.id,
        'symbol': order.symbol,
        'side': order.side.name,
        'quantity': order.quantity,
        'executionPricePaise': order.executionPrice.paise,
        'totalValuePaise': order.totalValue.paise,
        'executedAt': order.executedAt.toIso8601String(),
      };

  static OrderRecord? _orderFromJson(Map<String, dynamic> json) {
    final id = json['id'] as String?;
    final symbol = json['symbol'] as String?;
    final sideName = json['side'] as String?;
    final quantity = json['quantity'] as int?;
    final pricePaise = json['executionPricePaise'] as int?;
    final totalPaise = json['totalValuePaise'] as int?;
    final executedAtRaw = json['executedAt'] as String?;

    if (id == null ||
        symbol == null ||
        !MarketStocks.contains(symbol) ||
        sideName == null ||
        quantity == null ||
        pricePaise == null ||
        totalPaise == null ||
        executedAtRaw == null) {
      return null;
    }

    final side = sideName == OrderSide.sell.name ? OrderSide.sell : OrderSide.buy;
    final executedAt = DateTime.tryParse(executedAtRaw) ?? DateTime.now();

    return OrderRecord(
      id: id,
      symbol: symbol,
      side: side,
      quantity: quantity,
      executionPrice: Money.fromPaise(pricePaise),
      totalValue: Money.fromPaise(totalPaise),
      executedAt: executedAt,
    );
  }
}
