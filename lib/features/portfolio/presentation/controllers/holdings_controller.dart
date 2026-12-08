import 'package:flutter/foundation.dart';

import '../../../market/domain/entities/stock_quote.dart';
import '../../../market/domain/repositories/market_feed_repository.dart';
import '../../../trading/domain/repositories/portfolio_repository.dart';
import '../../domain/entities/holding.dart';
import '../../domain/entities/portfolio_summary.dart';
import '../../domain/usecases/portfolio_calculator.dart';

/// Coordinates live holdings valuation, dynamic sorting, and exact aggregate
/// P&L calculation without triggering full-list rebuilds on every tick.
class HoldingsController extends ChangeNotifier {
  HoldingsController({
    required PortfolioRepository portfolioRepository,
    required MarketFeedRepository feedRepository,
    PortfolioCalculator calculator = const PortfolioCalculator(),
  })  : _portfolioRepository = portfolioRepository,
        _feedRepository = feedRepository,
        _calculator = calculator {
    _portfolioRepository.snapshotListenable.addListener(_onPortfolioChanged);
    _syncSubscriptions();
    _recompute();
  }

  final PortfolioRepository _portfolioRepository;
  final MarketFeedRepository _feedRepository;
  final PortfolioCalculator _calculator;

  final ValueNotifier<List<Holding>> _orderedHoldingsNotifier =
      ValueNotifier(const []);
  final ValueNotifier<PortfolioSummary> _summaryNotifier =
      ValueNotifier(PortfolioSummary.empty);

  final Map<String, VoidCallback> _quoteListeners = {};

  HoldingsSortField _sortField = HoldingsSortField.pnl;
  SortDirection _sortDirection = SortDirection.descending;

  HoldingsSortField get sortField => _sortField;
  SortDirection get sortDirection => _sortDirection;

  ValueListenable<List<Holding>> get orderedHoldingsListenable =>
      _orderedHoldingsNotifier;
  ValueListenable<PortfolioSummary> get summaryListenable => _summaryNotifier;
  ValueListenable<PortfolioSnapshot> get portfolioListenable =>
      _portfolioRepository.snapshotListenable;

  ValueListenable<StockQuote> quoteListenable(String symbol) =>
      _feedRepository.quoteListenable(symbol);

  void setSortField(HoldingsSortField field) {
    if (_sortField == field) {
      _sortDirection = _sortDirection == SortDirection.descending
          ? SortDirection.ascending
          : SortDirection.descending;
    } else {
      _sortField = field;
      _sortDirection = field == HoldingsSortField.symbol
          ? SortDirection.ascending
          : SortDirection.descending;
    }
    notifyListeners();
    _recompute(forceOrderEmit: true);
  }

  void _onPortfolioChanged() {
    _syncSubscriptions();
    _recompute(forceOrderEmit: true);
  }

  void _syncSubscriptions() {
    final heldSymbols = _portfolioRepository.currentSnapshot.holdings
        .map((h) => h.symbol)
        .toSet();

    // Detach listeners for symbols no longer held.
    final removed = _quoteListeners.keys
        .where((symbol) => !heldSymbols.contains(symbol))
        .toList();
    for (final symbol in removed) {
      _feedRepository
          .quoteListenable(symbol)
          .removeListener(_quoteListeners.remove(symbol)!);
    }

    // Attach listeners for newly acquired symbols.
    for (final symbol in heldSymbols) {
      if (_quoteListeners.containsKey(symbol)) continue;
      void listener() => _recompute();
      _quoteListeners[symbol] = listener;
      _feedRepository.quoteListenable(symbol).addListener(listener);
    }
  }

  void _recompute({bool forceOrderEmit = false}) {
    final holdings = _portfolioRepository.currentSnapshot.holdings;
    if (holdings.isEmpty) {
      if (_orderedHoldingsNotifier.value.isNotEmpty) {
        _orderedHoldingsNotifier.value = const [];
      }
      _summaryNotifier.value = PortfolioSummary.empty;
      return;
    }

    final valuations = holdings
        .map(
          (h) => _calculator.evaluateHolding(
            h,
            _feedRepository.currentQuote(h.symbol).ltp,
          ),
        )
        .toList(growable: false);

    _summaryNotifier.value = _calculator.summarize(valuations);

    final sorted = _calculator.sortValuations(
      valuations,
      field: _sortField,
      direction: _sortDirection,
    );
    final nextHoldings = sorted.map((v) => v.holding).toList(growable: false);

    // Emit a new ordered list only when symbol order or holding quantities
    // change, so normal price ticks update only the affected row in place.
    if (forceOrderEmit ||
        !_sameHoldingOrder(_orderedHoldingsNotifier.value, nextHoldings)) {
      _orderedHoldingsNotifier.value = nextHoldings;
    }
  }

  bool _sameHoldingOrder(List<Holding> a, List<Holding> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].symbol != b[i].symbol ||
          a[i].quantity != b[i].quantity ||
          a[i].totalInvested != b[i].totalInvested) {
        return false;
      }
    }
    return true;
  }

  @override
  void dispose() {
    _portfolioRepository.snapshotListenable
        .removeListener(_onPortfolioChanged);
    for (final entry in _quoteListeners.entries) {
      _feedRepository.quoteListenable(entry.key).removeListener(entry.value);
    }
    _quoteListeners.clear();
    _orderedHoldingsNotifier.dispose();
    _summaryNotifier.dispose();
    super.dispose();
  }
}
