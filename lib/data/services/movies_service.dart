import '../../core/helpers/result.dart';
import '../models/movie_model.dart';
import 'api_client.dart';

/// Movies API. All movie-related requests go here; extend with more endpoints as needed.
class MoviesService {
  MoviesService(this._api);

  final ApiClient _api;

  Future<Result<List<MovieModel>>> getMovies({int page = 1}) async {
    final result = await _api.get('movies', queryParameters: {'page': '$page'});
    return result.when(
      success: (data) => _parseMovieList(data),
      failure: (message, statusCode) => Failure(message, statusCode),
    );
  }

  Future<Result<MovieModel>> getMovieById(String id) async {
    final result = await _api.get('movies/$id');
    return result.when(
      success: (data) => Success(MovieModel.fromJson(data)),
      failure: (message, statusCode) => Failure(message, statusCode),
    );
  }

  /// Search with pagination. Params: keyword, page, per_page (backend default 10; use 15 for UI).
  Future<Result<List<MovieModel>>> searchMovies({
    required String keyword,
    int page = 1,
    int perPage = 15,
  }) async {
    final result = await _api.get('movies/search', queryParameters: {
      'keyword': keyword,
      'page': '$page',
      'per_page': '$perPage',
    });
    return result.when(
      success: (data) => _parseMovieList(data),
      failure: (message, statusCode) => Failure(message, statusCode),
    );
  }

  Future<Result<List<MovieModel>>> getMyMovies() async {
    final result = await _api.get('movies/my');
    return result.when(
      success: (data) => _parseMovieList(data),
      failure: (message, statusCode) => Failure(message, statusCode),
    );
  }

  Result<List<MovieModel>> _parseMovieList(Map<String, dynamic> data) {
    final list = data['data'] as List<dynamic>? ??
        data['results'] as List<dynamic>? ??
        data['movies'] as List<dynamic>? ??
        [];
    final movies = list
        .whereType<Map<String, dynamic>>()
        .map((e) => MovieModel.fromJson(e))
        .toList();
    return Success(movies);
  }
}
