import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_state_notifier.dart';
import '../../data/models/user_model.dart';
import '../../data/models/movie_model.dart';
import '../../data/models/movies_by_genre_page.dart';
import '../../data/services/api_client.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/google_auth_service.dart';
import '../../data/services/home_sliders_service.dart';
import '../../data/services/movies_service.dart';
import '../../data/services/movies_by_genre_service.dart';
import '../../data/services/movies_by_cast_service.dart';
import '../../data/services/all_movies_service.dart';
import '../../data/services/search_movies_service.dart';
import '../../data/services/user_movies_service.dart';
import '../../data/services/membership_movies_service.dart';
import '../../data/services/movie_details_service.dart';
import '../../data/services/settings_service.dart';
import '../../data/models/movie_details_model.dart';
import '../../data/models/membership_model.dart';
import '../../data/models/membership_plan_model.dart';
import '../../data/services/membership_plan_service.dart';
import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';
import '../../data/services/connectivity_service.dart';
import '../../data/storage/local_storage.dart';
import '../../data/storage/user_storage.dart';
import '../../data/models/bakong_settings.dart';
import '../../core/config/bakong_config.dart';
import 'global_offline_provider.dart';

/// Error key when API throws NoInternetException. Screens show connection error UI when state.error == this.
const String kNoInternetError = 'no_internet';

/// Override in main() with instance that receives auth updates.
final authStateNotifierProvider = Provider<AuthStateNotifier>((ref) {
  throw UnimplementedError('Override authStateNotifierProvider in main()');
});

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'Override sharedPreferencesProvider in main() with SharedPreferences.getInstance()',
  );
});

final localStorageProvider = Provider<LocalStorage>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesStorage(prefs);
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
      ref.read(apiClientProvider), ref.read(localStorageProvider));
});

final googleAuthServiceProvider = Provider<GoogleAuthService>((ref) {
  return GoogleAuthService();
});

final moviesServiceProvider = Provider<MoviesService>((ref) {
  return MoviesService(ref.read(apiClientProvider));
});

final membershipPlanServiceProvider = Provider<MembershipPlanService>((ref) {
  return MembershipPlanService(ref.read(apiClientProvider));
});

final homeSlidersServiceProvider = Provider<HomeSlidersService>((ref) {
  return HomeSlidersService();
});

final moviesByGenreServiceProvider = Provider<MoviesByGenreService>((ref) {
  return MoviesByGenreService();
});

/// Genres to show as sections on home (each fetches via getMoviesByGenre).
final homeGenreIds = [
  'popular',
  'action',
  'horror',
  'india',
  'korea',
  'chiness',
  'indonesia',
  'adventure',
  'japan',
  'cartoon',
  'vietnam',
];

/// First page for a genre (getMoviesByGenre): [MoviesByGenrePage.movies] + API [MoviesByGenrePage.totalItems].
final moviesByGenreProvider =
    FutureProvider.family<MoviesByGenrePage, String>((ref, genre) async {
  final service = ref.read(moviesByGenreServiceProvider);
  final result = await service.getMoviesByGenre(genre: genre);
  return result.when(
    success: (page) => page,
    failure: (_, __) => MoviesByGenrePage.empty,
  );
});

/// Pagination state for "Movies by genre" screen (getMoviesByGenre with page/per_page).
class MoviesByGenreState {
  const MoviesByGenreState({
    this.list = const [],
    this.page = 0,
    this.hasMore = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
  });

  final List<MovieModel> list;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  MoviesByGenreState copyWith({
    List<MovieModel>? list,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
  }) {
    return MoviesByGenreState(
      list: list ?? this.list,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
    );
  }
}

const int _genrePageSize = MoviesByGenreService.defaultPerPage;

mixin _SafeStateNotifierMixin<T> on StateNotifier<T> {
  void _safe(void Function() fn) {
    try {
      fn();
    } on StateError catch (_) {}
  }
}

