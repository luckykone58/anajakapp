import 'package:flutter/material.dart';

/// Centralized app colors. Use these instead of hardcoded values.
/// Easy to extend for dark mode by switching palette in theme.
abstract class AppColors {
  // Primary (gold, aligned with navGold)
  static const Color primary = Color(0xFFF49230);
  static const Color primaryDark = Color(0xFFC97620);
  static const Color primaryLight = Color(0xFFF7A854);

  // Screen background (darker red)
  static const Color background = Color(0xFF2D0A01);
  static const Color surface = Color(0xFF3D0E02); // cards/app bar
  static const Color surfaceVariant = Color(0xFF4A0F00);

  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFFB8B0C4);
  static const Color textTertiary = Color(0xFF9A8FB0);

  // Semantic
  static const Color error = Color(0xFFD93025);
  static const Color success = Color(0xFF1E8E3E);
  static const Color warning = Color(0xFFF9AB00);

  // Divider & border
  static const Color divider = Color(0xFFDADCE0);
  static const Color border = Color(0xFFDADCE0);

  /// Bottom nav bar
  static const Color bottomNavBackground = Color(0xFF1D0808);

  /// Accent for bottom nav (selected icon/label, FAB) and account/settings screens
  static const Color navGold = Color(0xFFF49230);

  /// Loading indicator: grey track/background; use with navGold for the spinning stroke.
  static const Color loaderTrack = Color(0xFF5A5A5A);
}
