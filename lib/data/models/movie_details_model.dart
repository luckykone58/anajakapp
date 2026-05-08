import 'package:flutter/foundation.dart';

import 'membership_model.dart';

/// Single cast member from movie details "cast" array: name, slug, image.
class CastMember {
  const CastMember({
    required this.name,
    required this.slug,
    this.image,
  });

  final String name;
  final String slug;
  final String? image;

  factory CastMember.fromJson(Map<String, dynamic> json) {
    return CastMember(
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      image: json['image'] as String?,
    );
  }
}

/// Movie details from getMovieDetails API.
/// Matches: id, title, content, excerpt, poster, trailer, views, players, images,
/// price, stream_video, is_720, is_480, is_membership, genres, permalink, purchased, cast,
/// membership (plan_id, plan_name, expiry, is_expired).
class MovieDetailsModel {
  const MovieDetailsModel({
    required this.id,
    required this.title,
    this.content,
    this.excerpt,
    this.poster,
    this.trailer,
    this.views,
    this.players,
    this.images,
    this.price,
    this.streamVideo,
    this.is720,
    this.is480,
    this.isMembership,
    this.genres,
    this.permalink,
    this.purchased,
    this.cast,
    this.year,
    this.genreSlugs,
    this.membership,
  });

  final int id;
  final String title;
  final String? content;
  final String? excerpt;
  final String? poster;
  final String? trailer;
  final dynamic views;
  final dynamic players;
  final dynamic images;
  final dynamic price;
  final String? streamVideo;
  final bool? is720;
  final bool? is480;
  final bool? isMembership;
  final List<String>? genres;
  final String? permalink;
  final bool? purchased;
  final List<CastMember>? cast;
  final String? year;

  /// Slug list for getMoviesByGenre when genres are display names (e.g. Khmer).
  final List<String>? genreSlugs;

  /// Nested membership from movie details API (includes is_expired).
  final MembershipModel? membership;

  static bool? _boolFromJson(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) return value.toLowerCase() == 'true' || value == '1';
    return null;
  }

  static bool? _purchasedFromJson(Map<String, dynamic> json) {
    final rawPurchased = json['purchased'];
    final rawIsPurchased = json['is_purchased'];
    final resolved =
        _boolFromJson(rawPurchased) ?? _boolFromJson(rawIsPurchased);
    if (kDebugMode) {
      debugPrint(
        '[MovieDetails API] purchased: $rawPurchased (${rawPurchased?.runtimeType}) | '
        'is_purchased: $rawIsPurchased (${rawIsPurchased?.runtimeType}) → resolved: $resolved',
      );
    }
    return resolved;
  }

  static List<String>? _stringListFromJson(dynamic value) {
    if (value == null) return null;
    if (value is List) {
      return value
          .map((e) => e?.toString() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return null;
  }

  /// genre_list / genres_list from API: [{ name, slug }, ...] -> list of slug strings for getMoviesByGenre.
  static List<String>? _genreListSlugsFromJson(dynamic value) {
    if (value == null) return null;
    if (value is! List) return null;
    final list = <String>[];
    for (final e in value) {
      if (e is Map<String, dynamic>) {
        final slug = (e['slug'] as String?)?.trim();
        if (slug != null && slug.isNotEmpty) list.add(slug);
      }
    }
    return list.isEmpty ? null : list;
  }

  /// Genres: list of strings, or list of objects with slug/id/name (use slug for API).
  static List<String>? _genresFromJson(dynamic value) {
    if (value == null) return null;
    if (value is! List) return null;
    final list = <String>[];
    for (final e in value) {
      if (e is String && e.trim().isNotEmpty) {
        list.add(e.trim());
      } else if (e is Map<String, dynamic>) {
        final slug = e['slug'] as String? ?? e['genre_slug'] as String?;
        final id = e['id']?.toString();
        final name = e['name'] as String?;
        final s = (slug ?? id ?? name)?.trim();
        if (s != null && s.isNotEmpty) list.add(s);
      }
    }
    return list.isEmpty ? null : list;
  }

  static List<CastMember>? _castListFromJson(dynamic value) {
    if (value == null) return null;
    if (value is! List) return null;
    final list = <CastMember>[];
    for (final e in value) {
      if (e is Map<String, dynamic>) list.add(CastMember.fromJson(e));
    }
    return list.isEmpty ? null : list;
  }

  factory MovieDetailsModel.fromJson(Map<String, dynamic> json) {
    final idRaw = json['id'];
    final id = idRaw is int
        ? idRaw
        : (idRaw is String ? int.tryParse(idRaw) : null) ?? 0;

    return MovieDetailsModel(
      id: id,
      title: json['title'] as String? ?? '',
      content: json['content'] as String?,
      excerpt: json['excerpt'] as String?,
      poster: json['poster'] as String?,
      trailer: json['trailer'] as String?,
      views: json['views'],
      players: json['players'],
      images: json['images'],
      price: json['price'],
      streamVideo: json['stream_video'] as String?,
      is720: _boolFromJson(json['is_720']),
      is480: _boolFromJson(json['is_480']),
      isMembership: _boolFromJson(json['is_membership']),
      genres: _genresFromJson(json['genres']),
      permalink: json['permalink'] as String?,
      purchased: _purchasedFromJson(json),
      cast: _castListFromJson(json['cast']),
      year: json['year'] as String?,
      genreSlugs: _genreListSlugsFromJson(json['genres_list']) ??
          _genreListSlugsFromJson(json['genre_list']) ??
          _stringListFromJson(json['genre_slugs']),
      membership: _membershipFromJson(json['membership']),
    );
  }

  static MembershipModel? _membershipFromJson(dynamic value) {
    if (value is! Map<String, dynamic>) return null;
    return MembershipModel.fromJson(value);
  }
}