class MoviesByGenreNotifier extends StateNotifier<MoviesByGenreState>
    with _SafeStateNotifierMixin<MoviesByGenreState> {
  MoviesByGenreNotifier(this._ref, this._service, this._genre)
      : super(const MoviesByGenreState());

  final Ref _ref;
  final MoviesByGenreService _service;
  final String _genre;

  bool _hasMoreFromResponse(List<MovieModel> list) {
    if (list.isEmpty) return false;
    return list.length >= _genrePageSize;
  }

  Future<void> load() async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      final result = await _service.getMoviesByGenre(genre: _genre, page: 1);
      result.when(
        success: (page) {
          final list = page.movies;
          _safe(() {
            state = state.copyWith(
              list: list,
              page: 1,
              hasMore: page.hasMore ?? _hasMoreFromResponse(list),
              isLoading: false,
              error: null,
            );
          });
        },
        failure: (msg, _) {
          _safe(() => state = state.copyWith(isLoading: false, error: msg));
        },
      );
    } on NoInternetException {
      _safe(() =>
          state = state.copyWith(isLoading: false, error: kNoInternetError));
      flagGlobalOfflineFromRef(_ref);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    if (state.list.isEmpty) return;
    try {
      final nextPage = state.page + 1;
      state = state.copyWith(isLoadingMore: true);
      final result =
          await _service.getMoviesByGenre(genre: _genre, page: nextPage);
      result.when(
        success: (page) {
          final list = page.movies;
          _safe(() {
            final newList = [...state.list, ...list];
            state = state.copyWith(
              list: newList,
              page: nextPage,
              hasMore: page.hasMore ?? _hasMoreFromResponse(list),
              isLoadingMore: false,
            );
          });
        },
        failure: (_, __) {
          _safe(() => state = state.copyWith(isLoadingMore: false));
        },
      );
    } on NoInternetException {
      _safe(() => state =
          state.copyWith(isLoadingMore: false, error: kNoInternetError));
      flagGlobalOfflineFromRef(_ref);
    }
  }
}

/// Paged movies by genre for the genre movies screen (load + load more on scroll).
final moviesByGenrePagedProvider = StateNotifierProvider.autoDispose
    .family<MoviesByGenreNotifier, MoviesByGenreState, String>((ref, genre) {
  return MoviesByGenreNotifier(
      ref, ref.read(moviesByGenreServiceProvider), genre);
});

final moviesByCastServiceProvider = Provider<MoviesByCastService>((ref) {
  return MoviesByCastService();
});

/// Pagination state for "Movies by cast" screen (getMoviesByCast with page/per_page).
class MoviesByCastState {
  const MoviesByCastState({
    this.list = const [],
    this.page = 0,
    this.hasMore = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
  });

  final List<MovieModel> list;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  MoviesByCastState copyWith({
    List<MovieModel>? list,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
  }) {
    return MoviesByCastState(
      list: list ?? this.list,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
    );
  }
}

const int _castPageSize = MoviesByCastService.defaultPerPage;

class MoviesByCastNotifier extends StateNotifier<MoviesByCastState>
    with _SafeStateNotifierMixin<MoviesByCastState> {
  MoviesByCastNotifier(this._ref, this._service, this._castSlug)
      : super(const MoviesByCastState());

  final Ref _ref;
  final MoviesByCastService _service;
  final String _castSlug;

  bool _hasMoreFromResponse(List<MovieModel> list) {
    if (list.isEmpty) return false;
    return list.length >= _castPageSize;
  }

  Future<void> load() async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      final result =
          await _service.getMoviesByCast(castSlug: _castSlug, page: 1);
      result.when(
        success: (list) {
          _safe(() {
            state = state.copyWith(
              list: list,
              page: 1,
              hasMore: _hasMoreFromResponse(list),
              isLoading: false,
              error: null,
            );
          });
        },
        failure: (msg, _) {
          _safe(() => state = state.copyWith(isLoading: false, error: msg));
        },
      );
    } on NoInternetException {
      _safe(() =>
          state = state.copyWith(isLoading: false, error: kNoInternetError));
      flagGlobalOfflineFromRef(_ref);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    if (state.list.isEmpty) return;
    try {
      final nextPage = state.page + 1;
      state = state.copyWith(isLoadingMore: true);
      final result =
          await _service.getMoviesByCast(castSlug: _castSlug, page: nextPage);
      result.when(
        success: (list) {
          _safe(() {
            final newList = [...state.list, ...list];
            state = state.copyWith(
              list: newList,
              page: nextPage,
              hasMore: _hasMoreFromResponse(list),
              isLoadingMore: false,
            );
          });
        },
        failure: (_, __) {
          _safe(() => state = state.copyWith(isLoadingMore: false));
        },
      );
    } on NoInternetException {
      _safe(() => state =
          state.copyWith(isLoadingMore: false, error: kNoInternetError));
      flagGlobalOfflineFromRef(_ref);
    }
  }
}

