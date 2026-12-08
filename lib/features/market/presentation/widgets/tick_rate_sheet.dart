import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/repositories/market_feed_repository.dart';
import '../controllers/market_controller.dart';

/// Bottom sheet allowing the user or reviewer to tune the live mock feed rate
/// (including stress-testing 50+ ticks/sec overall) and pause/resume emission.
class TickRateSheet extends StatelessWidget {
  const TickRateSheet({super.key, required this.controller});

  final MarketController controller;

  static const List<({String label, double perStockRate, String hint})>
      _presets = [
    (label: 'Slow', perStockRate: 0.5, hint: '5 ticks/s'),
    (label: 'Normal', perStockRate: 1.5, hint: '15 ticks/s'),
    (label: 'Fast', perStockRate: 3.0, hint: '30 ticks/s'),
    (label: 'Stress', perStockRate: 8.0, hint: '80 ticks/s'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: ValueListenableBuilder<MarketTickConfig>(
          valueListenable: controller.tickConfigListenable,
          builder: (context, config, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Market Feed Speed',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Single mock feed driving the entire app',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    FilledButton.tonalIcon(
                      onPressed: controller.toggleRunning,
                      icon: Icon(
                        config.isRunning ? Icons.pause : Icons.play_arrow,
                        size: 18,
                      ),
                      label: Text(config.isRunning ? 'Pause' : 'Resume'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _presets.map((preset) {
                    final selected =
                        (config.ticksPerSecondPerStock - preset.perStockRate)
                                .abs() <
                            0.15;
                    return ChoiceChip(
                      selected: selected,
                      label: Text('${preset.label} · ${preset.hint}'),
                      onSelected: (_) =>
                          controller.setTickRatePerStock(preset.perStockRate),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Rate per stock',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: controller.actualTicksPerSecondListenable,
                      builder: (context, actualTps, _) {
                        return Text(
                          '${config.ticksPerSecondPerStock.toStringAsFixed(1)}/s per stock '
                          '(${config.totalTicksPerSecond.round()}/s target · $actualTps/s live)',
                          style: AppTheme.tabularNumber.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                Slider(
                  value: config.ticksPerSecondPerStock.clamp(0.5, 10.0),
                  min: 0.5,
                  max: 10.0,
                  divisions: 19,
                  label:
                      '${config.ticksPerSecondPerStock.toStringAsFixed(1)}/s (${config.totalTicksPerSecond.round()}/s total)',
                  onChanged: (value) => controller.setTickRatePerStock(value),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
