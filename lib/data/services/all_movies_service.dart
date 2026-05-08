import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';
import '../models/movie_model.dart';

/// Fetches all movies from mobile API GET getAllMovies?page=&per_page= (no login required).
/// API: page = max(1, (int) get_param('page')), per_page = get_param('per_page') ?: 10.
class AllMoviesService {
  /// 15 per page = 5 full rows of 3 cards.
  static const int defaultPerPage = 15;

  Future<Result<List<MovieModel>>> getAllMovies(
      {int page = 1, int perPage = defaultPerPage}) async {
    try {
      final base = AppConfig.mobileApiBaseUrl.endsWith('/')
          ? AppConfig.mobileApiBaseUrl
          : '${AppConfig.mobileApiBaseUrl}/';
      final uri = Uri.parse('${base}getAllMovies').replace(
        queryParameters: {
          'page': '$page',
          'per_page': '$perPage',
        },
      );
      final res = await http.get(uri, headers: {
        'Accept': 'application/json'
      }).timeout(Duration(seconds: AppConfig.apiTimeoutSeconds));

      if (AppConfig.debug) {
        print(
            '[API] GET getAllMovies statusCode=${res.statusCode} response=${res.body}');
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
