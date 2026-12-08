import '../../../../core/constants/market_stocks.dart';
import '../entities/watchlist.dart';

/// Pure domain operations for creating, renaming, deleting, and reordering
/// watchlists and their stocks.
class ManageWatchlistsUseCase {
  const ManageWatchlistsUseCase();

  List<Watchlist> createWatchlist(
    List<Watchlist> current, {
    required String id,
    required String name,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Watchlist name cannot be empty');
    }
    return [
      ...current,
      Watchlist(id: id, name: trimmed, symbols: const []),
    ];
  }

  List<Watchlist> renameWatchlist(
    List<Watchlist> current, {
    required String watchlistId,
    required String newName,
  }) {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Watchlist name cannot be empty');
    }
    return [
      for (final list in current)
        if (list.id == watchlistId) list.copyWith(name: trimmed) else list,
    ];
  }

  List<Watchlist> deleteWatchlist(
    List<Watchlist> current, {
    required String watchlistId,
  }) {
    return current
        .where((list) => list.id != watchlistId)
        .toList(growable: false);
  }

  List<Watchlist> addStock(
    List<Watchlist> current, {
    required String watchlistId,
    required String symbol,
  }) {
    if (!MarketStocks.contains(symbol)) {
      throw ArgumentError.value(symbol, 'symbol', 'Unsupported stock symbol');
    }
    return [
      for (final list in current)
        if (list.id == watchlistId && !list.symbols.contains(symbol))
          list.copyWith(symbols: [...list.symbols, symbol])
        else
          list,
    ];
  }

  List<Watchlist> removeStock(
    List<Watchlist> current, {
    required String watchlistId,
    required String symbol,
  }) {
    return [
      for (final list in current)
        if (list.id == watchlistId)
          list.copyWith(
            symbols: list.symbols
                .where((item) => item != symbol)
                .toList(growable: false),
          )
        else
          list,
    ];
  }

  /// Reorders a stock inside [watchlistId] following Flutter's
  /// [ReorderableListView] index adjustment rule (`newIndex > oldIndex`).
  List<Watchlist> reorderStock(
    List<Watchlist> current, {
    required String watchlistId,
    required int oldIndex,
    required int newIndex,
  }) {
    return [
      for (final list in current)
        if (list.id == watchlistId)
          _reorderSingleWatchlist(list, oldIndex, newIndex)
        else
          list,
    ];
  }

  Watchlist _reorderSingleWatchlist(
    Watchlist list,
    int oldIndex,
    int newIndex,
  ) {
    if (oldIndex < 0 ||
        oldIndex >= list.symbols.length ||
        newIndex < 0 ||
        newIndex > list.symbols.length) {
      return list;
    }
    final mutable = List<String>.from(list.symbols);
    final adjustedNewIndex = newIndex > oldIndex ? newIndex - 1 : newIndex;
    final moved = mutable.removeAt(oldIndex);
    mutable.insert(adjustedNewIndex, moved);
    return list.copyWith(symbols: mutable);
  }
}
