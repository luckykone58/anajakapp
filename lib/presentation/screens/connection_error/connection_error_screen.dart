import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../providers/global_offline_retry.dart';

/// Khmer copy for no-connection screen.
class NoInternetStrings {
  NoInternetStrings._();
  static const String title = 'គ្មានការភ្ជាប់អ៊ីនធឺណិត';
  static const String message =
      'សូមពិនិត្យមើលអ៊ីនធឺណិតរបស់អ្នក\nហើយចុច «ព្យាយាមម្តងទៀត»';
  static const String retry = 'ព្យាយាមម្តងទៀត';
}

/// Reusable no-connection content: icon, Khmer text, Retry button. Use for full screen or inline (e.g. before API).
class NoInternetContent extends StatelessWidget {
  const NoInternetContent({
    super.key,
    required this.onRetry,
    this.showLogo = true,
  });

  final VoidCallback onRetry;
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.wifi_off_rounded,
          size: 80,
          color: AppColors.textSecondary.withOpacity(0.8),
        ),
        const SizedBox(height: 24),
        Text(
          NoInternetStrings.title,
          textAlign: TextAlign.center,
          style: GoogleFonts.hanuman(
            color: AppColors.error,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          NoInternetStrings.message,
          textAlign: TextAlign.center,
          style: GoogleFonts.hanuman(
            color: AppColors.textSecondary,
            fontSize: 16,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 40),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(NoInternetStrings.retry),
          ),
        ),
      ],
    );

    if (showLogo) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.md,
        ),
        child: Column(
          children: [
            Expanded(child: Center(child: content)),
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Image.asset(
                'assets/images/logo.png',
                height: 48,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.movie,
                  color: AppColors.error,
                  size: 48,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: AppSpacing.md,
      ),
      child: Center(child: content),
    );
  }
}

/// No-connection screen: Khmer text and Retry button that re-checks connectivity.
class NoInternetScreen extends ConsumerWidget {
  const NoInternetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: NoInternetContent(
          showLogo: true,
          onRetry: () => unawaited(performGlobalOfflineRetry(ref)),
        ),
      ),
    );
  }
}
