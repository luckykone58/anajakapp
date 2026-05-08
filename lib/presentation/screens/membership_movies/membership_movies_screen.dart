import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../providers/app_providers.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_back_bar.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_error_view.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/movie_poster_card.dart';
import '../connection_error/connection_error_screen.dart'
    show NoInternetStrings;

const String _titleKhmer = 'រឿងរបស់អ្នក';
const String _emptyMessageKhmer = 'មិនទាន់មានរឿងសមាជិកនៅឡើយទេ';

/// After userAccount: no active plan (plan_id ≤ 0 or expired).
const String _noMembershipPlanKhmer =
    'អ្នកមិនមានគម្រោងសមាជិកទេ។';

class MembershipMoviesScreen extends ConsumerStatefulWidget {
  const MembershipMoviesScreen({super.key});

  static const int _currentNavIndex = 2;

  @override
  ConsumerState<MembershipMoviesScreen> createState() =>
      _MembershipMoviesScreenState();
}

class _MembershipMoviesScreenState
    extends ConsumerState<MembershipMoviesScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(membershipMoviesProvider);
      if (state.list.isEmpty && !state.isLoading && state.error == null) {
        ref.read(membershipMoviesProvider.notifier).load();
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
    final state = ref.read(membershipMoviesProvider);
    if (!state.hasMore || state.isLoadingMore) return;
    ref.read(membershipMoviesProvider.notifier).loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(membershipMoviesProvider);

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
              child:
                  _MembershipMoviesMenu(activeType: _MembershipMenuType.membership),
            ),
            Expanded(child: _buildBody(state)),
          ],
        ),
      ),
      bottomNavigationBar:
          const AppBottomNav(currentIndex: MembershipMoviesScreen._currentNavIndex),
      floatingActionButton: const AppBottomNavCenterFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildBody(MembershipMoviesState state) {
    if (state.membershipAccessDenied) {
      return _buildNoMembershipState();
    }

    if (state.error != null && state.list.isEmpty) {
      return AppErrorView(
        message: state.error == kNoInternetError
            ? NoInternetStrings.title
            : state.error!,
        onRetry: () => ref.read(membershipMoviesProvider.notifier).load(),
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

  Widget _buildNoMembershipState() {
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
                      AppColors.navGold.withValues(alpha: 0.2),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navGold.withValues(alpha: 0.12),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.card_membership_rounded,
                  size: 72,
                  color: AppColors.navGold.withValues(alpha: 0.95),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                _noMembershipPlanKhmer,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  height: 1.4,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => context.go(AppRoutes.membership),
                child: const Text(
                  'ចូលរួមសមាជិក',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navGold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _MembershipMenuType { movies, membership }

class _MembershipMoviesMenu extends StatelessWidget {
  const _MembershipMoviesMenu({required this.activeType});

  final _MembershipMenuType activeType;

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
              isActive: activeType == _MembershipMenuType.movies,
              onTap: () => context.go(AppRoutes.yourMovies),
            ),
          ),
          Expanded(
            child: _MenuButton(
              label: 'រឿងសមាជិក',
              isActive: activeType == _MembershipMenuType.membership,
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
