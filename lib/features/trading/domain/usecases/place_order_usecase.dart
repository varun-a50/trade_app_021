import '../../../../core/constants/market_stocks.dart';
import '../../../../core/utils/indian_number_formatter.dart';
import '../../../../core/value_objects/money.dart';
import '../../../market/domain/repositories/market_feed_repository.dart';
import '../../../portfolio/domain/entities/holding.dart';
import '../entities/order_record.dart';
import '../entities/order_side.dart';
import '../entities/trade_validation_error.dart';
import '../repositories/portfolio_repository.dart';

/// Validates and executes simulated market Buy/Sell orders at the live LTP
/// captured at the exact moment of submission.
class PlaceOrderUseCase {
  PlaceOrderUseCase({
    required MarketFeedRepository feedRepository,
    required PortfolioRepository portfolioRepository,
  })  : _feedRepository = feedRepository,
        _portfolioRepository = portfolioRepository;

  final MarketFeedRepository _feedRepository;
  final PortfolioRepository _portfolioRepository;

  /// Validates [rawQuantity] and checks wallet balance (Buy) or held quantity (Sell).
  OrderValidationResult validate({
    required String symbol,
    required OrderSide side,
    required String rawQuantity,
    required Money ltp,
    required Money walletBalance,
    required int heldQuantity,
  }) {
    final trimmed = rawQuantity.trim();
    if (trimmed.isEmpty) {
      return const OrderValidationResult.invalid('Enter share quantity');
    }
    if (trimmed.contains('.')) {
      return const OrderValidationResult.invalid(
        'Fractional quantities are not allowed',
      );
    }

    final quantity = int.tryParse(trimmed);
    if (quantity == null || quantity <= 0) {
      return const OrderValidationResult.invalid(
        'Quantity must be a positive whole number',
      );
    }

    final orderValue = ltp * quantity;

    if (side == OrderSide.buy && orderValue > walletBalance) {
      return OrderValidationResult.invalid(
        'Insufficient balance. Need ${IndianNumberFormatter.formatMoney(orderValue)}, '
        'available ${IndianNumberFormatter.formatMoney(walletBalance)}',
      );
    }

    if (side == OrderSide.sell && quantity > heldQuantity) {
      return OrderValidationResult.invalid(
        heldQuantity == 0
            ? 'You do not hold any $symbol shares to sell'
            : 'Cannot sell $quantity shares. Only $heldQuantity held',
      );
    }

    return OrderValidationResult.valid(
      quantity: quantity,
      projectedValue: orderValue,
    );
  }

  /// Executes the order using the current live LTP from [MarketFeedRepository]
  /// and atomically updates wallet balance, holdings, and order history.
  Future<PlaceOrderOutcome> execute({
    required String symbol,
    required OrderSide side,
    required String rawQuantity,
  }) async {
    if (!MarketStocks.contains(symbol)) {
      return const PlaceOrderOutcome.failure('Unsupported stock symbol');
    }

    final snapshot = _portfolioRepository.currentSnapshot;
    // Capture live LTP at the exact moment of order submission.
    final executionLtp = _feedRepository.currentQuote(symbol).ltp;
    final heldQuantity = snapshot.heldQuantityFor(symbol);

    final validation = validate(
      symbol: symbol,
      side: side,
      rawQuantity: rawQuantity,
      ltp: executionLtp,
      walletBalance: snapshot.walletBalance,
      heldQuantity: heldQuantity,
    );

    if (!validation.isValid) {
      return PlaceOrderOutcome.failure(validation.errorMessage!);
    }

    final quantity = validation.quantity!;
    final orderValue = validation.projectedValue!;

    final updatedBalance = side == OrderSide.buy
        ? snapshot.walletBalance - orderValue
        : snapshot.walletBalance + orderValue;

    final updatedHoldings = _applyHoldingChange(
      currentHoldings: snapshot.holdings,
      symbol: symbol,
      side: side,
      quantity: quantity,
      orderValue: orderValue,
    );

    final order = OrderRecord(
      id: 'ORD-${DateTime.now().microsecondsSinceEpoch}',
      symbol: symbol,
      side: side,
      quantity: quantity,
      executionPrice: executionLtp,
      totalValue: orderValue,
      executedAt: DateTime.now(),
    );

    final updatedSnapshot = snapshot.copyWith(
      walletBalance: updatedBalance,
      holdings: updatedHoldings,
      orders: [order, ...snapshot.orders],
    );

    await _portfolioRepository.saveSnapshot(updatedSnapshot);
    return PlaceOrderOutcome.success(order);
  }

  List<Holding> _applyHoldingChange({
    required List<Holding> currentHoldings,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money orderValue,
  }) {
    final mutable = List<Holding>.from(currentHoldings);
    final index = mutable.indexWhere((h) => h.symbol == symbol);

    if (side == OrderSide.buy) {
      if (index == -1) {
        mutable.add(
          Holding(
            symbol: symbol,
            quantity: quantity,
            totalInvested: orderValue,
          ),
        );
      } else {
        final existing = mutable[index];
        mutable[index] = existing.copyWith(
          quantity: existing.quantity + quantity,
          totalInvested: existing.totalInvested + orderValue,
        );
      }
      return mutable;
    }

    // Sell path: reduce quantity and proportional invested cost; remove if 0.
    final existing = mutable[index];
    final remainingQty = existing.quantity - quantity;
    if (remainingQty <= 0) {
      mutable.removeAt(index);
    } else {
      final remainingInvested =
          existing.totalInvested.proportionalShare(remainingQty, existing.quantity);
      mutable[index] = existing.copyWith(
        quantity: remainingQty,
        totalInvested: remainingInvested,
      );
    }
    return mutable;
  }
}
