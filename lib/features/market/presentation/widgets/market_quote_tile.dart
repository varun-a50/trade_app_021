import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/market_stocks.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/indian_number_formatter.dart';
import '../../../../core/widgets/price_flash_badge.dart';
import '../../../../core/widgets/stock_avatar.dart';
import '../../domain/entities/stock_quote.dart';

/// High-frequency market row that rebuilds *only* when its own [symbol] ticks.
///
/// Used directly on the Live Market screen and reusable anywhere a live
/// market quote row with directional flash is needed.
class MarketQuoteTile extends StatelessWidget {
  const MarketQuoteTile({
    super.key,
    required this.symbol,
    required this.quoteListenable,
    required this.onTap,
    this.trailingAction,
  });

  final String symbol;
  final ValueListenable<StockQuote> quoteListenable;
  final VoidCallback onTap;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final metadata = MarketStocks.bySymbol(symbol);

    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              StockAvatar(symbol: symbol),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          symbol,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            metadata.sector,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metadata.companyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<StockQuote>(
                valueListenable: quoteListenable,
                builder: (context, quote, _) {
                  final deltaColor = AppColors.trendColor(quote.change.paise);
                  final changeText = IndianNumberFormatter.formatMoney(
                    quote.change,
                    showSign: true,
                  );
                  final pctText = IndianNumberFormatter.formatPercent(
                    quote.changePercent,
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      PriceFlashBadge(price: quote.ltp),
                      const SizedBox(height: 2),
                      Text(
                        '$changeText ($pctText)',
                        style: AppTheme.tabularNumber.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: deltaColor,
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (trailingAction != null) ...[
                const SizedBox(width: 4),
                trailingAction!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
