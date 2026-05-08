/// Movie model. Align fields with API response; add more as needed.
class MovieModel {
  const MovieModel({
    required this.id,
    required this.title,
    this.posterUrl,
    this.overview,
    this.releaseDate,
    this.year,
    this.rating,
    this.isMembership,
  });

  final String id;
  final String title;
  final String? posterUrl;
  final String? overview;
  final String? releaseDate;

  /// API `year` (e.g. from PHP `date('Y', strtotime($release))`).
  final String? year;
  final double? rating;
  final bool? isMembership;

  /// Display year: prefers API [year], else parses [releaseDate] / `release`-style values.
  String? get releaseYear {
    final apiYear = year?.trim();
    if (apiYear != null && apiYear.isNotEmpty) {
      final four = RegExp(r'(\d{4})').firstMatch(apiYear);
      if (four != null) return four.group(1);
      return apiYear;
    }
    final d = releaseDate?.trim();
    if (d == null || d.isEmpty) return null;
    final m = RegExp(r'^(\d{4})').firstMatch(d);
    if (m != null) return m.group(1);
    if (d.length >= 4) {
      final y = d.substring(0, 4);
      if (int.tryParse(y) != null) return y;
    }
    return null;
  }

  static bool? _boolFromJson(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) return value.toLowerCase() == 'true' || value == '1';
    return null;
  }

  static String? _yearFromJson(dynamic v) {
    if (v == null) return null;
    if (v is int) return v.toString();
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  factory MovieModel.fromJson(Map<String, dynamic> json) {
    return MovieModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      posterUrl: json['poster_path'] as String? ??
          json['poster_url'] as String? ??
          json['dynamicbg'] as String?,
      overview: json['overview'] as String? ??
          json['description'] as String? ??
          json['intro'] as String?,
      releaseDate:
          json['release_date'] as String? ?? json['release'] as String?,
      year: _yearFromJson(json['year']),
      rating: (json['vote_average'] ?? json['rating']) is num
          ? (json['vote_average'] ?? json['rating']) as double
          : null,
      isMembership: _boolFromJson(json['is_membership']),
    );
  }
}
