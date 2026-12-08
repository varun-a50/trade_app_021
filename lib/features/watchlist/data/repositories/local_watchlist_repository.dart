import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/watchlist.dart';
import '../../domain/repositories/watchlist_repository.dart';
import '../models/watchlist_dto.dart';

/// [WatchlistRepository] backed by [SharedPreferences].
///
/// Seeds one default watchlist on first-ever launch while respecting user
/// deletions (including deleting all watchlists) on subsequent restarts.
class LocalWatchlistRepository implements WatchlistRepository {
  LocalWatchlistRepository({required SharedPreferences preferences})
      : _preferences = preferences;

  static const String _storageKey = 'watchlists_data_v1';
  static const String _initializedKey = 'watchlists_initialized_v1';

  final SharedPreferences _preferences;

  @override
  Future<List<Watchlist>> loadWatchlists() async {
    final initialized = _preferences.getBool(_initializedKey) ?? false;
    final raw = _preferences.getString(_storageKey);

    if (!initialized && raw == null) {
      final defaults = [
        Watchlist(
          id: 'wl_core',
          name: 'Nifty Core',
          symbols: const ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK'],
        ),
      ];
      await saveWatchlists(defaults);
      return defaults;
    }

    if (raw == null || raw.isEmpty) {
      return const [];
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(WatchlistDto.fromJson)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveWatchlists(List<Watchlist> watchlists) async {
    final encoded = jsonEncode(
      watchlists.map(WatchlistDto.toJson).toList(growable: false),
    );
    await _preferences.setString(_storageKey, encoded);
    await _preferences.setBool(_initializedKey, true);
  }
}
