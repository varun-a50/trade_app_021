import 'package:flutter/foundation.dart';

import '../../../../core/constants/market_stocks.dart';
import '../../domain/entities/stock_quote.dart';
import '../../domain/repositories/market_feed_repository.dart';

/// Presentation controller for the Live Market Overview screen.
///
/// Thin facade over [MarketFeedRepository] preserving SOLID separation
/// between UI widgets and feed implementation details.
class MarketController {
  MarketController({required MarketFeedRepository feedRepository})
      : _feedRepository = feedRepository;

  final MarketFeedRepository _feedRepository;

  List<String> get symbols => MarketStocks.symbols;

  ValueListenable<StockQuote> quoteListenable(String symbol) =>
      _feedRepository.quoteListenable(symbol);

  ValueListenable<MarketTickConfig> get tickConfigListenable =>
      _feedRepository.tickConfigListenable;

  ValueListenable<int> get actualTicksPerSecondListenable =>
      _feedRepository.actualTicksPerSecondListenable;

  Future<void> setTickRatePerStock(double rate) =>
      _feedRepository.setTicksPerSecondPerStock(rate);

  void toggleRunning() {
    if (_feedRepository.tickConfigListenable.value.isRunning) {
      _feedRepository.pause();
    } else {
      _feedRepository.start();
    }
  }
}
