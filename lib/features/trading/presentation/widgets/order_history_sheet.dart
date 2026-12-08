import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/indian_number_formatter.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../domain/entities/order_side.dart';
import '../../domain/repositories/portfolio_repository.dart';

/// Modal sheet displaying persisted executed Buy/Sell order history.
class OrderHistorySheet extends StatelessWidget {
  const OrderHistorySheet({super.key, required this.portfolioRepository});

  final PortfolioRepository portfolioRepository;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return ValueListenableBuilder<PortfolioSnapshot>(
            valueListenable: portfolioRepository.snapshotListenable,
            builder: (context, snapshot, _) {
              final orders = snapshot.orders;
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
                              const Text(
                                'Order History',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${orders.length} executed order${orders.length == 1 ? '' : 's'}',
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
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: orders.isEmpty
                        ? const EmptyStateView(
                            icon: Icons.receipt_long_outlined,
                            title: 'No orders placed yet',
                            subtitle:
                                'Tap any stock in Market, Watchlist, or Holdings to place a simulated order.',
                          )
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.all(14),
                            itemCount: orders.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final order = orders[index];
                              final isBuy = order.side == OrderSide.buy;
                              final sideColor =
                                  isBuy ? AppColors.gain : AppColors.loss;
                              final time =
                                  '${order.executedAt.hour.toString().padLeft(2, '0')}:'
                                  '${order.executedAt.minute.toString().padLeft(2, '0')}:'
                                  '${order.executedAt.second.toString().padLeft(2, '0')}';

                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isBuy
                                              ? AppColors.gainBg
                                              : AppColors.lossBg,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          order.side.label,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: sideColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              order.symbol,
                                              style: const TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${order.quantity} × ${IndianNumberFormatter.formatMoney(order.executionPrice)} · $time',
                                              style: AppTheme.tabularNumber
                                                  .copyWith(
                                                fontSize: 12,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        IndianNumberFormatter.formatMoney(
                                          order.totalValue,
                                        ),
                                        style: AppTheme.tabularNumber.copyWith(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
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
