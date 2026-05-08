import 'dart:async';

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
import '../../widgets/app_text_field.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/movie_poster_card.dart';

/// Search title in Khmer (same as bottom nav label).
const String _searchTitleKhmer = 'ស្វែងរក';
const int _autoSearchMinChars = 3;
const Duration _autoSearchDebounce = Duration(milliseconds: 500);

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final pos = _scrollController.position;
    if (pos.pixels < pos.maxScrollExtent - 400) return;
    final state = ref.read(searchMoviesProvider);
    if (!state.hasMore || state.isLoadingMore) return;
    ref.read(searchMoviesProvider.notifier).loadMore();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    final keyword = value.trim();
    if (keyword.length < _autoSearchMinChars) return;
    _debounceTimer = Timer(_autoSearchDebounce, () {
      ref.read(searchMoviesProvider.notifier).load(keyword);
    });
  }

  void _submitSearch() {
    _debounceTimer?.cancel();
    final keyword = _searchController.text.trim();
    if (keyword.isEmpty) return;
    ref.read(searchMoviesProvider.notifier).load(keyword);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchMoviesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const AppBackBar(title: _searchTitleKhmer),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.xs,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _searchController,
                      hint: 'ស្វែងរករឿង...',
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.search,
                      enableSuggestions: false,
                      autocorrect: false,
                      onChanged: _onSearchChanged,
                      onSubmitted: (_) => _submitSearch(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _submitSearch,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenHorizontal,
                        vertical: AppSpacing.sm,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('ស្វែងរក'),
                  ),
                ],
              ),
            ),
            if (state.keyword.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'បញ្ចូលពាក្យគន្លឹះរករឿង (យ៉ាងហោចណាស់ $_autoSearchMinChars តួអក្សរ)',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ),
              ),
            if (state.isLoading && state.list.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: AppLoader(),
                ),
              ),
            Expanded(child: _buildBody(state)),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(
        currentIndex: -1,
        centerSearchSelected: true,
      ),
      floatingActionButton: const AppBottomNavCenterFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildBody(SearchMoviesState state) {
    if (state.keyword.isEmpty) {
      return const SizedBox.shrink();
    }

    if (state.error != null && state.list.isEmpty) {
      return AppErrorView(
        message: state.error == kNoInternetError
            ? NoInternetStrings.title
            : state.error!,
        onRetry: () =>
            ref.read(searchMoviesProvider.notifier).load(state.keyword),
      );
    }

    if (state.isLoading && state.list.isEmpty) {
      return const SizedBox.shrink();
    }

    if (state.list.isEmpty) {
      return Center(
        child: Text(
          'គ្មានលទ្ធផល',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      );
    }

    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        0,
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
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
}
