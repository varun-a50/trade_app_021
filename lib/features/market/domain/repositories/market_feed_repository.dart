import 'package:flutter/foundation.dart';

import '../entities/stock_quote.dart';

/// Configuration describing the live market feed emission rate and run state.
class MarketTickConfig {
  const MarketTickConfig({
    required this.ticksPerSecondPerStock,
    required this.isRunning,
  });

  /// Target ticks per second *for each* of the 10 stocks.
  final double ticksPerSecondPerStock;
  final bool isRunning;

  /// Aggregate ticks emitted per second across all 10 stocks.
  double get totalTicksPerSecond => ticksPerSecondPerStock * 10;

  MarketTickConfig copyWith({
    double? ticksPerSecondPerStock,
    bool? isRunning,
  }) {
    return MarketTickConfig(
      ticksPerSecondPerStock:
          ticksPerSecondPerStock ?? this.ticksPerSecondPerStock,
      isRunning: isRunning ?? this.isRunning,
    );
  }
}

/// Single source of truth for live equity prices across the application.
///
/// Exposes per-symbol [ValueListenable]s so UI rows subscribe only to the
/// symbols they display and avoid unnecessary rebuilds under high tick loads.
abstract interface class MarketFeedRepository {
  /// Returns a [ValueListenable] that notifies only when [symbol] ticks.
  ValueListenable<StockQuote> quoteListenable(String symbol);

  /// Synchronous snapshot of the latest quote for [symbol].
  StockQuote currentQuote(String symbol);

  /// Snapshot of all 10 stock quotes in canonical order.
  List<StockQuote> get allQuotes;

  /// Current tick rate and active/paused status.
  ValueListenable<MarketTickConfig> get tickConfigListenable;

  /// Measured aggregate ticks emitted in the most recent 1-second window.
  ValueListenable<int> get actualTicksPerSecondListenable;

  /// Updates the emission rate (clamped between 0.2 and 12.0 ticks/sec/stock).
  Future<void> setTicksPerSecondPerStock(double ticksPerSecond);

  /// Starts or resumes the feed.
  void start();

  /// Pauses tick emission without resetting current prices.
  void pause();

  /// Releases timers and notifiers when the app shuts down.
  void dispose();
}
