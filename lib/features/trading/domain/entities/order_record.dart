import '../../../../core/value_objects/money.dart';
import 'order_side.dart';

/// Immutable audit record for an executed simulated market order.
class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.executionPrice,
    required this.totalValue,
    required this.executedAt,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final Money executionPrice;
  final Money totalValue;
  final DateTime executedAt;
}
