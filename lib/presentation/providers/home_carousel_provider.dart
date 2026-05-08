import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/home_slider_model.dart';
import '../../data/storage/home_slider_cache.dart';
import 'app_providers.dart';
import 'global_offline_provider.dart';

/// UI state for the home hero carousel: stable list + loading/error without flicker.
class HomeCarouselState {
  const HomeCarouselState({
    required this.sliders,
    required this.isInitialLoading,
    required this.isRefreshing,
    this.lastError,
  });

  final List<HomeSliderModel> sliders;

  /// True only when there is no data yet (show skeleton).
  final bool isInitialLoading;

  /// True when sliders already shown but a network refresh is in flight.
  final bool isRefreshing;
  final String? lastError;

  bool get showShimmer => isInitialLoading && sliders.isEmpty;
  bool get showEmptyFallback => !isInitialLoading && sliders.isEmpty;
  bool get showErrorBanner => lastError != null && sliders.isNotEmpty;

  HomeCarouselState copyWith({
    List<HomeSliderModel>? sliders,
    bool? isInitialLoading,
    bool? isRefreshing,
    String? lastError,
    bool clearError = false,
  }) {
    return HomeCarouselState(
      sliders: sliders ?? this.sliders,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Loads home sliders with cache-first display, retrying network, keeps previous data on failure.
final homeCarouselProvider =
    NotifierProvider<HomeCarouselNotifier, HomeCarouselState>(
        HomeCarouselNotifier.new);

class HomeCarouselNotifier extends Notifier<HomeCarouselState> {
  bool _bootstrapped = false;

  @override
  HomeCarouselState build() {
    if (!_bootstrapped) {
      _bootstrapped = true;
      Future.microtask(_bootstrap);
    }
    return const HomeCarouselState(
      sliders: [],
      isInitialLoading: true,
      isRefreshing: false,
    );
  }

  Future<void> _bootstrap() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final cached = HomeSliderCache.read(prefs);
    if (cached != null && cached.isNotEmpty) {
      // Show cache immediately — no empty flicker; refresh in background.
      state = HomeCarouselState(
        sliders: cached,
        isInitialLoading: false,
        isRefreshing: true,
      );
    }
    await refresh();
  }

  /// Pull-to-refresh or tab revisit: refetch without clearing visible sliders first.
  Future<void> refresh() async {
    final previous = state.sliders;
    final hadData = previous.isNotEmpty;
    state = HomeCarouselState(
      sliders: previous,
      // While there is nothing to show, keep “initial loading” so shimmer/retry UX works.
      isInitialLoading: !hadData,
      isRefreshing: hadData,
      lastError: null,
    );

    final prefs = ref.read(sharedPreferencesProvider);
    final service = ref.read(homeSlidersServiceProvider);
    final result = await service.getHomeSlidersWithRetry();

    result.when(
      success: (list) async {
        if (list.isNotEmpty) {
          await HomeSliderCache.write(prefs, list);
          state = HomeCarouselState(
            sliders: list,
            isInitialLoading: false,
            isRefreshing: false,
            lastError: null,
          );
        } else {
          // Don’t replace a good cache with an empty API payload.
          state = HomeCarouselState(
            sliders: previous,
            isInitialLoading: false,
            isRefreshing: false,
            lastError: previous.isEmpty ? 'មិនមានស្លាយ' : null,
          );
        }
      },
      failure: (message, _) {
        final raw = message.isNotEmpty ? message : 'មិនអាចផ្ទុកស្លាយដើមបាន';
        final isNoInternet =
            raw == 'No internet connection' || raw == kNoInternetError;
        if (isNoInternet) {
          flagGlobalOfflineFromRef(ref);
        }
        state = HomeCarouselState(
          sliders: previous,
          isInitialLoading: false,
          isRefreshing: false,
          lastError: isNoInternet ? kNoInternetError : raw,
        );
      },
    );
  }
}
