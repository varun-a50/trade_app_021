import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trade_app_021/features/watchlist/data/repositories/local_watchlist_repository.dart';
import 'package:trade_app_021/features/watchlist/domain/entities/watchlist.dart';
import 'package:trade_app_021/features/watchlist/domain/usecases/manage_watchlists_usecase.dart';

void main() {
  group('ManageWatchlistsUseCase', () {
    const useCase = ManageWatchlistsUseCase();

    test('creates, renames, and deletes watchlists', () {
      final created = useCase.createWatchlist(
        const [],
        id: 'wl_1',
        name: '  Banking  ',
      );
      expect(created.length, 1);
      expect(created.first.name, 'Banking');

      final renamed = useCase.renameWatchlist(
        created,
        watchlistId: 'wl_1',
        newName: 'IT Giants',
      );
      expect(renamed.first.name, 'IT Giants');

      final deleted = useCase.deleteWatchlist(renamed, watchlistId: 'wl_1');
      expect(deleted, isEmpty);
    });

    test('adds without duplicates, reorders accurately, and removes stocks', () {
      final initial = [
        Watchlist(
          id: 'wl_1',
          name: 'Core',
          symbols: const ['RELIANCE', 'TCS', 'INFY'],
        ),
      ];

      final afterDuplicate = useCase.addStock(
        initial,
        watchlistId: 'wl_1',
        symbol: 'TCS',
      );
      expect(afterDuplicate.first.symbols, ['RELIANCE', 'TCS', 'INFY']);

      // Reorder index 0 -> end (Flutter ReorderableListView passes newIndex=3)
      final reordered = useCase.reorderStock(
        afterDuplicate,
        watchlistId: 'wl_1',
        oldIndex: 0,
        newIndex: 3,
      );
      expect(reordered.first.symbols, ['TCS', 'INFY', 'RELIANCE']);

      final removed = useCase.removeStock(
        reordered,
        watchlistId: 'wl_1',
        symbol: 'INFY',
      );
      expect(removed.first.symbols, ['TCS', 'RELIANCE']);
    });
  });

  group('LocalWatchlistRepository persistence', () {
    test('seeds default on first run and preserves empty state after deletion',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalWatchlistRepository(preferences: prefs);

      final seeded = await repo.loadWatchlists();
      expect(seeded, isNotEmpty);

      await repo.saveWatchlists(const []);
      final reloadedAfterDelete = await repo.loadWatchlists();
      expect(reloadedAfterDelete, isEmpty);
    });
  });
}
