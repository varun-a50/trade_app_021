import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/indian_number_formatter.dart';
import '../../../../core/widgets/price_flash_badge.dart';
import '../../../../core/widgets/stock_avatar.dart';
import '../../../market/domain/entities/stock_quote.dart';
import '../../domain/entities/holding.dart';
import '../../domain/usecases/portfolio_calculator.dart';

/// Single holding card displaying live LTP, current value, and P&L (₹ & %).
///
/// Rebuilds *only* when its own symbol's [quoteListenable] ticks.
class HoldingRow extends StatelessWidget {
  const HoldingRow({
    super.key,
    required this.holding,
    required this.quoteListenable,
    required this.onTap,
    this.calculator = const PortfolioCalculator(),
  });

  final Holding holding;
  final ValueListenable<StockQuote> quoteListenable;
  final VoidCallback onTap;
  final PortfolioCalculator calculator;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: ValueListenableBuilder<StockQuote>(
              valueListenable: quoteListenable,
              builder: (context, quote, _) {
                final valuation = calculator.evaluateHolding(
                  holding,
                  quote.ltp,
                );
                final pnlColor = AppColors.trendColor(valuation.pnl.paise);

                return Column(
                  children: [
                    Row(
                      children: [
                        StockAvatar(symbol: holding.symbol, size: 36),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                holding.symbol,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${IndianNumberFormatter.formatQuantity(holding.quantity)} qty · '
                                'Avg ${IndianNumberFormatter.formatMoney(holding.averageCost)}',
                                style: AppTheme.tabularNumber.copyWith(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              IndianNumberFormatter.formatMoney(
                                valuation.pnl,
                                showSign: true,
                              ),
                              style: AppTheme.tabularNumber.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: pnlColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              IndianNumberFormatter.formatPercent(
                                valuation.pnlPercent,
                              ),
                              style: AppTheme.tabularNumber.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: pnlColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'LTP ',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            PriceFlashBadge(
                              price: quote.ltp,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Inv ${IndianNumberFormatter.formatMoney(valuation.invested)}',
                          style: AppTheme.tabularNumber.copyWith(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          'Cur ${IndianNumberFormatter.formatMoney(valuation.currentValue)}',
                          style: AppTheme.tabularNumber.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