/// Paged movies by cast for the cast details screen (load + load more on scroll).
final moviesByCastPagedProvider = StateNotifierProvider.autoDispose
    .family<MoviesByCastNotifier, MoviesByCastState, String>((ref, castSlug) {
  return MoviesByCastNotifier(
      ref, ref.read(moviesByCastServiceProvider), castSlug);
});

/// Pagination state for "All Movies" (getMovies with page). No login required.
class AllMoviesState {
  const AllMoviesState({
    this.list = const [],
    this.page = 0,
    this.hasMore = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
  });

  final List<MovieModel> list;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  AllMoviesState copyWith({
    List<MovieModel>? list,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
  }) {
    return AllMoviesState(
      list: list ?? this.list,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
    );
  }
}

/// Page size for getAllMovies; must match AllMoviesService.defaultPerPage (API per_page).
const int _allMoviesPageSize = AllMoviesService.defaultPerPage;

final allMoviesServiceProvider = Provider<AllMoviesService>((ref) {
  return AllMoviesService();
});

class AllMoviesNotifier extends StateNotifier<AllMoviesState>
    with _SafeStateNotifierMixin<AllMoviesState> {
  AllMoviesNotifier(this._ref, this._service) : super(const AllMoviesState());

  final Ref _ref;
  final AllMoviesService _service;

  /// True if the last response was a full page (more may exist).
  bool _hasMoreFromResponse(List<MovieModel> list) {
    if (list.isEmpty) return false;
    return list.length >= _allMoviesPageSize;
  }

  Future<void> load() async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      final result = await _service.getAllMovies(page: 1);
      result.when(
        success: (list) {
          _safe(() {
            state = state.copyWith(
              list: list,
              page: 1,
              hasMore: _hasMoreFromResponse(list),
              isLoading: false,
              error: null,
            );
          });
        },
        failure: (msg, _) {
          _safe(() => state = state.copyWith(isLoading: false, error: msg));
        },
      );
    } on NoInternetException {
      _safe(() =>
          state = state.copyWith(isLoading: false, error: kNoInternetError));
      flagGlobalOfflineFromRef(_ref);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    if (state.list.isEmpty) return;
    try {
      final nextPage = state.page + 1;
      state = state.copyWith(isLoadingMore: true);
      final result = await _service.getAllMovies(page: nextPage);
      result.when(
        success: (list) {
          _safe(() {
            final newList = [...state.list, ...list];
            state = state.copyWith(
              list: newList,
              page: nextPage,
              hasMore: _hasMoreFromResponse(list),
              isLoadingMore: false,
            );
          });
        },
        failure: (_, __) {
          _safe(() => state = state.copyWith(isLoadingMore: false));
        },
      );
    } on NoInternetException {
      _safe(() => state =
          state.copyWith(isLoadingMore: false, error: kNoInternetError));
      flagGlobalOfflineFromRef(_ref);
    }
  }
}

final allMoviesProvider =
    StateNotifierProvider.autoDispose<AllMoviesNotifier, AllMoviesState>((ref) {
  return AllMoviesNotifier(ref, ref.read(allMoviesServiceProvider));
});

final searchMoviesServiceProvider = Provider<SearchMoviesService>((ref) {
  return SearchMoviesService();
});

/// Search movies state: keyword, list, page, load/loadMore. per_page 15.
/// Uses searchMoviesServiceProvider → GET searchMovies?keyword=&page=&per_page= (same URL style as getAllMovies).
const int searchMoviesPerPage = 15;

class SearchMoviesState {
  const SearchMoviesState({
    this.keyword = '',
    this.list = const [],
    this.page = 0,
    this.hasMore = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
  });

  final String keyword;
  final List<MovieModel> list;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  SearchMoviesState copyWith({
    String? keyword,
    List<MovieModel>? list,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
  }) {
    return SearchMoviesState(
      keyword: keyword ?? this.keyword,
      list: list ?? this.list,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
    );
  }
}

