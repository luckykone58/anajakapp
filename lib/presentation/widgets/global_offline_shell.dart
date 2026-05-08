import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../providers/global_offline_provider.dart';
import '../providers/global_offline_retry.dart';
import '../screens/connection_error/connection_error_screen.dart';
import 'responsive_layout.dart';

/// Wraps the router child: when offline is flagged, shows only [NoInternetContent] (full screen).
class GlobalOfflineShell extends ConsumerWidget {
  const GlobalOfflineShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocked = ref.watch(globalOfflineProvider);
    final scaled = clampAppTextScale(
      context: context,
      child: child,
    );
    if (!blocked) return scaled;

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
