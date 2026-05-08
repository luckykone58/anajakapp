import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';
import '../models/movie_model.dart';

/// Fetches user's purchased movies from mobile API GET userMovies?page=&per_page=&user_id=&token=
/// Response: success 0 = user kicked/invalid session, success 1 = data (list of movies).
class UserMoviesService {
  static const int defaultPerPage = 15;

  /// Returns list on success=1; Failure on success=0 or error. Use same message for success=0 so caller can clear storage.
  static const String sessionInvalidMessage = 'session_invalid';

  Future<Result<List<MovieModel>>> getUserMovies({
    required int userId,
    required String token,
    int page = 1,
    int perPage = defaultPerPage,
  }) async {
    try {
      final base = AppConfig.mobileApiBaseUrl.endsWith('/')
          ? AppConfig.mobileApiBaseUrl
          : '${AppConfig.mobileApiBaseUrl}/';
      final uri = Uri.parse('${base}userMovies').replace(
        queryParameters: {
          'page': '$page',
          'per_page': '$perPage',
          'user_id': '$userId',
          'token': token,
        },
      );
      final res = await http.get(uri, headers: {
        'Accept': 'application/json'
      }).timeout(Duration(seconds: AppConfig.apiTimeoutSeconds));

      if (AppConfig.debug) {
        print(
            '[API] GET userMovies statusCode=${res.statusCode} response=${res.body}');
      }

      final raw = res.body.isEmpty ? null : jsonDecode(res.body);
      final decoded = raw is Map<String, dynamic> ? raw : <String, dynamic>{};

      final success = decoded['success'];
      if (success == 0) {
        return Failure(sessionInvalidMessage, res.statusCode);
      }

      if (res.statusCode < 200 || res.statusCode >= 300) {
        final message = decoded['message'] as String? ??
            decoded['error'] as String? ??
            'Request failed';
        return Failure(message, res.statusCode);
      }

      if (success != 1) {
        final message = decoded['message'] as String? ?? 'Invalid response';
        return Failure(message, res.statusCode);
      }

      final List<dynamic> list = (decoded['data'] != null)
          ? decoded['data'] as List<dynamic>
          : (decoded['movies'] != null)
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
