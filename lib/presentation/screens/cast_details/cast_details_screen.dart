import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../connection_error/connection_error_screen.dart'
    show NoInternetStrings;
import '../../providers/app_providers.dart';
import '../../widgets/app_back_bar.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_error_view.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/movie_poster_card.dart';

/// Movies by cast: top nav with back + cast name, grid from getMoviesByCast(cast_slug).
class CastDetailsScreen extends ConsumerStatefulWidget {
  const CastDetailsScreen({
    super.key,
    required this.castSlug,
    required this.castName,
  });

  final String castSlug;
  final String castName;

  static const int _currentNavIndex = 1;

  @override
  ConsumerState<CastDetailsScreen> createState() => _CastDetailsScreenState();
}

class _CastDetailsScreenState extends ConsumerState<CastDetailsScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(moviesByCastPagedProvider(widget.castSlug));
      if (state.list.isEmpty && !state.isLoading && state.error == null) {
        ref.read(moviesByCastPagedProvider(widget.castSlug).notifier).load();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final pos = _scrollController.position;
    if (pos.pixels < pos.maxScrollExtent - 400) return;
    final state = ref.read(moviesByCastPagedProvider(widget.castSlug));
    if (!state.hasMore || state.isLoadingMore) return;
    ref.read(moviesByCastPagedProvider(widget.castSlug).notifier).loadMore();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppBackBar(title: widget.castName, onBack: () => context.pop()),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      bottomNavigationBar:
          const AppBottomNav(currentIndex: CastDetailsScreen._currentNavIndex),
      floatingActionButton: const AppBottomNavCenterFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildBody() {
    final state = ref.watch(moviesByCastPagedProvider(widget.castSlug));
    if (state.error != null && state.list.isEmpty) {
      return AppErrorView(
        message: state.error == kNoInternetError
            ? NoInternetStrings.title
            : state.error!,
        onRetry: () => ref
            .read(moviesByCastPagedProvider(widget.castSlug).notifier)
            .load(),
      );
    }
    if (state.isLoading && state.list.isEmpty) {
      return const AppLoader();
    }
    if (state.list.isEmpty) {
      return Center(
        child: Text(
          'No movies yet.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }
    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: AppSpacing.sm,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: AppSpacing.moviePosterCellHeight,
      ),
      itemCount: state.list.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= state.list.length) {
          return const Center(
            child: AppLoadingSpinner(size: 24),
          );
        }
        return MoviePosterCard(movie: state.list[i]);
      },
    );
  }
}
