import 'package:flutter/material.dart';

import '../../../../core/constants/market_stocks.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stock_avatar.dart';
import '../controllers/watchlist_controller.dart';

/// Modal picker displaying all 10 available stocks so the user can add or
/// remove symbols from the currently active watchlist.
class StockPickerSheet extends StatelessWidget {
  const StockPickerSheet({super.key, required this.controller});

  final WatchlistController controller;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          return ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final active = controller.activeWatchlist;
              if (active == null) return const SizedBox.shrink();

              return Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Add to ${active.name}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${active.symbols.length} of ${MarketStocks.all.length} stocks selected',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Done'),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      itemCount: MarketStocks.all.length,
                      separatorBuilder: (_, __) => const Divider(indent: 66),
                      itemBuilder: (context, index) {
                        final stock = MarketStocks.all[index];
                        final isAdded = active.symbols.contains(stock.symbol);

                        return ListTile(
                          leading: StockAvatar(symbol: stock.symbol, size: 36),
                          title: Text(
                            stock.symbol,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            '${stock.companyName} · ${stock.sector}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          trailing: isAdded
                              ? OutlinedButton.icon(
                                  onPressed: () => controller
                                      .removeStockFromActive(stock.symbol),
                                  icon: const Icon(
                                    Icons.check,
                                    size: 16,
                                    color: AppColors.gain,
                                  ),
                                  label: const Text(
                                    'Added',
                                    style: TextStyle(color: AppColors.gain),
                                  ),
                                )
                              : FilledButton.tonalIcon(
                                  onPressed: () =>
                                      controller.addStockToActive(stock.symbol),
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text('Add'),
                                ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
