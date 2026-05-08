import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Back control for custom top rows (e.g. [AppBackBar]): icon aligns with [AppSpacing.screenHorizontal]
/// when the parent row uses the same horizontal inset. Keeps a 48×48 minimum touch target.
class TopNavBackIconButton extends StatelessWidget {
  const TopNavBackIconButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      alignment: Alignment.centerLeft,
      icon: const Icon(Icons.arrow_back_ios_new,
          color: AppColors.textPrimary, size: 22),
      onPressed: onPressed,
    );
  }
}

/// Trailing action in a custom top row (e.g. settings): aligns icon toward the right inset.
class TopNavTrailingIconButton extends StatelessWidget {
  const TopNavTrailingIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.color = AppColors.navGold,
    this.iconSize = 24,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final Color color;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      alignment: Alignment.centerRight,
      icon: Icon(icon, color: color, size: iconSize),
      onPressed: onPressed,
    );
  }
}
