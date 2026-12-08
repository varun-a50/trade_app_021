import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../market/domain/entities/stock_quote.dart';
import '../../../market/presentation/widgets/market_quote_tile.dart';

/// Watchlist row composing [MarketQuoteTile] with drag-reorder and remove
/// affordances while maintaining an exact symbol-keyed live quote binding.
class WatchlistQuoteRow extends StatelessWidget {
  const WatchlistQuoteRow({
    super.key,
    required this.symbol,
    required this.index,
    required this.quoteListenable,
    required this.onTap,
    required this.onRemove,
  });

  final String symbol;
  final int index;
  final ValueListenable<StockQuote> quoteListenable;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('dismiss_${key ?? symbol}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.lossBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.loss.withValues(alpha: 0.4)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Remove',
              style: TextStyle(
                color: AppColors.loss,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(width: 6),
            Icon(Icons.delete_outline, color: AppColors.loss),
          ],
        ),
      ),
      child: Card(
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.only(left: 10, right: 2, top: 16, bottom: 16),
                child: Icon(
                  Icons.drag_indicator,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            Expanded(
              child: MarketQuoteTile(
                symbol: symbol,
                quoteListenable: quoteListenable,
                onTap: onTap,
                trailingAction: IconButton(
                  onPressed: onRemove,
                  tooltip: 'Remove $symbol',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
