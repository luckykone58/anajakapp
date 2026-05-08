import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../routing/app_router.dart';

/// Bottom navigation bar with 4 items and a center FAB (Search).
/// currentIndex: 0=Home, 1=Movies, 2=Membership, 3=Your Movies. Center FAB+label = Search.
/// When [centerSearchSelected] is true, the center Search is shown as active.
/// Use currentIndex -1 when no tab applies (e.g. Account opened from app bar).
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    this.centerSearchSelected = false,
  });

  final int currentIndex;
  final bool centerSearchSelected;

  Widget _buildNavItem(
      BuildContext context, IconData icon, String label, int index) {
    return _NavButton(
      icon: icon,
      label: label,
      isSelected:
          currentIndex >= 0 && !centerSearchSelected && currentIndex == index,
      onTap: () => _onTap(context, index),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      color: AppColors.bottomNavBackground,
      elevation: 12,
      shadowColor: Colors.black54,
      shape: const CircularNotchedRectangle(),
      notchMargin: 6,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.navBarOuterHorizontal),
      child: SafeArea(
        top: false,
        bottom: true,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              Expanded(
                child: Center(
                  child:
                      _buildNavItem(context, Icons.home_filled, 'ទំព័រដើម', 0),
                ),
              ),
              Expanded(
                child: Center(
                  child: _buildNavItem(
                      context, Icons.play_circle_outline, 'រឿងទាំងអស់', 1),
                ),
              ),
              // Reserve space for center FAB notch + label (keep narrow to avoid overflow)
              SizedBox(
                width: 64,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => context.go(AppRoutes.search),
                    borderRadius: BorderRadius.circular(12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 24),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'ស្វែងរក',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: centerSearchSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: centerSearchSelected
                                  ? AppColors.navGold
                                  : AppColors.textSecondary,
                            ),
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: _buildNavItem(
                    context,
                    Symbols.crown_rounded,
                    'គម្រោងសមាជិក',
                    2,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: _buildNavItem(
                      context, Icons.movie_filter_outlined, 'រឿងរបស់អ្នក', 3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onTap(BuildContext context, int index) {
    if (index == currentIndex) return;
    switch (index) {
      case 0:
        context.go(AppRoutes.home);
        break;
      case 1:
        context.go(AppRoutes.movies);
        break;
      case 2:
        context.go(AppRoutes.membership);
        break;
      case 3:
        context.go(AppRoutes.yourMovies);
        break;
    }
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.navGold : AppColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxs, vertical: AppSpacing.xxs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Center pop-out FAB (Search). Pulsing glow behind (sample style), button fixed size.
class AppBottomNavCenterFab extends StatefulWidget {
  const AppBottomNavCenterFab({super.key});

  @override
  State<AppBottomNavCenterFab> createState() => _AppBottomNavCenterFabState();
}

class _AppBottomNavCenterFabState extends State<AppBottomNavCenterFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    // Continuous pulse: 0→1 then repeat (glow expands and fades)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Pulsing glow behind button (sample: opacity/blur/spread driven by value)
          Center(
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final v = _pulseController.value;
                return Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.transparent,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.navGold.withOpacity(0.2 * (1 - v)),
                        blurRadius: 15 * v,
                        spreadRadius: 10 * v,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          // Search button on top — 20% bigger, fixed size, no shadow
          Transform.scale(
            scale: 1.2,
            child: FloatingActionButton.small(
              onPressed: () => context.go(AppRoutes.search),
              backgroundColor: AppColors.navGold,
              elevation: 0,
              highlightElevation: 0,
              shape: const CircleBorder(),
              tooltip: 'ស្វែងរក',
              child: const Icon(
                Icons.search_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