class SearchMoviesNotifier extends StateNotifier<SearchMoviesState>
    with _SafeStateNotifierMixin<SearchMoviesState> {
  SearchMoviesNotifier(this._ref, this._service)
      : super(const SearchMoviesState());

  final Ref _ref;
  final SearchMoviesService _service;

  bool _hasMoreFromResponse(List<MovieModel> list) {
    if (list.isEmpty) return false;
    return list.length >= SearchMoviesService.defaultPerPage;
  }

  Future<void> load(String keyword) async {
    try {
      state = state.copyWith(
        keyword: keyword,
        isLoading: true,
        error: null,
        list: [],
        page: 0,
      );
      final result = await _service.searchMovies(
        keyword: keyword,
        page: 1,
        perPage: SearchMoviesService.defaultPerPage,
      );
      result.when(
        success: (list) {
          _safe(() {
            state = state.copyWith(
              list: list,
              page: 1,
              hasMore: _hasMoreFromResponse(list),
              isLoading: false,
              error: null,
            );
          });
        },
        failure: (msg, _) {
          _safe(() => state = state.copyWith(isLoading: false, error: msg));
        },
      );
    } on NoInternetException {
      _safe(() => state = state.copyWith(
            keyword: keyword,
            isLoading: false,
            error: kNoInternetError,
            list: [],
            page: 0,
          ));
      flagGlobalOfflineFromRef(_ref);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.keyword.isEmpty) return;
    if (state.list.isEmpty) return;
    try {
      final nextPage = state.page + 1;
      state = state.copyWith(isLoadingMore: true);
      final result = await _service.searchMovies(
        keyword: state.keyword,
        page: nextPage,
        perPage: SearchMoviesService.defaultPerPage,
      );
      result.when(
        success: (list) {
          _safe(() {
            final newList = [...state.list, ...list];
            state = state.copyWith(
              list: newList,
              page: nextPage,
              hasMore: _hasMoreFromResponse(list),
              isLoadingMore: false,
            );
          });
        },
        failure: (_, __) {
          _safe(() => state = state.copyWith(isLoadingMore: false));
        },
      );
    } on NoInternetException {
      _safe(() => state =
          state.copyWith(isLoadingMore: false, error: kNoInternetError));
      flagGlobalOfflineFromRef(_ref);
    }
  }
}

final searchMoviesProvider =
    StateNotifierProvider.autoDispose<SearchMoviesNotifier, SearchMoviesState>(
        (ref) {
  return SearchMoviesNotifier(ref, ref.read(searchMoviesServiceProvider));
});

final userMoviesServiceProvider = Provider<UserMoviesService>((ref) {
  return UserMoviesService();
});

final membershipMoviesServiceProvider = Provider<MembershipMoviesService>((ref) {
  return MembershipMoviesService();
});

final movieDetailsServiceProvider = Provider<MovieDetailsService>((ref) {
  return MovieDetailsService();
});

/// Movie details by id. Fetches via getMovieDetails(post_id, user_id, token).
/// post_id = movieId from route; user_id and token from UserStorage (0 and '' if not logged in).
final movieDetailsProvider =
    FutureProvider.family<MovieDetailsModel?, String>((ref, movieId) async {
  final service = ref.read(movieDetailsServiceProvider);
  final postId = int.tryParse(movieId) ?? 0;
  if (postId == 0) return null;
  final userId = await UserStorage.getUserId() ?? 0;
  final token = await UserStorage.getToken() ?? '';
  final result = await service.getMovieDetails(
      postId: postId, userId: userId, token: token);
  return result.when(
    success: (model) => model,
    failure: (_, __) => null,
  );
});

final settingsServiceProvider = Provider<SettingsService>((ref) {
  return SettingsService();
});

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityService();
});

/// Connectivity check. Refreshing (e.g. on Retry) re-runs the check.
final connectivityProvider = FutureProvider<bool>((ref) async {
  final service = ref.read(connectivityServiceProvider);
  return service.hasConnection();
});

/// Fetches getBakong on first load and sets BakongConfig. Watch this in root to trigger fetch.
final bakongSettingsProvider = FutureProvider<BakongSettings?>((ref) async {
  final service = ref.read(settingsServiceProvider);
  final result = await service.getBakong();
  return result.when(
    success: (settings) {
      BakongConfig.setFrom(settings);
      return settings;
    },
    failure: (_, __) => null,
  );
});

/// User's purchased movies. GET userMovies with user_id & token. On success=0 clears storage and logs out.
class UserMoviesState {
  const UserMoviesState({
    this.list = const [],
    this.page = 0,
    this.hasMore = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
  });

  final List<MovieModel> list;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  UserMoviesState copyWith({
    List<MovieModel>? list,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
  }) {
    return UserMoviesState(
      list: list ?? this.list,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
    );
  }
}

