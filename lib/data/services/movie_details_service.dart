import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';
import '../models/movie_details_model.dart';

/// Fetches single movie details from mobile API GET getMovieDetails?post_id=&user_id=&token=
/// post_id = movie_id. Response: success 1 with data (id, title, content, excerpt, poster,
/// trailer, views, players, images, price, stream_video, is_720, is_480, is_membership,
/// genres, permalink, purchased).
class MovieDetailsService {
  /// GET getMovieDetails with post_id (movie_id), user_id, token.
  /// Pass userId: 0 and token: '' when not logged in if API allows.
  Future<Result<MovieDetailsModel>> getMovieDetails({
    required int postId,
    required int userId,
    required String token,
  }) async {
    try {
      final base = AppConfig.mobileApiBaseUrl.endsWith('/')
          ? AppConfig.mobileApiBaseUrl
          : '${AppConfig.mobileApiBaseUrl}/';
      final uri = Uri.parse('${base}getMovieDetails').replace(
        queryParameters: {
          'post_id': '$postId',
          'user_id': '$userId',
          'token': token,
        },
      );
      final res = await http.get(uri, headers: {
        'Accept': 'application/json'
      }).timeout(Duration(seconds: AppConfig.apiTimeoutSeconds));

      if (AppConfig.debug) {
        print(
            '[API] GET getMovieDetails statusCode=${res.statusCode} response=${res.body}');
      }

      final raw = res.body.isEmpty ? null : jsonDecode(res.body);
      final decoded = raw is Map<String, dynamic> ? raw : <String, dynamic>{};

      final success = decoded['success'];
      if (success != 1) {
        final message = decoded['message'] as String? ??
            decoded['error'] as String? ??
            'Request failed';
        return Failure(message, res.statusCode);
      }

      final data = decoded['data'];
      if (data == null || data is! Map<String, dynamic>) {
        return const Failure('Invalid movie details response');
      }

      // Troubleshooting: log stream_video from API response
      final streamVideoRaw = data['stream_video'];
      print(
          '[MovieDetails API] stream_video from response: ${streamVideoRaw == null ? "null" : (streamVideoRaw is String ? (streamVideoRaw.isEmpty ? "empty string" : "length=${(streamVideoRaw).length}") : "type=${streamVideoRaw.runtimeType}")}');

      return Success(MovieDetailsModel.fromJson(data));
    } catch (e) {
      if (isNoInternetError(e)) throw NoInternetException();
      return Failure(e.toString());
    }
  }
}
