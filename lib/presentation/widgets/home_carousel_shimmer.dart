import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Lightweight skeleton for the home carousel area (no extra packages).
class HomeCarouselShimmer extends StatefulWidget {
  const HomeCarouselShimmer({super.key, this.height = 330});

  final double height;

  @override
  State<HomeCarouselShimmer> createState() => _HomeCarouselShimmerState();
}

class _HomeCarouselShimmerState extends State<HomeCarouselShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    // Match [_HomeCarousel] card width (−10%) and height scale (~225px-class aspect).
    final cardW = (w * 0.468).clamp(153.0, 234.0);
    // Match [_HomeCarousel] _cardHeight 231 vs prior 210 shimmer scale.
    final cardH = cardW * 1.2 * 1.21;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = 0.25 + _c.value * 0.35;
          final base = Color.lerp(
              AppColors.surface, AppColors.surfaceVariant, _c.value)!;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Side + center cards — bottom-aligned (matches home hero).
              Positioned(
                left: 0,
                right: 0,
                bottom: 40,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  clipBehavior: Clip.none,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _shimmerCard(cardW * 0.88, cardH * 0.92,
                            base.withOpacity(0.35 * t)),
                        const SizedBox(width: 2),
                        _shimmerCard(cardW * 0.88, cardH * 0.92,
                            base.withOpacity(0.35 * t)),
                      ],
                    ),
                    _shimmerCard(
                        cardW, cardH, base.withOpacity(0.55 + 0.2 * _c.value)),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 22,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      5,
                      (i) => Container(
                        width: i == 0 ? 28 : 6,
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color:
                              Colors.white.withOpacity(0.08 + 0.06 * _c.value),
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _shimmerCard(double width, double height, Color color) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.navGold.withOpacity(0.12)),
      ),
    );
  }
}
