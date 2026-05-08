import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/services/user_movies_service.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_back_bar.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_bottom_nav.dart';
import '../connection_error/connection_error_screen.dart'
    show NoInternetStrings;
import '../../widgets/app_error_view.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/movie_poster_card.dart';

/// Khmer title for Your Movies (same as bottom nav label).
const String _titleKhmer = 'រឿងរបស់អ្នក';

/// Empty state message when user has no purchased movies.
const String _emptyMessageKhmer = 'អ្នកមិនទាន់ទិញរឿងណាមួយនៅឡើយទេ';

class YourMoviesScreen extends ConsumerStatefulWidget {
  const YourMoviesScreen({super.key});

  static const int _currentNavIndex = 3;

  @override
  ConsumerState<YourMoviesScreen> createState() => _YourMoviesScreenState();
}

class _YourMoviesScreenState extends ConsumerState<YourMoviesScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(userMoviesProvider);
      if (state.list.isEmpty && !state.isLoading && state.error == null) {
        ref.read(userMoviesProvider.notifier).load();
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
    final state = ref.read(userMoviesProvider);
    if (!state.hasMore || state.isLoadingMore) return;
    ref.read(userMoviesProvider.notifier).loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(userMoviesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppBackBar(
              title: _titleKhmer,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.home);
                }
              },
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.xs,
              ),
              child: _YourMoviesMenu(activeType: _YourMoviesMenuType.movies),
            ),
            Expanded(child: _buildBody(state)),
          ],
        ),
      ),
      bottomNavigationBar:
          const AppBottomNav(currentIndex: YourMoviesScreen._currentNavIndex),
      floatingActionButton: const AppBottomNavCenterFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildBody(UserMoviesState state) {
    if (state.error != null && state.list.isEmpty) {
      if (state.error == UserMoviesService.sessionInvalidMessage) {
        return const SizedBox.shrink();
      }
      return AppErrorView(
        message: state.error == kNoInternetError
            ? NoInternetStrings.title
            : state.error!,
        onRetry: () => ref.read(userMoviesProvider.notifier).load(),
      );
    }

    if (state.isLoading && state.list.isEmpty) {
      return const AppLoader();
    }

    if (state.list.isEmpty) {
      return _buildEmptyState();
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
            child: AppLoadingSpinner(size: 24),
          );
        }
        return MoviePosterCard(movie: state.list[i]);
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.surface,
                      AppColors.error.withOpacity(0.25),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.error.withOpacity(0.15),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.movie_creation_rounded,
                  size: 72,
                  color: AppColors.textPrimary.withOpacity(0.9),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                _emptyMessageKhmer,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  height: 1.4,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _YourMoviesMenuType { movies, membership }

class _YourMoviesMenu extends StatelessWidget {
  const _YourMoviesMenu({required this.activeType});

  final _YourMoviesMenuType activeType;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _MenuButton(
              label: 'រឿងបានទិញ',
              isActive: activeType == _YourMoviesMenuType.movies,
              onTap: () => context.go(AppRoutes.yourMovies),
            ),
          ),
          Expanded(
            child: _MenuButton(
              label: 'រឿងសមាជិក',
              isActive: activeType == _YourMoviesMenuType.membership,
              onTap: () => context.go(AppRoutes.membershipMovies),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: isActive ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.navGold.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive ? AppColors.navGold : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isActive ? AppColors.navGold : AppColors.textSecondary,
            fontSize: 15,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
