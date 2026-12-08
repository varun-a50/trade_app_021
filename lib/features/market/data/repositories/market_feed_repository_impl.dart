import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/stock_quote.dart';
import '../../domain/repositories/market_feed_repository.dart';
import '../datasources/mock_market_feed_engine.dart';

/// [MarketFeedRepository] implementation backed by [MockMarketFeedEngine]
/// with tick-rate preference persisted via [SharedPreferences].
class MarketFeedRepositoryImpl implements MarketFeedRepository {
  MarketFeedRepositoryImpl({
    required MockMarketFeedEngine engine,
    required SharedPreferences preferences,
  })  : _engine = engine,
        _preferences = preferences;

  static const String _tickRateStorageKey = 'market_tick_rate_per_stock_v1';

  final MockMarketFeedEngine _engine;
  final SharedPreferences _preferences;

  /// Restores saved tick rate (if any) and starts the live feed.
  void initialize() {
    final savedRate = _preferences.getDouble(_tickRateStorageKey);
    if (savedRate != null) {
      _engine.setTicksPerSecondPerStock(savedRate);
    }
    _engine.start();
  }

  @override
  ValueListenable<StockQuote> quoteListenable(String symbol) =>
      _engine.quoteListenable(symbol);

  @override
  StockQuote currentQuote(String symbol) => _engine.currentQuote(symbol);

  @override
  List<StockQuote> get allQuotes => _engine.allQuotes;

  @override
  ValueListenable<MarketTickConfig> get tickConfigListenable =>
      _engine.tickConfigListenable;

  @override
  ValueListenable<int> get actualTicksPerSecondListenable =>
      _engine.actualTicksPerSecondListenable;

  @override
  Future<void> setTicksPerSecondPerStock(double ticksPerSecond) async {
    _engine.setTicksPerSecondPerStock(ticksPerSecond);
    await _preferences.setDouble(
      _tickRateStorageKey,
      _engine.tickConfigListenable.value.ticksPerSecondPerStock,
    );
  }

  @override
  void start() => _engine.start();

  @override
  void pause() => _engine.pause();

  @override
  void dispose() => _engine.dispose();
}
