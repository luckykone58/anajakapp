import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/cache/app_image_cache.dart';
import '../../../core/cache/app_image_preload.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/home_slider_model.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_cached_cover_image.dart';
import '../../widgets/google_sign_in_button.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // final slidersAsync = ref.watch(homeSlidersProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                // Top Header Text (Welcome - big, same as connection error)
                Text(
                  'សូមស្វាគមន៍មកកាន់',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.hanuman(
                    color: AppColors.textPrimary,
                    fontSize: 46,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                // Carousel (commented out for now)
                // const SizedBox(height: 20),
                // slidersAsync.when(
                //   data: (sliders) {
                //     if (sliders.isEmpty) return const SizedBox.shrink();
                //     return _WelcomeCarousel(sliders: sliders);
                //   },
                //   loading: () => const SizedBox(
                //     height: 200,
                //     child: Center(child: CircularProgressIndicator(color: AppColors.textPrimary)),
                //   ),
                //   error: (_, __) => const SizedBox.shrink(),
                // ),
                const SizedBox(height: 48),

                // Logo Section (big, same as connection error - height 90)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      height: 100,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.movie,
                        color: AppColors.error,
                        size: 100,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '',
                      style: GoogleFonts.hanuman(
                        color: AppColors.error,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),

                // Login Button (gold fill)
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () => context.go(AppRoutes.login),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navGold,
                      foregroundColor: const Color(0xFF1A0800),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'ចូលទៅគណនី',
                      style: GoogleFonts.hanuman(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1A0800),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Register Button (gold outline)
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton(
                    onPressed: () => context.go(AppRoutes.signup),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.navGold,
                      side:
                          const BorderSide(color: AppColors.navGold, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'បង្កើតគណនីថ្មី',
                      style: GoogleFonts.hanuman(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const GoogleSignInButton(),
                const SizedBox(height: 24),
                const SizedBox(height: 80),

                // Footer Actions
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'មិនទាន់ចង់បង្កើតគណនី?',
                        style: GoogleFonts.hanuman(
                          color: AppColors.textSecondary,
                          fontSize: 18,
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => context.go(AppRoutes.home),
                        child: Text(
                          'រំលង',
                          style: GoogleFonts.hanuman(
                            color: AppColors.warning,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Carousel with dots, arrows, and cached/preloaded images.
class _WelcomeCarousel extends StatefulWidget {
  const _WelcomeCarousel({required this.sliders});

  final List<HomeSliderModel> sliders;

  @override
  State<_WelcomeCarousel> createState() => _WelcomeCarouselState();
}

class _WelcomeCarouselState extends State<_WelcomeCarousel> {
  late PageController _pageController;
  int _currentPage = 0;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  void _precacheImages(BuildContext context) {
    if (_precached) return;
    _precached = true;
    final urls = widget.sliders.map((e) => e.dynamicbg).toList();
    final count = urls.length > 5 ? 5 : urls.length;
    for (var i = 0; i < count; i++) {
      final url = urls[i].trim();
      if (url.isEmpty) continue;
      precacheImage(
        CachedNetworkImageProvider(url, cacheManager: AppImageCache.manager),
        context,
        size: const Size(800, 1120),
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _precacheImages(context);
    final sliders = widget.sliders;
    final hasMultiple = sliders.length > 1;
    return SizedBox(
      height: 220,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: sliders.length,
            onPageChanged: (i) {
              setState(() => _currentPage = i);
              final urls = widget.sliders.map((e) => e.dynamicbg).toList();
              if (urls.isNotEmpty) {
                precacheSliderBackgroundsAhead(context, urls, centerIndex: i);
              }
            },
            itemBuilder: (context, index) {
              final s = sliders[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final dpr = MediaQuery.devicePixelRatioOf(context);
                          final memW = (constraints.maxWidth * dpr)
                              .round()
                              .clamp(400, 1200);
                          return AppCachedCoverImage(
                            imageUrl: s.dynamicbg,
                            fit: BoxFit.cover,
                            memCacheWidth: memW,
                          );
                        },
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.85),
                              ],
                            ),
                          ),
                          child: Text(
                            s.title,
                            style: GoogleFonts.hanuman(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          // Left arrow
          if (hasMultiple && _currentPage > 0)
            Positioned(
              left: AppSpacing.xxs,
              top: 0,
              bottom: 0,
              child: Center(
                child: Material(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: () {
                      _pageController.previousPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Icon(Icons.chevron_left,
                          color: Colors.white, size: 28),
                    ),
                  ),
                ),
              ),
            ),
          // Right arrow
          if (hasMultiple && _currentPage < sliders.length - 1)
            Positioned(
              right: AppSpacing.xxs,
              top: 0,
              bottom: 0,
              child: Center(
                child: Material(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: () {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Icon(Icons.chevron_right,
                          color: Colors.white, size: 28),
                    ),
                  ),
                ),
              ),
            ),
          // Dots
          if (hasMultiple)
            Positioned(
              left: 0,
              right: 0,
              bottom: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  sliders.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _currentPage == i ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _currentPage == i
                          ? Colors.white
                          : Colors.white.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
