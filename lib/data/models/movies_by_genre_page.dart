import 'movie_model.dart';

/// One page from [getMoviesByGenre]: movie list + optional API pagination.
class MoviesByGenrePage {
  const MoviesByGenrePage({
    required this.movies,
    this.totalItems,
    this.hasMore,
  });

  final List<MovieModel> movies;

  /// API `pagination.total_items` (total matching posts), when present.
  final int? totalItems;

  /// API `pagination.has_more`, when present.
  final bool? hasMore;

  static const MoviesByGenrePage empty = MoviesByGenrePage(movies: []);
}
