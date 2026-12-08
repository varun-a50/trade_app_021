import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/repositories/market_feed_repository.dart';
import '../controllers/market_controller.dart';
import '../widgets/market_quote_tile.dart';
import '../widgets/tick_rate_sheet.dart';

/// Live market overview showing all 10 NSE stocks updating continuously.
class MarketOverviewPage extends StatelessWidget {
  const MarketOverviewPage({
    super.key,
    required this.controller,
    required this.onSelectStock,
  });

  final MarketController controller;
  final ValueChanged<String> onSelectStock;

  @override
  Widget build(BuildContext context) {
    final symbols = controller.symbols;

    return Column(
      children: [
        _FeedStatusBanner(
          controller: controller,
          onOpenSpeedSheet: () => _openTickRateSheet(context),
        ),
        const Divider(),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            itemCount: symbols.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final symbol = symbols[index];
              return Card(
                key: ValueKey('market_row_$symbol'),
                child: MarketQuoteTile(
                  symbol: symbol,
                  quoteListenable: controller.quoteListenable(symbol),
                  onTap: () => onSelectStock(symbol),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _openTickRateSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => TickRateSheet(controller: controller),
    );
  }
}

class _FeedStatusBanner extends StatelessWidget {
  const _FeedStatusBanner({
    required this.controller,
    required this.onOpenSpeedSheet,
  });

  final MarketController controller;
  final VoidCallback onOpenSpeedSheet;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          ValueListenableBuilder<MarketTickConfig>(
            valueListenable: controller.tickConfigListenable,
            builder: (context, config, _) {
              final active = config.isRunning;
              return Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? AppColors.gain : AppColors.warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    active ? 'LIVE MOCK FEED' : 'FEED PAUSED',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: active ? AppColors.gain : AppColors.warning,
                    ),
                  ),
                ],
              );
            },
          ),
          const Spacer(),
          InkWell(
            onTap: onOpenSpeedSheet,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.speed,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 5),
                  ValueListenableBuilder<int>(
                    valueListenable: controller.actualTicksPerSecondListenable,
                    builder: (context, actualTps, _) {
                      return Text(
                        '$actualTps ticks/s',
                        style: AppTheme.tabularNumber.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.tune,
                    size: 13,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
