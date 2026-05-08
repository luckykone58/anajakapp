import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../providers/app_providers.dart';
import '../../routing/app_router.dart';

/// App splash screen: shows logo, then routes based on auth state.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Small delay so splash is visible, then route based on auth.
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      final isLoggedIn = ref.read(authStateNotifierProvider).isLoggedIn;
      if (isLoggedIn == true) {
        context.go(AppRoutes.home);
      } else {
        context.go(AppRoutes.welcome);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Image.asset(
          'assets/images/logo.png',
          height: 120,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.movie,
            color: AppColors.textPrimary,
            size: 120,
          ),
        ),
      ),
    );
  }
}
