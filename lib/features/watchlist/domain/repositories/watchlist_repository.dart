import '../entities/watchlist.dart';

/// Persistence contract for user watchlists.
abstract interface class WatchlistRepository {
  Future<List<Watchlist>> loadWatchlists();
  Future<void> saveWatchlists(List<Watchlist> watchlists);
}
