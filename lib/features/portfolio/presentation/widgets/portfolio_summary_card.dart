import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/indian_number_formatter.dart';
import '../../../../core/value_objects/money.dart';
import '../../domain/entities/portfolio_summary.dart';

/// Top portfolio card showing total invested, current value, total P&L (₹ & %),
/// and available cash balance.
class PortfolioSummaryCard extends StatelessWidget {
  const PortfolioSummaryCard({
    super.key,
    required this.summary,
    required this.walletBalance,
  });

  final PortfolioSummary summary;
  final Money walletBalance;

  @override
  Widget build(BuildContext context) {
    final pnlColor = AppColors.trendColor(summary.totalPnl.paise);
    final pnlBg = summary.totalPnl.isNegative
        ? AppColors.lossBg
        : (summary.totalPnl.isPositive
            ? AppColors.gainBg
            : AppColors.surfaceElevated);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'TOTAL P&L',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: AppColors.textSecondary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: pnlBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    IndianNumberFormatter.formatPercent(summary.totalPnlPercent),
                    style: AppTheme.tabularNumber.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pnlColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              IndianNumberFormatter.formatMoney(
                summary.totalPnl,
                showSign: true,
              ),
              style: AppTheme.tabularNumber.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: pnlColor,
              ),
            ),
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: _SummaryColumn(
                    label: 'Invested',
                    value: IndianNumberFormatter.formatMoney(
                      summary.totalInvested,
                    ),
                  ),
                ),
                Expanded(
                  child: _SummaryColumn(
                    label: 'Current',
                    value: IndianNumberFormatter.formatMoney(
                      summary.totalCurrentValue,
                    ),
                  ),
                ),
                Expanded(
                  child: _SummaryColumn(
                    label: 'Cash Balance',
                    value: IndianNumberFormatter.formatMoney(walletBalance),
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  const _SummaryColumn({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(
            value,
            style: AppTheme.tabularNumber.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
