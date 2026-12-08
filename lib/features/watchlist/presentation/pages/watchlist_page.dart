import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../controllers/watchlist_controller.dart';
import '../widgets/stock_picker_sheet.dart';
import '../widgets/watchlist_dialogs.dart';
import '../widgets/watchlist_quote_row.dart';

/// Multi-watchlist screen supporting create/rename/delete, drag reordering,
/// stock removal, persistence, and live price updates per row.
class WatchlistPage extends StatelessWidget {
  const WatchlistPage({
    super.key,
    required this.controller,
    required this.onSelectStock,
  });

  final WatchlistController controller;
  final ValueChanged<String> onSelectStock;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.isLoaded) {
          return const Center(child: CircularProgressIndicator());
        }

        final watchlists = controller.watchlists;
        final active = controller.activeWatchlist;

        if (watchlists.isEmpty || active == null) {
          return EmptyStateView(
            icon: Icons.bookmarks_outlined,
            title: 'No watchlists yet',
            subtitle:
                'Create a watchlist to track live NSE prices and place orders quickly.',
            actionLabel: 'Create Watchlist',
            onAction: () => _handleCreateWatchlist(context),
          );
        }

        return Column(
          children: [
            _WatchlistSelectorBar(
              controller: controller,
              onCreate: () => _handleCreateWatchlist(context),
              onRename: () => _handleRenameWatchlist(context, active.name),
              onDelete: () => _handleDeleteWatchlist(context, active.name),
              onAddStocks: () => _openStockPicker(context),
            ),
            const Divider(),
            Expanded(
              child: active.symbols.isEmpty
                  ? EmptyStateView(
                      icon: Icons.playlist_add,
                      title: '${active.name} is empty',
                      subtitle:
                          'Add stocks from the 10 available NSE symbols to watch live ticks and trade.',
                      actionLabel: 'Add Stocks',
                      onAction: () => _openStockPicker(context),
                    )
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 84),
                      buildDefaultDragHandles: false,
                      itemCount: active.symbols.length,
                      // Use onReorder (with index adjustment in use case) so the
                      // project builds cleanly on Flutter stable as well as beta.
                      // ignore: deprecated_member_use
                      onReorder: controller.reorderActiveWatchlist,
                      proxyDecorator: (child, index, animation) {
                        return Material(
                          color: Colors.transparent,
                          elevation: 6,
                          borderRadius: BorderRadius.circular(14),
                          child: child,
                        );
                      },
                      itemBuilder: (context, index) {
                        final symbol = active.symbols[index];
                        return Padding(
                          // Binding the key to both watchlist ID and symbol
                          // prevents stale live-price state after reordering.
                          key: ValueKey('${active.id}_$symbol'),
                          padding: const EdgeInsets.only(bottom: 8),
                          child: WatchlistQuoteRow(
                            symbol: symbol,
                            index: index,
                            quoteListenable:
                                controller.quoteListenable(symbol),
                            onTap: () => onSelectStock(symbol),
                            onRemove: () =>
                                controller.removeStockFromActive(symbol),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleCreateWatchlist(BuildContext context) async {
    final name = await showWatchlistNameDialog(
      context,
      title: 'New Watchlist',
      confirmLabel: 'Create',
    );
    if (name != null) {
      await controller.createWatchlist(name);
    }
  }

  Future<void> _handleRenameWatchlist(
    BuildContext context,
    String currentName,
  ) async {
    final name = await showWatchlistNameDialog(
      context,
      title: 'Rename Watchlist',
      confirmLabel: 'Save',
      initialValue: currentName,
    );
    if (name != null) {
      await controller.renameActiveWatchlist(name);
    }
  }

  Future<void> _handleDeleteWatchlist(
    BuildContext context,
    String currentName,
  ) async {
    final confirmed = await showDeleteWatchlistDialog(
      context,
      watchlistName: currentName,
    );
    if (confirmed) {
      await controller.deleteActiveWatchlist();
    }
  }

  void _openStockPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StockPickerSheet(controller: controller),
    );
  }
}

class _WatchlistSelectorBar extends StatelessWidget {
  const _WatchlistSelectorBar({
    required this.controller,
    required this.onCreate,
    required this.onRename,
    required this.onDelete,
    required this.onAddStocks,
  });

  final WatchlistController controller;
  final VoidCallback onCreate;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onAddStocks;

  @override
  Widget build(BuildContext context) {
    final watchlists = controller.watchlists;
    final active = controller.activeWatchlist;

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final list in watchlists)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: list.id == active?.id,
                        label: Text('${list.name} (${list.symbols.length})'),
                        onSelected: (_) => controller.selectWatchlist(list.id),
                      ),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: const Text('New'),
                    onPressed: onCreate,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onAddStocks,
            tooltip: 'Add stocks',
            icon: const Icon(Icons.playlist_add, color: AppColors.primary),
          ),
          PopupMenuButton<String>(
            tooltip: 'Manage watchlist',
            onSelected: (action) {
              if (action == 'rename') onRename();
              if (action == 'delete') onDelete();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Rename watchlist'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 18, color: AppColors.loss),
                    SizedBox(width: 8),
                    Text(
                      'Delete watchlist',
                      style: TextStyle(color: AppColors.loss),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
