import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';
import '../models/purchased_data_model.dart';
import '../models/purchased_membership_model.dart';
import '../models/purchased_movie_model.dart';
import '../models/purchased_overview_model.dart';
import '../models/purchased_pagination_model.dart';
import 'api_client.dart';

/// GET `userPurchased?user_id=&token=` — returns movies + membership purchase rows.
class PurchasedService {
  PurchasedService(this._api);

  final ApiClient _api;
  static const int defaultPerPage = 10;

  /// Initial purchased load from `userPurchased`.
  Future<Result<PurchasedOverview>> fetchPurchased({
    required int userId,
    required String token,
  }) async {
    try {
      final result = await _api.get(
        'userPurchased',
        queryParameters: {
          'user_id': '$userId',
          'token': token,
        },
      );
      return result.when(
        success: (map) {
          final success = map['success'];
          final ok = success == 1 || success == true || success == '1';
          if (!ok) {
            return Failure(
              map['message'] as String? ?? 'Request failed',
              null,
            );
          }
          final dataRaw = map['data'];
          final data = dataRaw is Map<String, dynamic> ? dataRaw : <String, dynamic>{};
          final purchased = PurchasedData.fromJson(data);
          final moviesPagination = _parsePagination(
            data['movies_pagination'] ?? map['movies_pagination'] ?? map['pagination_movies'],
            itemCount: purchased.movies.length,
          );
          final membershipPagination = _parsePagination(
            data['membership_pagination'] ??
                map['membership_pagination'] ??
                map['pagination_membership'],
            itemCount: purchased.membership.length,
          );
          return Success(
            PurchasedOverview(
              movies: purchased.movies,
              memberships: purchased.membership,
              moviesPagination: moviesPagination,
              membershipPagination: membershipPagination,
            ),
          );
        },
        failure: (msg, code) => Failure(msg, code),
      );
    } on NoConnectionException {
      return const Failure('no_internet');
    }
  }

  Future<Result<({List<PurchasedMovie> items, PurchasedPagination pagination})>>
      fetchPurchasedMoviesPage({
    required int userId,
    required String token,
    required int page,
    int perPage = defaultPerPage,
  }) async {
    try {
      final result = await _api.get(
        'userPurchasedOnly',
        queryParameters: {
          'user_id': '$userId',
          'token': token,
          'page': '$page',
          'per_page': '$perPage',
        },
      );
      return result.when(
        success: (map) {
          final success = map['success'];
          final ok = success == 1 || success == true || success == '1';
          if (!ok) {
            return Failure(map['message'] as String? ?? 'Request failed');
          }
          final items = _parseMovieList(map['data']);
          final pagination =
              _parsePagination(map['pagination'], itemCount: items.length);
          return Success((items: items, pagination: pagination));
        },
        failure: (msg, code) => Failure(msg, code),
      );
    } on NoConnectionException {
      return const Failure('no_internet');
    }
  }

  Future<
      Result<({
        List<PurchasedMembership> items,
        PurchasedPagination pagination,
      })>> fetchPurchasedMembershipsPage({
    required int userId,
    required String token,
    required int page,
    int perPage = defaultPerPage,
  }) async {
    try {
      final result = await _api.get(
        'userMembershipOnly',
        queryParameters: {
          'user_id': '$userId',
          'token': token,
          'page': '$page',
          'per_page': '$perPage',
        },
      );
      return result.when(
        success: (map) {
          final success = map['success'];
          final ok = success == 1 || success == true || success == '1';
          if (!ok) {
            return Failure(map['message'] as String? ?? 'Request failed');
          }
          final items = _parseMembershipList(map['data']);
          final pagination =
              _parsePagination(map['pagination'], itemCount: items.length);
          return Success((items: items, pagination: pagination));
        },
        failure: (msg, code) => Failure(msg, code),
      );
    } on NoConnectionException {
      return const Failure('no_internet');
    }
  }

  PurchasedPagination _parsePagination(dynamic raw, {required int itemCount}) {
    if (raw is Map<String, dynamic>) {
      return PurchasedPagination.fromJson(raw);
    }
    return PurchasedPagination.fromItems(
      itemCount: itemCount,
      perPage: defaultPerPage,
    );
  }

  List<PurchasedMovie> _parseMovieList(dynamic raw) {
    if (raw is! List) return const <PurchasedMovie>[];
    return raw
        .whereType<Map>()
        .map((e) => PurchasedMovie.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  List<PurchasedMembership> _parseMembershipList(dynamic raw) {
    if (raw is! List) return const <PurchasedMembership>[];
    return raw
        .whereType<Map>()
        .map((e) => PurchasedMembership.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
