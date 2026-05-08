import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';
import '../models/movie_model.dart';

/// Fetches search results from mobile API GET searchMovies?keyword=&page=&per_page=
/// Same URL pattern as getAllMovies / getMoviesByGenre (base + endpoint name).
/// If you get "no route", ensure WordPress registers the same path (e.g. searchMovies or search_movies).
class SearchMoviesService {
  static const int defaultPerPage = 15;
  static const String _endpoint = 'searchMovies';

  Future<Result<List<MovieModel>>> searchMovies({
    required String keyword,
    int page = 1,
    int perPage = defaultPerPage,
  }) async {
    try {
      final base = AppConfig.mobileApiBaseUrl.endsWith('/')
          ? AppConfig.mobileApiBaseUrl
          : '${AppConfig.mobileApiBaseUrl}/';
      final uri = Uri.parse('$base$_endpoint').replace(
        queryParameters: {
          'keyword': keyword,
          'page': '$page',
          'per_page': '$perPage',
        },
      );
      final res = await http.get(uri, headers: {
        'Accept': 'application/json'
      }).timeout(Duration(seconds: AppConfig.apiTimeoutSeconds));

      if (AppConfig.debug) {
        print(
            '[API] GET searchMovies statusCode=${res.statusCode} response=${res.body}');
      }

      if (res.statusCode < 200 || res.statusCode >= 300) {
        final decoded = res.body.isEmpty
            ? <String, dynamic>{}
            : (jsonDecode(res.body) as Map<String, dynamic>? ?? {});
        final message = decoded['message'] as String? ??
            decoded['error'] as String? ??
            'Request failed';
        return Failure(message, res.statusCode);
      }

      final decoded = jsonDecode(res.body);
      final List<dynamic> list = decoded is List
          ? decoded
          : (decoded is Map && decoded['data'] != null)
              ? decoded['data'] as List<dynamic>
              : (decoded is Map && decoded['movies'] != null)
                  ? decoded['movies'] as List<dynamic>
                  : (decoded is Map && decoded['results'] != null)
                      ? decoded['results'] as List<dynamic>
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
