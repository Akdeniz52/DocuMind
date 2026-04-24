import 'package:flutter/material.dart';

/// Brand colour palette and shared status colours used across both themes.
class AppColors {
  AppColors._();

  /// Primary seed colour. The Material 3 ColorScheme.fromSeed derives both
  /// light and dark schemes from this single hue for visual consistency.
  static const Color primary = Color(0xFF2563EB);

  // Document status colours (consistent across themes for instant recognition).
  static const Color statusPending = Color(0xFF6B7280); // gray
  static const Color statusProcessing = Color(0xFFF59E0B); // amber
  static const Color statusCompleted = Color(0xFF10B981); // green
  static const Color statusFailed = Color(0xFFEF4444); // red

  // File type icon tints.
  static const Color pdfRed = Color(0xFFDC2626);
  static const Color docxBlue = Color(0xFF2563EB);
}
