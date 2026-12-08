import 'package:flutter/foundation.dart';

import '../../../market/domain/entities/stock_quote.dart';
import '../../../market/domain/repositories/market_feed_repository.dart';
import '../../domain/entities/watchlist.dart';
import '../../domain/repositories/watchlist_repository.dart';
import '../../domain/usecases/manage_watchlists_usecase.dart';

/// State holder coordinating multiple watchlists, persistence, and live quote
/// bindings without storing duplicate quote state.
class WatchlistController extends ChangeNotifier {
  WatchlistController({
    required WatchlistRepository repository,
    required MarketFeedRepository feedRepository,
    ManageWatchlistsUseCase useCase = const ManageWatchlistsUseCase(),
  })  : _repository = repository,
        _feedRepository = feedRepository,
        _useCase = useCase;

  final WatchlistRepository _repository;
  final MarketFeedRepository _feedRepository;
  final ManageWatchlistsUseCase _useCase;

  List<Watchlist> _watchlists = const [];
  String? _activeWatchlistId;
  bool _isLoaded = false;

  List<Watchlist> get watchlists => _watchlists;
  bool get isLoaded => _isLoaded;

  Watchlist? get activeWatchlist {
    if (_watchlists.isEmpty) return null;
    for (final list in _watchlists) {
      if (list.id == _activeWatchlistId) return list;
    }
    return _watchlists.first;
  }

  ValueListenable<StockQuote> quoteListenable(String symbol) =>
      _feedRepository.quoteListenable(symbol);

  Future<void> load() async {
    _watchlists = await _repository.loadWatchlists();
    _activeWatchlistId =
        _watchlists.isNotEmpty ? _watchlists.first.id : null;
    _isLoaded = true;
    notifyListeners();
  }

  void selectWatchlist(String id) {
    if (_activeWatchlistId == id) return;
    _activeWatchlistId = id;
    notifyListeners();
  }

  Future<void> createWatchlist(String name) async {
    final id = 'wl_${DateTime.now().microsecondsSinceEpoch}';
    _watchlists = _useCase.createWatchlist(_watchlists, id: id, name: name);
    _activeWatchlistId = id;
    await _persistAndNotify();
  }

  Future<void> renameActiveWatchlist(String newName) async {
    final active = activeWatchlist;
    if (active == null) return;
    _watchlists = _useCase.renameWatchlist(
      _watchlists,
      watchlistId: active.id,
      newName: newName,
    );
    await _persistAndNotify();
  }

  Future<void> deleteActiveWatchlist() async {
    final active = activeWatchlist;
    if (active == null) return;
    _watchlists = _useCase.deleteWatchlist(
      _watchlists,
      watchlistId: active.id,
    );
    _activeWatchlistId =
        _watchlists.isNotEmpty ? _watchlists.first.id : null;
    await _persistAndNotify();
  }

  Future<void> addStockToActive(String symbol) async {
    final active = activeWatchlist;
    if (active == null) return;
    _watchlists = _useCase.addStock(
      _watchlists,
      watchlistId: active.id,
      symbol: symbol,
    );
    await _persistAndNotify();
  }

  Future<void> removeStockFromActive(String symbol) async {
    final active = activeWatchlist;
    if (active == null) return;
    _watchlists = _useCase.removeStock(
      _watchlists,
      watchlistId: active.id,
      symbol: symbol,
    );
    await _persistAndNotify();
  }

  Future<void> reorderActiveWatchlist(int oldIndex, int newIndex) async {
    final active = activeWatchlist;
    if (active == null) return;
    _watchlists = _useCase.reorderStock(
      _watchlists,
      watchlistId: active.id,
      oldIndex: oldIndex,
      newIndex: newIndex,
    );
    await _persistAndNotify();
  }

  Future<void> _persistAndNotify() async {
    notifyListeners();
    await _repository.saveWatchlists(_watchlists);
  }
}