class UserMoviesNotifier extends StateNotifier<UserMoviesState>
    with _SafeStateNotifierMixin<UserMoviesState> {
  UserMoviesNotifier(
    this._ref,
    this._service,
    this._authService,
    this._authNotifier,
  ) : super(const UserMoviesState());

  final Ref _ref;
  final UserMoviesService _service;
  final AuthService _authService;
  final AuthStateNotifier _authNotifier;

  bool _hasMoreFromResponse(List<MovieModel> list) {
    if (list.isEmpty) return false;
    return list.length >= UserMoviesService.defaultPerPage;
  }

  Future<void> load() async {
    final userId = await UserStorage.getUserId();
    final token = await UserStorage.getToken();
    if (userId == null || token == null || token.isEmpty) {
      _safe(() =>
          state = state.copyWith(isLoading: false, error: 'Not logged in'));
      return;
    }
    try {
      state = state.copyWith(isLoading: true, error: null, list: [], page: 0);
      final result = await _service.getUserMovies(
        userId: userId,
        token: token,
        page: 1,
        perPage: UserMoviesService.defaultPerPage,
      );
      result.when(
        success: (list) {
          _safe(() {
            state = state.copyWith(
              list: list,
              page: 1,
              hasMore: _hasMoreFromResponse(list),
              isLoading: false,
              error: null,
            );
          });
        },
        failure: (msg, _) {
          if (msg == UserMoviesService.sessionInvalidMessage) {
            _authService.logout();
            _authNotifier.setLoggedIn(false);
          }
          _safe(() => state = state.copyWith(isLoading: false, error: msg));
        },
      );
    } on NoInternetException {
      _safe(() => state = state.copyWith(
          isLoading: false, error: kNoInternetError, list: [], page: 0));
      flagGlobalOfflineFromRef(_ref);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.list.isEmpty) return;
    final userId = await UserStorage.getUserId();
    final token = await UserStorage.getToken();
    if (userId == null || token == null || token.isEmpty) return;
    try {
      final nextPage = state.page + 1;
      state = state.copyWith(isLoadingMore: true);
      final result = await _service.getUserMovies(
        userId: userId,
        token: token,
        page: nextPage,
        perPage: UserMoviesService.defaultPerPage,
      );
      result.when(
        success: (list) {
          _safe(() {
            final newList = [...state.list, ...list];
            state = state.copyWith(
              list: newList,
              page: nextPage,
              hasMore: _hasMoreFromResponse(list),
              isLoadingMore: false,
            );
          });
        },
        failure: (msg, _) {
          if (msg == UserMoviesService.sessionInvalidMessage) {
            _authService.logout();
            _authNotifier.setLoggedIn(false);
          }
          _safe(() => state = state.copyWith(isLoadingMore: false));
        },
      );
    } on NoInternetException {
      _safe(() => state =
          state.copyWith(isLoadingMore: false, error: kNoInternetError));
      flagGlobalOfflineFromRef(_ref);
    }
  }
}

final userMoviesProvider =
    StateNotifierProvider.autoDispose<UserMoviesNotifier, UserMoviesState>(
        (ref) {
  return UserMoviesNotifier(
    ref,
    ref.read(userMoviesServiceProvider),
    ref.read(authServiceProvider),
    ref.read(authStateNotifierProvider),
  );
});

class MembershipMoviesState {
  const MembershipMoviesState({
    this.list = const [],
    this.page = 0,
    this.hasMore = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.membershipAccessDenied = false,
  });

  final List<MovieModel> list;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  /// Set after [AuthService.fetchUserAccount]: no `plan_id` / expired — do not call membership movies API.
  final bool membershipAccessDenied;

  MembershipMoviesState copyWith({
    List<MovieModel>? list,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool? membershipAccessDenied,
  }) {
    return MembershipMoviesState(
      list: list ?? this.list,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      membershipAccessDenied:
          membershipAccessDenied ?? this.membershipAccessDenied,
    );
  }
}

