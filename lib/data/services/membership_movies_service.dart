import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';
import '../models/movie_model.dart';

/// Fetches membership movies from mobile API GET `getAllMembershipMovies?page=&per_page=`.
class MembershipMoviesService {
  /// 15 per page = 5 rows of 3 cards.
  static const int defaultPerPage = 15;

  Future<Result<List<MovieModel>>> getMembershipMovies({
    int page = 1,
    int perPage = defaultPerPage,
  }) async {
    try {
      final base = AppConfig.mobileApiBaseUrl.endsWith('/')
          ? AppConfig.mobileApiBaseUrl
          : '${AppConfig.mobileApiBaseUrl}/';
      final uri = Uri.parse('${base}getAllMembershipMovies').replace(
        queryParameters: {
          'page': '$page',
          'per_page': '$perPage',
        },
      );
      final res = await http.get(uri, headers: {
        'Accept': 'application/json',
      }).timeout(Duration(seconds: AppConfig.apiTimeoutSeconds));

      if (AppConfig.debug) {
        print(
          '[API] GET getAllMembershipMovies statusCode=${res.statusCode} response=${res.body}',
        );
      }

      if (res.statusCode < 200 || res.statusCode >= 300) {
        return Failure('Request failed', res.statusCode);
      }

      final decoded = jsonDecode(res.body);
      final List<dynamic> list = decoded is List
          ? decoded
          : (decoded is Map && decoded['data'] != null)
              ? decoded['data'] as List<dynamic>
              : (decoded is Map && decoded['movies'] != null)
                  ? decoded['movies'] as List<dynamic>
                  : [];

      final movies = list
          .whereType<Map<String, dynamic>>()
          .map((e) => MovieModel.fromJson(e))
          .toList();
      return Success(movies);
    } catch (e) {
      if (isNoInternetError(e)) throw NoInternetException();
      return Failure(e.toString());
    }
  }
}
