import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../routing/app_router.dart';
import 'top_nav_icon_buttons.dart';

/// Top bar with back button. By default navigates to HOME; set [onBack] to pop to previous (e.g. movie details).
class AppBackBar extends StatelessWidget {
  const AppBackBar({super.key, required this.title, this.onBack});

  final String title;

  /// If set, back button calls this (e.g. context.pop). Otherwise goes to home.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom:
              BorderSide(color: AppColors.border.withOpacity(0.2), width: 0.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: 12,
      ),
      child: Row(
        children: [
          TopNavBackIconButton(
            onPressed: () {
              if (onBack != null) {
                onBack!();
              } else {
                context.go(AppRoutes.home);
              }
            },
          ),
          const SizedBox(width: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
