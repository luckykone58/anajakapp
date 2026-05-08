import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

class MoviesScreen extends ConsumerStatefulWidget {
  const MoviesScreen({super.key, this.genre, this.sectionTitle});

  /// When set, screen shows movies from getMoviesByGenre(genre) and uses [sectionTitle] in the app bar.
  final String? genre;
  final String? sectionTitle;

  static const int _currentNavIndex = 1;
  static const String _defaultTitle = 'រឿងទាំងអស់';

  @override
  ConsumerState<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends ConsumerState<MoviesScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.genre != null) {
        final state = ref.read(moviesByGenrePagedProvider(widget.genre!));
        if (state.list.isEmpty && !state.isLoading && state.error == null) {
          ref.read(moviesByGenrePagedProvider(widget.genre!).notifier).load();
        }
      } else {
        final state = ref.read(allMoviesProvider);
        if (state.list.isEmpty && !state.isLoading && state.error == null) {
          ref.read(allMoviesProvider.notifier).load();
        }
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
    if (widget.genre != null) {
      final state = ref.read(moviesByGenrePagedProvider(widget.genre!));
      if (!state.hasMore || state.isLoadingMore) return;
      ref.read(moviesByGenrePagedProvider(widget.genre!).notifier).loadMore();
    } else {
      final state = ref.read(allMoviesProvider);
      if (!state.hasMore || state.isLoadingMore) return;
      ref.read(allMoviesProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.sectionTitle ?? MoviesScreen._defaultTitle;

    if (widget.genre != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              AppBackBar(title: title),
              Expanded(child: _buildGenreBody(widget.genre!)),
            ],
          ),
        ),
        bottomNavigationBar:
            const AppBottomNav(currentIndex: MoviesScreen._currentNavIndex),
        floatingActionButton: const AppBottomNavCenterFab(),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      );
    }

    final state = ref.watch(allMoviesProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const AppBackBar(title: MoviesScreen._defaultTitle),
            Expanded(child: _buildAllMoviesBody(state)),
          ],
        ),
      ),
      bottomNavigationBar:
          const AppBottomNav(currentIndex: MoviesScreen._currentNavIndex),
      floatingActionButton: const AppBottomNavCenterFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildGenreBody(String genre) {
    final state = ref.watch(moviesByGenrePagedProvider(genre));
    if (state.error != null && state.list.isEmpty) {
      return AppErrorView(
        message: state.error == kNoInternetError
            ? NoInternetStrings.title
            : state.error!,
        onRetry: () =>
            ref.read(moviesByGenrePagedProvider(genre).notifier).load(),
      );
    }
    if (state.isLoading && state.list.isEmpty) {
      return const AppLoader();
    }
    if (state.list.isEmpty) {
      return Center(
        child: Text('No movies yet.',
            style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: AppSpacing.sm,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 15,
        crossAxisSpacing: 15,
        mainAxisExtent: AppSpacing.moviePosterGridCellHeight,
      ),
      itemCount: state.list.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= state.list.length) {
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: AppLoader(),
            ),
          );
        }
        return MoviePosterCard(movie: state.list[i]);
      },
    );
  }

  Widget _buildAllMoviesBody(AllMoviesState state) {
    if (state.error != null && state.list.isEmpty) {
      return AppErrorView(
        message: state.error == kNoInternetError
            ? NoInternetStrings.title
            : state.error!,
        onRetry: () => ref.read(allMoviesProvider.notifier).load(),
      );
    }

    if (state.isLoading && state.list.isEmpty) {
      return const AppLoader();
    }

    if (state.list.isEmpty) {
      return Center(
        child: Text('No movies yet.',
            style: TextStyle(color: AppColors.textSecondary)),
      );
    }

    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: AppSpacing.sm,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 15,
        crossAxisSpacing: 15,
        mainAxisExtent: AppSpacing.moviePosterGridCellHeight,
      ),
      itemCount: state.list.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= state.list.length) {
          return const Center(
              child: SizedBox(
            width: 24,
            height: 24,
            child: AppLoader(),
          ));
        }
        return MoviePosterCard(movie: state.list[i]);
      },
    );
  }
}
