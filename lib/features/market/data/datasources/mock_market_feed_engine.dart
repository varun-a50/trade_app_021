import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../../core/constants/market_stocks.dart';
import '../../../../core/value_objects/money.dart';
import '../../domain/entities/stock_quote.dart';
import '../../domain/repositories/market_feed_repository.dart';

/// Deterministic-friendly mock market-data generator producing realistic NSE ticks.
///
/// Uses a mean-reverting random walk quantized to 5-paisa (`₹0.05`) increments
/// and coalesces high-frequency timers into frame-safe batches so stress rates
/// (50–100+ ticks/sec overall) never starve the UI thread.
class MockMarketFeedEngine {
  MockMarketFeedEngine({
    double initialTicksPerSecondPerStock = 1.5,
    Random? random,
  })  : _random = random ?? Random(),
        _configNotifier = ValueNotifier(
          MarketTickConfig(
            ticksPerSecondPerStock: initialTicksPerSecondPerStock,
            isRunning: false,
          ),
        ),
        _actualTpsNotifier = ValueNotifier(0) {
    final now = DateTime.now();
    for (final stock in MarketStocks.all) {
      _quotes[stock.symbol] = ValueNotifier<StockQuote>(
        StockQuote(
          symbol: stock.symbol,
          ltp: stock.initialPrice,
          previousClose: stock.previousClose,
          lastDirection: PriceDirection.unchanged,
          updatedAt: now,
        ),
      );
    }
  }

  static const int _tickStepPaise = 5; // Standard NSE ₹0.05 tick size
  static const int _minPricePaise = 100; // ₹1.00 floor
  static const int _minTimerIntervalMs = 20; // Cap timer frequency at 50 Hz

  final Random _random;
  final Map<String, ValueNotifier<StockQuote>> _quotes = {};
  final ValueNotifier<MarketTickConfig> _configNotifier;
  final ValueNotifier<int> _actualTpsNotifier;

  Timer? _tickTimer;
  Timer? _tpsWindowTimer;
  int _ticksSinceLastMeasure = 0;
  int _roundRobinCursor = 0;

  ValueListenable<StockQuote> quoteListenable(String symbol) {
    final notifier = _quotes[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unsupported stock symbol');
    }
    return notifier;
  }

  StockQuote currentQuote(String symbol) => quoteListenable(symbol).value;

  List<StockQuote> get allQuotes => MarketStocks.symbols
      .map((symbol) => _quotes[symbol]!.value)
      .toList(growable: false);

  ValueListenable<MarketTickConfig> get tickConfigListenable => _configNotifier;

  ValueListenable<int> get actualTicksPerSecondListenable =>
      _actualTpsNotifier;

  void start() {
    if (_configNotifier.value.isRunning) return;
    _configNotifier.value = _configNotifier.value.copyWith(isRunning: true);
    _restartTimers();
  }

  void pause() {
    if (!_configNotifier.value.isRunning) return;
    _tickTimer?.cancel();
    _tickTimer = null;
    _tpsWindowTimer?.cancel();
    _tpsWindowTimer = null;
    _ticksSinceLastMeasure = 0;
    _actualTpsNotifier.value = 0;
    _configNotifier.value = _configNotifier.value.copyWith(isRunning: false);
  }

  void setTicksPerSecondPerStock(double rate) {
    final clamped = rate.clamp(0.2, 12.0).toDouble();
    _configNotifier.value =
        _configNotifier.value.copyWith(ticksPerSecondPerStock: clamped);
    if (_configNotifier.value.isRunning) {
      _restartTimers();
    }
  }

  /// Manually triggers a single tick for [symbol] (useful in deterministic tests).
  void emitSingleTick(String symbol, {int? overrideDeltaPaise}) {
    final notifier = _quotes[symbol];
    if (notifier == null) return;

    final current = notifier.value;
    final deltaPaise = overrideDeltaPaise ?? _computeNextDeltaPaise(current);
    final nextPaise = max(_minPricePaise, current.ltp.paise + deltaPaise);

    final direction = nextPaise > current.ltp.paise
        ? PriceDirection.up
        : (nextPaise < current.ltp.paise
            ? PriceDirection.down
            : PriceDirection.unchanged);

    notifier.value = current.copyWith(
      ltp: Money.fromPaise(nextPaise),
      lastDirection: direction,
      updatedAt: DateTime.now(),
      tickSequence: current.tickSequence + 1,
    );
    _ticksSinceLastMeasure++;
  }

  void _restartTimers() {
    _tickTimer?.cancel();
    _tpsWindowTimer?.cancel();

    final totalRate = _configNotifier.value.totalTicksPerSecond;
    // Compute ideal interval between individual stock ticks.
    final idealIntervalMs = (1000.0 / totalRate).round();
    final intervalMs = max(_minTimerIntervalMs, idealIntervalMs);

    // At stress rates, emit multiple symbol ticks per timer frame to hit target TPS
    // without saturating the Dart event queue with sub-millisecond timers.
    var fractionalAccumulator = 0.0;
    final ticksPerFire = (totalRate * intervalMs) / 1000.0;

    _tickTimer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      fractionalAccumulator += ticksPerFire;
      final count = fractionalAccumulator.floor();
      fractionalAccumulator -= count;
      for (var i = 0; i < count; i++) {
        _emitNextScheduledTick();
      }
    });

    _tpsWindowTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _actualTpsNotifier.value = _ticksSinceLastMeasure;
      _ticksSinceLastMeasure = 0;
    });
  }

  void _emitNextScheduledTick() {
    final symbols = MarketStocks.symbols;
    // Blend round-robin fairness with occasional random jumps so all 10 stocks
    // tick evenly even at high throughput.
    final index = _random.nextDouble() < 0.75
        ? (_roundRobinCursor++ % symbols.length)
        : _random.nextInt(symbols.length);
    emitSingleTick(symbols[index]);
  }

  int _computeNextDeltaPaise(StockQuote current) {
    final basePaise = current.previousClose.paise;
    // Gentle mean reversion keeps simulated prices within +/-8% of previous close.
    final deviationRatio = (current.ltp.paise - basePaise) / basePaise;
    final meanReversionBias = -deviationRatio * 1.5;

    // Volatility scaled to ~0.12% of stock price per tick.
    final maxSteps = max(1, ((basePaise * 0.0012) / _tickStepPaise).round());
    final rawSign = (_random.nextDouble() * 2 - 1) + meanReversionBias;
    final stepCount = _random.nextInt(maxSteps) + 1;

    // Occasionally keep flat or flip sign smoothly.
    final signedSteps = rawSign >= 0 ? stepCount : -stepCount;
    return signedSteps * _tickStepPaise;
  }

  void dispose() {
    _tickTimer?.cancel();
    _tpsWindowTimer?.cancel();
    _configNotifier.dispose();
    _actualTpsNotifier.dispose();
    for (final notifier in _quotes.values) {
      notifier.dispose();
    }
  }
}
