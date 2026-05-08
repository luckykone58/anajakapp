import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Grey track/background with gold spinning stroke. Use for full-screen or inline loading.
class AppLoader extends StatelessWidget {
  const AppLoader({super.key, this.fullScreen = false});

  final bool fullScreen;

  @override
  Widget build(BuildContext context) {
    final loader = const Center(
      child: CircularProgressIndicator(
        strokeWidth: 2,
        backgroundColor: AppColors.loaderTrack,
        valueColor: AlwaysStoppedAnimation<Color>(AppColors.navGold),
      ),
    );
    if (fullScreen) {
      return Scaffold(body: loader);
    }
    return loader;
  }
}

/// Small gold spinner with grey track for buttons or inline use.
class AppLoadingSpinner extends StatelessWidget {
  const AppLoadingSpinner({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        backgroundColor: AppColors.loaderTrack,
        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.navGold),
      ),
    );
  }
}
