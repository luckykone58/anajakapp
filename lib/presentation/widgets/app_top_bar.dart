import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/config/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Top bar: three equal columns (~33% each) — [Promotions / notifications] | [Logo] | [Gifts + Account].
/// Gift scales; bell pendulum (top pivot) on the left promotions control.
class AppTopBar extends StatefulWidget {
  const AppTopBar({
    super.key,
    this.showGiftIcon = true,
    this.showNotificationIcon = true,
    this.showAccountIcon = true,
    this.notificationBadge = false,
    this.onGiftTap,
    this.onNotificationTap,
    this.onAccountTap,
  });

  final bool showGiftIcon;
  final bool showNotificationIcon;
  final bool showAccountIcon;
  final bool notificationBadge;
  final VoidCallback? onGiftTap;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onAccountTap;

  @override
  State<AppTopBar> createState() => _AppTopBarState();
}

class _AppTopBarState extends State<AppTopBar> with TickerProviderStateMixin {
  /// ~19% smaller than [AppSpacing.homeTopBarLogoDisplayHeight] (0.9 × 0.9).
  static const double _logoDisplayHeight =
      AppSpacing.homeTopBarLogoDisplayHeight * 0.9 * 0.9;

  static const String _giftsLabel = 'ប្រម៉ូសិន';
  static const String _notificationsLabel = 'សារថ្មីៗ';
  static const String _accountLabel = 'គណនី';

  late final AnimationController _giftController;
  late final Animation<double> _giftScale;
  late final AnimationController _notificationController;
  late final Animation<double> _notificationRotation;

  /// Bell pendulum: ~12° each side in radians (top-center pivot).
  static const double _bellSwingRadians = 12 * math.pi / 180;

  @override
  void initState() {
    super.initState();
    _giftController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _giftScale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _giftController, curve: Curves.easeInOut),
    );
    _notificationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);
    _notificationRotation = Tween<double>(
      begin: -_bellSwingRadians,
      end: _bellSwingRadians,
    ).animate(CurvedAnimation(
      parent: _notificationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _giftController.dispose();
    _notificationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.screenHorizontal,
        right: AppSpacing.screenHorizontal,
        top: AppSpacing.homeTopBarTop,
        bottom: AppSpacing.homeTopBarBottom,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: widget.showNotificationIcon
                  ? _TopBarActionButton(
                      icon: AnimatedBuilder(
                        animation: _notificationController,
                        builder: (context, child) {
                          return Transform.rotate(
                            angle: _notificationRotation.value,
                            alignment: Alignment.topCenter,
                            child: child,
                          );
                        },
                        child: Icon(Icons.notifications_none,
                            color: AppColors.warning, size: 20),
                      ),
                      label: _notificationsLabel,
                      hasBadge: widget.notificationBadge,
                      onTap: widget.onNotificationTap ?? () {},
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          Expanded(
            child: Center(
              child: SizedBox(
                height: _logoDisplayHeight,
                width: double.infinity,
                child: Image.asset(
                  AppAssets.logo,
                  fit: BoxFit.contain,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => Center(
                    child: Container(
                      width: _logoDisplayHeight,
                      height: _logoDisplayHeight,
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'A',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (widget.showGiftIcon)
                    _TopBarActionButton(
                      icon: ScaleTransition(
                        scale: _giftScale,
                        alignment: Alignment.center,
                        child: Icon(Icons.card_giftcard,
                            color: AppColors.warning, size: 20),
                      ),
                      label: _giftsLabel,
                      onTap: widget.onGiftTap ?? () {},
                    ),
                  if (widget.showGiftIcon && widget.showAccountIcon)
                    const SizedBox(width: 12),
                  if (widget.showAccountIcon)
                    _TopBarActionButton(
                      icon: Icon(Icons.person_outline,
                          color: AppColors.warning, size: 20),
                      label: _accountLabel,
                      onTap: widget.onAccountTap ?? () {},
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One top-bar action: icon above, label below. Same style as privacy policy back bar.
/// [icon] is the icon widget (can be a raw Icon or wrapped in animation).
class _TopBarActionButton extends StatelessWidget {
  const _TopBarActionButton({
    required this.icon,
    required this.label,
    this.hasBadge = false,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final bool hasBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: icon,
              ),
              if (hasBadge)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: AppColors.background, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
