import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/cache/app_image_preload.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/home_slider_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/home_carousel_provider.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_cached_cover_image.dart';
import '../../widgets/home_carousel_shimmer.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/precaching_horizontal_movie_list.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  static const int _currentNavIndex = 0;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

/// Shared column of genre rails (used when lead genre is loading or non–no-internet error).
Widget _homeGenreRailsColumn() {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ...homeGenreIds.map(
        (genre) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: _GenreSection(genre: genre),
        ),
      ),
    ],
  );
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const double _headerScrollShadowThreshold = 8;

  final ScrollController _scrollController = ScrollController();
  bool _headerElevated = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onHomeScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(homeCarouselProvider.notifier).refresh();
      for (final genre in homeGenreIds) {
        // ignore: unused_result — force provider refresh when home opens
        ref.refresh(moviesByGenreProvider(genre));
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onHomeScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onHomeScroll() {
    if (!_scrollController.hasClients) return;
    final next = _scrollController.offset > _headerScrollShadowThreshold;
    if (next != _headerElevated) {
      setState(() => _headerElevated = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final carouselState = ref.watch(homeCarouselProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Solid header: fills status bar + top bar (same pattern as Column + back bar on other screens).
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.background,
              boxShadow: _headerElevated
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [],
            ),
            child: SafeArea(
              bottom: false,
              child: AppTopBar(
                showGiftIcon: true,
                showNotificationIcon: true,
                showAccountIcon: true,
                notificationBadge: true,
                onGiftTap: () => context.go(AppRoutes.gifts),
                onNotificationTap: () => context.go(AppRoutes.notifications),
                onAccountTap: () => context.go(AppRoutes.account),
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              bottom: true,
              left: true,
              right: true,
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.only(
                  bottom: AppSpacing.homeScrollVertical,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HomeCarousel(
                      state: carouselState,
                      horizontalPadding: AppSpacing.homeCarouselHorizontalInset,
                    ),
                    _homeGenreRailsColumn(),
                    const SizedBox(height: AppSpacing.homeNavClearance),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          const AppBottomNav(currentIndex: HomeScreen._currentNavIndex),
      floatingActionButton: const AppBottomNavCenterFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}

/// Home carousel: 3D-style PageView with viewportFraction, perspective, scale, and dot indicators.
class _HomeCarousel extends StatefulWidget {
  const _HomeCarousel({
    required this.state,
    this.horizontalPadding = AppSpacing.homeCarouselHorizontalInset,
  });

  final HomeCarouselState state;
  final double horizontalPadding;

  @override
  State<_HomeCarousel> createState() => _HomeCarouselState();
}

class _HomeCarouselState extends State<_HomeCarousel> {
  static const int _initialPage = 500;
  late PageController _pageController;
  int _currentPage = _initialPage;
  Timer? _timer;

  /// Avoid redundant precache passes when parent rebuilds with same slider URLs.
  String? _sliderPrecacheKey;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: _initialPage,
      viewportFraction: _carouselViewportFraction,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoPlay(int itemCount) {
    if (itemCount <= 1) return;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || !_pageController.hasClients) return;
      _pageController.nextPage(
        duration: const Duration(milliseconds: 1000),
        curve: Curves.easeInOutQuart,
      );
    });
  }

  /// Tight vertical slot: bottom-aligned cards + top inset + dot strip + 3D headroom.
  static const double _carouselHeight = 330;

  /// Space from page bottom to card bottom (clears [Positioned] dots + gap).
  static const double _carouselCardBottomInset = 38;

  /// Dot row offset from stack bottom.
  static const double _carouselDotsBottom = 22;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;

    if (s.showShimmer) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
        child: HomeCarouselShimmer(height: _carouselHeight),
      );
    }

    if (s.showEmptyFallback) {
      _timer?.cancel();
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
        child: _emptyOrErrorPlaceholder(context, message: s.lastError),
      );
    }

    final sliders = s.sliders;
    if (sliders.isEmpty) {
      _timer?.cancel();
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
        child: _emptyOrErrorPlaceholder(context, message: s.lastError),
      );
    }

    {
      final count = sliders.length;
      final sliderUrls = sliders.map((e) => e.dynamicbg).toList();
      final precacheKey = sliderUrls.join('\u0001');
      if (_sliderPrecacheKey != precacheKey) {
        _sliderPrecacheKey = precacheKey;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || sliderUrls.isEmpty) return;
          precacheSliderBackgroundsAhead(
            context,
            sliderUrls,
            centerIndex: _currentPage % count,
          );
        });
      }
      if (count > 1 && _timer == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _startAutoPlay(count);
        });
      } else if (count <= 1) {
        _timer?.cancel();
      }
      // Use large itemCount so infinite feel; when count==1 every index shows the same slide.
      const int itemCount = 10000;
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
        child: SizedBox(
          height: _carouselHeight,
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              // Ambient floor glow
              Positioned(
                bottom: -150,
                child: Container(
                  width: MediaQuery.sizeOf(context).width,
                  height: 300,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.05),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              // 3D Carousel — fill stack so pages bottom-align within [_carouselHeight].
              Positioned.fill(
                child: Transform.translate(
                  offset: const Offset(0, -10),
                  child: AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, child) {
                      return PageView.builder(
                        controller: _pageController,
                        itemCount: itemCount,
                        onPageChanged: (value) {
                          setState(() => _currentPage = value);
                          precacheSliderBackgroundsAhead(
                            context,
                            sliderUrls,
                            centerIndex: value % count,
                          );
                        },
                        itemBuilder: (context, index) {
                          final slideIndex = index % count;
                          double relativePosition = index -
                              (_pageController.position.haveDimensions
                                  ? (_pageController.page ??
                                      _currentPage.toDouble())
                                  : _currentPage.toDouble());
                          return _buildCarouselItem(
                              context,
                              sliders[slideIndex],
                              slideIndex,
                              relativePosition,
                              count);
                        },
                      );
                    },
                  ),
                ),
              ),
              // Progress indicators (dots). Lower so they don't touch the cards.
              if (count > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: _carouselDotsBottom,
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(count, (index) {
                        final isCurrent = (_currentPage % count) == index;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          height: 3,
                          width: isCurrent ? 28 : 6,
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? AppColors.primary
                                : Colors.white.withOpacity(0.45),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              if (s.showErrorBanner)
                Positioned(
                  top: AppSpacing.xs,
                  left: widget.horizontalPadding,
                  right: widget.horizontalPadding,
                  child: Material(
                    color: AppColors.surface.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.cloud_off_outlined,
                              size: 18, color: AppColors.warning),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'បានបង្ហាញទិន្នន័យចាស់។ ព្យាយាមផ្ទុកមិនបាន។',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (s.isRefreshing)
                Positioned(
                  top: s.showErrorBanner ? 48 : AppSpacing.xs,
                  right: widget.horizontalPadding,
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.navGold.withOpacity(0.9),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
  }

  /// Base center card height (+10% on prior 231).
  static const double _cardHeight = 254;

  /// `pageViewWidth × this` = distance between adjacent page centers.
  /// Inter-card gap: [_carouselCardGutterHalf] on each side (2px between neighbors).
  /// No translateX nudge — that caused 5–10px **visual** overlap with 3D paint.
  static const double _carouselViewportFraction = 0.443;

  /// Half of horizontal gap between adjacent cards (left + right = 2px between neighbors).
  static const double _carouselCardGutterHalf = 1;

  double _carouselCardWidth(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    // Narrower by gutter so card + padding still fits the page cell.
    final inset = _carouselCardGutterHalf * 2;
    return ((w * 0.448) - inset).clamp(145.0, 224.0);
  }

  Widget _buildCarouselItem(
    BuildContext context,
    HomeSliderModel slide,
    int index,
    double relativePosition,
    int slideCount,
  ) {
    if (relativePosition.abs() > 2.5) return const SizedBox.shrink();

    final cardWidth = _carouselCardWidth(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final memW = (cardWidth * dpr).round().clamp(400, 1200);

    final double rotateY = relativePosition * -0.28;
    final double translateZ = relativePosition.abs() * -95;
    final double scale =
        (1.0 - (relativePosition.abs() * 0.09)).clamp(0.88, 1.0);
    final double opacity =
        (1.0 - (relativePosition.abs() * 0.4)).clamp(0.0, 1.0);
    final bool isCenter = relativePosition.abs() < 0.1;

    // Smooth height factor: 0 at far side, 1 at exact center.
    final double centerFactor = (1.0 - relativePosition.abs()).clamp(0.0, 1.0);

    // Side cards slightly shorter, center slightly taller, interpolated smoothly.
    // 0.90x at sides → 1.05x at center.
    final double cardHeight = _cardHeight * (0.90 + 0.15 * centerFactor);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          _carouselCardGutterHalf,
          6,
          _carouselCardGutterHalf,
          _carouselCardBottomInset,
        ),
        child: Transform(
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..translate(0.0, 0.0, translateZ)
            ..rotateY(rotateY)
            ..scale(scale),
          alignment: Alignment.bottomCenter,
          child: Opacity(
            opacity: opacity,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  if (slide.id != null) {
                    context
                        .push(AppRoutes.movieDetailsPath(slide.id.toString()));
                  }
                },
                borderRadius: BorderRadius.circular(24),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  width: cardWidth,
                  height: cardHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: isCenter
                        ? [
                            BoxShadow(
                              color: const Color.fromRGBO(243, 156, 18, 0.3),
                              blurRadius: 12,
                              spreadRadius: 0,
                              offset: Offset.zero,
                            ),
                          ]
                        : null,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppCachedCoverImage(
                          imageUrl: slide.dynamicbg,
                          fit: BoxFit.cover,
                          memCacheWidth: memW,
                        ),
                        if (isCenter)
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.2),
                                  width: 1),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyOrErrorPlaceholder(BuildContext context, {String? message}) {
    return SizedBox(
      height: _carouselHeight,
      child: Consumer(
        builder: (context, ref, _) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md + AppSpacing.xs),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.movie_outlined,
                      size: 56, color: AppColors.textTertiary),
                  const SizedBox(height: 12),
                  Text(
                    'មិនមានទិន្នន័យ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (message != null && message.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () =>
                        ref.read(homeCarouselProvider.notifier).refresh(),
                    icon: const Icon(Icons.refresh,
                        color: AppColors.navGold, size: 20),
                    label: Text(
                      'ព្យាយាមម្តងទៀត',
                      style: GoogleFonts.hanuman(
                          color: AppColors.navGold,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Khmer label for genre rail “see all” (opens full genre list).
const String _kGenreSeeAllKhmer = 'មើលទាំងអស់';

/// Dark text on gold “see all” pill.
const Color _kGenreSeeAllOnGold = Color(0xFF1A0800);

/// Single right-pointing arrow as text (not [Icon]).
const String _kGenreHeaderArrowText = '›';

/// Genre rail header: title (left, tappable) + right cluster (plain count, gold see-all, text arrow) — one tap → details.
class _GenreSectionHeading extends StatelessWidget {
  const _GenreSectionHeading({
    required this.title,
    required this.onTap,
    this.itemCount,
  });

  final String title;
  final VoidCallback onTap;

  /// Total items from API; null while loading.
  final int? itemCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppSpacing.xs),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: AppSpacing.genreHeaderChevronGap),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppSpacing.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xxs,
                  vertical: AppSpacing.xxs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (itemCount != null) ...[
                      Text(
                        '${itemCount!}',
                        style: GoogleFonts.hanuman(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.navGold,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Text(
                          _kGenreSeeAllKhmer,
                          style: GoogleFonts.hanuman(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _kGenreSeeAllOnGold,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _kGenreHeaderArrowText,
                      style: GoogleFonts.hanuman(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navGold,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One genre section: title + horizontal list of movies from getMoviesByGenre(genre).
class _GenreSection extends ConsumerWidget {
  const _GenreSection({required this.genre});

  final String genre;

  static String _sectionTitle(String id) {
    switch (id) {
      case 'popular':
        return 'ភាពយន្តកំពុងពេញនិយម';
      case 'action':
        return 'ភាពយន្ត Action';
      case 'horror':
        return 'ភាពយន្តខ្មោច';
      case 'india':
        return 'ភាពយន្តឥណ្ឌា';
      case 'korea':
        return 'ភាពយន្តកូរ៉េ';
      case 'chiness':
        return 'ភាពយន្តចិន';
      case 'indonesia':
        return 'ភាពយន្តឥណ្ឌូនេស៊ី';
      case 'adventure':
        return 'ភាពយន្តសត្វចម្លែក';
      case 'japan':
        return 'ភាពយន្តជប៉ុន';
      case 'cartoon':
        return 'ភាពយន្តគំនូរជីវចល';
      case 'vietnam':
        return 'ភាពយន្តវៀតណាម';
      default:
        return id.isNotEmpty ? '${id[0].toUpperCase()}${id.substring(1)}' : id;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moviesAsync = ref.watch(moviesByGenreProvider(genre));

    return moviesAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GenreSectionHeading(
            title: _sectionTitle(genre),
            itemCount: null,
            onTap: () => context
                .push(AppRoutes.moviesByGenrePath(genre, _sectionTitle(genre))),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: AppSpacing.moviePosterCellHeight,
            child: const Center(child: AppLoader()),
          ),
        ],
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (page) {
        if (page.movies.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _GenreSectionHeading(
              title: _sectionTitle(genre),
              itemCount: page.totalItems ?? page.movies.length,
              onTap: () => context.push(
                  AppRoutes.moviesByGenrePath(genre, _sectionTitle(genre))),
            ),
            const SizedBox(height: AppSpacing.sm),
            PrecachingHorizontalMovieList(movies: page.movies),
          ],
        );
      },
    );
  }
}
