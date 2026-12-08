import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trade_app_021/core/constants/market_stocks.dart';
import 'package:trade_app_021/features/market/data/datasources/mock_market_feed_engine.dart';
import 'package:trade_app_021/features/market/data/repositories/market_feed_repository_impl.dart';
import 'package:trade_app_021/features/market/domain/entities/stock_quote.dart';

void main() {
  group('MockMarketFeedEngine & MarketFeedRepositoryImpl', () {
    test('initializes all 10 canonical stocks', () {
      final engine = MockMarketFeedEngine(random: Random(42));
      addTearDown(engine.dispose);

      expect(engine.allQuotes.length, 10);
      for (final symbol in MarketStocks.symbols) {
        final quote = engine.currentQuote(symbol);
        expect(quote.symbol, symbol);
        expect(quote.ltp, MarketStocks.bySymbol(symbol).initialPrice);
      }
    });

    test('notifies only the ticked symbol listenable with direction', () {
      final engine = MockMarketFeedEngine(random: Random(42));
      addTearDown(engine.dispose);

      var relianceNotifications = 0;
      var tcsNotifications = 0;

      engine.quoteListenable('RELIANCE').addListener(() {
        relianceNotifications++;
      });
      engine.quoteListenable('TCS').addListener(() {
        tcsNotifications++;
      });

      engine.emitSingleTick('RELIANCE', overrideDeltaPaise: 50);
      expect(relianceNotifications, 1);
      expect(tcsNotifications, 0);
      expect(
        engine.currentQuote('RELIANCE').lastDirection,
        PriceDirection.up,
      );

      engine.emitSingleTick('RELIANCE', overrideDeltaPaise: -25);
      expect(relianceNotifications, 2);
      expect(tcsNotifications, 0);
      expect(
        engine.currentQuote('RELIANCE').lastDirection,
        PriceDirection.down,
      );
    });

    test('persists configured tick rate via SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final engine = MockMarketFeedEngine(random: Random(7));
      final repo = MarketFeedRepositoryImpl(engine: engine, preferences: prefs);
      addTearDown(repo.dispose);

      repo.initialize();
      await repo.setTicksPerSecondPerStock(8.0);
      expect(repo.tickConfigListenable.value.ticksPerSecondPerStock, 8.0);
      expect(repo.tickConfigListenable.value.totalTicksPerSecond, 80.0);

      // Re-create repository with same SharedPreferences to verify persistence.
      final engine2 = MockMarketFeedEngine(random: Random(7));
      final repo2 =
          MarketFeedRepositoryImpl(engine: engine2, preferences: prefs);
      addTearDown(repo2.dispose);
      repo2.initialize();

      expect(repo2.tickConfigListenable.value.ticksPerSecondPerStock, 8.0);
    });
  });
}
