import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/purchased_membership_model.dart';
import '../../data/models/purchased_movie_model.dart';
import '../../data/models/purchased_pagination_model.dart';
import '../../data/services/purchased_service.dart';
import '../../data/storage/user_storage.dart';
import 'app_providers.dart';

final purchasedServiceProvider = Provider<PurchasedService>((ref) {
  return PurchasedService(ref.read(apiClientProvider));
});

class PurchasedMoviesState {
  const PurchasedMoviesState({
    this.movies = const [],
    this.moviesPagination = const PurchasedPagination(
      currentPage: 1,
      perPage: PurchasedService.defaultPerPage,
      totalPages: 1,
      totalItems: 0,
      hasMore: false,
    ),
    this.isLoading = false,
    this.isLoadingMoreMovies = false,
    this.error,
  });

  final List<PurchasedMovie> movies;
  final PurchasedPagination moviesPagination;
  final bool isLoading;
  final bool isLoadingMoreMovies;
  final String? error;

  PurchasedMoviesState copyWith({
    List<PurchasedMovie>? movies,
    PurchasedPagination? moviesPagination,
    bool? isLoading,
    bool? isLoadingMoreMovies,
    String? error,
  }) {
    return PurchasedMoviesState(
      movies: movies ?? this.movies,
      moviesPagination: moviesPagination ?? this.moviesPagination,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMoreMovies: isLoadingMoreMovies ?? this.isLoadingMoreMovies,
      error: error,
    );
  }
}

class PurchasedMembershipsState {
  const PurchasedMembershipsState({
    this.memberships = const [],
    this.membershipPagination = const PurchasedPagination(
      currentPage: 1,
      perPage: PurchasedService.defaultPerPage,
      totalPages: 1,
      totalItems: 0,
      hasMore: false,
    ),
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
  });

  final List<PurchasedMembership> memberships;
  final PurchasedPagination membershipPagination;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  PurchasedMembershipsState copyWith({
    List<PurchasedMembership>? memberships,
    PurchasedPagination? membershipPagination,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
  }) {
    return PurchasedMembershipsState(
      memberships: memberships ?? this.memberships,
      membershipPagination: membershipPagination ?? this.membershipPagination,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
    );
  }
}

class PurchasedMoviesNotifier extends StateNotifier<PurchasedMoviesState> {
  PurchasedMoviesNotifier(this._service)
      : super(const PurchasedMoviesState()) {
    load();
  }

  final PurchasedService _service;

  int? _userId;
  String? _token;

  Future<bool> _ensureAuth() async {
    _userId ??= await UserStorage.getUserId();
    _token ??= await UserStorage.getToken();
    return _userId != null && _token != null && _token!.isNotEmpty;
  }

  Future<void> load() async {
    state = state.copyWith(
      isLoading: true,
      isLoadingMoreMovies: false,
      error: null,
    );
    final hasAuth = await _ensureAuth();
    if (!hasAuth) {
      state = state.copyWith(
        isLoading: false,
        error: 'ត្រូវការកត់ចូលគណនី',
      );
      return;
    }

    final result = await _service.fetchPurchasedMoviesPage(
      userId: _userId!,
      token: _token!,
      page: 1,
      perPage: PurchasedService.defaultPerPage,
    );
    result.when(
      success: (data) {
        state = PurchasedMoviesState(
          movies: data.items,
          moviesPagination: data.pagination,
          isLoading: false,
        );
      },
      failure: (msg, _) {
        state = state.copyWith(
          isLoading: false,
          error: msg,
        );
      },
    );
  }

  Future<void> refresh() => load();

  Future<void> loadMoreMovies() async {
    if (state.isLoadingMoreMovies || !state.moviesPagination.hasMore) return;
    final hasAuth = await _ensureAuth();
    if (!hasAuth) return;
    state = state.copyWith(isLoadingMoreMovies: true, error: null);
    final result = await _service.fetchPurchasedMoviesPage(
      userId: _userId!,
      token: _token!,
      page: state.moviesPagination.nextPage,
      perPage: state.moviesPagination.perPage,
    );
    result.when(
      success: (data) {
        state = state.copyWith(
          movies: [...state.movies, ...data.items],
          moviesPagination: data.pagination,
          isLoadingMoreMovies: false,
        );
      },
      failure: (msg, _) {
        state = state.copyWith(
          isLoadingMoreMovies: false,
          error: msg,
        );
      },
    );
  }
}

class PurchasedMembershipsNotifier
    extends StateNotifier<PurchasedMembershipsState> {
  PurchasedMembershipsNotifier(this._service)
      : super(const PurchasedMembershipsState()) {
    load();
  }

  final PurchasedService _service;

  int? _userId;
  String? _token;

  Future<bool> _ensureAuth() async {
    _userId ??= await UserStorage.getUserId();
    _token ??= await UserStorage.getToken();
    return _userId != null && _token != null && _token!.isNotEmpty;
  }

  Future<void> load() async {
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      error: null,
    );
    final hasAuth = await _ensureAuth();
    if (!hasAuth) {
      state = state.copyWith(
        isLoading: false,
        error: 'ត្រូវការកត់ចូលគណនី',
      );
      return;
    }
    final result = await _service.fetchPurchasedMembershipsPage(
      userId: _userId!,
      token: _token!,
      page: 1,
      perPage: PurchasedService.defaultPerPage,
    );
    result.when(
      success: (data) {
        state = PurchasedMembershipsState(
          memberships: data.items,
          membershipPagination: data.pagination,
          isLoading: false,
        );
      },
      failure: (msg, _) {
        state = state.copyWith(
          isLoading: false,
          error: msg,
        );
      },
    );
  }

  Future<void> refresh() => load();

  Future<void> loadMoreMemberships() async {
    if (state.isLoadingMore || !state.membershipPagination.hasMore) return;
    final hasAuth = await _ensureAuth();
    if (!hasAuth) return;
    state = state.copyWith(isLoadingMore: true, error: null);
    final result = await _service.fetchPurchasedMembershipsPage(
      userId: _userId!,
      token: _token!,
      page: state.membershipPagination.nextPage,
      perPage: state.membershipPagination.perPage,
    );
    result.when(
      success: (data) {
        state = state.copyWith(
          memberships: [...state.memberships, ...data.items],
          membershipPagination: data.pagination,
          isLoadingMore: false,
        );
      },
      failure: (msg, _) {
        state = state.copyWith(
          isLoadingMore: false,
          error: msg,
        );
      },
    );
  }
}

final purchasedMoviesProvider =
    StateNotifierProvider<PurchasedMoviesNotifier, PurchasedMoviesState>((ref) {
  return PurchasedMoviesNotifier(ref.read(purchasedServiceProvider));
});

final purchasedMembershipsProvider = StateNotifierProvider<
    PurchasedMembershipsNotifier, PurchasedMembershipsState>((ref) {
  return PurchasedMembershipsNotifier(ref.read(purchasedServiceProvider));
});
