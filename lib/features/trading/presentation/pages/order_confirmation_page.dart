import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/indian_number_formatter.dart';
import '../../../../core/value_objects/money.dart';
import '../../domain/entities/order_record.dart';
import '../../domain/entities/order_side.dart';

/// Receipt screen confirming an executed simulated market order.
class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({
    super.key,
    required this.order,
    required this.updatedBalance,
    this.onViewHoldings,
  });

  final OrderRecord order;
  final Money updatedBalance;
  final VoidCallback? onViewHoldings;

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? AppColors.gain : AppColors.loss;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Executed'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.gainBg,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.gain.withValues(alpha: 0.4),
                  ),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 40,
                  color: AppColors.gain,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${order.side.label} Order Complete',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${order.quantity} shares of ${order.symbol} executed at '
                '${IndianNumberFormatter.formatMoney(order.executionPrice)}',
                textAlign: TextAlign.center,
                style: AppTheme.tabularNumber.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _ReceiptRow(label: 'Order ID', value: order.id),
                      const Divider(height: 22),
                      _ReceiptRow(
                        label: 'Side',
                        value: order.side.label,
                        valueColor: sideColor,
                      ),
                      const SizedBox(height: 10),
                      _ReceiptRow(label: 'Symbol', value: order.symbol),
                      const SizedBox(height: 10),
                      _ReceiptRow(
                        label: 'Quantity',
                        value:
                            IndianNumberFormatter.formatQuantity(order.quantity),
                      ),
                      const SizedBox(height: 10),
                      _ReceiptRow(
                        label: 'Execution LTP',
                        value: IndianNumberFormatter.formatMoney(
                          order.executionPrice,
                        ),
                      ),
                      const Divider(height: 22),
                      _ReceiptRow(
                        label: 'Total Order Value',
                        value:
                            IndianNumberFormatter.formatMoney(order.totalValue),
                        isBold: true,
                      ),
                      const SizedBox(height: 10),
                      _ReceiptRow(
                        label: 'Wallet Balance',
                        value: IndianNumberFormatter.formatMoney(updatedBalance),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  if (onViewHoldings != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          onViewHoldings!();
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('View Holdings'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        Flexible(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.tabularNumber.copyWith(
              fontSize: isBold ? 15 : 13.5,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
