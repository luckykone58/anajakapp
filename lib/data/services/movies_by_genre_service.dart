import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';
import '../models/movie_model.dart';
import '../models/movies_by_genre_page.dart';

/// Fetches movies by genre from mobile API GET getMoviesByGenre?genre=&page=&per_page=
class MoviesByGenreService {
  static const int defaultPerPage = 15;

  static int? _readInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is double) return v.round();
    return int.tryParse(v.toString());
  }

  Future<Result<MoviesByGenrePage>> getMoviesByGenre({
    required String genre,
    int page = 1,
    int perPage = defaultPerPage,
  }) async {
    try {
      final base = AppConfig.mobileApiBaseUrl.endsWith('/')
          ? AppConfig.mobileApiBaseUrl
          : '${AppConfig.mobileApiBaseUrl}/';
      final uri = Uri.parse('${base}getMoviesByGenre').replace(
        queryParameters: {
          'genre': genre,
          'page': '$page',
          'per_page': '$perPage',
        },
      );
      final res = await http.get(uri, headers: {
        'Accept': 'application/json'
      }).timeout(Duration(seconds: AppConfig.apiTimeoutSeconds));

      if (AppConfig.debug) {
        print(
            '[API] GET getMoviesByGenre uri=$uri statusCode=${res.statusCode} response=${res.body}');
      }

      if (res.statusCode < 200 || res.statusCode >= 300) {
        return Failure('Request failed', res.statusCode);
      }

      final decoded = jsonDecode(res.body);

      List<dynamic> rawList = [];
      int? totalItems;
      bool? hasMore;

      if (decoded is List) {
        rawList = decoded;
      } else if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        final data = map['data'];
        if (data is List) {
          rawList = data;
        } else if (map['movies'] is List) {
          rawList = map['movies'] as List<dynamic>;
        }
        final pagination = map['pagination'];
        if (pagination is Map) {
          final p = Map<String, dynamic>.from(pagination);
          totalItems = _readInt(p['total_items']);
          final hm = p['has_more'];
          if (hm is bool) {
            hasMore = hm;
          } else if (hm != null) {
            hasMore = hm == 1 || hm == true || hm.toString() == '1';
          }
        }
      }

      final movies = rawList
          .whereType<Map<String, dynamic>>()
          .map((e) => MovieModel.fromJson(e))
          .toList();

      return Success(MoviesByGenrePage(
        movies: movies,
        totalItems: totalItems,
        hasMore: hasMore,
      ));
    } catch (e) {
      if (isNoInternetError(e)) throw NoInternetException();
      return Failure(e.toString());
    }
  }
}
