import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../trading/domain/repositories/portfolio_repository.dart';
import '../../domain/entities/holding.dart';
import '../../domain/entities/portfolio_summary.dart';
import '../../domain/usecases/portfolio_calculator.dart';
import '../controllers/holdings_controller.dart';
import '../widgets/holding_row.dart';
import '../widgets/portfolio_summary_card.dart';

/// Portfolio Holdings view displaying live-updating positions, aggregate totals,
/// and dynamic sorting by P&L, Symbol, or Current Value.
class HoldingsPage extends StatelessWidget {
  const HoldingsPage({
    super.key,
    required this.controller,
    required this.onSelectStock,
    required this.onExploreMarket,
  });

  final HoldingsController controller;
  final ValueChanged<String> onSelectStock;
  final VoidCallback onExploreMarket;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PortfolioSnapshot>(
      valueListenable: controller.portfolioListenable,
      builder: (context, snapshot, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: ValueListenableBuilder<PortfolioSummary>(
                valueListenable: controller.summaryListenable,
                builder: (context, summary, _) {
                  return PortfolioSummaryCard(
                    summary: summary,
                    walletBalance: snapshot.walletBalance,
                  );
                },
              ),
            ),
            if (snapshot.holdings.isNotEmpty)
              _SortBar(controller: controller),
            Expanded(
              child: ValueListenableBuilder<List<Holding>>(
                valueListenable: controller.orderedHoldingsListenable,
                builder: (context, holdings, _) {
                  if (holdings.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'No holdings yet',
                      subtitle:
                          'Place a simulated Buy order from Market or Watchlists to build your portfolio.',
                      actionLabel: 'Explore Market',
                      onAction: onExploreMarket,
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    itemCount: holdings.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final holding = holdings[index];
                      return HoldingRow(
                        key: ValueKey('holding_${holding.symbol}'),
                        holding: holding,
                        quoteListenable:
                            controller.quoteListenable(holding.symbol),
                        onTap: () => onSelectStock(holding.symbol),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.controller});

  final HoldingsController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
          child: Row(
            children: [
              const Text(
                'Sort by',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              _SortChip(
                label: 'P&L',
                field: HoldingsSortField.pnl,
                activeField: controller.sortField,
                direction: controller.sortDirection,
                onTap: () => controller.setSortField(HoldingsSortField.pnl),
              ),
              const SizedBox(width: 8),
              _SortChip(
                label: 'Value',
                field: HoldingsSortField.currentValue,
                activeField: controller.sortField,
                direction: controller.sortDirection,
                onTap: () =>
                    controller.setSortField(HoldingsSortField.currentValue),
              ),
              const SizedBox(width: 8),
              _SortChip(
                label: 'Symbol',
                field: HoldingsSortField.symbol,
                activeField: controller.sortField,
                direction: controller.sortDirection,
                onTap: () => controller.setSortField(HoldingsSortField.symbol),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.field,
    required this.activeField,
    required this.direction,
    required this.onTap,
  });

  final String label;
  final HoldingsSortField field;
  final HoldingsSortField activeField;
  final SortDirection direction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isSelected = field == activeField;
    final arrowIcon = direction == SortDirection.descending
        ? Icons.arrow_downward
        : Icons.arrow_upward;

    return FilterChip(
      selected: isSelected,
      showCheckmark: false,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (isSelected) ...[
            const SizedBox(width: 4),
            Icon(arrowIcon, size: 14),
          ],
        ],
      ),
      onSelected: (_) => onTap(),
    );
  }
}
