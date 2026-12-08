import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/indian_number_formatter.dart';
import '../value_objects/money.dart';

/// Displays a live Last Traded Price (LTP) with a brief directional flash
/// whenever [price] changes compared to the previous render.
///
/// The flash animation is isolated to this widget's own [AnimationController]
/// so high-frequency price ticks never force parent lists or sibling rows to
/// rebuild or animate.
class PriceFlashBadge extends StatefulWidget {
  const PriceFlashBadge({
    super.key,
    required this.price,
    this.fontSize = 15,
    this.fontWeight = FontWeight.w700,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  });

  final Money price;
  final double fontSize;
  final FontWeight fontWeight;
  final EdgeInsetsGeometry padding;

  @override
  State<PriceFlashBadge> createState() => _PriceFlashBadgeState();
}

class _PriceFlashBadgeState extends State<PriceFlashBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Color _flashColor = Colors.transparent;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void didUpdateWidget(covariant PriceFlashBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.price != oldWidget.price) {
      _flashColor = widget.price > oldWidget.price
          ? AppColors.gainFlash
          : AppColors.lossFlash;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final formatted = IndianNumberFormatter.formatMoney(widget.price);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final opacity = 1.0 - _controller.value;
          final bgColor = _controller.isAnimating
              ? _flashColor.withValues(alpha: _flashColor.a * opacity)
              : Colors.transparent;

          return DecoratedBox(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Padding(
              padding: widget.padding,
              child: child,
            ),
          );
        },
        child: Text(
          formatted,
          style: AppTheme.tabularNumber.copyWith(
            fontSize: widget.fontSize,
            fontWeight: widget.fontWeight,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
