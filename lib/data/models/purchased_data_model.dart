import 'purchased_membership_model.dart';
import 'purchased_movie_model.dart';

/// Parsed `data` object from GET `userPurchased`: `{ "movies": [...], "membership": [...] }`.
class PurchasedData {
  const PurchasedData({
    this.movies = const [],
    this.membership = const [],
  });

  final List<PurchasedMovie> movies;
  final List<PurchasedMembership> membership;

  factory PurchasedData.fromJson(Map<String, dynamic> json) {
    final moviesRaw = json['movies'];
    final memRaw = json['membership'];

    final movies = moviesRaw is List
        ? moviesRaw
            .whereType<Map>()
            .map((e) => PurchasedMovie.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <PurchasedMovie>[];

    final membership = memRaw is List
        ? memRaw
            .whereType<Map>()
            .map(
              (e) =>
                  PurchasedMembership.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList()
        : <PurchasedMembership>[];

    return PurchasedData(movies: movies, membership: membership);
  }
}
