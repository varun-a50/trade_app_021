import 'package:flutter/material.dart';

/// Semantic color palette tailored for dense financial market data.
abstract final class AppColors {
  static const Color background = Color(0xFF0B1117);
  static const Color surface = Color(0xFF131B24);
  static const Color surfaceElevated = Color(0xFF1A2531);
  static const Color border = Color(0xFF263342);

  static const Color primary = Color(0xFF3B82F6);
  static const Color primaryMuted = Color(0xFF1E3A5F);

  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const Color gain = Color(0xFF10B981);
  static const Color gainFlash = Color(0x3D10B981);
  static const Color gainBg = Color(0x1A10B981);

  static const Color loss = Color(0xFFEF4444);
  static const Color lossFlash = Color(0x3DEF4444);
  static const Color lossBg = Color(0x1AEF4444);

  static const Color warning = Color(0xFFF59E0B);

  /// Resolves gain/loss/neutral color consistently across all financial rows.
  static Color trendColor(num delta) {
    if (delta > 0) return gain;
    if (delta < 0) return loss;
    return textSecondary;
  }
}