class MembershipMoviesNotifier extends StateNotifier<MembershipMoviesState>
    with _SafeStateNotifierMixin<MembershipMoviesState> {
  MembershipMoviesNotifier(this._ref, this._service, this._authService)
      : super(const MembershipMoviesState());

  final Ref _ref;
  final MembershipMoviesService _service;
  final AuthService _authService;

  bool _hasMoreFromResponse(List<MovieModel> list) {
    if (list.isEmpty) return false;
    return list.length >= MembershipMoviesService.defaultPerPage;
  }

  Future<void> load() async {
    try {
      state = state.copyWith(
        isLoading: true,
        error: null,
        list: [],
        page: 0,
        membershipAccessDenied: false,
      );

      final accountResult = await _authService.fetchUserAccount();
      if (accountResult case Failure(message: final msg)) {
        _safe(() {
          state = state.copyWith(
            isLoading: false,
            error: msg,
            list: [],
            page: 0,
            membershipAccessDenied: false,
          );
        });
        return;
      }

      final user = (accountResult as Success<UserModel>).data;
      _ref.invalidate(membershipProvider);
      _ref.invalidate(currentUserProvider);

      if (!membershipHasActivePlan(user.membership)) {
        _safe(() {
          state = state.copyWith(
            isLoading: false,
            error: null,
            list: [],
            page: 0,
            hasMore: false,
            membershipAccessDenied: true,
          );
        });
        return;
      }

      final result = await _service.getMembershipMovies(
        page: 1,
        perPage: MembershipMoviesService.defaultPerPage,
      );
      result.when(
        success: (list) {
          _safe(() {
            state = state.copyWith(
              list: list,
              page: 1,
              hasMore: _hasMoreFromResponse(list),
              isLoading: false,
              error: null,
              membershipAccessDenied: false,
            );
          });
        },
        failure: (msg, _) {
          _safe(() => state = state.copyWith(isLoading: false, error: msg));
        },
      );
    } on NoInternetException {
      _safe(() => state = state.copyWith(
            isLoading: false,
            error: kNoInternetError,
            list: [],
            page: 0,
            membershipAccessDenied: false,
          ));
      flagGlobalOfflineFromRef(_ref);
    }
  }

  Future<void> loadMore() async {
    if (state.membershipAccessDenied) return;
    if (state.isLoadingMore || !state.hasMore || state.list.isEmpty) return;
    try {
      final nextPage = state.page + 1;
      state = state.copyWith(isLoadingMore: true);
      final result = await _service.getMembershipMovies(
        page: nextPage,
        perPage: MembershipMoviesService.defaultPerPage,
      );
      result.when(
        success: (list) {
          _safe(() {
            final newList = [...state.list, ...list];
            state = state.copyWith(
              list: newList,
              page: nextPage,
              hasMore: _hasMoreFromResponse(list),
              isLoadingMore: false,
            );
          });
        },
        failure: (_, __) {
          _safe(() => state = state.copyWith(isLoadingMore: false));
        },
      );
    } on NoInternetException {
      _safe(() =>
          state = state.copyWith(isLoadingMore: false, error: kNoInternetError));
      flagGlobalOfflineFromRef(_ref);
    }
  }
}

final membershipMoviesProvider = StateNotifierProvider.autoDispose<
    MembershipMoviesNotifier, MembershipMoviesState>((ref) {
  return MembershipMoviesNotifier(
    ref,
    ref.read(membershipMoviesServiceProvider),
    ref.read(authServiceProvider),
  );
});

/// Home hero carousel: use [homeCarouselProvider] in `home_carousel_provider.dart`.

/// Auth state: null = loading, false = not logged in, true = logged in.
final authStateProvider = FutureProvider<bool>((ref) async {
  final auth = ref.read(authServiceProvider);
  return auth.restoreSession();
});

/// Current user when logged in. Use after authStateProvider is true.
final currentUserProvider = FutureProvider<UserModel?>((ref) async {
  final isLoggedIn = await ref.watch(authStateProvider.future);
  if (!isLoggedIn) return null;
  return ref.read(authServiceProvider).getStoredUser();
});

/// User membership (plan) from user_info.membership. When plan_id is set, show plan_name; else 'មិនមាន'.
final membershipProvider = FutureProvider<MembershipModel?>((ref) async {
  final user = await ref.watch(currentUserProvider.future);
  return user?.membership;
});

/// Membership plan offerings from getMemberships API.
final membershipPlansProvider =
    FutureProvider<List<MembershipPlanModel>>((ref) async {
  final service = ref.read(membershipPlanServiceProvider);
  final result = await service.getMemberships();
  return result.when(
    success: (list) => list,
    failure: (msg, _) => throw Exception(msg),
  );
});
