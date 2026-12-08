import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trade_app_021/core/constants/market_stocks.dart';
import 'package:trade_app_021/features/market/data/datasources/mock_market_feed_engine.dart';
import 'package:trade_app_021/features/market/data/repositories/market_feed_repository_impl.dart';
import 'package:trade_app_021/features/portfolio/data/repositories/local_portfolio_repository.dart';
import 'package:trade_app_021/features/trading/domain/entities/order_side.dart';
import 'package:trade_app_021/features/trading/domain/repositories/portfolio_repository.dart';
import 'package:trade_app_021/features/trading/domain/usecases/place_order_usecase.dart';

void main() {
  group('PlaceOrderUseCase', () {
    late MockMarketFeedEngine engine;
    late MarketFeedRepositoryImpl feedRepo;
    late LocalPortfolioRepository portfolioRepo;
    late PlaceOrderUseCase useCase;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      engine = MockMarketFeedEngine(random: Random(1));
      feedRepo = MarketFeedRepositoryImpl(engine: engine, preferences: prefs);
      portfolioRepo = LocalPortfolioRepository(preferences: prefs);
      await portfolioRepo.load();
      useCase = PlaceOrderUseCase(
        feedRepository: feedRepo,
        portfolioRepository: portfolioRepo,
      );
    });

    tearDown(() {
      feedRepo.dispose();
    });

    test('blocks zero, negative, and fractional quantities', () async {
      for (final bad in ['', '0', '-3', '1.5', 'abc']) {
        final outcome = await useCase.execute(
          symbol: 'RELIANCE',
          side: OrderSide.buy,
          rawQuantity: bad,
        );
        expect(outcome.isSuccess, isFalse, reason: 'Expected failure for "$bad"');
      }
    });

    test('blocks buy when order value exceeds wallet balance', () async {
      // TCS initial price is ~₹4,120.75; 200 shares > ₹5,00,000 balance.
      final outcome = await useCase.execute(
        symbol: 'TCS',
        side: OrderSide.buy,
        rawQuantity: '200',
      );
      expect(outcome.isSuccess, isFalse);
      expect(outcome.errorMessage, contains('Insufficient balance'));
    });

    test('updates wallet, weighted avg cost, and removes holding at zero qty',
        () async {
      final initialBalance = PortfolioSnapshot.defaultInitialBalance;
      final relianceLtp1 = MarketStocks.bySymbol('RELIANCE').initialPrice;

      // Buy 10 shares at initial LTP
      final buy1 = await useCase.execute(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        rawQuantity: '10',
      );
      expect(buy1.isSuccess, isTrue);
      expect(
        portfolioRepo.currentSnapshot.walletBalance,
        initialBalance - (relianceLtp1 * 10),
      );
      expect(portfolioRepo.currentSnapshot.heldQuantityFor('RELIANCE'), 10);

      // Price moves up by ₹10.00 (1000 paise); buy 10 more shares.
      engine.emitSingleTick('RELIANCE', overrideDeltaPaise: 1000);
      final relianceLtp2 = feedRepo.currentQuote('RELIANCE').ltp;
      final buy2 = await useCase.execute(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        rawQuantity: '10',
      );
      expect(buy2.isSuccess, isTrue);
      final holdingAfterBuy2 =
          portfolioRepo.currentSnapshot.holdingFor('RELIANCE')!;
      expect(holdingAfterBuy2.quantity, 20);
      expect(
        holdingAfterBuy2.totalInvested,
        (relianceLtp1 * 10) + (relianceLtp2 * 10),
      );
      expect(
        holdingAfterBuy2.averageCost.paise,
        relianceLtp1.paise + 500,
      );

      // Cannot sell more than held (21 > 20)
      final overSell = await useCase.execute(
        symbol: 'RELIANCE',
        side: OrderSide.sell,
        rawQuantity: '21',
      );
      expect(overSell.isSuccess, isFalse);

      // Sell all 20 shares -> holding removed, order history has 3 orders
      final fullSell = await useCase.execute(
        symbol: 'RELIANCE',
        side: OrderSide.sell,
        rawQuantity: '20',
      );
      expect(fullSell.isSuccess, isTrue);
      expect(portfolioRepo.currentSnapshot.holdingFor('RELIANCE'), isNull);
      expect(portfolioRepo.currentSnapshot.orders.length, 3);
    });
  });
}
